import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:fidelidapp/core/di/injection.dart';
import 'package:fidelidapp/core/theme/app_colors.dart';
import 'package:fidelidapp/presentation/viewmodels/animation/animation_trigger_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/commerce/commerce_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/loyalty/loyalty_program_notifier.dart';
import 'package:fidelidapp/presentation/widgets/commerce/client_preview_overlay.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:visibility_detector/visibility_detector.dart';

class CommerceScannerScreen extends ConsumerStatefulWidget {
  const CommerceScannerScreen({super.key});

  @override
  ConsumerState<CommerceScannerScreen> createState() =>
      _CommerceScannerScreenState();
}

class _CommerceScannerScreenState extends ConsumerState<CommerceScannerScreen> with WidgetsBindingObserver {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: [BarcodeFormat.qrCode],
  );
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_controller.value.isInitialized) return;
    
    switch (state) {
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
        _controller.stop();
        break;
      case AppLifecycleState.resumed:
        if (!_isProcessing) {
          _controller.start();
        }
        break;
    }
  }

  // Timestamp of the last successful scan to prevent "crazy" rapid accumulation.
  int _lastScanTime = 0;

  void _onDetect(BarcodeCapture capture) async {
    if (_isProcessing || capture.barcodes.isEmpty) return;
    
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastScanTime < 4000) return; // 4-second minimum between scans

    final rawValue = capture.barcodes.first.rawValue;
    if (rawValue == null) return;
    
    _lastScanTime = now;
    await _processRawData(rawValue);
  }

  Future<void> _processRawData(
    String rawValue, {
    bool isSimulation = false,
  }) async {
    if (_isProcessing) return;

    setState(() => _isProcessing = true);

    try {
      final data = jsonDecode(rawValue) as Map<String, dynamic>;

      // ── Gift Redemption QR (V2) ─────────────────────────────────────
      final qrType = data['type'] as String?;
      if (qrType == 'gift_redeem') {
        final giftId = data['gId'] as String?;
        final commerceId = data['cId'] as String?;
        final clientId = data['clId'] as String?;
        if (giftId == null || commerceId == null || clientId == null) {
          throw Exception('QR de regalo incompleto.');
        }
        await _handleGiftRedeem(giftId, commerceId, clientId);
        return;
      }

      final qrToken = data['tkn'] as String?;
      final clientLat = (data['lat'] as num?)?.toDouble();
      final clientLng = (data['lng'] as num?)?.toDouble();

      if (qrToken == null) throw Exception('Código no válido.');

      final commerce = ref.read(currentCommerceProvider);
      if (commerce == null) throw Exception('Comercio no cargado.');

      // ── Local Geolocation Verification ────────────────────────────────
      if (clientLat != null && clientLng != null && commerce.latitude != null && commerce.longitude != null) {
        final distance = Geolocator.distanceBetween(
          clientLat, clientLng, commerce.latitude!, commerce.longitude!,
        );
        if (distance > 500) {
          throw Exception('El cliente está muy lejos del local (${distance.toInt()}m).');
        }
      }

      // ── Preview Phase ───────────────────────────────────────────────────
      final functions = getIt<FirebaseFunctions>();
      final result = await functions.httpsCallable('previewScan').call({
        'qrToken': qrToken,
        'commerceId': commerce.id,
      });

      final previewData = Map<String, dynamic>.from(result.data);

      if (!mounted) return;

      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => ClientPreviewOverlay(
          previewData: previewData,
          onCancel: () => Navigator.pop(ctx),
          onSuccess: () {
            Navigator.pop(ctx);
            _triggerSuccessOverlay();
          },
        ),
      );
    } on FirebaseFunctionsException catch (e) {
      if (!mounted) return;
      String msg = e.message ?? 'Error de servidor';
      if (e.code == 'unavailable' || e.code == 'internal') {
        msg = 'Caja Offline: Requiere conexión a internet para validar códigos seguros.';
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: Colors.red.shade800,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on Exception catch (e) {
      if (!mounted) return;
      String msg = e.toString();
      if (msg.toLowerCase().contains('socket') || msg.toLowerCase().contains('network') || msg.toLowerCase().contains('host lookup')) {
        msg = 'Caja Offline: Requiere conexión a internet para procesar escaneos.';
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: Colors.red.shade800,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }




  /// Handles gift redemption scanned from a client's gift QR code.
  Future<void> _handleGiftRedeem(String giftId, String commerceId, String clientId) async {
    final commerce = ref.read(currentCommerceProvider);
    if (commerce == null) return;

    // Validate this is the right commerce
    if (commerce.id != commerceId) {
      ref.read(animationTriggerProvider.notifier).triggerError(
        'Comercio incorrecto',
        'Este regalo pertenece a otro comercio.',
      );
      return;
    }

    // Show confirmation dialog
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Row(
          children: [
            Icon(Icons.card_giftcard_rounded, color: Colors.green),
            Gap(8),
            Text('Canjear Regalo'),
          ],
        ),
        content: const Text(
          '¿Confirmar entrega del regalo al cliente?\n\nEsta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirmar Entrega'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      final functions = FirebaseFunctions.instanceFor(region: 'us-central1');
      final result = await functions.httpsCallable('redeemGift').call({
        'giftId': giftId,
        'clientId': clientId,
      });

      if (!mounted) return;

      final data = result.data as Map<String, dynamic>;
      final giftName = data['giftName'] as String? ?? 'Regalo';

      ref.read(animationTriggerProvider.notifier).triggerSuccess(
        '¡Regalo canjeado!',
        'Se entregó: $giftName',
      );
    } on FirebaseFunctionsException catch (e) {
      if (!mounted) return;
      ref.read(animationTriggerProvider.notifier).triggerError(
        'Error de canje',
        e.message ?? 'No se pudo canjear el regalo.',
      );
    } on Exception catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _showManualTokenDialog() async {
    final TextEditingController textController = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Simular Escaneo'),
        content: TextField(
          controller: textController,
          decoration: const InputDecoration(
            labelText: 'Token del Cliente',
            hintText: 'Pega el token generado por el cliente',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final token = textController.text.trim();
              Navigator.pop(ctx);
              if (token.isNotEmpty) {
                _processRawData(token, isSimulation: true);
              }
            },
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
  }

  Future<void> _triggerSuccessOverlay() async {
    if (!mounted) return;
    try {
      HapticFeedback.heavyImpact();
      await _audioPlayer.play(AssetSource('audio/success.mp3'));
    } catch (_) {}
    ref.read(animationTriggerProvider.notifier).triggerStamp();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(commerceProgramsProvider);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          VisibilityDetector(
            key: const Key('commerce-scanner-visibility'),
            onVisibilityChanged: (info) {
              if (info.visibleFraction == 0.0) {
                // Tab is no longer visible
                _controller.stop();
              } else {
                // Tab is visible again
                if (!_isProcessing) {
                  _controller.start();
                }
              }
            },
            child: MobileScanner(controller: _controller, onDetect: _onDetect),
          ),

          // Custom Premium Glass Overlay
          Positioned.fill(
            child: CustomPaint(
              painter: _ScannerOverlayPainter(
                overlayColor: Colors.black.withAlpha(160),
                borderColor: AppColors.accent,
              ),
            ),
          ),

          // Header
          Positioned(
            top: 60,
            left: 0,
            right: 0,
            child: Column(
              children: [
                const Text(
                  'ESCANEAR CLIENTE',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                ),
                const Gap(8),
                Text(
                  'Encuadra el código QR del cliente',
                  style: TextStyle(
                    color: Colors.white.withAlpha(150),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),

          // Bottom Actions
          Positioned(
            bottom: 60,
            left: 40,
            right: 40,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 24,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withAlpha(150),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white.withAlpha(40)),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        color: AppColors.accent,
                        size: 20,
                      ),
                      Gap(12),
                      Text(
                        'Escaneo Inteligente Activo',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const Gap(24),
                if (kDebugMode)
                  TextButton.icon(
                    onPressed: _showManualTokenDialog,
                    icon: const Icon(Icons.bug_report, color: Colors.white54),
                    label: const Text(
                      'Simular Prueba',
                      style: TextStyle(color: Colors.white54),
                    ),
                  ),
              ],
            ),
          ),

          if (_isProcessing)
            Container(
              color: Colors.black54,
              child: const Center(child: CircularProgressIndicator(color: AppColors.accent)),
            ),

          // Back button
          Positioned(
            top: 50,
            left: 20,
            child: IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: Colors.white,
              ),
              onPressed: () async {
                await _controller.stop();
                if (!context.mounted) return;
                
                // If we are in the Shell (StatefulNavigationShell), we should go to branch 0
                // instead of popping, because this screen is a branch in a ShellRoute.
                try {
                  context.go('/main');
                } on Exception catch (e) {
                  // Fallback if not in a shell
                  if (context.mounted) {
                    Navigator.of(context).maybePop();
                  }
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ScannerOverlayPainter extends CustomPainter {
  _ScannerOverlayPainter({
    required this.overlayColor,
    required this.borderColor,
  });
  final Color overlayColor;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = overlayColor;
    final cutoutWidth = size.width * 0.7;
    final cutoutHeight = cutoutWidth;
    final cutoutRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: cutoutWidth,
      height: cutoutHeight,
    );

    canvas.drawPath(
      Path()
        ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
        ..addRRect(
          RRect.fromRectAndRadius(cutoutRect, const Radius.circular(40)),
        )
        ..fillType = PathFillType.evenOdd,
      paint,
    );

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    canvas.drawRRect(
      RRect.fromRectAndRadius(cutoutRect, const Radius.circular(40)),
      borderPaint,
    );

    // Draw corner markers
    final markerPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.0
      ..strokeCap = StrokeCap.round;

    const double mSize = 40.0;
    // Top Left
    canvas.drawPath(
      Path()
        ..moveTo(cutoutRect.left, cutoutRect.top + mSize)
        ..lineTo(cutoutRect.left, cutoutRect.top)
        ..lineTo(cutoutRect.left + mSize, cutoutRect.top),
      markerPaint,
    );
    // Top Right
    canvas.drawPath(
      Path()
        ..moveTo(cutoutRect.right - mSize, cutoutRect.top)
        ..lineTo(cutoutRect.right, cutoutRect.top)
        ..lineTo(cutoutRect.right, cutoutRect.top + mSize),
      markerPaint,
    );
    // Bottom Left
    canvas.drawPath(
      Path()
        ..moveTo(cutoutRect.left, cutoutRect.bottom - mSize)
        ..lineTo(cutoutRect.left, cutoutRect.bottom)
        ..lineTo(cutoutRect.left + mSize, cutoutRect.bottom),
      markerPaint,
    );
    // Bottom Right
    canvas.drawPath(
      Path()
        ..moveTo(cutoutRect.right - mSize, cutoutRect.bottom)
        ..lineTo(cutoutRect.right, cutoutRect.bottom)
        ..lineTo(cutoutRect.right, cutoutRect.bottom - mSize),
      markerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

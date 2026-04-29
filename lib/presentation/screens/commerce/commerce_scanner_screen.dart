import 'dart:convert';
import 'dart:ui';

import 'package:audioplayers/audioplayers.dart';
import 'package:fidelidapp/core/di/injection.dart';
import 'package:fidelidapp/core/logging/app_logger.dart';
import 'package:fidelidapp/core/theme/app_colors.dart';
import 'package:fidelidapp/domain/entities/surprise_gift.dart';
import 'package:fidelidapp/domain/use_cases/client/accumulate_points_use_case.dart';
import 'package:fidelidapp/domain/use_cases/client/redeem_reward_use_case.dart';
import 'package:fidelidapp/presentation/viewmodels/animation/animation_trigger_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/commerce/commerce_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/loyalty/loyalty_program_notifier.dart';
import 'package:fidelidapp/presentation/widgets/app_loading_indicator.dart';
import 'package:fidelidapp/presentation/widgets/surprise_gift_overlay.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class CommerceScannerScreen extends ConsumerStatefulWidget {
  const CommerceScannerScreen({super.key});

  @override
  ConsumerState<CommerceScannerScreen> createState() =>
      _CommerceScannerScreenState();
}

class _CommerceScannerScreenState extends ConsumerState<CommerceScannerScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: [BarcodeFormat.qrCode],
  );
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isProcessing = false;
  // Efficiency: Local cache of gift IDs already issued to clients in this session
  // to prevent duplicate writes due to double-taps or UI lags.
  final Set<String> _issuedGifts = {};

  @override
  void dispose() {
    _controller.dispose();
    _audioPlayer.dispose();
    super.dispose();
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
    if (!isSimulation) {
      try {
        await _controller.stop();
      } catch (_) {}
    }

    try {
      final data = jsonDecode(rawValue);
      final qrToken = data['tkn'] as String?;
      final action = data['act'] as String? ?? 'scan';
      final clientLat = data['lat'] as double?;
      final clientLng = data['lng'] as double?;

      if (qrToken == null) throw Exception('Código no válido.');

      // ── Local Geolocation Verification ────────────────────────────────
      // Minimal resource consumption: perform a first check on the device
      if (clientLat != null && clientLng != null) {
        final commerce = ref.read(currentCommerceProvider);
        if (commerce != null &&
            commerce.latitude != null &&
            commerce.longitude != null) {
          final distance = Geolocator.distanceBetween(
            clientLat,
            clientLng,
            commerce.latitude!,
            commerce.longitude!,
          );
          AppLogger.i(
            'CommerceScannerScreen',
            'Local distance check: ${distance.toStringAsFixed(1)}m',
          );

          if (distance > 500) {
            throw Exception(
              'El cliente está muy lejos del local (${distance.toInt()}m).',
            );
          }
        }
      }

      if (action == 'redeem' || action == 'donate') {
        final programId = data['pId'] as String?;
        final rewardId = data['rId'] as String?;
        if (programId == null || rewardId == null) {
          throw Exception('Datos incompletos.');
        }
        await _showRedeemDialog(qrToken, programId, rewardId, isDonation: action == 'donate');
      } else {
        // Automatically award 1 stamp as requested
        await _awardPointsAutomatically(qrToken);
        await _triggerSuccessOverlay();
      }
    } catch (e) {
      ref.read(animationTriggerProvider.notifier).triggerError(
        'Fallo de escaneo',
        e.toString().replaceAll('Exception: ', ''),
      );
    } finally {
      if (mounted) {
        // Debounce lock: Wait 3.5 seconds before accepting another scan 
        // to prevent rapid duplicate point accumulation ("como loco")
        await Future.delayed(const Duration(milliseconds: 3500));
        if (mounted) {
          setState(() => _isProcessing = false);
          if (!isSimulation) {
            try {
              await _controller.start();
            } catch (_) {}
          }
        }
      }
    }
  }

  Future<void> _awardPointsAutomatically(String qrToken) async {
    final commerce = ref.read(currentCommerceProvider);
    final programs = await ref.read(commerceProgramsProvider.future);
    if (commerce == null || programs.isEmpty) return;

    final program = programs.first;


    final res = await getIt<AccumulatePointsUseCase>()(
      AccumulatePointsParams(
        qrToken: qrToken,
        programId: program.id,
        commerceId: commerce.id,
        points: 1,
        description: 'Acción Rápida',
      ),
    ).run();

    if (!mounted) return;

    res.fold(
      (f) => ref.read(animationTriggerProvider.notifier).triggerError(
        'Error de puntos',
        f.message,
      ),
      (res) async {
        _triggerSuccessOverlay();
        // ── Surprise Gift Evaluation ─────────────────────────────────────
        // Pass the result (clientId/transactionId) for meticulous evaluation
        await _evaluateAndShowSurpriseGift(res);
      },
    );
  }

  /// Evaluates if a gift was triggered by the backend after a successful earn.
  /// The backend handles the persistence, we just show the overlay.
  Future<void> _evaluateAndShowSurpriseGift(
    AccumulatePointsResult result,
  ) async {
    try {
      final triggeredGift = result.triggeredGift;
      if (triggeredGift == null || !mounted) return;

      final commerce = ref.read(currentCommerceProvider);
      if (commerce == null) return;

      final clientId = result.clientId;
      if (clientId.isEmpty) return;

      final giftName = triggeredGift['name'] as String?;
      final validDays = (triggeredGift['validDays'] as num?)?.toInt() ?? 7;
      if (giftName == null) return;

      // Defensive Issuing & Idempotency: skip if already issued this session
      final cacheKey = '${clientId}_$giftName';
      if (_issuedGifts.contains(cacheKey)) {
        if (kDebugMode) {
          AppLogger.i(
            'CommerceScannerScreen',
            'Gift $giftName already displayed. Skipping.',
          );
        }
        return;
      }
      _issuedGifts.add(cacheKey);

      // The backend already persisted this, we are just mocking a ReceivedGift
      // to feed into the UI overlay using the exact same name and valid parameters.
      final now = DateTime.now();
      final expiry = now.add(Duration(days: validDays));

      final received = ReceivedGift(
        id: 'from_backend',
        commerceId: commerce.id,
        commerceName: commerce.name,
        giftName: giftName,
        receivedAt: now,
        expiresAt: expiry,
      );

      // Show the overlay
      if (mounted) {
        await SurpriseGiftOverlay.show(context, gift: received);
      }
    } catch (e) {
      AppLogger.e('CommerceScannerScreen', 'Error checking surprise gifts', e);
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

  Future<void> _showRedeemDialog(
    String qrToken,
    String programId,
    String rewardId, {
    required bool isDonation,
  }) async {
    final commerce = ref.read(currentCommerceProvider);
    final programs = await ref.read(commerceProgramsProvider.future);
    if (commerce == null) return;

    final program = programs.firstWhere((p) => p.id == programId);
    final reward = program.rewards.firstWhere((r) => r.id == rewardId);
    bool isLoading = false;
    final color = isDonation ? Colors.redAccent : _getColorFromHex(program.brandColor);

    if (!mounted) return;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          decoration: BoxDecoration(
            color: Theme.of(ctx).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(40)),
          ),
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isDonation ? Icons.favorite_rounded : Icons.redeem_rounded,
                color: color,
                size: 64,
              ),
              const Gap(16),
              Text(
                isDonation ? 'Donación de Recompensa' : 'Solicitud de Canje',
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
              ),
              const Gap(8),
              Text(
                isDonation
                    ? 'El cliente desea DONAR: ${reward.name}'
                    : 'El cliente quiere: ${reward.name}',
                style: const TextStyle(fontSize: 18),
                textAlign: TextAlign.center,
              ),
              const Gap(40),
              if (isLoading)
                Center(child: CircularProgressIndicator(color: color))
              else
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text('Rechazar'),
                      ),
                    ),
                    const Gap(12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () async {
                          setModalState(() => isLoading = true);
                          final res = await getIt<RedeemRewardUseCase>()(
                            RedeemRewardParams(
                              qrToken: qrToken,
                              programId: programId,
                              commerceId: commerce.id,
                              rewardId: rewardId,
                              type: isDonation ? 'donate' : 'redeem',
                            ),
                          ).run();
                          if (!ctx.mounted) return;
                          res.fold(
                            (f) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(
                                  content: Text(f.message),
                                  backgroundColor: Colors.red,
                                ),
                              );
                              setModalState(() => isLoading = false);
                            },
                            (_) {
                              Navigator.pop(ctx);
                              _triggerSuccessOverlay();
                            },
                          );
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: color,
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          isDonation ? 'Aceptar Donación' : 'Aprobar',
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getColorFromHex(String? hex) {
    if (hex == null || hex.isEmpty) return AppColors.seed;
    final buffer = StringBuffer();
    if (hex.length == 6 || hex.length == 7) buffer.write('ff');
    buffer.write(hex.replaceFirst('#', ''));
    return Color(int.parse(buffer.toString(), radix: 16));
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
          MobileScanner(controller: _controller, onDetect: _onDetect),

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
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        color: AppColors.accent,
                        size: 20,
                      ),
                      const Gap(12),
                      const Text(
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
              onPressed: () => Navigator.pop(context),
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

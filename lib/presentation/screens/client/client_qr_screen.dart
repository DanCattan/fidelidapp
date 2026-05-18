// lib/presentation/screens/client/client_qr_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Displays a secure, dynamic QR code for identifying the client at a commerce.
// ─────────────────────────────────────────────────────────────────────────────
import 'dart:async';
import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:fidelidapp/core/di/injection.dart';
import 'package:fidelidapp/core/logging/app_logger.dart';
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/client/client_gifts_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/gamification/gamification_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/loyalty/loyalty_program_notifier.dart';
import 'package:fidelidapp/presentation/widgets/client/aura_qr_code.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:crypto/crypto.dart';

class ClientQrScreen extends ConsumerStatefulWidget {
  const ClientQrScreen({super.key, this.commerceId});
  
  final String? commerceId;

  @override
  ConsumerState<ClientQrScreen> createState() => _ClientQrScreenState();
}

class _ClientQrScreenState extends ConsumerState<ClientQrScreen> {
  static const _tag = 'ClientQrScreen';

  late Timer _fetchTimer;
  late Timer _countdownTimer;
  int _remainingSeconds = 0;
  String? _secureToken;
  String? _qrPayloadCache;
  DateTime? _expiresAt;
  bool _isLoadingToken = false;
  bool _isOfflineMode = false;
  String? _error;
  Position? _currentPosition;

  double? _originalBrightness;

  @override
  void initState() {
    super.initState();
    _initBrightness();
    _fetchQrToken();

    _fetchTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _fetchQrToken();
    });

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remainingSeconds > 0 && mounted) {
        setState(() {
          _remainingSeconds--;
        });
      }
    });
  }

  Future<void> _initBrightness() async {
    try {
      _originalBrightness = await ScreenBrightness.instance.current;
      await ScreenBrightness.instance.setScreenBrightness(1.0);
    } catch (e) {
      AppLogger.e(_tag, 'Failed to set brightness: $e');
    }
  }

  DateTime? _lastGpsFetch;

  Future<void> _fetchQrToken() async {
    if (!mounted) return;

    setState(() {
      _isLoadingToken = true;
      _error = null;
    });

    try {
      final shouldRefreshGps = _lastGpsFetch == null ||
          DateTime.now().difference(_lastGpsFetch!).inSeconds > 60;

      Future<Position?> positionFuture;
      if (shouldRefreshGps) {
        positionFuture = Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.low,
            timeLimit: Duration(seconds: 3),
          ),
        ).then((p) => p as Position?).catchError((e) {
          AppLogger.w(_tag, 'Location fetch timed out or failed: $e');
          return _currentPosition;
        });
      } else {
        positionFuture = Future.value(_currentPosition);
      }

      final results = await Future.wait([
        positionFuture,
        getIt<FirebaseFunctions>().httpsCallable('generateQrToken').call(),
      ]);

      final position = results[0] as Position?;
      final result = results[1] as HttpsCallableResult;

      if (mounted) {
        if (position != null && shouldRefreshGps) {
          _lastGpsFetch = DateTime.now();
        }

        setState(() {
          _currentPosition = position ?? _currentPosition;
          final data = result.data as Map<String, dynamic>;
          _secureToken = data['token'] as String;
          _qrPayloadCache = jsonEncode({
            'tkn': _secureToken,
            'lat': _currentPosition?.latitude,
            'lng': _currentPosition?.longitude,
            'mk': _currentPosition?.isMocked == true,
            'ts': DateTime.now().millisecondsSinceEpoch,
          });
          _expiresAt = DateTime.fromMillisecondsSinceEpoch(
            data['expiresAt'] as int,
          );
          _remainingSeconds = _expiresAt!.difference(DateTime.now()).inSeconds;
          if (_remainingSeconds > 30) _remainingSeconds = 30;
          _isLoadingToken = false;
          _isOfflineMode = false;
        });
        AppLogger.i(_tag, 'Fetched new QR Token. Expires at: $_expiresAt');
        
        // Sync offline secret silently in the background
        _syncOfflineSecret();
      }
    } on FirebaseFunctionsException catch (e) {
      AppLogger.e(_tag, 'Firebase Functions Error [${e.code}]: ${e.message}. Details: ${e.details}');
      if (mounted) {
        setState(() {
          _error = 'Error de servidor (${e.code}).';
          _isLoadingToken = false;
        });
      }
    } on Exception catch (e) {
      AppLogger.e(_tag, 'Unknown Error fetching QR token: $e');
      if (mounted) {
        final successOffline = await _generateOfflineToken();
        if (!successOffline) {
          setState(() {
            _error = 'Sin conexión y sin token offline.';
            _isLoadingToken = false;
          });
        }
      }
    }
  }

  Future<bool> _generateOfflineToken() async {
    try {
      const storage = FlutterSecureStorage();
      final user = ref.read(authProvider).value;
      if (user == null) return false;
      
      final secret = await storage.read(key: 'offline_secret_${user.id}');
      if (secret == null) {
        AppLogger.w(_tag, 'No offline secret found for user.');
        return false;
      }

      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final expiresAtMs = nowMs + 60000; // 60 seconds
      final jti = 'off_$nowMs';
      
      final payload = {
        'client_id': user.id,
        'expires_at': expiresAtMs,
        'jti': jti,
        'off': true,
      };
      
      final payloadBase64 = base64.encode(utf8.encode(jsonEncode(payload)));
      final hmac = Hmac(sha256, utf8.encode(secret));
      final digest = hmac.convert(utf8.encode(payloadBase64));
      final signature = base64.encode(digest.bytes);
      
      final token = '$payloadBase64.$signature';
      
      if (mounted) {
        setState(() {
          _secureToken = token;
          _qrPayloadCache = jsonEncode({
            'tkn': _secureToken,
            'lat': _currentPosition?.latitude,
            'lng': _currentPosition?.longitude,
            'mk': _currentPosition?.isMocked == true,
            'ts': nowMs,
          });
          _expiresAt = DateTime.fromMillisecondsSinceEpoch(expiresAtMs);
          _remainingSeconds = _expiresAt!.difference(DateTime.now()).inSeconds;
          if (_remainingSeconds > 30) _remainingSeconds = 30;
          _isLoadingToken = false;
          _isOfflineMode = true;
          _error = null;
        });
      }
      AppLogger.i(_tag, 'Generated OFFLINE QR Token. Expires at: $_expiresAt');
      return true;
    } catch (e) {
      AppLogger.e(_tag, 'Failed to generate offline token: $e');
      return false;
    }
  }

  Future<void> _syncOfflineSecret() async {
    try {
      const storage = FlutterSecureStorage();
      final user = ref.read(authProvider).value;
      if (user == null) return;

      final key = 'offline_secret_${user.id}';
      final existing = await storage.read(key: key);
      if (existing == null) {
        final result = await getIt<FirebaseFunctions>().httpsCallable('getOfflineSecret').call();
        final secret = result.data['secret'] as String;
        await storage.write(key: key, value: secret);
        AppLogger.i(_tag, 'Offline secret provisioned and stored securely.');
      }
    } catch (e) {
      AppLogger.w(_tag, 'Failed to sync offline secret: $e');
    }
  }

  @override
  void dispose() {
    _fetchTimer.cancel();
    _countdownTimer.cancel();
    _restoreBrightness();
    super.dispose();
  }

  Future<void> _restoreBrightness() async {
    try {
      if (_originalBrightness != null) {
        await ScreenBrightness.instance.setScreenBrightness(_originalBrightness!);
      } else {
        await ScreenBrightness.instance.resetScreenBrightness();
      }
    } catch (e) {
      AppLogger.e(_tag, 'Failed to restore brightness: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).value;
    final theme = Theme.of(context);

    // ── Logic to determine Aura Type ──
    QrAuraType auraType = QrAuraType.none;

    if (widget.commerceId != null) {
      final gifts = ref.watch(activeClientGiftsProvider);
      final progress = ref.watch(clientProgressStreamProvider).value ?? [];
      final programs = ref.watch(activeProgramsProvider).value ?? [];

      bool hasFullCard = false;
      for (final p in progress.where((p) => p.commerceId == widget.commerceId)) {
        final program = programs.where((pr) => pr.commerceId == p.commerceId).firstOrNull;
        if (program != null && p.currentStamps >= program.stampAmount) {
          hasFullCard = true;
          break;
        }
      }

      final hasSurpriseGift = gifts.any((g) => g.commerceId == widget.commerceId);

      // Hierarchy: Golden (Full Card) + Purple (Surprise Gift) = Legendary
      if (hasFullCard && hasSurpriseGift) {
        auraType = QrAuraType.legendary;
      } else if (hasFullCard) {
        auraType = QrAuraType.goldenReward;
      } else if (hasSurpriseGift) {
        auraType = QrAuraType.soloLevelingGift;
      }
    }

    bool isTooFar = false;
    if (widget.commerceId != null) {
      final commerce = ref.watch(singleGamifiedCommerceProvider(widget.commerceId!)).value;
      if (commerce != null && commerce.latitude != null && commerce.longitude != null && _currentPosition != null) {
        final distance = Geolocator.distanceBetween(
          _currentPosition!.latitude, 
          _currentPosition!.longitude, 
          commerce.latitude!, 
          commerce.longitude!
        );
        if (distance > 500) {
          isTooFar = true;
        }
      }
    }

    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi Código QR'),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
          child: Column(
            children: [
              Text(
                'Identificación Segura',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Escanea este código en el local para acumular puntos o canjear tus premios.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),

              if (_isOfflineMode) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.blueGrey.withAlpha(20),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.blueGrey.withAlpha(60)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.offline_bolt_rounded, color: Colors.blueGrey),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Modo sin conexión activo ⚡\nTu código seguro se generó localmente.',
                          style: TextStyle(
                            color: Colors.blueGrey.shade800,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],

              if (isTooFar) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.orange.withAlpha(20),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.orange.withAlpha(60)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: Colors.orange),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Estás lejos del local. La validación presencial podría fallar.',
                          style: TextStyle(
                            color: Colors.orange.shade800,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],

              // ── The QR Card ──
              Center(
                child: _qrPayloadCache != null
                    ? GestureDetector(
                        onDoubleTap: () {
                          Clipboard.setData(ClipboardData(text: _qrPayloadCache!));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Copiado al portapapeles.'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        child: AuraQrCode(
                          qrData: _qrPayloadCache!,
                          auraType: auraType,
                        ),
                      )
                    : Container(
                        height: 300.0,
                        width: 300.0,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(32),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 30,
                            ),
                          ],
                        ),
                        child: Center(
                          child: _error != null
                              ? Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.wifi_off_rounded, size: 48, color: Colors.grey),
                                    const SizedBox(height: 16),
                                    Text(_error!, style: const TextStyle(color: Colors.grey)),
                                  ],
                                )
                              : const CircularProgressIndicator(),
                        ),
                      ),
              ),


              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.security_rounded,
                    size: 18,
                    color: _isLoadingToken
                        ? Colors.grey
                        : theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _isLoadingToken
                        ? 'Actualizando token...'
                        : 'Expira en ${_remainingSeconds ~/ 60}:${(_remainingSeconds % 60).toString().padLeft(2, '0')}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: _isLoadingToken
                          ? Colors.grey
                          : theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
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
}

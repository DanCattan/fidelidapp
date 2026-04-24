// lib/presentation/screens/client/client_qr_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Displays a secure, dynamic QR code for identifying the client at a commerce.
// ─────────────────────────────────────────────────────────────────────────────
import 'dart:async';
import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:fidelidapp/core/logging/app_logger.dart';
import 'package:fidelidapp/core/di/injection.dart';
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:qr_flutter/qr_flutter.dart';

class ClientQrScreen extends ConsumerStatefulWidget {
  const ClientQrScreen({super.key});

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
  String? _error;
  Position? _currentPosition;

  @override
  void initState() {
    super.initState();
    // Fetch initial token and location
    _fetchQrToken();

    // Refresh the QR code token every 4 minutes and 50 seconds (290s)
    // to ensure it never expires while displaying (expires in 5 minutes)
    _fetchTimer = Timer.periodic(const Duration(seconds: 290), (_) {
      _fetchQrToken();
    });

    // Sub-timer to update the UI countdown smoothly every second
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remainingSeconds > 0 && mounted) {
        setState(() {
          _remainingSeconds--;
        });
      }
    });
  }

  Future<void> _fetchQrToken() async {
    if (!mounted) return;

    setState(() {
      _isLoadingToken = true;
      _error = null;
    });

    try {
      final Future<Position?> positionFuture = Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 3),
        ),
      ).then((p) => p as Position?).catchError((e) {
        AppLogger.w(_tag, 'Location fetch timed out or failed: $e');
        return null;
      });

      // Execute Location fetch and Token fetch in parallel to save time
      final results = await Future.wait([
        positionFuture,
        getIt<FirebaseFunctions>().httpsCallable('generateQrToken').call(),
      ]);

      final position = results[0] as Position?;
      final result = results[1] as HttpsCallableResult;

      if (mounted) {
        setState(() {
          _currentPosition = position;
          _secureToken = result.data['token'] as String;
          _qrPayloadCache = jsonEncode({
            'tkn': _secureToken,
            'act': 'scan',
            'lat': _currentPosition?.latitude,
            'lng': _currentPosition?.longitude,
            'ts': DateTime.now().millisecondsSinceEpoch,
          });
          _expiresAt = DateTime.fromMillisecondsSinceEpoch(
            result.data['expiresAt'] as int,
          );
          _remainingSeconds = _expiresAt!.difference(DateTime.now()).inSeconds;
          // Substract a tiny buffer so it reaches 0 exactly when fetch is triggered
          if (_remainingSeconds > 290) _remainingSeconds = 290;
          _isLoadingToken = false;
        });
        AppLogger.i(_tag, 'Fetched new QR Token. Expires at: $_expiresAt');
      }
    } on FirebaseFunctionsException catch (e) {
      AppLogger.e(_tag, 'Firebase Functions Error [${e.code}]: ${e.message}. Details: ${e.details}');
      if (mounted) {
        setState(() {
          _error = 'Error de servidor (${e.code}).';
          _isLoadingToken = false;
        });
      }
    } catch (e) {
      AppLogger.e(_tag, 'Unknown Error fetching QR token: $e');
      if (mounted) {
        setState(() {
          _error = 'Error de conexión. Reintentando...';
          _isLoadingToken = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _fetchTimer.cancel();
    _countdownTimer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).value;
    final theme = Theme.of(context);

    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Mi Código QR')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 32.0),
          child: Column(
            children: [
              Text(
                'Acerca tu código al local',
                style: theme.textTheme.headlineLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'Este código te identifica de forma segura. Se actualiza automáticamente cada 5 minutos utilizando criptografía de un solo uso.',
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 64),

              // The QR Card
              Center(
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white, // Always white for contrast scanner
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: [
                      BoxShadow(
                        color: theme.colorScheme.primary.withValues(
                          alpha: 0.15,
                        ),
                        blurRadius: 40,
                        spreadRadius: -10,
                        offset: const Offset(0, 20),
                      ),
                    ],
                  ),
                  child: _qrPayloadCache != null
                      ? GestureDetector(
                          onDoubleTap: () {
                            Clipboard.setData(ClipboardData(text: _qrPayloadCache!));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Payload del QR copiado al portapapeles.',
                                ),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          },
                          child: SizedBox(
                            height: 260.0,
                            width: 260.0,
                            child: QrImageView(
                              data: _qrPayloadCache!,
                              version: QrVersions.auto,
                              size: 260.0,
                              backgroundColor: Colors.white,
                              eyeStyle: const QrEyeStyle(
                                eyeShape: QrEyeShape.square,
                                color: Colors
                                    .black, // Dark contrast for scanner reading
                              ),
                              dataModuleStyle: const QrDataModuleStyle(
                                dataModuleShape: QrDataModuleShape.square,
                                color: Colors.black,
                              ),
                            ),
                          ),
                        )
                      : SizedBox(
                          height: 260.0,
                          width: 260.0,
                          child: Center(
                            child: _error != null
                                ? Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.wifi_off_rounded,
                                        color: Colors.grey,
                                        size: 48,
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        _error!,
                                        style: const TextStyle(
                                          color: Colors.grey,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  )
                                : const CircularProgressIndicator(),
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 64),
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

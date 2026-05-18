import 'dart:async';
import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:sensors_plus/sensors_plus.dart';

class VipPassOverlay extends StatefulWidget {
  const VipPassOverlay({
    super.key,
    required this.clientName,
    required this.photoUrl,
    required this.commerceName,
    required this.tierLabel,
    required this.tierColor,
    required this.benefit,
  });

  final String clientName;
  final String? photoUrl;
  final String commerceName;
  final String tierLabel;
  final Color tierColor;
  final String benefit;

  @override
  State<VipPassOverlay> createState() => _VipPassOverlayState();
}

class _VipPassOverlayState extends State<VipPassOverlay> {
  double _tiltX = 0;
  double _tiltY = 0;
  StreamSubscription<AccelerometerEvent>? _subscription;
  late Timer _timer;
  String _currentTime = '';
  String _securityToken = '';

  @override
  void initState() {
    super.initState();
    _currentTime = _formatTime(DateTime.now());
    _securityToken = _generateDailyToken();

    // Holographic Tilt Subscription
    _subscription = accelerometerEventStream().listen((AccelerometerEvent event) {
      if (mounted) {
        setState(() {
          // Smoothly map accelerometer values to tilt offsets
          _tiltX = (event.x / 10).clamp(-1.0, 1.0);
          _tiltY = (event.y / 10).clamp(-1.0, 1.0);
        });
      }
    });

    // Real-time Clock
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _currentTime = _formatTime(DateTime.now());
        });
      }
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _timer.cancel();
    super.dispose();
  }

  String _formatTime(DateTime time) => DateFormat('HH:mm:ss').format(time);

  String _generateDailyToken() {
    final day = DateTime.now().day;
    final year = DateTime.now().year;
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
    // Simple deterministic token based on date
    final charIndex = (day * year) % alphabet.length;
    final numIndex = (day + year) % 100;
    return '${alphabet[charIndex]}-$numIndex';
  }

  @override
  Widget build(BuildContext context) {
    const glassColor = Colors.white;

    return Scaffold(
      backgroundColor: Colors.black54,
      body: Stack(
        children: [
          // Dismiss on tap outside
          Positioned.fill(
            child: GestureDetector(
              onTap: () => context.pop(),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(color: Colors.transparent),
              ),
            ),
          ),

          Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Dismiss indicator
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const Gap(20),

                  // The VIP Pass Card
                  Transform(
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.001) // perspective
                      ..rotateX(_tiltY * 0.1)
                      ..rotateY(-_tiltX * 0.1),
                    alignment: FractionalOffset.center,
                    child: Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(maxWidth: 400),
                      decoration: BoxDecoration(
                        color: glassColor,
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                          color: Colors.white.withAlpha(150),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: widget.tierColor.withAlpha(50),
                            blurRadius: 40,
                            offset: const Offset(0, 20),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        children: [
                          // Holographic Shine Effect
                          Positioned(
                            left: 100 + (_tiltX * 150),
                            top: 100 + (_tiltY * 150),
                            child: Container(
                              width: 300,
                              height: 300,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    Colors.white.withValues(alpha: 0.4),
                                    Colors.white.withValues(alpha: 0.1),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ),

                          // Card Content
                          Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Header: Membership Label
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'MEMBRESÍA DIGITAL',
                                          style: TextStyle(
                                            color: widget.tierColor,
                                            fontWeight: FontWeight.w900,
                                            fontSize: 10,
                                            letterSpacing: 2,
                                          ),
                                        ),
                                        const Gap(4),
                                        Text(
                                          widget.commerceName,
                                          style: const TextStyle(
                                            color: Color(0xFF2C1810),
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: widget.tierColor.withAlpha(30),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: widget.tierColor.withAlpha(
                                            100,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        widget.tierLabel.toUpperCase(),
                                        style: TextStyle(
                                          color: widget.tierColor,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                const Gap(30),

                                // Client Info
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 24,
                                      backgroundColor: Colors.grey.shade200,
                                      backgroundImage: widget.photoUrl != null
                                          ? CachedNetworkImageProvider(
                                              widget.photoUrl!,
                                            )
                                          : null,
                                      child: widget.photoUrl == null
                                          ? const Icon(
                                              Icons.person,
                                              color: Colors.grey,
                                            )
                                          : null,
                                    ),
                                    const Gap(16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            widget.clientName,
                                            style: const TextStyle(
                                              color: Color(0xFF2C1810),
                                              fontWeight: FontWeight.w900,
                                              fontSize: 18,
                                            ),
                                          ),
                                          const Text(
                                            'Cliente Verificado',
                                            style: TextStyle(
                                              color: Colors.black45,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),

                                const Gap(40),

                                // Benefit
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withAlpha(10),
                                        blurRadius: 10,
                                        offset: const Offset(0, 5),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    children: [
                                      const Text(
                                        'BENEFICIO EXCLUSIVO',
                                        style: TextStyle(
                                          color: Colors.black38,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 1.5,
                                        ),
                                      ),
                                      const Gap(8),
                                      Text(
                                        widget.benefit,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: widget.tierColor,
                                          fontSize: 22,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const Gap(30),

                                // Security Section
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'TOKEN SEGURIDAD',
                                          style: TextStyle(
                                            color: Colors.black26,
                                            fontSize: 8,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          _securityToken,
                                          style: const TextStyle(
                                            color: Color(0xFF2C1810),
                                            fontSize: 16,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              width: 6,
                                              height: 6,
                                              decoration: const BoxDecoration(
                                                color: Colors.green,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            const Gap(4),
                                            const Text(
                                              'LIVE',
                                              style: TextStyle(
                                                color: Colors.green,
                                                fontSize: 8,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                        Text(
                                          _currentTime,
                                          style: TextStyle(
                                            color: Colors.black.withValues(
                                              alpha: 0.6,
                                            ),
                                            fontSize: 12,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const Icon(
                                      Icons.qr_code_scanner_rounded,
                                      color: Colors.black12,
                                      size: 30,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const Gap(30),

                  // Bottom hint
                  const Text(
                    'Muestre esta credencial al cajero al pagar',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Gap(8),
                  TextButton(
                    onPressed: () => context.pop(),
                    child: const Text(
                      'Cerrar',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

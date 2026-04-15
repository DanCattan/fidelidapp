import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';

class LandmarkDetailScreen extends StatelessWidget {
  const LandmarkDetailScreen({super.key, required this.landmark});

  final Map<String, dynamic> landmark;

  @override
  Widget build(BuildContext context) {
    final images = List<String>.from(landmark['images'] ?? []);
    final name = (landmark['label'] as String?) ?? 'Hito';
    final description = (landmark['description'] as String?) ?? '';
    final longDescription = (landmark['longDescription'] as String?) ?? '';

    const accentClay = Color(0xFFD2691E);
    const textDark = Color(0xFF2C1810);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          // Dismiss area
          Positioned.fill(
            child: GestureDetector(
              onTap: () => context.pop(),
              child: Container(color: Colors.transparent),
            ),
          ),

          // Glassmorphic Card
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                  child: Container(
                    width: double.infinity,
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * 0.65,
                      maxWidth: 500,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(220),
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                        color: Colors.white.withAlpha(200),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(30),
                          blurRadius: 40,
                          offset: const Offset(0, 20),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Gallery Section
                        Stack(
                          children: [
                            SizedBox(
                              height: 240,
                              child: images.isEmpty
                                  ? const Center(
                                      child: Icon(Icons.broken_image),
                                    )
                                  : PageView.builder(
                                      itemCount: images.length,
                                      itemBuilder: (context, index) {
                                        return CachedNetworkImage(
                                          imageUrl: images[index],
                                          fit: BoxFit.cover,
                                          placeholder: (_, __) => const Center(
                                            child: CircularProgressIndicator(),
                                          ),
                                          errorWidget: (_, __, ___) =>
                                              const Center(
                                                child: Icon(Icons.error),
                                              ),
                                        );
                                      },
                                    ),
                            ),
                            // Close Button
                            Positioned(
                              top: 16,
                              right: 16,
                              child: GestureDetector(
                                onTap: () => context.pop(),
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: const BoxDecoration(
                                    color: Colors.black26,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.close,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ),
                            // Pager Indicator hint
                            if (images.length > 1)
                              Positioned(
                                bottom: 16,
                                left: 0,
                                right: 0,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black38,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Text(
                                        'DESLIZA PARA VER MÁS',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 8,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),

                        // Text Content
                        Flexible(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      name.toUpperCase(),
                                      style: const TextStyle(
                                        color: textDark,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 1,
                                      ),
                                    ),
                                    const Spacer(),
                                    Icon(
                                      Icons.stars_rounded,
                                      color: accentClay.withAlpha(150),
                                      size: 20,
                                    ),
                                  ],
                                ),
                                const Gap(8),
                                Text(
                                  description,
                                  style: const TextStyle(
                                    color: accentClay,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const Gap(16),
                                Text(
                                  longDescription,
                                  style: TextStyle(
                                    color: textDark.withAlpha(180),
                                    fontSize: 14,
                                    height: 1.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const Gap(10),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// lib/core/theme/app_colors.dart
// ─────────────────────────────────────────────────────────────────────────────
// Semantic color tokens for FidelidApp.
// Avant-Garde Premium Palette.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';

abstract final class AppColors {
  // ── Brand Seed ────────────────────────────────────────────────────────────
  /// The brand seed color: Vibrant Electric Indigo for a premium, modern feel.
  static const Color seed = Color(0xFF4318FF);

  /// Accent for rewards and achievements: Neon Cyan/Mint.
  static const Color accent = Color(0xFF00E5FF);

  // ── Neutral Surface ───────────────────────────────────────────────────────
  /// Background for light mode: Crisp architectural white.
  static const Color surfaceLight = Color(0xFFF8F9FA);

  /// Background for dark mode: Deep OLED-friendly space black.
  static const Color surfaceDark = Color(0xFF09090B);

  // ── Semantic ──────────────────────────────────────────────────────────────
  static const Color success = Color(0xFF10B981); // Emerald
  static const Color warning = Color(0xFFF59E0B); // Amber
  static const Color error = Color(0xFFEF4444); // Rose

  // ── Subscription Tiers ────────────────────────────────────────────────────
  static const Color tierBronze = Color(0xFFB08D57);
  static const Color tierSilver = Color(0xFF9CA3AF);
  static const Color tierGold = Color(0xFFFBBF24);
  static const Color tierPlatinum = Color(0xFF94A3B8);
}

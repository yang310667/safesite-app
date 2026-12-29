import 'package:flutter/material.dart';

/// Brand and semantic color tokens aligned with SafeSite Web.
class AppColors {
  AppColors._();

  // Brand
  static const Color primary = Color(0xFF0F766E); // SafeSite deep teal
  static const Color primaryDark = Color(0xFF115E59);
  static const Color primaryLight = Color(0xFF14B8A6);
  static const Color primarySurface = Color(0xFFF0FDFA);
  static const Color primaryBorder = Color(0xFF99F6E4);
  static const Color navy = Color(0xFF0F1F38);

  // Neutrals
  static const Color background = Color(0xFFF1F5F9);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFF8FAFC);
  static const Color border = Color(0xFFE2E8F0);
  static const Color divider = Color(0xFFE2E8F0);

  // Typography
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF64748B);

  // Semantic status
  static const Color success = Color(0xFF15803D);
  static const Color successBg = Color(0xFFF0FDF4);
  static const Color successBorder = Color(0xFFBBF7D0);

  static const Color warning = Color(0xFFD97706);
  static const Color warningBg = Color(0xFFFFFBEB);
  static const Color warningBorder = Color(0xFFFDE68A);

  static const Color danger = Color(0xFFDC2626);
  static const Color dangerBg = Color(0xFFFEF2F2);
  static const Color dangerBorder = Color(0xFFFECACA);

  static const Color info = Color(0xFF1D4ED8);
  static const Color infoBg = Color(0xFFEFF6FF);
  static const Color infoBorder = Color(0xFFBFDBFE);

  // Smart Legal Highlight tokens (matching SafeSite Web)
  static const Color hlKeywordBg = Color(0xFFDBEAFE);
  static const Color hlKeywordText = Color(0xFF1E3A8A);
  static const Color hlNumericBg = Color(0xFFFEF3C7);
  static const Color hlNumericText = Color(0xFF9A3412);
  static const Color hlNumericBorder = Color(0xFFFCD34D);
  static const Color hlProhibitionText = Color(0xFF991B1B);
  static const Color hlExceptionText = Color(0xFF334155);
}

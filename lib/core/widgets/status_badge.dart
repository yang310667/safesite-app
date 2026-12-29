import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

enum BadgeTone { primary, success, warning, danger, info, neutral }

class StatusBadge extends StatelessWidget {
  final String label;
  final BadgeTone tone;
  final IconData? icon;
  final bool compact;

  const StatusBadge({
    super.key,
    required this.label,
    this.tone = BadgeTone.neutral,
    this.icon,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = switch (tone) {
      BadgeTone.primary => (
        AppColors.primarySurface,
        AppColors.primary,
        AppColors.primaryBorder,
      ),
      BadgeTone.success => (
        AppColors.successBg,
        AppColors.success,
        AppColors.successBorder,
      ),
      BadgeTone.warning => (
        AppColors.warningBg,
        AppColors.warning,
        AppColors.warningBorder,
      ),
      BadgeTone.danger => (
        AppColors.dangerBg,
        AppColors.danger,
        AppColors.dangerBorder,
      ),
      BadgeTone.info => (
        AppColors.infoBg,
        AppColors.info,
        AppColors.infoBorder,
      ),
      BadgeTone.neutral => (
        AppColors.surfaceSubtle,
        AppColors.textSecondary,
        AppColors.border,
      ),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 9,
        vertical: compact ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 12 : 14, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              style: TextStyle(
                fontSize: compact ? 11 : 12,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

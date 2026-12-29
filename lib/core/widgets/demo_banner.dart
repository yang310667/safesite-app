import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

/// Prominent, unmistakable banner identifying Demo/simulated data so it is never
/// mistaken for real construction site operational records.
class DemoBanner extends StatelessWidget {
  final String title;
  final String description;
  final bool isWarning;

  const DemoBanner({
    super.key,
    required this.title,
    required this.description,
    this.isWarning = false,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isWarning ? AppColors.warningBg : AppColors.infoBg;
    final border = isWarning ? AppColors.warningBorder : AppColors.infoBorder;
    final fg = isWarning ? AppColors.warning : AppColors.info;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isWarning
                ? Icons.warning_amber_rounded
                : Icons.info_outline_rounded,
            color: fg,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

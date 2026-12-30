import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/theme/app_colors.dart';
import '../storage/auth_session_controller.dart';

/// Compact active-region badge shown in AppBars of regional modules
/// (Photos, Contractors, Attendance) so field officers always see which region is loaded.
class ActiveRegionChip extends StatelessWidget {
  const ActiveRegionChip({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<AuthSessionController>()) {
      return const SizedBox.shrink();
    }
    final auth = Get.find<AuthSessionController>();
    return Obx(() {
      if (!auth.isLoggedIn) return const SizedBox.shrink();
      return Container(
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.primarySurface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.primaryBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.location_on_outlined,
              size: 13,
              color: AppColors.primaryDark,
            ),
            const SizedBox(width: 3),
            Text(
              auth.isDemoMode
                  ? '${auth.activeRegionName} Demo'
                  : auth.activeRegionName,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryDark,
              ),
            ),
          ],
        ),
      );
    });
  }
}

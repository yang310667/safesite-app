import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/routes/app_routes.dart';
import '../../app/routes/main_shell_view.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/auth_session_controller.dart';
import '../../core/storage/mascot_preference_controller.dart';
import '../../data/models/auth_models.dart';
import '../../data/models/esg_models.dart';
import '../auth/account_profile_view.dart';
import 'esg_controller.dart';
import 'esg_detail_view.dart';
import 'widgets/black_cat_mascot.dart';

/// Day 6 Post-Login Home Dashboard:
/// - Top Region + Site + Demo banner with Region Switch & Logout controls
/// - 3 ESG Safety Performance KPI summary cards (tap to open EsgDetailView)
/// - Below: Direct one-handed entries to the 4 core Day 1–5 modules
class HomeDashboardView extends GetView<EsgController> {
  const HomeDashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthSessionController>();
    final shell = Get.find<MainShellController>();
    final mascotPref = Get.isRegistered<MascotPreferenceController>()
        ? Get.find<MascotPreferenceController>()
        : null;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Obx(() {
          final regionName = auth.activeRegionName;
          final siteName = auth.activeSiteName;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      'SafeSite · $regionName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (auth.isDemoMode) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.warningBg,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppColors.warningBorder),
                      ),
                      child: const Text(
                        'Demo',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.warning,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (siteName.isNotEmpty)
                Text(
                  siteName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.88),
                  ),
                ),
            ],
          );
        }),
        actions: [
          IconButton(
            key: const Key('home_profile_btn'),
            tooltip: '個人帳號與安全',
            onPressed: () => Get.to<dynamic>(() => const AccountProfileView()),
            icon: const Icon(Icons.account_circle_outlined),
          ),
          IconButton(
            key: const Key('home_switch_region_btn'),
            tooltip: '切換區域',
            onPressed: () => _openRegionSwitchSheet(context, auth),
            icon: const Icon(Icons.swap_horiz_rounded),
          ),
          IconButton(
            key: const Key('home_logout_btn'),
            tooltip: '登出帳號',
            onPressed: () => _confirmLogout(context, auth),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          final isSwitching = auth.isSwitchingRegion.value;
          return RefreshIndicator(
            onRefresh: () => controller.loadOverview(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                _buildActiveRegionBanner(context, auth),
                if (isSwitching) ...[
                  const SizedBox(height: 10),
                  const LinearProgressIndicator(),
                ],
                const SizedBox(height: 16),
                _buildEsgSectionHeader(context),
                const SizedBox(height: 10),
                if (controller.errorMessage.value != null) ...[
                  _buildEsgErrorBanner(controller.errorMessage.value!),
                  const SizedBox(height: 10),
                ],
                ...controller.kpis.map(
                  (kpi) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _EsgKpiSummaryCard(
                      kpi: kpi,
                      isLoading: controller.isLoading.value,
                      lastUpdatedAt: controller.overview.value?.lastUpdatedAt,
                      onTap: () {
                        Get.to<dynamic>(
                          () => EsgDetailView(
                            kpi: kpi,
                            overview: controller.overview.value,
                            regionName: auth.activeRegionName,
                            siteName: auth.activeSiteName,
                            isDemoMode: auth.isDemoMode,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  '現場安全作業功能',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                _CoreFeatureGrid(
                  canAccessPhotos: auth.canAccessPhotos,
                  canAccessContractors: auth.canAccessContractors,
                  isGeneralUser: auth.isGeneralUser,
                  onSelectFeatureTab: (tabIndex) => shell.selectTab(tabIndex),
                ),
                // Day 9: Dedicated Home-only black cat mascot footer (stops when leaving Home)
                BlackCatMascot(
                  isHomeTabActive:
                      shell.currentIndex.value == MainShellController.tabHome,
                  enabled: mascotPref?.isEnabled.value ?? true,
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildActiveRegionBanner(
    BuildContext context,
    AuthSessionController auth,
  ) {
    final user = auth.currentUser;
    final region = auth.activeRegion;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.primarySurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primaryBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.location_city_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${region?.name ?? '北區'}工地',
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    if (user != null)
                      Text(
                        '· ${user.displayName}（${user.roleName}）',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  region?.siteName.isNotEmpty == true
                      ? region!.siteName
                      : '已啟用區域資料隔離（法規知識庫共用）',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => _openRegionSwitchSheet(context, auth),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: const Size(52, 36),
            ),
            child: const Text(
              '切換',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEsgSectionHeader(BuildContext context) {
    final periodLabel = controller.overview.value?.periodLabel ?? '2026 年度累計';
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ESG 營建工地安全績效',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              SizedBox(height: 2),
              Text(
                '點選任一指標查看月度趨勢圖與計算公式',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            periodLabel,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEsgErrorBanner(String message) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.dangerBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.dangerBorder),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            color: AppColors.danger,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () => controller.loadOverview(),
            child: const Text('重試'),
          ),
        ],
      ),
    );
  }

  Future<void> _openRegionSwitchSheet(
    BuildContext context,
    AuthSessionController auth,
  ) async {
    final regions = auth.isDemoMode
        ? auth.availableRegions
        : auth.authorizedRegions;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  auth.isDemoMode ? '切換示範區域（將重新驗證並清除前區快取）' : '切換授權區域',
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  auth.isDemoMode
                      ? '切換後會重新驗證區域權限，並立即清空前一區域之 ESG、承攬商、人員及照片畫面資料。'
                      : '僅顯示您帳號獲授權存取之工地區域，切換後將即時清除前區資料。',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                ...regions.map((RegionInfo reg) {
                  final active = reg.id == auth.activeRegionId;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      key: Key('switch_region_${reg.id}'),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: active ? AppColors.primary : AppColors.border,
                          width: active ? 1.5 : 1,
                        ),
                      ),
                      tileColor: active
                          ? AppColors.primarySurface
                          : AppColors.surfaceSubtle,
                      leading: Icon(
                        active
                            ? Icons.check_circle_rounded
                            : Icons.location_city_outlined,
                        color: active
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                      title: Text(
                        reg.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        reg.siteName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: active
                          ? const Text(
                              '目前區域',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryDark,
                              ),
                            )
                          : const Icon(Icons.chevron_right_rounded),
                      onTap: active
                          ? () => Navigator.of(ctx).pop()
                          : () async {
                              Navigator.of(ctx).pop();
                              try {
                                await auth.switchRegion(reg.id);
                                Get.snackbar(
                                  '已切換至 ${reg.name}',
                                  '已重新驗證區域權限並清除前區快取資料。',
                                  snackPosition: SnackPosition.BOTTOM,
                                  duration: const Duration(seconds: 2),
                                );
                              } on ApiException catch (e) {
                                Get.snackbar(
                                  '區域切換失敗',
                                  e.message,
                                  snackPosition: SnackPosition.BOTTOM,
                                );
                              }
                            },
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmLogout(
    BuildContext context,
    AuthSessionController auth,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('確認登出？'),
        content: const Text('登出後將清除本機登入工作階段與目前區域快取資料，並返回登入頁面。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('登出'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await auth.logout();
      await Get.offAllNamed<dynamic>(AppRoutes.login);
    }
  }
}

class _EsgKpiSummaryCard extends StatelessWidget {
  final EsgKpiCardModel kpi;
  final bool isLoading;
  final String? lastUpdatedAt;
  final VoidCallback onTap;

  const _EsgKpiSummaryCard({
    required this.kpi,
    required this.isLoading,
    required this.lastUpdatedAt,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final status = kpi.status;
    return Card(
      key: Key('esg_kpi_card_${kpi.code}'),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      kpi.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: status.bgColor,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: status.borderColor),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(status.icon, size: 14, color: status.color),
                        const SizedBox(width: 4),
                        Text(
                          status.shortLabel,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: status.color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (isLoading && kpi.value == null)
                    const SizedBox(
                      height: 30,
                      width: 30,
                      child: Padding(
                        padding: EdgeInsets.all(4),
                        child: CircularProgressIndicator(strokeWidth: 2.2),
                      ),
                    )
                  else
                    Flexible(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            kpi.displayValue,
                            style: TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                              color: status.color,
                              height: 1.05,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              kpi.unit,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textMuted,
                    size: 22,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  Text(
                    kpi.target2026Label.startsWith('2026')
                        ? kpi.target2026Label
                        : '2026 目標：${kpi.target2026Label}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    '統計期間：${kpi.periodLabel.isNotEmpty ? kpi.periodLabel : '2026 YTD'}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              if (status == EsgTrafficLight.orange) ...[
                const SizedBox(height: 6),
                Text(
                  '※ 橘燈為系統自訂 80% 預警門檻提醒，非正式 ESG 目標線',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: EsgTrafficLight.orange.color,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CoreFeatureGrid extends StatelessWidget {
  final bool canAccessPhotos;
  final bool canAccessContractors;
  final bool isGeneralUser;
  final ValueChanged<int> onSelectFeatureTab;

  const _CoreFeatureGrid({
    this.canAccessPhotos = true,
    this.canAccessContractors = true,
    this.isGeneralUser = false,
    required this.onSelectFeatureTab,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      const _FeatureItem(
        title: 'AI 工安法規快查',
        subtitle: '共用官方職安法規知識庫',
        icon: Icons.gavel_rounded,
        color: AppColors.primary,
        tabIndex: 1,
      ),
      if (canAccessPhotos)
        const _FeatureItem(
          title: '工地照片紀錄',
          subtitle: '拍照、改善前後對照與雲端同步',
          icon: Icons.photo_camera_rounded,
          color: AppColors.info,
          tabIndex: 2,
        ),
      if (canAccessContractors)
        const _FeatureItem(
          title: '承攬商管理',
          subtitle: '本區承攬商名單與缺失狀態',
          icon: Icons.business_rounded,
          color: AppColors.warning,
          tabIndex: 3,
        ),
      _FeatureItem(
        title: isGeneralUser ? '個人進場資訊' : '人員與進場管理',
        subtitle: isGeneralUser ? '檢視個人進場資格與紀錄' : 'QR Code 查核與本區進出場',
        icon: Icons.badge_rounded,
        color: AppColors.success,
        tabIndex: 4,
      ),
    ];

    return Column(
      children: items
          .map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: InkWell(
                  key: Key('home_feature_entry_${item.tabIndex}'),
                  onTap: () => onSelectFeatureTab(item.tabIndex),
                  borderRadius: BorderRadius.circular(14),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: item.color.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(item.icon, color: item.color, size: 24),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                item.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}

class _FeatureItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final int tabIndex;

  const _FeatureItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.tabIndex,
  });
}

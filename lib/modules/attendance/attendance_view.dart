import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/theme/app_colors.dart';
import '../../core/storage/demo_auth_session.dart';
import '../../core/widgets/active_region_chip.dart';
import '../../core/widgets/demo_auth_sheet.dart';
import '../../core/widgets/demo_banner.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/worker_attendance_model.dart';
import 'attendance_controller.dart';
import 'qr_scanner_view.dart';
import 'worker_detail_view.dart';

class AttendanceView extends GetView<AttendanceController> {
  const AttendanceView({super.key});

  @override
  Widget build(BuildContext context) {
    final authSession = Get.find<DemoAuthSessionService>();

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        appBar: AppBar(
          title: const Text('人員進場管理'),
          actions: [
            const Center(child: ActiveRegionChip()),
            IconButton(
              tooltip: '掃描 QR 查核',
              icon: const Icon(Icons.qr_code_scanner_rounded),
              onPressed: () => Get.to(() => const QrScannerView()),
            ),
            IconButton(
              tooltip: '重新整理',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: controller.refreshAll,
            ),
            Obx(() {
              final authed = authSession.tokenObs.value.trim().isNotEmpty;
              return IconButton(
                tooltip: authed ? '已設定 Demo 操作授權憑證' : '輸入示範進出場授權憑證',
                icon: Icon(
                  authed
                      ? Icons.verified_user_outlined
                      : Icons.vpn_key_outlined,
                  color: authed ? const Color(0xFF5EEAD4) : Colors.white,
                ),
                onPressed: () async {
                  await showDemoAuthTokenSheet(
                    context,
                    purpose: '執行受控 Demo 進場與離場登記',
                  );
                },
              );
            }),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'attendance_qr_scan_fab',
          onPressed: () => Get.to(() => const QrScannerView()),
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.qr_code_scanner_rounded),
          label: const Text('掃描 QR 查核'),
        ),
        body: SafeArea(
          child: Column(
            children: [
              _buildSummaryAndFilters(),
              Expanded(
                child: Obx(() {
                  if (controller.isLoading.value &&
                      controller.workers.isEmpty) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    );
                  }

                  if (controller.errorMessage.value.isNotEmpty &&
                      controller.workers.isEmpty) {
                    return EmptyStateView(
                      icon: Icons.cloud_off_rounded,
                      title: '無法載入進場人員資料',
                      subtitle: controller.errorMessage.value,
                      action: FilledButton.icon(
                        onPressed: controller.refreshAll,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('重新嘗試'),
                      ),
                    );
                  }

                  final items = controller.workers;
                  if (items.isEmpty) {
                    return EmptyStateView(
                      icon: Icons.badge_outlined,
                      title: '無符合條件的人員資料',
                      subtitle: '請調整姓名編號搜尋、承攬商、工區或進場資格篩選條件。',
                      action: controller.hasActiveFilters
                          ? OutlinedButton(
                              onPressed: controller.clearFilters,
                              child: const Text('重設篩選條件'),
                            )
                          : null,
                    );
                  }

                  return RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: controller.refreshAll,
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 92),
                      itemCount: items.length + 2,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          final s = controller.summary.value;
                          return DemoBanner(
                            isWarning: true,
                            title:
                                '雲端示範進場與資格查核（共 ${s?.totalWorkers ?? controller.totalWorkersMatched.value} 筆虛構人員）',
                            description:
                                '統計與紀錄均由後端 D1 即時計算（Asia/Taipei）。資格判定採用內部可設定示範條件，不代表法定標準，亦不控制實體門禁硬體。',
                          );
                        }
                        if (index == items.length + 1) {
                          return _buildPaginationFooter();
                        }
                        final worker = items[index - 1];
                        return _WorkerListCard(
                          worker: worker,
                          onTap: () => Get.to(
                            () => WorkerDetailView(
                              workerId: worker.id,
                              initialWorker: worker,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaginationFooter() {
    return Obx(() {
      if (!controller.hasMore) {
        return Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Center(
            child: Text(
              '已顯示全部 ${controller.workers.length} / ${controller.totalWorkersMatched.value} 筆符合條件之人員',
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ),
        );
      }
      return Center(
        child: OutlinedButton.icon(
          onPressed: controller.isLoadingMore.value
              ? null
              : () => controller.loadWorkers(reset: false),
          icon: controller.isLoadingMore.value
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.expand_more_rounded, size: 18),
          label: Text(
            controller.isLoadingMore.value
                ? '載入中...'
                : '載入更多（已顯示 ${controller.workers.length} / ${controller.totalWorkersMatched.value}）',
          ),
        ),
      );
    });
  }

  Widget _buildSummaryAndFilters() {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Obx(() {
        final s = controller.summary.value;
        final contractorId = controller.selectedContractorId.value;
        final zoneId = controller.selectedZoneId.value;
        final attStatus = controller.selectedAttendanceStatus.value;
        final onlyPending = controller.onlyPendingQualification.value;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 3 Backend-Calculated Overview Metrics
            Row(
              children: [
                Expanded(
                  child: _summaryTile(
                    label: '今日進場',
                    value: '${s?.todayCheckedInCount ?? '-'}',
                    sub: '不重複人數',
                    accent: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _summaryTile(
                    label: '目前在場',
                    value: '${s?.currentlyOnSiteCount ?? '-'}',
                    sub: (s != null && s.crossMidnightOnSiteCount > 0)
                        ? '含跨夜 ${s.crossMidnightOnSiteCount} 人'
                        : '尚未離場',
                    accent: AppColors.success,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _summaryTile(
                    label: '資格待確認',
                    value: '${s?.qualificationPendingCount ?? '-'}',
                    sub: '含過期/停權',
                    accent: AppColors.warning,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Prominent Search Input
            TextField(
              key: const Key('attendance_search_field'),
              controller: controller.searchTextController,
              focusNode: controller.searchFocusNode,
              textInputAction: TextInputAction.search,
              onChanged: controller.onSearchChanged,
              onSubmitted: (_) {
                controller.searchFocusNode.unfocus();
                controller.loadWorkers(reset: true);
              },
              onTapOutside: (_) => controller.searchFocusNode.unfocus(),
              decoration: InputDecoration(
                hintText: '搜尋人員姓名、編號（如 DEMO-W-001）或工種...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                isDense: true,
                suffixIcon: controller.searchQuery.value.isNotEmpty
                    ? IconButton(
                        tooltip: '清除搜尋',
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          controller.searchTextController.clear();
                          controller.onSearchChanged('');
                          controller.searchFocusNode.unfocus();
                        },
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 8),

            // Contractor + Zone Row (compact, non-complex)
            Row(
              children: [
                Expanded(
                  flex: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: contractorId.isNotEmpty
                          ? AppColors.primarySurface
                          : AppColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: contractorId.isNotEmpty
                            ? AppColors.primary
                            : AppColors.border,
                      ),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: contractorId.isEmpty ? '' : contractorId,
                        isExpanded: true,
                        isDense: true,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                        items: [
                          const DropdownMenuItem<String>(
                            value: '',
                            child: Text('全部承攬商'),
                          ),
                          ...controller.contractorOptions.map(
                            (c) => DropdownMenuItem<String>(
                              value: c.id,
                              child: Text(
                                c.companyName,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (v) =>
                            controller.setContractorFilter(v ?? ''),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: zoneId.isNotEmpty
                          ? AppColors.primarySurface
                          : AppColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: zoneId.isNotEmpty
                            ? AppColors.primary
                            : AppColors.border,
                      ),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: zoneId.isEmpty ? '' : zoneId,
                        isExpanded: true,
                        isDense: true,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                        items: [
                          const DropdownMenuItem<String>(
                            value: '',
                            child: Text('全部工區'),
                          ),
                          ...controller.zones.map(
                            (z) => DropdownMenuItem<String>(
                              value: z.id,
                              child: Text(
                                z.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (v) {
                          final next = v ?? '';
                          controller.selectedZoneId.value = next;
                          controller.loadWorkers(reset: true);
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Attendance & Qualification Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _filterChip(
                    label: '全部',
                    selected: attStatus.isEmpty && !onlyPending,
                    onTap: () {
                      controller.selectedAttendanceStatus.value = '';
                      controller.onlyPendingQualification.value = false;
                      controller.loadWorkers(reset: true);
                    },
                  ),
                  _filterChip(
                    label: '目前在場',
                    selected: attStatus == 'ON_SITE',
                    onTap: () =>
                        controller.setAttendanceStatusFilter('ON_SITE'),
                  ),
                  _filterChip(
                    label: '已離場',
                    selected: attStatus == 'CHECKED_OUT',
                    onTap: () =>
                        controller.setAttendanceStatusFilter('CHECKED_OUT'),
                  ),
                  _filterChip(
                    label: '未進場',
                    selected: attStatus == 'NOT_CHECKED_IN',
                    onTap: () =>
                        controller.setAttendanceStatusFilter('NOT_CHECKED_IN'),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: FilterChip(
                      label: const Text('資格待確認/異常'),
                      selected: onlyPending,
                      selectedColor: AppColors.warningBg,
                      checkmarkColor: AppColors.warning,
                      onSelected: (_) =>
                          controller.togglePendingQualification(),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _filterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  Widget _summaryTile({
    required String label,
    required String value,
    required String sub,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _WorkerListCard extends StatelessWidget {
  final WorkerAttendanceModel worker;
  final VoidCallback onTap;

  const _WorkerListCard({required this.worker, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final timeSummary = worker.isCurrentlyOnSite
        ? '進場 ${formatTaipeiShort(worker.latestCheckInAt)}'
        : worker.attendanceStatus == WorkerPresenceStatus.checkedOut
        ? '離場 ${formatTaipeiShort(worker.latestCheckOutAt)}'
        : '今日未進場';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor: worker.isEntryBanned
                    ? AppColors.dangerBg
                    : worker.isCurrentlyOnSite
                    ? AppColors.primarySurface
                    : AppColors.surfaceSubtle,
                child: Text(
                  worker.name.isNotEmpty ? worker.name[0] : '員',
                  style: TextStyle(
                    color: worker.isEntryBanned
                        ? AppColors.danger
                        : worker.isCurrentlyOnSite
                        ? AppColors.primary
                        : AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${worker.name} · ${worker.trade}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        StatusBadge(
                          label: worker.presenceBadgeLabel,
                          tone: worker.presenceBadgeTone,
                          compact: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${worker.workerCode} · ${worker.contractorName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StatusBadge(
                          label: worker.qualification.label,
                          tone: worker.qualification.badgeColor.tone,
                          compact: true,
                        ),
                        Text(
                          '$timeSummary · ${worker.displayZoneName}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 10, left: 2),
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/theme/app_colors.dart';
import '../../core/widgets/demo_banner.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/contractor_model.dart';
import 'contractor_detail_view.dart';
import 'contractors_controller.dart';

class ContractorsView extends GetView<ContractorsController> {
  const ContractorsView({super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('承攬商管理'),
          actions: [
            IconButton(
              tooltip: '重新整理',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: () => controller.loadContractors(reset: true),
            ),
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: Center(
                child: StatusBadge(
                  label: '雲端 Demo',
                  tone: BadgeTone.info,
                  compact: true,
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              _buildSearchAndZoneFilter(),
              Expanded(
                child: Obx(() {
                  if (controller.isLoading.value &&
                      controller.contractors.isEmpty) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    );
                  }

                  if (controller.errorMessage.value.isNotEmpty &&
                      controller.contractors.isEmpty) {
                    return EmptyStateView(
                      icon: Icons.cloud_off_rounded,
                      title: '無法載入承攬商資料',
                      subtitle: controller.errorMessage.value,
                      action: FilledButton.icon(
                        onPressed: () =>
                            controller.loadContractors(reset: true),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('重新嘗試'),
                      ),
                    );
                  }

                  final list = controller.contractors;
                  if (list.isEmpty) {
                    return EmptyStateView(
                      icon: Icons.business_outlined,
                      title: '找不到符合條件的承攬商',
                      subtitle: '請嘗試更改公司名稱搜尋關鍵字或切換工區篩選。',
                      action: OutlinedButton(
                        onPressed: controller.clearFilters,
                        child: const Text('顯示全部承攬商'),
                      ),
                    );
                  }

                  return RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () => controller.loadContractors(reset: true),
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                      itemCount: list.length + 2,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          final dateLabel = controller.dateTaipei.value;
                          return DemoBanner(
                            title:
                                '承攬商雲端共享資料（共 ${controller.totalCount.value} 家 · Demo）',
                            description:
                                '與 SafeSite Web 串接同一套 Cloudflare D1 承攬商與進場資料${dateLabel.isNotEmpty ? "（統計日 $dateLabel Asia/Taipei）" : ""}，下拉即可同步最新在場人數。',
                          );
                        }
                        if (index == list.length + 1) {
                          return _buildPaginationFooter();
                        }
                        final contractor = list[index - 1];
                        return _ContractorCard(
                          contractor: contractor,
                          onTap: () => Get.to(
                            () => ContractorDetailView(
                              contractorId: contractor.id,
                              initialContractor: contractor,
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
          padding: const EdgeInsets.only(top: 4),
          child: Center(
            child: Text(
              '已顯示全部 ${controller.contractors.length} 家承攬商',
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ),
        );
      }
      return Center(
        child: OutlinedButton.icon(
          onPressed: controller.isLoadingMore.value
              ? null
              : () => controller.loadContractors(reset: false),
          icon: controller.isLoadingMore.value
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.expand_more_rounded, size: 18),
          label: Text(controller.isLoadingMore.value ? '載入中...' : '載入更多承攬商'),
        ),
      );
    });
  }

  Widget _buildSearchAndZoneFilter() {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            onChanged: controller.onSearchChanged,
            decoration: const InputDecoration(
              hintText: '搜尋承攬商公司名稱、工程類別或聯絡窗口...',
              prefixIcon: Icon(Icons.search_rounded, size: 20),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          Obx(() {
            final selectedZoneId = controller.selectedZoneId.value;
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: const Text('全部工區'),
                      selected: selectedZoneId.isEmpty,
                      onSelected: (_) {
                        if (selectedZoneId.isNotEmpty) {
                          controller.selectZone(selectedZoneId);
                        }
                      },
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                  ...controller.zones.map(
                    (zone) => Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(zone.name),
                        selected: selectedZoneId == zone.id,
                        onSelected: (_) => controller.selectZone(zone.id),
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _ContractorCard extends StatelessWidget {
  final ContractorModel contractor;
  final VoidCallback onTap;

  const _ContractorCard({required this.contractor, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          contractor.companyName,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (contractor.engineeringCategory.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            '${contractor.code} · ${contractor.engineeringCategory}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(
                    label: contractor.safetyStatus.label,
                    tone: contractor.safetyStatus.tone,
                    compact: true,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  StatusBadge(
                    label: contractor.primaryZoneName,
                    tone: BadgeTone.primary,
                    icon: Icons.location_on_outlined,
                    compact: true,
                  ),
                  StatusBadge(
                    label: '窗口：${contractor.contactPerson}',
                    tone: BadgeTone.neutral,
                    icon: Icons.person_outline_rounded,
                    compact: true,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Divider(height: 1),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _metricTile(
                      label: '今日進場',
                      value: '${contractor.todayAttendanceCount} 人',
                      color: AppColors.primary,
                    ),
                  ),
                  Container(width: 1, height: 28, color: AppColors.border),
                  Expanded(
                    child: _metricTile(
                      label: '目前在場',
                      value: '${contractor.currentlyOnSiteCount} 人',
                      color: AppColors.success,
                    ),
                  ),
                  Container(width: 1, height: 28, color: AppColors.border),
                  Expanded(
                    child: _metricTile(
                      label: '待改善缺失',
                      value: '${contractor.pendingDefectCount} 件',
                      color: contractor.pendingDefectCount > 0
                          ? AppColors.danger
                          : AppColors.success,
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textMuted,
                    size: 20,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metricTile({
    required String label,
    required String value,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

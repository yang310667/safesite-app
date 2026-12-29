import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../app/theme/app_colors.dart';
import '../../core/widgets/demo_banner.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/section_card.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/photo_record_model.dart';
import 'photo_detail_view.dart';
import 'photos_controller.dart';
import 'widgets/safesite_photo_image.dart';

class PhotoComparisonView extends StatefulWidget {
  const PhotoComparisonView({super.key});

  @override
  State<PhotoComparisonView> createState() => _PhotoComparisonViewState();
}

class _PhotoComparisonViewState extends State<PhotoComparisonView> {
  final PhotosController _controller = Get.find<PhotosController>();
  bool _sideBySide = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('改善前後照片比較'),
        actions: [
          IconButton(
            tooltip: _sideBySide ? '切換為上下比較' : '切換為並排比較',
            icon: Icon(
              _sideBySide
                  ? Icons.view_agenda_outlined
                  : Icons.view_column_outlined,
            ),
            onPressed: () => setState(() => _sideBySide = !_sideBySide),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateComparisonSheet,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.compare_rounded),
        label: const Text('新增對照組'),
      ),
      body: SafeArea(
        child: Obx(() {
          final items = _controller.comparisons;
          if (items.isEmpty) {
            return const EmptyStateView(
              icon: Icons.compare_outlined,
              title: '尚無改善前後對照組',
              subtitle: '點擊右下角「新增對照組」將改善前與改善後照片紀錄關聯比較。',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 88),
            itemCount: items.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              if (index == 0) {
                return const DemoBanner(
                  isWarning: true,
                  title: '工安複查免責聲明',
                  description:
                      '改善前後照片對照僅供現場紀錄與改善追蹤參考，照片上傳不代表改善已正式通過複查，系統不會自動判定合規或結案。',
                );
              }
              final cmp = items[index - 1];
              final before = _controller.findRecordById(cmp.beforeRecordId);
              final after = _controller.findRecordById(cmp.afterRecordId);

              return SectionCard(
                accentColor: AppColors.primary,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (cmp.relatedCaseId.isNotEmpty)
                          StatusBadge(
                            label: '案件：${cmp.relatedCaseId}',
                            tone: BadgeTone.primary,
                            compact: true,
                          ),
                        if (cmp.isDemo)
                          const StatusBadge(
                            label: 'Demo 對照組',
                            tone: BadgeTone.info,
                            compact: true,
                          )
                        else
                          StatusBadge(
                            label: cmp.syncStatus.label,
                            tone: cmp.syncStatus.tone,
                            compact: true,
                          ),
                        if (before != null)
                          StatusBadge(
                            label: before.workZone,
                            tone: BadgeTone.neutral,
                            compact: true,
                          ),
                      ],
                    ),
                    if (before != null && before.contractorName.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        '承攬商：${before.contractorName}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                    if (cmp.description.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        cmp.description,
                        style: const TextStyle(
                          fontSize: 13.5,
                          height: 1.45,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    if (_sideBySide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _comparisonTile(
                              label: '改善前',
                              badgeTone: BadgeTone.warning,
                              record: before,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _comparisonTile(
                              label: '改善後',
                              badgeTone: BadgeTone.success,
                              record: after,
                            ),
                          ),
                        ],
                      )
                    else
                      Column(
                        children: [
                          _comparisonTile(
                            label: '改善前',
                            badgeTone: BadgeTone.warning,
                            record: before,
                            tall: true,
                          ),
                          const SizedBox(height: 10),
                          _comparisonTile(
                            label: '改善後',
                            badgeTone: BadgeTone.success,
                            record: after,
                            tall: true,
                          ),
                        ],
                      ),
                  ],
                ),
              );
            },
          );
        }),
      ),
    );
  }

  Widget _comparisonTile({
    required String label,
    required BadgeTone badgeTone,
    required PhotoRecord? record,
    bool tall = false,
  }) {
    if (record == null) {
      return Container(
        height: tall ? 160 : 120,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          '$label紀錄已移除',
          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
        ),
      );
    }

    return GestureDetector(
      onTap: () => Get.to(() => PhotoDetailView(recordId: record.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusBadge(label: label, tone: badgeTone, compact: true),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  DateFormat('MM/dd HH:mm').format(record.capturedAt),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: AspectRatio(
              aspectRatio: tall ? 16 / 9 : 4 / 3,
              child: SafeSitePhotoImage(
                imagePath: record.imagePath,
                isAssetImage: record.isAssetImage,
                fit: BoxFit.cover,
                cacheWidth: 500,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            record.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openCreateComparisonSheet() async {
    final allRecords = _controller.records;
    if (allRecords.length < 2) {
      Get.snackbar(
        '照片數量不足',
        '至少需要兩筆照片紀錄才能建立改善前後對照。',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    String beforeId = allRecords.first.id;
    String afterId = allRecords[1].id;
    final caseCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              4,
              16,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '建立改善前後照片對照組',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '改善前照片',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: beforeId,
                    isExpanded: true,
                    items: allRecords
                        .map(
                          (r) => DropdownMenuItem(
                            value: r.id,
                            child: Text(
                              '${r.category.label} · ${r.title}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => beforeId = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    '改善後照片',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: afterId,
                    isExpanded: true,
                    items: allRecords
                        .map(
                          (r) => DropdownMenuItem(
                            value: r.id,
                            child: Text(
                              '${r.category.label} · ${r.title}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => afterId = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: caseCtrl,
                    decoration: const InputDecoration(
                      labelText: '關聯案件編號（選填）',
                      hintText: '例如：RA-001',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: '改善說明（選填）',
                      hintText: '簡述改善措施與待複查事項...',
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () async {
                        if (beforeId == afterId) {
                          Get.snackbar(
                            '請選擇不同照片',
                            '改善前與改善後需選擇兩筆不同的照片紀錄。',
                            snackPosition: SnackPosition.BOTTOM,
                          );
                          return;
                        }
                        await _controller.createComparison(
                          beforeRecordId: beforeId,
                          afterRecordId: afterId,
                          relatedCaseId: caseCtrl.text,
                          description: descCtrl.text,
                        );
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      },
                      child: const Text('建立對照組'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    caseCtrl.dispose();
    descCtrl.dispose();
  }
}

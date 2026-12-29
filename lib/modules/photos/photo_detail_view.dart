import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../app/theme/app_colors.dart';
import '../../core/config/app_config.dart';
import '../../core/widgets/demo_banner.dart';
import '../../core/widgets/section_card.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/photo_record_model.dart';
import 'photo_comparison_view.dart';
import 'photo_form_view.dart';
import 'photo_fullscreen_view.dart';
import 'photos_controller.dart';
import 'widgets/safesite_photo_image.dart';

class PhotoDetailView extends StatefulWidget {
  final String recordId;

  const PhotoDetailView({super.key, required this.recordId});

  @override
  State<PhotoDetailView> createState() => _PhotoDetailViewState();
}

class _PhotoDetailViewState extends State<PhotoDetailView> {
  final PhotosController _controller = Get.find<PhotosController>();
  int _activeAssetIndex = 0;
  bool _showOriginal = false;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final record = _controller.records.firstWhereOrNull(
        (e) => e.id == widget.recordId,
      );
      if (record == null) {
        return Scaffold(
          appBar: AppBar(title: const Text('照片詳細資料')),
          body: const Center(child: Text('找不到此筆照片紀錄。')),
        );
      }

      if (_activeAssetIndex >= record.assets.length) {
        _activeAssetIndex = 0;
      }
      final currentAsset = record.assets.isNotEmpty
          ? record.assets[_activeAssetIndex]
          : null;
      final displayedPath = currentAsset == null
          ? ''
          : (_showOriginal ? currentAsset.localPath : currentAsset.displayPath);
      final progress = _controller.uploadProgress[record.id];

      return Scaffold(
        appBar: AppBar(
          title: const Text('照片詳細資料'),
          actions: [
            IconButton(
              tooltip: '編輯照片紀錄',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () async {
                final saved = await Get.to<bool>(
                  () => PhotoFormView(existing: record),
                );
                if (saved == true) {
                  Get.snackbar(
                    '已更新照片紀錄',
                    '修改內容已持久化儲存於本機。',
                    snackPosition: SnackPosition.BOTTOM,
                  );
                }
              },
            ),
            IconButton(
              tooltip: '刪除照片紀錄',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () => _confirmDelete(context, record),
            ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (record.isDemo) ...[
                  const DemoBanner(
                    title: 'Demo 模擬照片紀錄',
                    description: '此筆資料使用虛構工地與程式繪製示意圖，僅供功能展示，不代表真實廠區現場影像。',
                  ),
                  const SizedBox(height: 12),
                ],
                // Primary Image Viewer
                GestureDetector(
                  onTap: () => Get.to(
                    () => PhotoFullscreenView(
                      record: record,
                      overrideImagePath: displayedPath,
                      overrideIsAsset:
                          currentAsset?.isAssetImage ?? record.isAssetImage,
                    ),
                  ),
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      children: [
                        AspectRatio(
                          aspectRatio: 16 / 10,
                          child: SafeSitePhotoImage(
                            imagePath: displayedPath,
                            isAssetImage:
                                currentAsset?.isAssetImage ??
                                record.isAssetImage,
                            fit: BoxFit.contain,
                          ),
                        ),
                        if (currentAsset != null && currentAsset.hasAnnotation)
                          Positioned(
                            left: 10,
                            top: 10,
                            child: ActionChip(
                              backgroundColor: Colors.black87,
                              labelStyle: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                              label: Text(
                                _showOriginal ? '檢視：原始影像' : '檢視：標註衍生圖',
                              ),
                              onPressed: () => setState(
                                () => _showOriginal = !_showOriginal,
                              ),
                            ),
                          ),
                        Positioned(
                          right: 10,
                          bottom: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.fullscreen_rounded,
                                  color: Colors.white,
                                  size: 16,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  '點擊全螢幕查看',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Multi-photo selector strip
                if (record.assets.length > 1) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 62,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: record.assets.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (ctx, i) {
                        final asset = record.assets[i];
                        final selected = i == _activeAssetIndex;
                        return GestureDetector(
                          onTap: () => setState(() {
                            _activeAssetIndex = i;
                            _showOriginal = false;
                          }),
                          child: Container(
                            width: 62,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.border,
                                width: selected ? 2.5 : 1,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: SafeSitePhotoImage(
                              imagePath: asset.displayPath,
                              isAssetImage: asset.isAssetImage,
                              fit: BoxFit.cover,
                              cacheWidth: 160,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 12),

                // Metadata Section
                SectionCard(
                  title: '照片資訊與同步狀態',
                  icon: Icons.info_outline_rounded,
                  accentColor: AppColors.primary,
                  trailing: StatusBadge(
                    label: record.isDemo ? 'Demo 示意' : record.syncStatus.label,
                    tone: record.isDemo
                        ? BadgeTone.info
                        : record.syncStatus.tone,
                    compact: true,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          StatusBadge(
                            label: record.category.label,
                            tone: record.category.tone,
                            compact: true,
                          ),
                          if (record.relatedCaseId.isNotEmpty)
                            StatusBadge(
                              label: '案件：${record.relatedCaseId}',
                              tone: BadgeTone.primary,
                              compact: true,
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        record.title,
                        style: const TextStyle(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _infoRow('紀錄 ID', record.id),
                      _infoRow('照片編號', record.photoCode),
                      _infoRow('所屬工區', record.workZone),
                      if (record.contractorName.isNotEmpty)
                        _infoRow('承攬商', record.contractorName),
                      if (record.workType.isNotEmpty)
                        _infoRow('作業項目', record.workType),
                      if (record.relatedCaseId.isNotEmpty)
                        _infoRow('關聯案件', record.relatedCaseId),
                      _infoRow(
                        '拍攝/匯入時間',
                        '${DateFormat('yyyy/MM/dd HH:mm').format(record.capturedAt)}（${record.capturedTimeSource.label}）',
                      ),
                      _infoRow(
                        '本機建立時間',
                        DateFormat('yyyy/MM/dd HH:mm').format(record.createdAt),
                      ),
                      _infoRow(
                        '雲端上傳時間',
                        record.uploadedAt != null
                            ? DateFormat(
                                'yyyy/MM/dd HH:mm',
                              ).format(record.uploadedAt!)
                            : '尚未上傳至雲端',
                      ),
                      _infoRow(
                        '影像資訊',
                        '${record.assets.length} 張 · ${(record.totalFileSize / 1024).toStringAsFixed(1)} KB',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Notes
                SectionCard(
                  title: '備註說明',
                  icon: Icons.notes_rounded,
                  child: Text(
                    record.notes.isEmpty ? '（無備註說明）' : record.notes,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.55,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Cloud Sync & R2 Status Card
                if (!record.isDemo)
                  SectionCard(
                    title: 'Cloudflare R2 / D1 同步狀態',
                    icon: Icons.cloud_sync_outlined,
                    accentColor: record.syncStatus == PhotoSyncStatus.synced
                        ? AppColors.success
                        : AppColors.info,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (progress != null) ...[
                          LinearProgressIndicator(
                            value: progress,
                            color: AppColors.primary,
                            backgroundColor: AppColors.border,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '上傳進度 ${(progress * 100).round()}%',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        if (record.lastSyncError != null &&
                            record.lastSyncError!.isNotEmpty) ...[
                          Text(
                            record.lastSyncError!,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.danger,
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        Text(
                          '重試次數：${record.retryCount} / ${PhotoUploadPolicy.maxRetryCount}（上傳失敗絕不刪除本機原圖）',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (record.syncStatus != PhotoSyncStatus.synced)
                          FilledButton.icon(
                            onPressed: progress != null
                                ? null
                                : () async {
                                    final ok = await _controller
                                        .syncSingleRecord(
                                          record.id,
                                          manualRetry: true,
                                        );
                                    Get.snackbar(
                                      ok ? '同步成功' : '暫無法同步',
                                      ok
                                          ? '照片紀錄與影像已同步至隔離 Demo 雲端。'
                                          : '已保留於本機佇列，請確認網路與測試授權憑證後再試。',
                                      snackPosition: SnackPosition.BOTTOM,
                                    );
                                  },
                            icon: const Icon(
                              Icons.cloud_upload_rounded,
                              size: 18,
                            ),
                            label: Text(
                              record.syncStatus == PhotoSyncStatus.uploadFailed
                                  ? '手動重試上傳'
                                  : '立即同步至雲端',
                            ),
                          ),
                      ],
                    ),
                  ),

                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => Get.to(() => const PhotoComparisonView()),
                    icon: const Icon(Icons.compare_rounded, size: 18),
                    label: const Text('前往改善前後照片比較'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, PhotoRecord record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('刪除照片紀錄'),
        content: Text('確定要刪除「${record.title}」（${record.photoCode}）嗎？此動作無法復原。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('確定刪除'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _controller.deletePhotoRecord(record.id);
      if (context.mounted) {
        Navigator.of(context).pop();
      }
      Get.snackbar(
        '已刪除照片紀錄',
        '已移除 ${record.photoCode}。',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }
}

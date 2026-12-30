import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../app/theme/app_colors.dart';
import '../../core/widgets/active_region_chip.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/photo_record_model.dart';
import 'photo_comparison_view.dart';
import 'photo_detail_view.dart';
import 'photo_form_view.dart';
import 'photos_controller.dart';
import 'widgets/safesite_photo_image.dart';

class PhotosView extends GetView<PhotosController> {
  const PhotosView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('工地照片紀錄'),
        actions: [
          const Center(child: ActiveRegionChip()),
          IconButton(
            tooltip: '改善前後比較',
            icon: const Icon(Icons.compare_rounded),
            onPressed: () => Get.to(() => const PhotoComparisonView()),
          ),
          Obx(() {
            final authed = controller.hasCloudAuth.value;
            final pending = controller.pendingSyncCount;
            return IconButton(
              tooltip: authed ? '雲端同步與授權設定' : '輸入測試授權憑證',
              icon: Badge(
                isLabelVisible: pending > 0,
                label: Text('$pending'),
                child: Icon(
                  authed ? Icons.cloud_done_outlined : Icons.vpn_key_outlined,
                  color: authed ? const Color(0xFF5EEAD4) : Colors.white,
                ),
              ),
              onPressed: () => _openSyncAndAuthSheet(context),
            );
          }),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCaptureOptions(context),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_a_photo_rounded),
        label: const Text('新增照片'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildFilterPanel(context),
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  );
                }

                final items = controller.filteredRecords;
                if (items.isEmpty) {
                  return EmptyStateView(
                    icon: Icons.photo_camera_back_outlined,
                    title: controller.hasActiveFilters
                        ? '無符合篩選條件的照片'
                        : '尚無工地照片紀錄',
                    subtitle: controller.hasActiveFilters
                        ? '請調整日期、工區或照片分類篩選條件。'
                        : '點擊右下角「新增照片」拍照或從相簿匯入現場紀錄。',
                    action: controller.hasActiveFilters
                        ? OutlinedButton(
                            onPressed: controller.clearFilters,
                            child: const Text('清除全部篩選'),
                          )
                        : null,
                  );
                }

                return CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 92),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                              childAspectRatio: 0.78,
                            ),
                        delegate: SliverChildBuilderDelegate((context, index) {
                          final record = items[index];
                          return _TwoColumnPhotoCard(
                            record: record,
                            onTap: () => Get.to(
                              () => PhotoDetailView(recordId: record.id),
                            ),
                          );
                        }, childCount: items.length),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterPanel(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      child: Obx(() {
        final date = controller.selectedDate.value;
        final zone = controller.selectedZone.value;
        final contractor = controller.selectedContractor.value;
        final category = controller.selectedCategory.value;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (contractor.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InputChip(
                  avatar: const Icon(
                    Icons.business_rounded,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  label: Text('承攬商：$contractor'),
                  backgroundColor: AppColors.primarySurface,
                  onDeleted: () => controller.selectedContractor.value = '',
                  visualDensity: VisualDensity.compact,
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => _pickFilterDate(context),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: date != null
                            ? AppColors.primarySurface
                            : AppColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: date != null
                              ? AppColors.primary
                              : AppColors.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 14,
                            color: date != null
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              date != null
                                  ? DateFormat('yyyy/MM/dd').format(date)
                                  : '依日期篩選',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: date != null
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: date != null
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ),
                          if (date != null)
                            GestureDetector(
                              onTap: () => controller.setDateFilter(null),
                              child: const Icon(
                                Icons.close_rounded,
                                size: 15,
                                color: AppColors.primary,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: zone.isNotEmpty
                          ? AppColors.primarySurface
                          : AppColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: zone.isNotEmpty
                            ? AppColors.primary
                            : AppColors.border,
                      ),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: zone.isEmpty ? null : zone,
                        isExpanded: true,
                        isDense: true,
                        hint: const Text(
                          '全部工區',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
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
                          ...controller.availableZones.map(
                            (z) => DropdownMenuItem<String>(
                              value: z,
                              child: Text(z, overflow: TextOverflow.ellipsis),
                            ),
                          ),
                        ],
                        onChanged: (v) =>
                            controller.selectedZone.value = v ?? '',
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: const Text('全部分類'),
                      selected: category == null,
                      onSelected: (_) =>
                          controller.selectedCategory.value = null,
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                  ...PhotoCategory.values.map(
                    (cat) => Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(cat.label),
                        selected: category == cat,
                        onSelected: (_) => controller.setCategoryFilter(cat),
                        visualDensity: VisualDensity.compact,
                      ),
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

  Future<void> _pickFilterDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: controller.selectedDate.value ?? DateTime.now(),
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(2030, 12, 31),
      helpText: '篩選拍攝日期',
    );
    if (picked != null) {
      controller.setDateFilter(picked);
    }
  }

  Future<void> _showCaptureOptions(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '新增工地照片紀錄',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                '照片將先壓縮（≤1920px、≤5MB、移除 EXIF）並儲存至本機目錄；無授權憑證時僅留存本機，不寫入公開 API。',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.primarySurface,
                  child: Icon(
                    Icons.photo_camera_rounded,
                    color: AppColors.primary,
                  ),
                ),
                title: const Text('開啟相機拍照'),
                subtitle: const Text('拍攝現場工安照片，支援旋轉與箭頭／圓圈／文字標註'),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  final path = await controller.pickImageFromSource(
                    ImageSource.camera,
                  );
                  if (path != null) {
                    final saved = await Get.to<bool>(
                      () => PhotoFormView(
                        initialPickedPaths: [path],
                        initialTimeSource: CapturedTimeSource.camera,
                      ),
                    );
                    if (saved == true) {
                      Get.snackbar(
                        '照片紀錄已儲存',
                        '已持久化儲存於本機裝置。',
                        snackPosition: SnackPosition.BOTTOM,
                      );
                    }
                  }
                },
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.infoBg,
                  child: Icon(
                    Icons.photo_library_rounded,
                    color: AppColors.info,
                  ),
                ),
                title: const Text('從相簿選擇照片（支援多選）'),
                subtitle: const Text('可一次選取多張照片建立紀錄'),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  final paths = await controller
                      .pickMultipleImagesFromGallery();
                  if (paths.isNotEmpty) {
                    final saved = await Get.to<bool>(
                      () => PhotoFormView(
                        initialPickedPaths: paths,
                        initialTimeSource: CapturedTimeSource.galleryImport,
                      ),
                    );
                    if (saved == true) {
                      Get.snackbar(
                        '照片紀錄已儲存',
                        '已持久化儲存於本機裝置。',
                        snackPosition: SnackPosition.BOTTOM,
                      );
                    }
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openSyncAndAuthSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => _PhotoSyncAuthSheet(controller: controller),
    );
  }
}

class _PhotoSyncAuthSheet extends StatefulWidget {
  final PhotosController controller;

  const _PhotoSyncAuthSheet({required this.controller});

  @override
  State<_PhotoSyncAuthSheet> createState() => _PhotoSyncAuthSheetState();
}

class _PhotoSyncAuthSheetState extends State<_PhotoSyncAuthSheet> {
  late final TextEditingController _tokenCtrl;
  late final TextEditingController _userCtrl;

  @override
  void initState() {
    super.initState();
    _tokenCtrl = TextEditingController();
    _userCtrl = TextEditingController(
      text: widget.controller.activeCloudUser.value,
    );
  }

  @override
  void dispose() {
    _tokenCtrl.dispose();
    _userCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          4,
          16,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: Obx(() {
          final authed = controller.hasCloudAuth.value;
          final pending = controller.pendingSyncCount;
          final syncing = controller.isSyncingQueue.value;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '隔離 Demo 雲端同步與授權設定',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                authed
                    ? '目前狀態：已設定執行期測試憑證（使用者 ${controller.activeCloudUser.value}），待同步筆數：$pending 筆。'
                    : '目前狀態：未授權（僅本機模式）。無有效測試憑證時不會寫入 Cloudflare Worker API。',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _tokenCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: '測試授權憑證（僅存於本次記憶體，不寫入 APK）',
                  hintText: '輸入 DEMO_PHOTO_API_TOKEN',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _userCtrl,
                decoration: const InputDecoration(labelText: '測試使用者識別碼（選填）'),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  if (authed)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          controller.clearCloudAuthorization();
                          Navigator.of(context).pop();
                        },
                        child: const Text('登出憑證'),
                      ),
                    ),
                  if (authed) const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        if (_tokenCtrl.text.trim().isNotEmpty) {
                          controller.setCloudAuthorization(
                            token: _tokenCtrl.text,
                            userId: _userCtrl.text,
                          );
                        }
                        Navigator.of(context).pop();
                      },
                      child: const Text('套用憑證'),
                    ),
                  ),
                ],
              ),
              if (authed) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: syncing
                        ? null
                        : () async {
                            final res = await controller.syncPendingQueue();
                            if (context.mounted) Navigator.of(context).pop();
                            Get.snackbar(
                              '前景佇列同步完成',
                              '成功 ${res.synced} 筆、失敗 ${res.failed} 筆（失敗照片均安全保留於本機）。',
                              snackPosition: SnackPosition.BOTTOM,
                            );
                          },
                    icon: const Icon(Icons.sync_rounded, size: 18),
                    label: Text(syncing ? '同步中...' : '立即補傳待同步佇列 ($pending)'),
                  ),
                ),
              ],
            ],
          );
        }),
      ),
    );
  }
}

class _TwoColumnPhotoCard extends StatelessWidget {
  final PhotoRecord record;
  final VoidCallback onTap;

  const _TwoColumnPhotoCard({required this.record, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final formattedDate = DateFormat('MM/dd HH:mm').format(record.capturedAt);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  SafeSitePhotoImage(
                    imagePath: record.imagePath,
                    isAssetImage: record.isAssetImage,
                    fit: BoxFit.cover,
                    cacheWidth: 420,
                  ),
                  Positioned(
                    left: 6,
                    top: 6,
                    child: StatusBadge(
                      label: record.category.label,
                      tone: record.category.tone,
                      compact: true,
                    ),
                  ),
                  Positioned(
                    right: 6,
                    top: 6,
                    child: record.isDemo
                        ? Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.navy.withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'DEMO',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          )
                        : StatusBadge(
                            label: record.syncStatus.label,
                            tone: record.syncStatus.tone,
                            compact: true,
                          ),
                  ),
                  if (record.assets.length > 1)
                    Positioned(
                      right: 6,
                      bottom: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${record.assets.length} 張',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(9, 8, 9, 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    record.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.3,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Text(
                          record.workZone,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        flex: 2,
                        child: Text(
                          formattedDate,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

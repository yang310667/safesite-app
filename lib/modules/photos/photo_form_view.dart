import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../app/theme/app_colors.dart';
import '../../core/config/app_config.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/photo_record_model.dart';
import 'photo_annotation_view.dart';
import 'photos_controller.dart';
import 'widgets/safesite_photo_image.dart';

class PhotoFormView extends StatefulWidget {
  final PhotoRecord? existing;
  final List<String> initialPickedPaths;
  final CapturedTimeSource initialTimeSource;

  const PhotoFormView({
    super.key,
    this.existing,
    this.initialPickedPaths = const [],
    this.initialTimeSource = CapturedTimeSource.camera,
  });

  @override
  State<PhotoFormView> createState() => _PhotoFormViewState();
}

class _PhotoFormViewState extends State<PhotoFormView> {
  final _formKey = GlobalKey<FormState>();
  final PhotosController _controller = Get.find<PhotosController>();

  late final TextEditingController _titleCtrl;
  late final TextEditingController _caseIdCtrl;
  late final TextEditingController _notesCtrl;

  late String _photoCode;
  late DateTime _capturedAt;
  late CapturedTimeSource _capturedTimeSource;
  late String _workZone;
  late String _contractorName;
  late String _workType;
  late PhotoCategory _category;

  final List<DraftPhotoAsset> _draftAssets = [];
  int _selectedPreviewIndex = 0;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final zones = _controller.availableZones;

    _photoCode = existing?.photoCode ?? _controller.generateNextPhotoCode();
    _titleCtrl = TextEditingController(text: existing?.title ?? '');
    _caseIdCtrl = TextEditingController(text: existing?.relatedCaseId ?? '');
    _notesCtrl = TextEditingController(text: existing?.notes ?? '');
    _capturedAt = existing?.capturedAt ?? DateTime.now();
    _capturedTimeSource =
        existing?.capturedTimeSource ?? widget.initialTimeSource;
    _workZone = existing?.workZone ?? zones.first;
    _contractorName = existing?.contractorName ?? '';
    _workType = existing?.workType ?? '';
    _category = existing?.category ?? PhotoCategory.dailyInspection;

    if (existing != null) {
      for (final asset in existing.assets) {
        _draftAssets.add(
          DraftPhotoAsset(
            id: asset.id,
            sourcePath: asset.localPath,
            isAssetImage: asset.isAssetImage,
            existingAnnotatedPath: asset.annotatedLocalPath,
            existingAsset: asset,
          ),
        );
      }
    }

    for (var i = 0; i < widget.initialPickedPaths.length; i++) {
      _draftAssets.add(
        DraftPhotoAsset(
          id: 'draft-${DateTime.now().millisecondsSinceEpoch}-$i',
          sourcePath: widget.initialPickedPaths[i],
        ),
      );
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _caseIdCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _addFromCamera() async {
    final path = await _controller.pickImageFromSource(ImageSource.camera);
    if (path != null && mounted) {
      setState(() {
        _draftAssets.add(
          DraftPhotoAsset(
            id: 'draft-${DateTime.now().millisecondsSinceEpoch}',
            sourcePath: path,
          ),
        );
        _selectedPreviewIndex = _draftAssets.length - 1;
        if (!_isEditing) {
          _capturedAt = DateTime.now();
          _capturedTimeSource = CapturedTimeSource.camera;
        }
      });
    }
  }

  Future<void> _addMultipleFromGallery() async {
    final paths = await _controller.pickMultipleImagesFromGallery();
    if (paths.isNotEmpty && mounted) {
      setState(() {
        for (var i = 0; i < paths.length; i++) {
          _draftAssets.add(
            DraftPhotoAsset(
              id: 'draft-${DateTime.now().millisecondsSinceEpoch}-$i',
              sourcePath: paths[i],
            ),
          );
        }
        _selectedPreviewIndex = _draftAssets.length - 1;
        if (!_isEditing && _draftAssets.length == paths.length) {
          _capturedTimeSource = CapturedTimeSource.galleryImport;
        }
      });
    }
  }

  void _rotateSelected() {
    if (_draftAssets.isEmpty) return;
    final current = _draftAssets[_selectedPreviewIndex];
    if (current.isAssetImage) return;
    setState(() {
      _draftAssets[_selectedPreviewIndex] = current.copyWith(
        rotationDegrees: (current.rotationDegrees + 90) % 360,
        clearAnnotation: true,
      );
    });
  }

  void _removeSelected() {
    if (_draftAssets.isEmpty) return;
    setState(() {
      _draftAssets.removeAt(_selectedPreviewIndex);
      if (_selectedPreviewIndex >= _draftAssets.length) {
        _selectedPreviewIndex = _draftAssets.isEmpty
            ? 0
            : _draftAssets.length - 1;
      }
    });
  }

  Future<void> _annotateSelected() async {
    if (_draftAssets.isEmpty) return;
    final current = _draftAssets[_selectedPreviewIndex];
    final renderedBytes = await Get.to<Uint8List?>(
      () => PhotoAnnotationView(
        sourceImagePath: current.sourcePath,
        isAssetImage: current.isAssetImage,
      ),
    );
    if (renderedBytes != null && mounted) {
      setState(() {
        _draftAssets[_selectedPreviewIndex] = current.copyWith(
          annotatedBytes: renderedBytes,
        );
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final ok = await _controller.savePhotoRecord(
      existing: widget.existing,
      photoCode: _photoCode,
      title: _titleCtrl.text,
      capturedAt: _capturedAt,
      capturedTimeSource: _capturedTimeSource,
      workZone: _workZone,
      contractorName: _contractorName,
      category: _category,
      workType: _workType,
      relatedCaseId: _caseIdCtrl.text,
      notes: _notesCtrl.text,
      draftAssets: _draftAssets,
    );

    if (ok && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final zones = _controller.availableZones;
    final contractors = _controller.availableContractors;
    final workTypes = _controller.availableWorkTypes;
    if (!zones.contains(_workZone)) {
      zones.add(_workZone);
    }

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(title: Text(_isEditing ? '編輯照片紀錄' : '新增照片紀錄')),
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildMultiPhotoPreviewCard(),
                  const SizedBox(height: 14),
                  _sectionHeader('必要欄位'),
                  _buildFieldLabel('照片標題 *'),
                  TextFormField(
                    controller: _titleCtrl,
                    decoration: const InputDecoration(
                      hintText: '例如：A區 3F 施工架護欄補強完成',
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? '請輸入照片標題' : null,
                  ),
                  const SizedBox(height: 12),
                  _buildFieldLabel('工區 *'),
                  DropdownButtonFormField<String>(
                    initialValue: _workZone,
                    isExpanded: true,
                    items: zones
                        .map((z) => DropdownMenuItem(value: z, child: Text(z)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _workZone = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildFieldLabel('照片分類 *'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: PhotoCategory.values.map((cat) {
                      final selected = cat == _category;
                      return ChoiceChip(
                        label: Text(cat.label),
                        selected: selected,
                        onSelected: (_) => setState(() => _category = cat),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  _sectionHeader('選填欄位'),
                  _buildFieldLabel('承攬商（選填）'),
                  DropdownButtonFormField<String>(
                    initialValue: contractors.contains(_contractorName)
                        ? _contractorName
                        : '',
                    isExpanded: true,
                    items: [
                      const DropdownMenuItem(value: '', child: Text('（不指定）')),
                      ...contractors.map(
                        (c) => DropdownMenuItem(
                          value: c,
                          child: Text(c, overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ],
                    onChanged: (v) => setState(() => _contractorName = v ?? ''),
                  ),
                  const SizedBox(height: 12),
                  _buildFieldLabel('作業項目（選填）'),
                  DropdownButtonFormField<String>(
                    initialValue: workTypes.contains(_workType)
                        ? _workType
                        : '',
                    isExpanded: true,
                    items: [
                      const DropdownMenuItem(value: '', child: Text('（不指定）')),
                      ...workTypes.map(
                        (w) => DropdownMenuItem(value: w, child: Text(w)),
                      ),
                    ],
                    onChanged: (v) => setState(() => _workType = v ?? ''),
                  ),
                  const SizedBox(height: 12),
                  _buildFieldLabel('關聯案件編號（選填）'),
                  TextFormField(
                    controller: _caseIdCtrl,
                    decoration: const InputDecoration(
                      hintText: '例如：RA-001 或 DEF-2026-011',
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildFieldLabel('備註說明（選填）'),
                  TextFormField(
                    controller: _notesCtrl,
                    minLines: 2,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      hintText: '填寫現場狀況、缺失重點或改善措施...',
                    ),
                  ),
                  const SizedBox(height: 14),
                  _buildAutoRecordedInfoBox(),
                  const SizedBox(height: 18),
                  Obx(
                    () => SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _controller.isSaving.value ? null : _submit,
                        icon: _controller.isSaving.value
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.save_rounded),
                        label: Text(
                          _controller.isSaving.value
                              ? '壓縮與保存中...'
                              : (_controller.hasCloudAuth.value
                                    ? '儲存並同步至隔離 Demo 雲端'
                                    : '儲存至本機（僅本機模式）'),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMultiPhotoPreviewCard() {
    final current = _draftAssets.isNotEmpty
        ? _draftAssets[_selectedPreviewIndex]
        : null;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          if (current != null) ...[
            AspectRatio(
              aspectRatio: 16 / 10,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    color: Colors.black,
                    child: current.annotatedBytes != null
                        ? Image.memory(
                            current.annotatedBytes!,
                            fit: BoxFit.contain,
                          )
                        : RotatedBox(
                            quarterTurns: current.rotationDegrees ~/ 90,
                            child: SafeSitePhotoImage(
                              imagePath:
                                  current.existingAnnotatedPath ??
                                  current.sourcePath,
                              isAssetImage: current.isAssetImage,
                              fit: BoxFit.contain,
                            ),
                          ),
                  ),
                  Positioned(
                    left: 8,
                    top: 8,
                    child: StatusBadge(
                      label:
                          '第 ${_selectedPreviewIndex + 1} / ${_draftAssets.length} 張${current.hasAnnotation ? " · 已標註（原圖保留）" : ""}',
                      tone: current.hasAnnotation
                          ? BadgeTone.warning
                          : BadgeTone.primary,
                      compact: true,
                    ),
                  ),
                ],
              ),
            ),
            // Quick Edit Toolbar: Rotate / Annotate / Remove
            Container(
              color: AppColors.surfaceSubtle,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  TextButton.icon(
                    onPressed: current.isAssetImage ? null : _rotateSelected,
                    icon: const Icon(Icons.rotate_right_rounded, size: 18),
                    label: const Text('旋轉'),
                  ),
                  TextButton.icon(
                    onPressed: _annotateSelected,
                    icon: const Icon(Icons.draw_outlined, size: 18),
                    label: Text(current.hasAnnotation ? '重新標註' : '標註'),
                  ),
                  TextButton.icon(
                    onPressed: _removeSelected,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: AppColors.danger,
                    ),
                    label: const Text(
                      '移除',
                      style: TextStyle(color: AppColors.danger),
                    ),
                  ),
                ],
              ),
            ),
            // Multi-photo thumbnail strip
            if (_draftAssets.length > 1)
              SizedBox(
                height: 68,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  itemCount: _draftAssets.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (ctx, i) {
                    final item = _draftAssets[i];
                    final selected = i == _selectedPreviewIndex;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedPreviewIndex = i),
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : AppColors.border,
                            width: selected ? 2.5 : 1,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: item.annotatedBytes != null
                            ? Image.memory(
                                item.annotatedBytes!,
                                fit: BoxFit.cover,
                              )
                            : SafeSitePhotoImage(
                                imagePath: item.sourcePath,
                                isAssetImage: item.isAssetImage,
                                fit: BoxFit.cover,
                                cacheWidth: 160,
                              ),
                      ),
                    );
                  },
                ),
              ),
          ] else
            Container(
              height: 150,
              width: double.infinity,
              color: AppColors.surfaceSubtle,
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_a_photo_outlined,
                    size: 38,
                    color: AppColors.textMuted,
                  ),
                  SizedBox(height: 6),
                  Text(
                    '拍照或批次選取多張現場照片',
                    style: TextStyle(
                      fontSize: 13.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _addFromCamera,
                    icon: const Icon(Icons.photo_camera_rounded, size: 18),
                    label: const Text('相機拍照'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _addMultipleFromGallery,
                    icon: const Icon(Icons.photo_library_rounded, size: 18),
                    label: const Text('相簿多選'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAutoRecordedInfoBox() {
    final maxMb = (PhotoUploadPolicy.maxFileSizeBytes / (1024 * 1024))
        .toStringAsFixed(0);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '自動紀錄與安全壓縮設定（$_photoCode）',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '• 拍攝/匯入時間：${DateFormat('yyyy/MM/dd HH:mm').format(_capturedAt)}（${_capturedTimeSource.label}；與伺服器上傳時間分開紀錄，不作不可竄改稽核證據）\n'
            '• 上傳前自動壓縮為 JPEG（長邊 ≤ ${PhotoUploadPolicy.maxLongEdgePx}px、單張 ≤ $maxMb MB）並移除 EXIF 個人與 GPS 定位資訊\n'
            '• 標註衍生圖與原始影像分開保存，不覆蓋原圖；無授權時僅存本機',
            style: const TextStyle(
              fontSize: 11.5,
              height: 1.45,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

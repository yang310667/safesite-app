import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_client.dart';
import '../../core/widgets/demo_auth_sheet.dart';
import '../../core/widgets/demo_banner.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/section_card.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/contractor_model.dart';
import '../../data/models/worker_attendance_model.dart';
import 'attendance_controller.dart';

class WorkerDetailView extends StatefulWidget {
  final String workerId;
  final WorkerAttendanceModel? initialWorker;

  const WorkerDetailView({
    super.key,
    required this.workerId,
    this.initialWorker,
  });

  @override
  State<WorkerDetailView> createState() => _WorkerDetailViewState();
}

class _WorkerDetailViewState extends State<WorkerDetailView> {
  final AttendanceController _controller = Get.find<AttendanceController>();

  WorkerDetailModel? _detail;
  bool _loading = true;
  String _error = '';
  String _selectedZoneId = '';
  final TextEditingController _noteCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedZoneId = widget.initialWorker?.assignedZoneId ?? 'ZONE-A';
    _loadDetail();
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDetail() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final res = await _controller.loadWorkerDetail(widget.workerId);
      if (!mounted) return;
      setState(() {
        _detail = res;
        if (res.worker.assignedZoneId.isNotEmpty) {
          _selectedZoneId = res.worker.assignedZoneId;
        }
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = '無法讀取人員進場與資格詳情，請稍後重試。';
        _loading = false;
      });
    }
  }

  Future<bool> _ensureAuthorized() async {
    if (_controller.hasDemoAuth) return true;
    final ok = await showDemoAuthTokenSheet(
      context,
      purpose: '執行受控 Demo 進場／離場操作',
    );
    return ok && _controller.hasDemoAuth;
  }

  Future<void> _handleCheckIn(WorkerAttendanceModel worker) async {
    if (worker.isEntryBanned) return;
    final authed = await _ensureAuthorized();
    if (!authed || !mounted) return;

    final zoneName =
        _controller.zones
            .firstWhereOrNull((z) => z.id == _selectedZoneId)
            ?.name ??
        _selectedZoneId;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('確認辦理示範進場'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('人員：${worker.name}（${worker.workerCode}）'),
            Text('工區：$zoneName'),
            Text('目前檢核：${worker.qualification.status.label}'),
            const SizedBox(height: 8),
            if (worker.qualification.needsAttention)
              const Text(
                '提醒：該人員資格為「待確認／資料不足／證照已過期」，系統仍允許示範進場紀錄，但請現場加強複核。',
                style: TextStyle(fontSize: 12.5, color: AppColors.warning),
              ),
            const SizedBox(height: 6),
            const Text(
              '此操作將寫入隔離 Demo 資料庫並以伺服器 Asia/Taipei 時間記錄，不控制實體門禁。',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('確認進場'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      final res = await _controller.performCheckIn(
        workerId: worker.id,
        zoneId: _selectedZoneId,
        note: _noteCtrl.text.trim(),
      );
      _noteCtrl.clear();
      await _loadDetail();
      Get.snackbar(
        res.deduplicated ? '已沿用既有進場紀錄' : '已完成示範進場',
        '進場時間（Asia/Taipei）：${formatTaipeiDateTime(res.record.checkInAt)}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.primary,
        colorText: Colors.white,
      );
    } on ApiException catch (e) {
      Get.snackbar(
        '無法辦理進場',
        e.message,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.danger,
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
      );
    }
  }

  Future<void> _handleCheckOut(WorkerAttendanceModel worker) async {
    final authed = await _ensureAuthorized();
    if (!authed || !mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('確認辦理示範離場'),
        content: Text(
          '確定將「${worker.name}（${worker.workerCode}）」自「${worker.displayZoneName}」辦理離場？\n將以後端伺服器 Asia/Taipei 時間寫入離場紀錄。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('確認離場'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      final res = await _controller.performCheckOut(
        workerId: worker.id,
        attendanceId: worker.activeAttendanceId,
        note: _noteCtrl.text.trim(),
      );
      _noteCtrl.clear();
      await _loadDetail();
      Get.snackbar(
        res.deduplicated ? '已沿用既有離場紀錄' : '已完成示範離場',
        '離場時間（Asia/Taipei）：${formatTaipeiDateTime(res.record.checkOutAt)}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.navy,
        colorText: Colors.white,
      );
    } on ApiException catch (e) {
      Get.snackbar(
        '無法辦理離場',
        e.message,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.danger,
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final worker = _detail?.worker ?? widget.initialWorker;

    return Scaffold(
      appBar: AppBar(
        title: Text(worker?.name ?? '人員進場詳細資料'),
        actions: [
          IconButton(
            tooltip: '重新整理',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadDetail,
          ),
        ],
      ),
      body: SafeArea(
        child: _loading && _detail == null
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : _error.isNotEmpty && _detail == null
            ? EmptyStateView(
                icon: Icons.cloud_off_rounded,
                title: '載入失敗',
                subtitle: _error,
                action: FilledButton.icon(
                  onPressed: _loadDetail,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('重試'),
                ),
              )
            : _detail == null
            ? const EmptyStateView(
                icon: Icons.badge_outlined,
                title: '找不到人員資料',
                subtitle: '該人員編號不存在。',
              )
            : RefreshIndicator(
                color: AppColors.primary,
                onRefresh: _loadDetail,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
                  child: _buildBody(_detail!),
                ),
              ),
      ),
    );
  }

  Widget _buildBody(WorkerDetailModel detail) {
    final w = detail.worker;
    final qual = w.qualification;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const DemoBanner(
          isWarning: true,
          title: '示範人員資格與進出場紀錄（Asia/Taipei）',
          description:
              '本頁資格檢核採內部可設定示範條件，非國家法定標準；不得僅憑單一證照自動認定具備所有高風險作業資格，亦不控制真實門禁硬體。',
        ),
        const SizedBox(height: 12),

        // 1. 基本資料與進場狀態
        SectionCard(
          title: '人員基本資料',
          icon: Icons.badge_rounded,
          accentColor: AppColors.primary,
          trailing: StatusBadge(
            label: w.presenceBadgeLabel,
            tone: w.presenceBadgeTone,
            compact: true,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _row('模擬人員編號', w.workerCode),
              _row('姓名', '${w.name}（虛構）'),
              _row('所屬承攬商', w.contractorName),
              _row('工種', w.trade),
              _row('負責工區', w.assignedZoneName),
              _row(
                '工區授權狀態',
                w.zoneAuthorizationLabel,
                valueColor: w.zoneAuthorized
                    ? AppColors.success
                    : AppColors.danger,
              ),
              if (w.isCurrentlyOnSite)
                _row(
                  '目前在場工區',
                  '${w.displayZoneName}${w.isCrossMidnightOnSite ? "（跨午夜仍在場）" : ""}',
                ),
              _row('最新進場時間', formatTaipeiDateTime(w.latestCheckInAt)),
              _row(
                '最新離場時間',
                w.isCurrentlyOnSite
                    ? '仍在場內（尚未離場）'
                    : formatTaipeiDateTime(w.latestCheckOutAt),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 2. 進場資格檢核結果
        SectionCard(
          title: '進場資格檢核結果',
          icon: Icons.verified_user_outlined,
          accentColor:
              qual.status == WorkerQualificationStatus.meetsDemoCriteria
              ? AppColors.success
              : qual.status == WorkerQualificationStatus.entryBanned ||
                    qual.status == WorkerQualificationStatus.certExpired
              ? AppColors.danger
              : AppColors.warning,
          trailing: StatusBadge(
            label: qual.status.label,
            tone: qual.status.tone,
            compact: true,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '檢核規則版本：${qual.ruleVersion}（可設定內部條件）',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 8),
              ...qual.reasons.map(
                (r) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '• ',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Expanded(
                        child: Text(
                          r,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textPrimary,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  qual.disclaimer,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textMuted,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 3. 受控 Demo 進場 / 離場操作
        _buildAttendanceActionCard(w),
        const SizedBox(height: 12),

        // 4. 教育訓練紀錄 (Collapsible)
        Card(
          clipBehavior: Clip.antiAlias,
          child: ExpansionTile(
            initiallyExpanded: true,
            leading: const Icon(Icons.school_outlined, color: AppColors.info),
            title: Text(
              '教育訓練紀錄（${detail.trainings.length} 筆）',
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            children: detail.trainings.isEmpty
                ? const [
                    Padding(
                      padding: EdgeInsets.all(8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '尚無教育訓練紀錄（資料不足）。',
                          style: TextStyle(color: AppColors.warning),
                        ),
                      ),
                    ),
                  ]
                : detail.trainings.map((tr) {
                    return Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr.courseName,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '完成：${tr.completedDate} · ${tr.hours} 小時${tr.expiresAt != null ? " · 效期 ${tr.expiresAt}" : ""}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              StatusBadge(
                                label: tr.statusLabel,
                                tone: tr.statusTone,
                                compact: true,
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }).toList(),
          ),
        ),
        const SizedBox(height: 12),

        // 5. 特殊作業資格及證照 (Collapsible)
        Card(
          clipBehavior: Clip.antiAlias,
          child: ExpansionTile(
            initiallyExpanded: true,
            leading: const Icon(
              Icons.verified_outlined,
              color: AppColors.warning,
            ),
            title: Text(
              '特殊作業資格及證照（${detail.certificates.length} 張）',
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            children: detail.certificates.isEmpty
                ? const [
                    Padding(
                      padding: EdgeInsets.all(8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '尚無特殊作業證照紀錄（未持有特定作業證照不得指派對應高風險作業）。',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ]
                : detail.certificates.map((cert) {
                    return Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  cert.certName,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '發證：${cert.issuedDate} · 效期：${cert.expiryDate ?? "未登錄"}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusBadge(
                            label: cert.statusLabel,
                            tone: cert.tone,
                            compact: true,
                          ),
                        ],
                      ),
                    );
                  }).toList(),
          ),
        ),
        const SizedBox(height: 12),

        // 6. 進出場歷史紀錄 (Collapsible)
        Card(
          clipBehavior: Clip.antiAlias,
          child: ExpansionTile(
            initiallyExpanded: false,
            leading: const Icon(
              Icons.history_rounded,
              color: AppColors.primary,
            ),
            title: Text(
              '進出場歷史紀錄（近 ${detail.attendanceHistory.length} 筆）',
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            subtitle: const Text(
              '統一顯示後端伺服器 Asia/Taipei 時間',
              style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
            ),
            childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            children: detail.attendanceHistory.isEmpty
                ? const [
                    Padding(
                      padding: EdgeInsets.all(8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '近 7 日尚無進出場紀錄。',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                    ),
                  ]
                : detail.attendanceHistory.map((h) {
                    return Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  h.zoneName,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              StatusBadge(
                                label: h.isOnSite
                                    ? (h.isCrossMidnight ? '跨夜在場' : '在場中')
                                    : '已離場',
                                tone: h.isOnSite
                                    ? (h.isCrossMidnight
                                          ? BadgeTone.warning
                                          : BadgeTone.success)
                                    : BadgeTone.info,
                                compact: true,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '進場：${formatTaipeiDateTime(h.checkInAt)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            '離場：${h.checkOutAt != null ? formatTaipeiDateTime(h.checkOutAt) : "尚未離場"}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          if (h.note.isNotEmpty)
                            Text(
                              '備註：${h.note}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                        ],
                      ),
                    );
                  }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildAttendanceActionCard(WorkerAttendanceModel w) {
    final zones = _controller.zones.isNotEmpty
        ? _controller.zones
        : SiteZoneOption.defaults;
    if (!zones.any((z) => z.id == _selectedZoneId) && zones.isNotEmpty) {
      _selectedZoneId = zones.first.id;
    }

    return SectionCard(
      title: '受控 Demo 進出場操作',
      icon: w.isCurrentlyOnSite ? Icons.logout_rounded : Icons.login_rounded,
      accentColor: w.isEntryBanned
          ? AppColors.danger
          : w.isCurrentlyOnSite
          ? AppColors.warning
          : AppColors.primary,
      child: Obx(() {
        final busy = _controller.isMutatingAttendance.value;

        if (w.isCurrentlyOnSite) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '目前在場於「${w.displayZoneName}」（進場時間 ${formatTaipeiDateTime(w.latestCheckInAt)}）',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _noteCtrl,
                decoration: const InputDecoration(
                  hintText: '離場備註（選填）',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: busy ? null : () => _handleCheckOut(w),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.warning,
                  ),
                  icon: busy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.logout_rounded, size: 18),
                  label: Text(busy ? '處理中...' : '確認辦理示範離場'),
                ),
              ),
            ],
          );
        }

        if (!w.qualification.canDemoCheckIn) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.dangerBg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.dangerBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  w.isEntryBanned
                      ? '該人員目前處於「停止進場」狀態，已禁止辦理進場。'
                      : '資格不足或未通過檢核（${w.qualification.label}），禁止辦理正常進場。',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.danger,
                  ),
                ),
                if (w.banReason.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    '原因：${w.banReason}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ] else if (w.qualification.reasons.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    '原因：${w.qualification.reasons.join("；")}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '選擇進場工區',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: _selectedZoneId,
              isExpanded: true,
              decoration: const InputDecoration(isDense: true),
              items: zones
                  .map(
                    (z) => DropdownMenuItem<String>(
                      value: z.id,
                      child: Text(z.name, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: busy
                  ? null
                  : (v) {
                      if (v != null) setState(() => _selectedZoneId = v);
                    },
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _noteCtrl,
              decoration: const InputDecoration(
                hintText: '進場備註（選填）',
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: busy ? null : () => _handleCheckIn(w),
                icon: busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.login_rounded, size: 18),
                label: Text(busy ? '處理中...' : '確認辦理示範進場'),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _row(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: valueColor ?? AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_client.dart';
import '../../core/widgets/demo_auth_sheet.dart';
import '../../core/widgets/section_card.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/contractor_model.dart';
import '../../data/models/worker_attendance_model.dart';
import 'attendance_controller.dart';

/// Day 4 Personnel Qualification Check Result & Manual Check-In / Check-Out View.
///
/// Reached immediately after scanning a valid SafeSite QR Code or entering a worker code.
/// - Displays 4-level color + icon + text + reason banner (Green/Orange/Red/Gray).
/// - Displays worker identity, contractor, trade, zone, zone authorization status,
///   trainings, certificates + expiry dates, current attendance status, and server query time.
/// - Scanning NEVER auto-checks-in: requires explicit manual confirmation & authorized token.
/// - Blocks normal check-in whenever qualification is insufficient or offline.
class WorkerQrCheckView extends StatefulWidget {
  final String? qrPayload;
  final String? manualCode;

  const WorkerQrCheckView({super.key, this.qrPayload, this.manualCode});

  @override
  State<WorkerQrCheckView> createState() => _WorkerQrCheckViewState();
}

class _WorkerQrCheckViewState extends State<WorkerQrCheckView> {
  final AttendanceController _controller = Get.find<AttendanceController>();
  final TextEditingController _noteCtrl = TextEditingController();

  QrResolveResponseModel? _resolved;
  bool _loading = true;
  bool _isOfflineOrConnectionError = false;
  String _errorMessage = '';
  String _selectedZoneId = 'ZONE-A';

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _resolve() async {
    setState(() {
      _loading = true;
      _errorMessage = '';
      _isOfflineOrConnectionError = false;
    });
    try {
      final res = await _controller.resolveWorkerQr(
        qrPayload: widget.qrPayload,
        manualCode: widget.manualCode,
      );
      if (!mounted) return;
      setState(() {
        _resolved = res;
        if (res.detail.worker.assignedZoneId.isNotEmpty) {
          _selectedZoneId = res.detail.worker.assignedZoneId;
        }
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      final offline =
          e.statusCode == null ||
          e.message.contains('無網路') ||
          e.message.contains('無法連線') ||
          e.message.contains('逾時');
      setState(() {
        _errorMessage = e.message;
        _isOfflineOrConnectionError = offline;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = '無法連線至後端伺服器，離線時僅提供提示，不得自行核准進場。';
        _isOfflineOrConnectionError = true;
        _loading = false;
      });
    }
  }

  Future<bool> _ensureAuthorized() async {
    if (_controller.hasDemoAuth) return true;
    final ok = await showDemoAuthTokenSheet(
      context,
      purpose: '人工確認受控 Demo 進場／離場紀錄',
    );
    return ok && _controller.hasDemoAuth;
  }

  Future<void> _confirmManualCheckIn(WorkerAttendanceModel worker) async {
    if (!worker.qualification.canDemoCheckIn) return;
    final authed = await _ensureAuthorized();
    if (!authed || !mounted) return;

    final zones = _resolved?.zones ?? SiteZoneOption.defaults;
    final zoneName =
        zones.firstWhereOrNull((z) => z.id == _selectedZoneId)?.name ??
        _selectedZoneId;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('人工確認辦理示範進場'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('人員：${worker.name}（${worker.workerCode}）'),
            Text('承攬商：${worker.contractorName}'),
            Text('進場工區：$zoneName'),
            Text('檢核結果：${worker.qualification.label}'),
            const SizedBox(height: 8),
            const Text(
              '後端將再次驗證資格與授權，並以伺服器 Asia/Taipei 時間寫入進場紀錄，同步更新 APP 與 Web 在場人數。',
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
        note: _noteCtrl.text.trim().isEmpty
            ? 'QR 掃描人工確認進場（Demo）'
            : _noteCtrl.text.trim(),
      );
      _noteCtrl.clear();
      await _resolve();
      Get.snackbar(
        res.deduplicated ? '已沿用既有進場紀錄' : '人工確認進場成功',
        '伺服器時間（Asia/Taipei）：${formatTaipeiDateTime(res.record.checkInAt)}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.success,
        colorText: Colors.white,
      );
    } on ApiException catch (e) {
      Get.snackbar(
        '進場操作已阻擋',
        e.message,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.danger,
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
      );
    }
  }

  Future<void> _confirmManualCheckOut(WorkerAttendanceModel worker) async {
    final authed = await _ensureAuthorized();
    if (!authed || !mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('人工確認辦理示範離場'),
        content: Text(
          '確定將「${worker.name}（${worker.workerCode}）」自「${worker.displayZoneName}」辦理離場？\n將以後端伺服器 Asia/Taipei 時間更新 APP 與 Web 在場人數。',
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
        note: _noteCtrl.text.trim().isEmpty
            ? 'QR 掃描人工確認離場（Demo）'
            : _noteCtrl.text.trim(),
      );
      _noteCtrl.clear();
      await _resolve();
      Get.snackbar(
        res.deduplicated ? '已沿用既有離場紀錄' : '人工確認離場成功',
        '離場時間（Asia/Taipei）：${formatTaipeiDateTime(res.record.checkOutAt)}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.navy,
        colorText: Colors.white,
      );
    } on ApiException catch (e) {
      Get.snackbar(
        '離場操作失敗',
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('人員資格查核結果'),
        actions: [
          IconButton(
            tooltip: '重新查詢最新狀態',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _resolve,
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: AppColors.primary),
                    SizedBox(height: 12),
                    Text(
                      '正在向 Cloudflare D1 查詢最新人員資格...',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              )
            : _resolved == null
            ? _buildOfflineOrInvalidGrayState()
            : RefreshIndicator(
                color: AppColors.primary,
                onRefresh: _resolve,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
                  child: _buildResultBody(_resolved!),
                ),
              ),
      ),
    );
  }

  /// Gray state for offline / API unreachable / invalid lookup (never allows self-approval!).
  Widget _buildOfflineOrInvalidGrayState() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF94A3B8), width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      _isOfflineOrConnectionError
                          ? Icons.wifi_off_rounded
                          : Icons.help_outline_rounded,
                      color: const Color(0xFF475569),
                      size: 26,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        '灰色警示：資料不足或無法連線',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF334155),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  _errorMessage.isNotEmpty ? _errorMessage : '無法向伺服器取得人員資格資料。',
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textPrimary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Text(
                    '離線或查詢失敗時僅提供提示，系統已鎖定進場核准功能，不得自行核准人員進場。',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.danger,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _resolve,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('重新查詢'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => Get.back(result: true),
                  icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                  label: const Text('重新掃描'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildResultBody(QrResolveResponseModel resolved) {
    final w = resolved.detail.worker;
    final qual = w.qualification;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Prominent 4-level Qualification Result Banner (Color + Icon + Text + Reasons)
        _buildQualificationBanner(qual, resolved.queriedAtTaipei),
        const SizedBox(height: 12),

        // 2. Manual Confirmation Check-In / Check-Out Card (Never auto-checks-in!)
        _buildManualActionCard(resolved),
        const SizedBox(height: 12),

        // 3. Worker Identity, Contractor, Trade, Zone & Authorization Status
        SectionCard(
          title: '人員識別與工區授權資訊',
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
              _row('姓名與編號', '${w.name}（${w.workerCode}）'),
              _row('所屬承攬商', w.contractorName),
              _row('工種與工區', '${w.trade} · ${w.assignedZoneName}'),
              _row(
                '工區授權狀態',
                w.zoneAuthorizationLabel,
                valueColor: w.zoneAuthorized
                    ? AppColors.success
                    : AppColors.danger,
              ),
              _row(
                '目前進出場狀態',
                w.isCurrentlyOnSite
                    ? '${w.presenceBadgeLabel}（${w.displayZoneName}，進場 ${formatTaipeiDateTime(w.latestCheckInAt)}）'
                    : w.attendanceStatus == WorkerPresenceStatus.checkedOut
                    ? '今日已離場（離場 ${formatTaipeiDateTime(w.latestCheckOutAt)}）'
                    : '今日尚未進場',
              ),
              _row(
                '資料查詢時間',
                '${formatTaipeiDateTime(resolved.queriedAtTaipei)}（Asia/Taipei）',
              ),
              if (w.qrPayload.isNotEmpty) _row('識別條碼版本', w.qrPayload),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 4. 教育訓練紀錄
        Card(
          clipBehavior: Clip.antiAlias,
          child: ExpansionTile(
            initiallyExpanded: true,
            leading: const Icon(Icons.school_outlined, color: AppColors.info),
            title: Text(
              '教育訓練紀錄（${resolved.detail.trainings.length} 筆）',
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            children: resolved.detail.trainings.isEmpty
                ? const [
                    Padding(
                      padding: EdgeInsets.all(8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '尚無教育訓練紀錄（資料不足）。',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                    ),
                  ]
                : resolved.detail.trainings.map((tr) {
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
                                  tr.courseName,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '完成：${tr.completedDate} · ${tr.hours} 小時${tr.expiresAt != null ? " · 效期 ${tr.expiresAt}" : ""}',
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
                            label: tr.statusLabel,
                            tone: tr.statusTone,
                            compact: true,
                          ),
                        ],
                      ),
                    );
                  }).toList(),
          ),
        ),
        const SizedBox(height: 12),

        // 5. 作業證照及有效期限
        Card(
          clipBehavior: Clip.antiAlias,
          child: ExpansionTile(
            initiallyExpanded: true,
            leading: const Icon(
              Icons.verified_outlined,
              color: AppColors.warning,
            ),
            title: Text(
              '作業證照及有效期限（${resolved.detail.certificates.length} 張）',
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            children: resolved.detail.certificates.isEmpty
                ? const [
                    Padding(
                      padding: EdgeInsets.all(8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '尚無登錄作業證照（不得指派高風險特殊作業）。',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                    ),
                  ]
                : resolved.detail.certificates.map((cert) {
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
                                  '發證：${cert.issuedDate} · 有效期限：${cert.expiryDate ?? "未登錄"}',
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
        const SizedBox(height: 16),

        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => Get.back(result: true),
            icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
            label: const Text('重新掃描下一位人員'),
          ),
        ),
      ],
    );
  }

  Widget _buildQualificationBanner(
    WorkerQualificationEvaluation qual,
    String queriedAtTaipei,
  ) {
    final (
      Color bg,
      Color border,
      Color fg,
      IconData icon,
      String heading,
    ) = switch (qual.badgeColor) {
      QualificationBadgeColor.green => (
        AppColors.successBg,
        AppColors.successBorder,
        AppColors.success,
        Icons.check_circle_rounded,
        '綠燈｜符合示範檢核條件',
      ),
      QualificationBadgeColor.orange => (
        AppColors.warningBg,
        AppColors.warningBorder,
        AppColors.warning,
        Icons.warning_amber_rounded,
        '橘燈｜資格待確認',
      ),
      QualificationBadgeColor.red => (
        AppColors.dangerBg,
        AppColors.dangerBorder,
        AppColors.danger,
        Icons.cancel_rounded,
        '紅燈｜不符合檢核條件',
      ),
      QualificationBadgeColor.gray => (
        const Color(0xFFF1F5F9),
        const Color(0xFF94A3B8),
        const Color(0xFF334155),
        Icons.info_outline_rounded,
        '灰燈｜資料不足',
      ),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: fg, size: 24),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  heading,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: fg,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '詳細狀態：${qual.label}（規則 ${qual.ruleVersion}）',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
          const SizedBox(height: 8),
          ...qual.reasons.map(
            (reason) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '• ',
                    style: TextStyle(fontWeight: FontWeight.w700, color: fg),
                  ),
                  Expanded(
                    child: Text(
                      reason,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textPrimary,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: border),
            ),
            child: Text(
              'Demo 檢核條件不等同正式法定資格，不能據此認定人員可以實際進場施工。查詢時間：${formatTaipeiDateTime(queriedAtTaipei)}',
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildManualActionCard(QrResolveResponseModel resolved) {
    final w = resolved.detail.worker;
    final zones = resolved.zones.isNotEmpty
        ? resolved.zones
        : SiteZoneOption.defaults;
    if (!zones.any((z) => z.id == _selectedZoneId) && zones.isNotEmpty) {
      _selectedZoneId = zones.first.id;
    }

    return SectionCard(
      title: '人工確認進出場操作',
      icon: w.isCurrentlyOnSite ? Icons.logout_rounded : Icons.login_rounded,
      accentColor: w.isCurrentlyOnSite
          ? AppColors.warning
          : resolved.canNormalCheckIn
          ? AppColors.primary
          : AppColors.danger,
      child: Obx(() {
        final busy = _controller.isMutatingAttendance.value;

        if (w.isCurrentlyOnSite) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '該人員目前已在場（${w.displayZoneName}，進場 ${formatTaipeiDateTime(w.latestCheckInAt)}）。為避免重複進場，僅提供人工確認離場操作。',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textPrimary,
                  height: 1.45,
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
                  onPressed: busy ? null : () => _confirmManualCheckOut(w),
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
                  label: Text(busy ? '處理中...' : '人工確認辦理離場'),
                ),
              ),
            ],
          );
        }

        if (!resolved.canNormalCheckIn) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.dangerBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.dangerBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.block_rounded,
                      color: AppColors.danger,
                      size: 18,
                    ),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '資格不足或未通過檢核，不得辦理正常進場',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.danger,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '目前狀態為「${w.qualification.label}」，系統前後端均已鎖定正常進場操作，請先完成文件補件、複訓或主管複核。',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textPrimary,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '掃描僅完成查詢，不會自動進場；請核對人員與工區後再點選「人工確認辦理進場」。',
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _selectedZoneId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: '進場工區',
                isDense: true,
              ),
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
                hintText: '進場查核備註（選填）',
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: busy ? null : () => _confirmManualCheckIn(w),
                icon: busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.verified_user_rounded, size: 18),
                label: Text(busy ? '寫入中...' : '人工確認辦理進場'),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _row(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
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
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

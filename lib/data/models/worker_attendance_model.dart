import '../../core/widgets/status_badge.dart';
import 'contractor_model.dart';

/// Day 4 four-level visual + text qualification classification (never rely on color alone).
enum QualificationBadgeColor {
  green('GREEN', '符合示範檢核條件', BadgeTone.success),
  orange('ORANGE', '資格待確認', BadgeTone.warning),
  red('RED', '不符合檢核條件', BadgeTone.danger),
  gray('GRAY', '資料不足或無法連線', BadgeTone.neutral);

  final String apiValue;
  final String categoryLabel;
  final BadgeTone tone;

  const QualificationBadgeColor(this.apiValue, this.categoryLabel, this.tone);

  static QualificationBadgeColor fromApi(
    String? raw,
    WorkerQualificationStatus fallbackStatus,
  ) {
    switch ((raw ?? '').toUpperCase()) {
      case 'GREEN':
        return QualificationBadgeColor.green;
      case 'ORANGE':
        return QualificationBadgeColor.orange;
      case 'RED':
        return QualificationBadgeColor.red;
      case 'GRAY':
        return QualificationBadgeColor.gray;
      default:
        switch (fallbackStatus) {
          case WorkerQualificationStatus.meetsDemoCriteria:
            return QualificationBadgeColor.green;
          case WorkerQualificationStatus.pendingConfirmation:
            return QualificationBadgeColor.orange;
          case WorkerQualificationStatus.insufficientData:
            return QualificationBadgeColor.gray;
          case WorkerQualificationStatus.certExpired:
          case WorkerQualificationStatus.entryBanned:
            return QualificationBadgeColor.red;
        }
    }
  }
}

/// Five-state configurable Demo qualification status from backend engine.
/// Explicitly non-statutory — never describes internal Demo rules as legal standards.
enum WorkerQualificationStatus {
  meetsDemoCriteria('MEETS_DEMO_CRITERIA', '符合示範檢核條件', BadgeTone.success),
  pendingConfirmation('PENDING_CONFIRMATION', '資格待確認', BadgeTone.warning),
  insufficientData('INSUFFICIENT_DATA', '資料不足', BadgeTone.neutral),
  certExpired('CERT_EXPIRED', '證照已過期', BadgeTone.danger),
  entryBanned('ENTRY_BANNED', '停止進場', BadgeTone.danger);

  final String apiValue;
  final String label;
  final BadgeTone tone;

  const WorkerQualificationStatus(this.apiValue, this.label, this.tone);

  bool get needsAttention =>
      this != WorkerQualificationStatus.meetsDemoCriteria;

  static WorkerQualificationStatus fromApi(String? raw) {
    switch ((raw ?? '').toUpperCase()) {
      case 'MEETS_DEMO_CRITERIA':
        return WorkerQualificationStatus.meetsDemoCriteria;
      case 'PENDING_CONFIRMATION':
        return WorkerQualificationStatus.pendingConfirmation;
      case 'INSUFFICIENT_DATA':
        return WorkerQualificationStatus.insufficientData;
      case 'CERT_EXPIRED':
        return WorkerQualificationStatus.certExpired;
      case 'ENTRY_BANNED':
        return WorkerQualificationStatus.entryBanned;
      default:
        return WorkerQualificationStatus.pendingConfirmation;
    }
  }
}

enum WorkerPresenceStatus {
  onSite('ON_SITE', '在場中', BadgeTone.success),
  checkedOut('CHECKED_OUT', '已離場', BadgeTone.info),
  notCheckedIn('NOT_CHECKED_IN', '未進場', BadgeTone.neutral);

  final String apiValue;
  final String label;
  final BadgeTone tone;

  const WorkerPresenceStatus(this.apiValue, this.label, this.tone);

  static WorkerPresenceStatus fromApi(String? raw) {
    switch ((raw ?? '').toUpperCase()) {
      case 'ON_SITE':
        return WorkerPresenceStatus.onSite;
      case 'CHECKED_OUT':
        return WorkerPresenceStatus.checkedOut;
      default:
        return WorkerPresenceStatus.notCheckedIn;
    }
  }
}

class WorkerQualificationEvaluation {
  final WorkerQualificationStatus status;
  final String label;
  final QualificationBadgeColor badgeColor;
  final bool canDemoCheckIn;
  final bool needsAttention;
  final List<String> reasons;
  final String ruleVersion;
  final String disclaimer;

  const WorkerQualificationEvaluation({
    required this.status,
    required this.label,
    required this.badgeColor,
    required this.canDemoCheckIn,
    required this.needsAttention,
    required this.reasons,
    required this.ruleVersion,
    required this.disclaimer,
  });

  factory WorkerQualificationEvaluation.fromJson(Map<String, dynamic> json) {
    final parsedStatus = WorkerQualificationStatus.fromApi(
      json['status']?.toString(),
    );
    final badgeColor = QualificationBadgeColor.fromApi(
      json['badgeColor']?.toString(),
      parsedStatus,
    );
    final rawReasons = json['reasons'] as List? ?? const [];
    final labelText =
        (json['label'] ?? json['statusLabel'])?.toString().trim() ?? '';
    return WorkerQualificationEvaluation(
      status: parsedStatus,
      label: labelText.isNotEmpty ? labelText : parsedStatus.label,
      badgeColor: badgeColor,
      canDemoCheckIn:
          json['canDemoCheckIn'] == true ||
          (json['canDemoCheckIn'] == null &&
              parsedStatus == WorkerQualificationStatus.meetsDemoCriteria),
      needsAttention:
          json['needsAttention'] == true || parsedStatus.needsAttention,
      reasons: rawReasons.map((e) => e.toString()).toList(),
      ruleVersion: json['ruleVersion']?.toString() ?? 'DEMO-INTERNAL-v1.0',
      disclaimer:
          json['disclaimer']?.toString() ??
          '本檢核結果僅依系統可設定之示範內部管理條件計算，不等同正式法定資格，不能據此認定人員可以實際進場施工。',
    );
  }
}

class WorkerTrainingRecord {
  final String id;
  final String courseName;
  final String courseType;
  final int hours;
  final String completedDate;
  final String? expiresAt;
  final String status;

  const WorkerTrainingRecord({
    required this.id,
    required this.courseName,
    required this.courseType,
    required this.hours,
    required this.completedDate,
    this.expiresAt,
    required this.status,
  });

  String get statusLabel {
    switch (status.toUpperCase()) {
      case 'VALID':
        return '有效（示範）';
      case 'EXPIRING_SOON':
        return '即將到期';
      case 'EXPIRED':
        return '已過期';
      default:
        return status;
    }
  }

  BadgeTone get statusTone {
    switch (status.toUpperCase()) {
      case 'VALID':
        return BadgeTone.success;
      case 'EXPIRING_SOON':
        return BadgeTone.warning;
      case 'EXPIRED':
        return BadgeTone.danger;
      default:
        return BadgeTone.neutral;
    }
  }

  factory WorkerTrainingRecord.fromJson(Map<String, dynamic> json) {
    return WorkerTrainingRecord(
      id: json['id']?.toString() ?? '',
      courseName: json['courseName']?.toString() ?? '',
      courseType: json['courseType']?.toString() ?? '',
      hours: (json['hours'] as num?)?.toInt() ?? 0,
      completedDate: json['completedDate']?.toString() ?? '',
      expiresAt: json['expiresAt']?.toString(),
      status: json['status']?.toString() ?? 'VALID',
    );
  }
}

class WorkerCertificationItem {
  final String id;
  final String certType;
  final String certName;
  final String issuedDate;
  final String? expiryDate;
  final String status;

  const WorkerCertificationItem({
    required this.id,
    required this.certType,
    required this.certName,
    required this.issuedDate,
    this.expiryDate,
    required this.status,
  });

  String get statusLabel {
    switch (status.toUpperCase()) {
      case 'VALID':
        return '有效（示範）';
      case 'EXPIRING_SOON':
        return '即將到期';
      case 'EXPIRED':
        return '已過期';
      case 'MISSING':
        return '缺件／待補';
      default:
        return status;
    }
  }

  BadgeTone get tone {
    switch (status.toUpperCase()) {
      case 'VALID':
        return BadgeTone.success;
      case 'EXPIRING_SOON':
        return BadgeTone.warning;
      case 'EXPIRED':
      case 'MISSING':
        return BadgeTone.danger;
      default:
        return BadgeTone.neutral;
    }
  }

  factory WorkerCertificationItem.fromJson(Map<String, dynamic> json) {
    return WorkerCertificationItem(
      id: json['id']?.toString() ?? '',
      certType: json['certType']?.toString() ?? '',
      certName: json['certName']?.toString() ?? '',
      issuedDate: json['issuedDate']?.toString() ?? '',
      expiryDate: json['expiryDate']?.toString(),
      status: json['status']?.toString() ?? 'VALID',
    );
  }
}

class AttendanceHistoryItem {
  final String id;
  final String zoneId;
  final String zoneName;
  final String checkInAt;
  final String checkInDateTaipei;
  final String? checkOutAt;
  final String status;
  final bool isCrossMidnight;
  final String operatedBy;
  final String note;

  const AttendanceHistoryItem({
    required this.id,
    required this.zoneId,
    required this.zoneName,
    required this.checkInAt,
    required this.checkInDateTaipei,
    this.checkOutAt,
    required this.status,
    required this.isCrossMidnight,
    required this.operatedBy,
    required this.note,
  });

  bool get isOnSite => status.toUpperCase() == 'ON_SITE';

  factory AttendanceHistoryItem.fromJson(Map<String, dynamic> json) {
    return AttendanceHistoryItem(
      id: json['id']?.toString() ?? '',
      zoneId: json['zoneId']?.toString() ?? '',
      zoneName: json['zoneName']?.toString() ?? '',
      checkInAt: json['checkInAt']?.toString() ?? '',
      checkInDateTaipei: json['checkInDateTaipei']?.toString() ?? '',
      checkOutAt: json['checkOutAt']?.toString(),
      status: json['status']?.toString() ?? 'CHECKED_OUT',
      isCrossMidnight: json['isCrossMidnight'] == true,
      operatedBy: json['operatedBy']?.toString() ?? '',
      note: json['note']?.toString() ?? '',
    );
  }
}

class WorkerAttendanceModel {
  final String id;
  final String workerCode;
  final String qrOpaqueId;
  final String qrPayload;
  final String name;
  final String contractorId;
  final String contractorName;
  final String trade;
  final String assignedZoneId;
  final String assignedZoneName;
  final bool zoneAuthorized;
  final String zoneAuthorizationLabel;
  final bool isEntryBanned;
  final String banReason;
  final bool isDemo;
  final WorkerPresenceStatus attendanceStatus;
  final bool isCrossMidnightOnSite;
  final String? activeAttendanceId;
  final String? activeZoneId;
  final String? activeZoneName;
  final String? latestCheckInAt;
  final String? latestCheckOutAt;
  final WorkerQualificationEvaluation qualification;
  final int trainingsCount;
  final int certificatesCount;

  const WorkerAttendanceModel({
    required this.id,
    required this.workerCode,
    this.qrOpaqueId = '',
    this.qrPayload = '',
    required this.name,
    required this.contractorId,
    required this.contractorName,
    required this.trade,
    required this.assignedZoneId,
    required this.assignedZoneName,
    this.zoneAuthorized = false,
    this.zoneAuthorizationLabel = '',
    required this.isEntryBanned,
    required this.banReason,
    this.isDemo = true,
    required this.attendanceStatus,
    required this.isCrossMidnightOnSite,
    this.activeAttendanceId,
    this.activeZoneId,
    this.activeZoneName,
    this.latestCheckInAt,
    this.latestCheckOutAt,
    required this.qualification,
    required this.trainingsCount,
    required this.certificatesCount,
  });

  bool get isCurrentlyOnSite => attendanceStatus == WorkerPresenceStatus.onSite;
  String get displayZoneName =>
      (activeZoneName != null && activeZoneName!.isNotEmpty)
      ? activeZoneName!
      : assignedZoneName;

  String get presenceBadgeLabel {
    if (attendanceStatus == WorkerPresenceStatus.onSite) {
      return isCrossMidnightOnSite ? '跨夜在場' : '在場中';
    }
    return attendanceStatus.label;
  }

  BadgeTone get presenceBadgeTone {
    if (attendanceStatus == WorkerPresenceStatus.onSite) {
      return isCrossMidnightOnSite ? BadgeTone.warning : BadgeTone.success;
    }
    return attendanceStatus.tone;
  }

  factory WorkerAttendanceModel.fromJson(Map<String, dynamic> json) {
    final qualMap = json['qualification'] is Map
        ? Map<String, dynamic>.from(json['qualification'] as Map)
        : <String, dynamic>{};
    final qual = WorkerQualificationEvaluation.fromJson(qualMap);
    final zoneName = json['assignedZoneName']?.toString() ?? '';
    final zoneAuth = json['zoneAuthorized'] == true || qual.canDemoCheckIn;
    final zoneAuthLabel = json['zoneAuthorizationLabel']?.toString() ?? '';

    return WorkerAttendanceModel(
      id: json['id']?.toString() ?? '',
      workerCode: json['workerCode']?.toString() ?? '',
      qrOpaqueId: json['qrOpaqueId']?.toString() ?? '',
      qrPayload: json['qrPayload']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      contractorId: json['contractorId']?.toString() ?? '',
      contractorName: json['contractorName']?.toString() ?? '',
      trade: json['trade']?.toString() ?? '',
      assignedZoneId: json['assignedZoneId']?.toString() ?? '',
      assignedZoneName: zoneName,
      zoneAuthorized: zoneAuth,
      zoneAuthorizationLabel: zoneAuthLabel.isNotEmpty
          ? zoneAuthLabel
          : (zoneAuth ? '已授權進入 $zoneName（示範）' : '尚未具備工區正常進場授權'),
      isEntryBanned: json['isEntryBanned'] == true,
      banReason: json['banReason']?.toString() ?? '',
      isDemo: json['isDemo'] != false,
      attendanceStatus: WorkerPresenceStatus.fromApi(
        json['attendanceStatus']?.toString(),
      ),
      isCrossMidnightOnSite: json['isCrossMidnightOnSite'] == true,
      activeAttendanceId: json['activeAttendanceId']?.toString(),
      activeZoneId: json['activeZoneId']?.toString(),
      activeZoneName: json['activeZoneName']?.toString(),
      latestCheckInAt: json['latestCheckInAt']?.toString(),
      latestCheckOutAt: json['latestCheckOutAt']?.toString(),
      qualification: qual,
      trainingsCount: (json['trainingsCount'] as num?)?.toInt() ?? 0,
      certificatesCount: (json['certificatesCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class WorkerDetailModel {
  final WorkerAttendanceModel worker;
  final List<WorkerTrainingRecord> trainings;
  final List<WorkerCertificationItem> certificates;
  final List<AttendanceHistoryItem> attendanceHistory;

  const WorkerDetailModel({
    required this.worker,
    required this.trainings,
    required this.certificates,
    required this.attendanceHistory,
  });

  factory WorkerDetailModel.fromJson(Map<String, dynamic> json) {
    final workerMap = json['worker'] is Map
        ? Map<String, dynamic>.from(json['worker'] as Map)
        : <String, dynamic>{};
    final rawTrainings = json['trainings'] as List? ?? const [];
    final rawCerts = json['certificates'] as List? ?? const [];
    final rawHistory = json['attendanceHistory'] as List? ?? const [];

    return WorkerDetailModel(
      worker: WorkerAttendanceModel.fromJson(workerMap),
      trainings: rawTrainings
          .whereType<Map>()
          .map(
            (e) => WorkerTrainingRecord.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
      certificates: rawCerts
          .whereType<Map>()
          .map(
            (e) =>
                WorkerCertificationItem.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
      attendanceHistory: rawHistory
          .whereType<Map>()
          .map(
            (e) => AttendanceHistoryItem.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
    );
  }
}

class QrResolveResponseModel {
  final String source;
  final String queriedAtTaipei;
  final bool canNormalCheckIn;
  final List<SiteZoneOption> zones;
  final WorkerDetailModel detail;

  const QrResolveResponseModel({
    required this.source,
    required this.queriedAtTaipei,
    required this.canNormalCheckIn,
    required this.zones,
    required this.detail,
  });

  factory QrResolveResponseModel.fromJson(Map<String, dynamic> json) {
    final rawZones = json['zones'] as List? ?? const [];
    final detail = WorkerDetailModel.fromJson(json);
    return QrResolveResponseModel(
      source: json['source']?.toString() ?? 'QR_SCAN',
      queriedAtTaipei: json['queriedAtTaipei']?.toString() ?? '',
      canNormalCheckIn:
          json['canNormalCheckIn'] == true &&
          detail.worker.qualification.canDemoCheckIn,
      zones: rawZones.isEmpty
          ? SiteZoneOption.defaults
          : rawZones
                .whereType<Map>()
                .map(
                  (e) => SiteZoneOption.fromJson(Map<String, dynamic>.from(e)),
                )
                .toList(),
      detail: detail,
    );
  }
}

class AttendanceSummaryModel {
  final String dateTaipei;
  final String serverTimeTaipei;
  final String timezone;
  final int totalWorkers;
  final int todayCheckedInCount;
  final int currentlyOnSiteCount;
  final int crossMidnightOnSiteCount;
  final int qualificationPendingCount;
  final String ruleVersion;
  final bool isDemo;

  const AttendanceSummaryModel({
    required this.dateTaipei,
    required this.serverTimeTaipei,
    required this.timezone,
    required this.totalWorkers,
    required this.todayCheckedInCount,
    required this.currentlyOnSiteCount,
    required this.crossMidnightOnSiteCount,
    required this.qualificationPendingCount,
    required this.ruleVersion,
    this.isDemo = true,
  });

  factory AttendanceSummaryModel.fromJson(Map<String, dynamic> json) {
    return AttendanceSummaryModel(
      dateTaipei: json['dateTaipei']?.toString() ?? '',
      serverTimeTaipei: json['serverTimeTaipei']?.toString() ?? '',
      timezone: json['timezone']?.toString() ?? 'Asia/Taipei',
      totalWorkers: (json['totalWorkers'] as num?)?.toInt() ?? 0,
      todayCheckedInCount: (json['todayCheckedInCount'] as num?)?.toInt() ?? 0,
      currentlyOnSiteCount:
          (json['currentlyOnSiteCount'] as num?)?.toInt() ?? 0,
      crossMidnightOnSiteCount:
          (json['crossMidnightOnSiteCount'] as num?)?.toInt() ?? 0,
      qualificationPendingCount:
          (json['qualificationPendingCount'] as num?)?.toInt() ?? 0,
      ruleVersion: json['ruleVersion']?.toString() ?? 'DEMO-INTERNAL-v1.0',
      isDemo: json['isDemo'] != false,
    );
  }
}

class PaginatedWorkersResponse {
  final int total;
  final int page;
  final int pageSize;
  final int totalPages;
  final String dateTaipei;
  final List<SiteZoneOption> zones;
  final List<WorkerAttendanceModel> workers;

  const PaginatedWorkersResponse({
    required this.total,
    required this.page,
    required this.pageSize,
    required this.totalPages,
    required this.dateTaipei,
    required this.zones,
    required this.workers,
  });

  bool get hasMore => page < totalPages;
}

class AttendanceMutationResult {
  final bool deduplicated;
  final AttendanceHistoryItem record;
  final AttendanceSummaryModel summary;
  final String notice;

  const AttendanceMutationResult({
    required this.deduplicated,
    required this.record,
    required this.summary,
    required this.notice,
  });
}

/// Formats backend Asia/Taipei ISO strings (e.g. `2026-12-29T08:15:00+08:00`)
/// into readable `YYYY-MM-DD HH:mm` without unintended device-timezone drift.
String formatTaipeiDateTime(String? iso) {
  if (iso == null || iso.trim().isEmpty) return '—';
  final cleaned = iso
      .trim()
      .replaceFirst('T', ' ')
      .replaceFirst(RegExp(r'(\+08:00|Z)$'), '');
  if (cleaned.length >= 16) return cleaned.substring(0, 16);
  return cleaned;
}

/// Formats backend Asia/Taipei ISO strings into compact `MM/DD HH:mm`.
String formatTaipeiShort(String? iso) {
  final full = formatTaipeiDateTime(iso);
  if (full.length >= 16) {
    return '${full.substring(5, 10).replaceAll('-', '/')} ${full.substring(11, 16)}';
  }
  return full;
}

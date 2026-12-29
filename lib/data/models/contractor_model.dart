import '../../core/widgets/status_badge.dart';
import 'worker_attendance_model.dart';

class SiteZoneOption {
  final String id;
  final String name;

  const SiteZoneOption({required this.id, required this.name});

  factory SiteZoneOption.fromJson(Map<String, dynamic> json) {
    return SiteZoneOption(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
    );
  }

  static const List<SiteZoneOption> defaults = [
    SiteZoneOption(id: 'ZONE-A', name: 'A區 鋼構主體'),
    SiteZoneOption(id: 'ZONE-B', name: 'B區 地下室開挖'),
    SiteZoneOption(id: 'ZONE-C', name: 'C區 機電管道間'),
    SiteZoneOption(id: 'ZONE-D', name: 'D區 屋頂與吊運區'),
  ];
}

enum ContractorSafetyStatus {
  normal('NORMAL', '管理正常', BadgeTone.success),
  caution('CAUTION', '需加強注意', BadgeTone.warning),
  alert('ALERT', '高風險警示', BadgeTone.danger);

  final String apiValue;
  final String label;
  final BadgeTone tone;
  const ContractorSafetyStatus(this.apiValue, this.label, this.tone);

  static ContractorSafetyStatus fromApi(String? raw) {
    switch ((raw ?? '').toUpperCase()) {
      case 'ALERT':
        return ContractorSafetyStatus.alert;
      case 'CAUTION':
        return ContractorSafetyStatus.caution;
      default:
        return ContractorSafetyStatus.normal;
    }
  }
}

class ContractorDefectSummary {
  final String code;
  final String title;
  final String severity;
  final String status;
  final String dueDate;

  const ContractorDefectSummary({
    required this.code,
    required this.title,
    required this.severity,
    required this.status,
    required this.dueDate,
  });

  factory ContractorDefectSummary.fromJson(Map<String, dynamic> json) {
    return ContractorDefectSummary(
      code: json['code']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      severity: json['severity']?.toString() ?? '中風險',
      status: json['status']?.toString() ?? '待改善',
      dueDate: json['dueDate']?.toString() ?? '',
    );
  }
}

class ContractorAssignmentItem {
  final String id;
  final String projectId;
  final String projectName;
  final String zoneId;
  final String zoneName;
  final String workScope;
  final String status;

  const ContractorAssignmentItem({
    required this.id,
    required this.projectId,
    required this.projectName,
    required this.zoneId,
    required this.zoneName,
    required this.workScope,
    required this.status,
  });

  factory ContractorAssignmentItem.fromJson(Map<String, dynamic> json) {
    return ContractorAssignmentItem(
      id: json['id']?.toString() ?? '',
      projectId: json['projectId']?.toString() ?? '',
      projectName: json['projectName']?.toString() ?? '',
      zoneId: json['zoneId']?.toString() ?? '',
      zoneName: json['zoneName']?.toString() ?? '',
      workScope: json['workScope']?.toString() ?? '',
      status: json['status']?.toString() ?? 'ACTIVE',
    );
  }
}

class ContractorQualificationSummary {
  final int totalWorkers;
  final int meetsDemoCriteria;
  final int pendingOrInsufficient;
  final int certExpired;
  final int entryBanned;
  final String ruleVersion;

  const ContractorQualificationSummary({
    required this.totalWorkers,
    required this.meetsDemoCriteria,
    required this.pendingOrInsufficient,
    required this.certExpired,
    required this.entryBanned,
    required this.ruleVersion,
  });

  factory ContractorQualificationSummary.fromJson(Map<String, dynamic> json) {
    return ContractorQualificationSummary(
      totalWorkers: (json['totalWorkers'] as num?)?.toInt() ?? 0,
      meetsDemoCriteria: (json['meetsDemoCriteria'] as num?)?.toInt() ?? 0,
      pendingOrInsufficient:
          (json['pendingOrInsufficient'] as num?)?.toInt() ?? 0,
      certExpired: (json['certExpired'] as num?)?.toInt() ?? 0,
      entryBanned: (json['entryBanned'] as num?)?.toInt() ?? 0,
      ruleVersion: json['ruleVersion']?.toString() ?? 'DEMO-INTERNAL-v1.0',
    );
  }
}

class ContractorRelatedPhotoItem {
  final String id;
  final String photoCode;
  final String title;
  final String category;
  final String zoneName;
  final String capturedAt;
  final bool isDemo;

  const ContractorRelatedPhotoItem({
    required this.id,
    required this.photoCode,
    required this.title,
    required this.category,
    required this.zoneName,
    required this.capturedAt,
    required this.isDemo,
  });

  factory ContractorRelatedPhotoItem.fromJson(Map<String, dynamic> json) {
    return ContractorRelatedPhotoItem(
      id: json['id']?.toString() ?? '',
      photoCode: json['photoCode']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      zoneName: json['zoneName']?.toString() ?? '',
      capturedAt: json['capturedAt']?.toString() ?? '',
      isDemo: json['isDemo'] != false,
    );
  }
}

class ContractorModel {
  final String id;
  final String code;
  final String companyName;
  final String engineeringCategory;
  final String scopeOfWork;
  final String primaryZoneId;
  final String primaryZoneName;
  final String contactPerson;
  final String contactOfficeExt;
  final String safetyOfficerName;
  final String contractPeriod;
  final ContractorSafetyStatus safetyStatus;
  final int pendingDefectCount;
  final int closedDefectCount;
  final int totalWorkersCount;
  final int todayAttendanceCount;
  final int currentlyOnSiteCount;
  final bool isDemo;

  const ContractorModel({
    required this.id,
    required this.code,
    required this.companyName,
    required this.engineeringCategory,
    required this.scopeOfWork,
    required this.primaryZoneId,
    required this.primaryZoneName,
    required this.contactPerson,
    required this.contactOfficeExt,
    required this.safetyOfficerName,
    required this.contractPeriod,
    required this.safetyStatus,
    required this.pendingDefectCount,
    required this.closedDefectCount,
    required this.totalWorkersCount,
    required this.todayAttendanceCount,
    required this.currentlyOnSiteCount,
    this.isDemo = true,
  });

  String get workZone => primaryZoneName;

  factory ContractorModel.fromJson(Map<String, dynamic> json) {
    return ContractorModel(
      id: json['id']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      companyName: json['companyName']?.toString() ?? '',
      engineeringCategory: json['engineeringCategory']?.toString() ?? '',
      scopeOfWork: json['scopeOfWork']?.toString() ?? '',
      primaryZoneId: json['primaryZoneId']?.toString() ?? '',
      primaryZoneName: json['primaryZoneName']?.toString() ?? '',
      contactPerson: json['contactPerson']?.toString() ?? '',
      contactOfficeExt: json['contactOfficeExt']?.toString() ?? '',
      safetyOfficerName: json['safetyOfficerName']?.toString() ?? '',
      contractPeriod: json['contractPeriod']?.toString() ?? '',
      safetyStatus: ContractorSafetyStatus.fromApi(
        json['safetyStatus']?.toString(),
      ),
      pendingDefectCount: (json['pendingDefectCount'] as num?)?.toInt() ?? 0,
      closedDefectCount: (json['closedDefectCount'] as num?)?.toInt() ?? 0,
      totalWorkersCount: (json['totalWorkersCount'] as num?)?.toInt() ?? 0,
      todayAttendanceCount:
          (json['todayAttendanceCount'] as num?)?.toInt() ?? 0,
      currentlyOnSiteCount:
          (json['currentlyOnSiteCount'] as num?)?.toInt() ?? 0,
      isDemo: json['isDemo'] != false,
    );
  }
}

class ContractorDetailModel {
  final ContractorModel contractor;
  final List<ContractorAssignmentItem> assignments;
  final ContractorQualificationSummary qualificationSummary;
  final List<ContractorDefectSummary> defects;
  final List<ContractorRelatedPhotoItem> relatedPhotos;
  final List<WorkerAttendanceModel> workers;

  const ContractorDetailModel({
    required this.contractor,
    required this.assignments,
    required this.qualificationSummary,
    required this.defects,
    required this.relatedPhotos,
    required this.workers,
  });

  factory ContractorDetailModel.fromJson(Map<String, dynamic> json) {
    final contractor = ContractorModel.fromJson(json);
    final rawAssignments = json['assignments'] as List? ?? const [];
    final rawDefects = json['defects'] as List? ?? const [];
    final rawPhotos = json['relatedPhotos'] as List? ?? const [];
    final rawWorkers = json['workers'] as List? ?? const [];
    final qualJson = json['qualificationSummary'] is Map
        ? Map<String, dynamic>.from(json['qualificationSummary'] as Map)
        : <String, dynamic>{};

    return ContractorDetailModel(
      contractor: contractor,
      assignments: rawAssignments
          .whereType<Map>()
          .map(
            (e) =>
                ContractorAssignmentItem.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
      qualificationSummary: ContractorQualificationSummary.fromJson(qualJson),
      defects: rawDefects
          .whereType<Map>()
          .map(
            (e) =>
                ContractorDefectSummary.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
      relatedPhotos: rawPhotos
          .whereType<Map>()
          .map(
            (e) => ContractorRelatedPhotoItem.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList(),
      workers: rawWorkers
          .whereType<Map>()
          .map(
            (e) => WorkerAttendanceModel.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
    );
  }
}

class PaginatedContractorsResponse {
  final int total;
  final int page;
  final int pageSize;
  final int totalPages;
  final String dateTaipei;
  final List<SiteZoneOption> zones;
  final List<ContractorModel> contractors;

  const PaginatedContractorsResponse({
    required this.total,
    required this.page,
    required this.pageSize,
    required this.totalPages,
    required this.dateTaipei,
    required this.zones,
    required this.contractors,
  });

  bool get hasMore => page < totalPages;
}

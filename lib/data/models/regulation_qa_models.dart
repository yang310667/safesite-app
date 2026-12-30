import 'dart:convert';
import '../../core/widgets/status_badge.dart';

enum RegulationQueryMode {
  current('current', '現行法規'),
  upcoming('upcoming', '2027 新制'),
  compare('compare', '新舊比較'),
  asOfDate('as_of_date', '指定日期');

  final String apiValue;
  final String label;

  const RegulationQueryMode(this.apiValue, this.label);

  static RegulationQueryMode fromApiValue(String? value) {
    return RegulationQueryMode.values.firstWhere(
      (e) => e.apiValue == value,
      orElse: () => RegulationQueryMode.current,
    );
  }
}

class WorkerHealthStatus {
  final bool isHealthy;
  final String service;
  final String environment;
  final bool llmConfigured;
  final int regulationsCount;
  final int verifiedRequirementsCount;
  final int professionalKnowledgeCount;
  final int professionalKnowledgeVerifiedCount;
  final bool knowledgeBaseSeparated;
  final String? timestamp;

  const WorkerHealthStatus({
    required this.isHealthy,
    required this.service,
    required this.environment,
    required this.llmConfigured,
    required this.regulationsCount,
    required this.verifiedRequirementsCount,
    this.professionalKnowledgeCount = 0,
    this.professionalKnowledgeVerifiedCount = 0,
    this.knowledgeBaseSeparated = false,
    this.timestamp,
  });

  factory WorkerHealthStatus.fromJson(Map<String, dynamic> json) {
    return WorkerHealthStatus(
      isHealthy: (json['status']?.toString().toLowerCase() ?? '') == 'ok',
      service: json['service']?.toString() ?? 'safesite-regulation-worker',
      environment: json['environment']?.toString() ?? '',
      llmConfigured: json['llmConfigured'] == true,
      regulationsCount: (json['regulationsCount'] as num?)?.toInt() ?? 0,
      verifiedRequirementsCount:
          (json['verifiedRequirementsCount'] as num?)?.toInt() ?? 0,
      professionalKnowledgeCount:
          (json['professionalKnowledgeCount'] as num?)?.toInt() ?? 0,
      professionalKnowledgeVerifiedCount:
          (json['professionalKnowledgeVerifiedCount'] as num?)?.toInt() ?? 0,
      knowledgeBaseSeparated: json['knowledgeBaseSeparated'] == true,
      timestamp: json['timestamp']?.toString(),
    );
  }
}

class ProfessionalKnowledgeEntry {
  final String id;
  final String category;
  final String zhName;
  final String enName;
  final List<String> abbreviations;
  final List<String> synonyms;
  final String definition;
  final String siteApplication;
  final List<String> managementKeyPoints;
  final String referenceSource;
  final String referenceVersion;
  final String referenceUrl;
  final String dataType;
  final String dataTypeLabel;
  final String reviewStatus;
  final String reviewStatusLabel;
  final String sourceCheckStatus;
  final String sourceCheckNote;
  final String relatedLawNote;
  final String? reviewedBy;
  final String? reviewedAt;

  const ProfessionalKnowledgeEntry({
    required this.id,
    required this.category,
    required this.zhName,
    required this.enName,
    required this.abbreviations,
    required this.synonyms,
    required this.definition,
    required this.siteApplication,
    required this.managementKeyPoints,
    required this.referenceSource,
    required this.referenceVersion,
    required this.referenceUrl,
    required this.dataType,
    required this.dataTypeLabel,
    required this.reviewStatus,
    required this.reviewStatusLabel,
    required this.sourceCheckStatus,
    required this.sourceCheckNote,
    required this.relatedLawNote,
    this.reviewedBy,
    this.reviewedAt,
  });

  bool get isHumanVerified => reviewStatus == 'HUMAN_VERIFIED';

  factory ProfessionalKnowledgeEntry.fromJson(Map<String, dynamic> json) {
    List<String> strList(dynamic raw) {
      if (raw is! List) return const [];
      return raw
          .map((e) => e?.toString() ?? '')
          .where((s) => s.trim().isNotEmpty)
          .toList();
    }

    return ProfessionalKnowledgeEntry(
      id: json['id']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      zhName: json['zhName']?.toString() ?? '',
      enName: json['enName']?.toString() ?? '',
      abbreviations: strList(json['abbreviations']),
      synonyms: strList(json['synonyms']),
      definition: json['definition']?.toString() ?? '',
      siteApplication: json['siteApplication']?.toString() ?? '',
      managementKeyPoints: strList(json['managementKeyPoints']),
      referenceSource: json['referenceSource']?.toString() ?? '',
      referenceVersion: json['referenceVersion']?.toString() ?? '',
      referenceUrl: json['referenceUrl']?.toString() ?? '',
      dataType: json['dataType']?.toString() ?? 'PROFESSIONAL_TERMINOLOGY',
      dataTypeLabel: json['dataTypeLabel']?.toString() ?? '專業術語',
      reviewStatus: json['reviewStatus']?.toString() ?? 'PENDING_HUMAN_REVIEW',
      reviewStatusLabel: json['reviewStatusLabel']?.toString() ?? '來源已核對・待人工審核',
      sourceCheckStatus:
          json['sourceCheckStatus']?.toString() ?? 'SOURCE_CHECKED',
      sourceCheckNote: json['sourceCheckNote']?.toString() ?? '',
      relatedLawNote: json['relatedLawNote']?.toString() ?? '',
      reviewedBy: json['reviewedBy']?.toString(),
      reviewedAt: json['reviewedAt']?.toString(),
    );
  }
}

class ProfessionalKnowledgeListResponse {
  final int total;
  final List<String> categories;
  final String governanceNotice;
  final int pendingHumanReviewCount;
  final int humanVerifiedCount;
  final List<ProfessionalKnowledgeEntry> items;

  const ProfessionalKnowledgeListResponse({
    required this.total,
    required this.categories,
    required this.governanceNotice,
    required this.pendingHumanReviewCount,
    required this.humanVerifiedCount,
    required this.items,
  });

  factory ProfessionalKnowledgeListResponse.fromJson(
    Map<String, dynamic> json,
  ) {
    final rawItems = json['items'];
    final items = rawItems is List
        ? rawItems
              .whereType<Map>()
              .map(
                (e) => ProfessionalKnowledgeEntry.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList()
        : const <ProfessionalKnowledgeEntry>[];
    final rawCats = json['categories'];
    final categories = rawCats is List
        ? rawCats.map((e) => e.toString()).where((s) => s.isNotEmpty).toList()
        : const <String>[];
    final summary = json['reviewSummary'] is Map
        ? Map<String, dynamic>.from(json['reviewSummary'] as Map)
        : const <String, dynamic>{};

    return ProfessionalKnowledgeListResponse(
      total: (json['total'] as num?)?.toInt() ?? items.length,
      categories: categories,
      governanceNotice:
          json['governanceNotice']?.toString() ??
          '本知識庫與國家法規知識庫獨立管理，內容屬工安專業術語與管理方法參考，非國家強制法條。',
      pendingHumanReviewCount:
          (summary['PENDING_HUMAN_REVIEW'] as num?)?.toInt() ?? 0,
      humanVerifiedCount: (summary['HUMAN_VERIFIED'] as num?)?.toInt() ?? 0,
      items: items,
    );
  }
}

class KeyRequirementItem {
  final String id;
  final String requirementItem;
  final String workType;
  final String equipmentType;
  final String operatorSymbol;
  final String operatorLabel;
  final num? numericValue;
  final num? numericValueMax;
  final String unit;
  final String formattedValue;
  final String applicableConditions;
  final String exceptions;
  final String regulationName;
  final String pcode;
  final String articleNo;
  final String paragraphRef;
  final String verbatimExcerpt;
  final String officialUrl;
  final String verificationTierLabel;

  const KeyRequirementItem({
    required this.id,
    required this.requirementItem,
    required this.workType,
    required this.equipmentType,
    required this.operatorSymbol,
    required this.operatorLabel,
    this.numericValue,
    this.numericValueMax,
    required this.unit,
    required this.formattedValue,
    required this.applicableConditions,
    required this.exceptions,
    required this.regulationName,
    required this.pcode,
    required this.articleNo,
    required this.paragraphRef,
    required this.verbatimExcerpt,
    required this.officialUrl,
    required this.verificationTierLabel,
  });

  factory KeyRequirementItem.fromJson(Map<String, dynamic> json) {
    return KeyRequirementItem(
      id: json['id']?.toString() ?? '',
      requirementItem: json['requirementItem']?.toString() ?? '',
      workType: json['workType']?.toString() ?? '',
      equipmentType: json['equipmentType']?.toString() ?? '',
      operatorSymbol: json['operator']?.toString() ?? '',
      operatorLabel: json['operatorLabel']?.toString() ?? '',
      numericValue: json['numericValue'] as num?,
      numericValueMax: json['numericValueMax'] as num?,
      unit: json['unit']?.toString() ?? '',
      formattedValue: json['formattedValue']?.toString() ?? '',
      applicableConditions: json['applicableConditions']?.toString() ?? '',
      exceptions: json['exceptions']?.toString() ?? '',
      regulationName: json['regulationName']?.toString() ?? '',
      pcode: json['pcode']?.toString() ?? '',
      articleNo: json['articleNo']?.toString() ?? '',
      paragraphRef: json['paragraphRef']?.toString() ?? '',
      verbatimExcerpt: json['verbatimExcerpt']?.toString() ?? '',
      officialUrl: json['officialUrl']?.toString() ?? '',
      verificationTierLabel: json['verificationTierLabel']?.toString() ?? '',
    );
  }
}

class RegulationCitation {
  final String articleId;
  final String pcode;
  final String regulationName;
  final String chapter;
  final String articleNo;
  final String fullText;
  final String officialUrl;
  final String? modifiedDate;
  final String? effectiveDate;
  final String? articleEffectiveDate;
  final String articleEffectiveNote;
  final String articleStatus;
  final String effectiveStatus;
  final String sourceType;

  const RegulationCitation({
    required this.articleId,
    required this.pcode,
    required this.regulationName,
    required this.chapter,
    required this.articleNo,
    required this.fullText,
    required this.officialUrl,
    this.modifiedDate,
    this.effectiveDate,
    this.articleEffectiveDate,
    required this.articleEffectiveNote,
    required this.articleStatus,
    required this.effectiveStatus,
    required this.sourceType,
  });

  factory RegulationCitation.fromJson(Map<String, dynamic> json) {
    return RegulationCitation(
      articleId: json['articleId']?.toString() ?? '',
      pcode: json['pcode']?.toString() ?? '',
      regulationName: json['regulationName']?.toString() ?? '',
      chapter: json['chapter']?.toString() ?? '',
      articleNo: json['articleNo']?.toString() ?? '',
      fullText: json['fullText']?.toString() ?? '',
      officialUrl: json['officialUrl']?.toString() ?? '',
      modifiedDate: json['modifiedDate']?.toString(),
      effectiveDate: json['effectiveDate']?.toString(),
      articleEffectiveDate: json['articleEffectiveDate']?.toString(),
      articleEffectiveNote: json['articleEffectiveNote']?.toString() ?? '',
      articleStatus: json['articleStatus']?.toString() ?? '',
      effectiveStatus: json['effectiveStatus']?.toString() ?? '',
      sourceType: json['sourceType']?.toString() ?? '',
    );
  }

  String get displayEffectiveStatus {
    final art = articleStatus.toLowerCase();
    final eff = effectiveStatus.toUpperCase();
    if (art == 'pending' || eff == 'NOT_YET_EFFECTIVE') {
      return '尚未生效';
    }
    if (art == 'repealed' ||
        art == 'deleted' ||
        eff == 'ABOLISHED' ||
        eff == 'DELETED') {
      return '已刪除條文';
    }
    if (art == 'historical' || eff == 'HISTORICAL') {
      return '歷史版本';
    }
    if (art == 'active' || eff == 'EFFECTIVE') {
      return '現行有效';
    }
    return '待確認';
  }

  BadgeTone get statusBadgeTone {
    switch (displayEffectiveStatus) {
      case '現行有效':
        return BadgeTone.success;
      case '尚未生效':
        return BadgeTone.warning;
      case '歷史版本':
        return BadgeTone.info;
      case '已刪除條文':
        return BadgeTone.danger;
      default:
        return BadgeTone.neutral;
    }
  }

  String get versionSummary {
    final parts = <String>[];
    if (modifiedDate != null && modifiedDate!.isNotEmpty) {
      parts.add('修正日 $modifiedDate');
    }
    final eff = articleEffectiveDate ?? effectiveDate;
    if (eff != null && eff.isNotEmpty) {
      parts.add('施行日 $eff');
    }
    if (pcode.isNotEmpty) {
      parts.add('代號 $pcode');
    }
    return parts.isEmpty ? '依全國法規資料庫同步版本' : parts.join(' · ');
  }
}

class TextHighlightSpan {
  final String articleId;
  final String text;
  final String type;
  final String reason;
  final int startOffset;
  final int endOffset;

  const TextHighlightSpan({
    required this.articleId,
    required this.text,
    required this.type,
    required this.reason,
    required this.startOffset,
    required this.endOffset,
  });

  factory TextHighlightSpan.fromJson(Map<String, dynamic> json) {
    return TextHighlightSpan(
      articleId: json['articleId']?.toString() ?? '',
      text: json['text']?.toString() ?? '',
      type: json['type']?.toString() ?? 'keyword',
      reason: json['reason']?.toString() ?? '',
      startOffset: (json['startOffset'] as num?)?.toInt() ?? -1,
      endOffset: (json['endOffset'] as num?)?.toInt() ?? -1,
    );
  }
}

class RegulationAttachment {
  final String id;
  final String pcode;
  final String articleNo;
  final String title;
  final String officialUrl;
  final String? effectiveDate;
  final String parseStatus;
  final String parseNote;

  const RegulationAttachment({
    required this.id,
    required this.pcode,
    required this.articleNo,
    required this.title,
    required this.officialUrl,
    this.effectiveDate,
    required this.parseStatus,
    required this.parseNote,
  });

  factory RegulationAttachment.fromJson(Map<String, dynamic> json) {
    return RegulationAttachment(
      id: json['id']?.toString() ?? '',
      pcode: json['pcode']?.toString() ?? '',
      articleNo: json['articleNo']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      officialUrl: json['officialUrl']?.toString() ?? '',
      effectiveDate: json['effectiveDate']?.toString(),
      parseStatus: json['parseStatus']?.toString() ?? '',
      parseNote: json['parseNote']?.toString() ?? '',
    );
  }
}

class QaIntentAnalysis {
  final String workType;
  final String topic;
  final String? targetObject;
  final String queryPurpose;
  final bool numericRequired;
  final String? numericDimension;
  final List<String> expectedUnits;
  final List<String> applicableConditions;

  const QaIntentAnalysis({
    required this.workType,
    required this.topic,
    this.targetObject,
    required this.queryPurpose,
    required this.numericRequired,
    this.numericDimension,
    required this.expectedUnits,
    required this.applicableConditions,
  });

  factory QaIntentAnalysis.fromJson(Map<String, dynamic> json) {
    List<String> strList(dynamic raw) {
      if (raw is! List) return const [];
      return raw
          .map((e) => e?.toString() ?? '')
          .where((s) => s.trim().isNotEmpty)
          .toList();
    }

    return QaIntentAnalysis(
      workType: json['workType']?.toString() ?? '',
      topic: json['topic']?.toString() ?? '',
      targetObject: json['targetObject']?.toString(),
      queryPurpose: json['queryPurpose']?.toString() ?? '',
      numericRequired: json['numericRequired'] == true,
      numericDimension: json['numericDimension']?.toString(),
      expectedUnits: strList(json['expectedUnits']),
      applicableConditions: strList(json['applicableConditions']),
    );
  }
}

class NoDirectRuleGuidance {
  final String missingDetail;
  final String relatedRegulationNote;
  final String ownerSpecNote;
  final String generalSafetyAdvice;
  final String clarificationPrompt;

  const NoDirectRuleGuidance({
    required this.missingDetail,
    required this.relatedRegulationNote,
    required this.ownerSpecNote,
    required this.generalSafetyAdvice,
    required this.clarificationPrompt,
  });

  factory NoDirectRuleGuidance.fromJson(Map<String, dynamic> json) {
    return NoDirectRuleGuidance(
      missingDetail: json['missingDetail']?.toString() ?? '',
      relatedRegulationNote: json['relatedRegulationNote']?.toString() ?? '',
      ownerSpecNote: json['ownerSpecNote']?.toString() ?? '',
      generalSafetyAdvice: json['generalSafetyAdvice']?.toString() ?? '',
      clarificationPrompt: json['clarificationPrompt']?.toString() ?? '',
    );
  }
}

class RegulationQueryResponse {
  final String status;
  final String answer;
  final String answerMode;
  final String llmStatus;
  final String directMatchStatus;
  final String knowledgeSourceType;
  final String knowledgeSourceLabel;
  final String legalVsAdvisoryNotice;
  final String? ownerStandardStatus;
  final QaIntentAnalysis? intentAnalysis;
  final NoDirectRuleGuidance? noDirectRuleGuidance;
  final List<ProfessionalKnowledgeEntry> professionalKnowledgeEntries;
  final List<KeyRequirementItem> keyRequirements;
  final List<String> applicableConditions;
  final List<String> exceptions;
  final List<String> safetyNotes;
  final List<RegulationCitation> citations;
  final List<TextHighlightSpan> highlights;
  final List<RegulationAttachment> attachments;
  final List<String> clarificationOptions;
  final String verificationStatus;
  final List<String> verificationNotes;
  final String? queryLogId;
  final String? knowledgeBaseVersion;
  final String? lastSyncedAt;
  final String? asOfDate;
  final String? queryMode;
  final int? responseTime;
  final String disclaimer;

  const RegulationQueryResponse({
    required this.status,
    required this.answer,
    required this.answerMode,
    required this.llmStatus,
    this.directMatchStatus = 'DIRECT_MATCH',
    this.knowledgeSourceType = 'STATUTORY_LAW',
    this.knowledgeSourceLabel = '國家法規知識庫（法定強制義務）',
    this.legalVsAdvisoryNotice = '',
    this.ownerStandardStatus,
    this.intentAnalysis,
    this.noDirectRuleGuidance,
    this.professionalKnowledgeEntries = const [],
    required this.keyRequirements,
    required this.applicableConditions,
    required this.exceptions,
    required this.safetyNotes,
    required this.citations,
    required this.highlights,
    required this.attachments,
    required this.clarificationOptions,
    required this.verificationStatus,
    required this.verificationNotes,
    this.queryLogId,
    this.knowledgeBaseVersion,
    this.lastSyncedAt,
    this.asOfDate,
    this.queryMode,
    this.responseTime,
    required this.disclaimer,
  });

  bool get isNoDirectRule =>
      directMatchStatus == 'NO_DIRECT_RULE' || noDirectRuleGuidance != null;

  bool get isProfessionalKb => knowledgeSourceType == 'PROFESSIONAL_KB';

  bool get isOwnerStandard => knowledgeSourceType == 'OWNER_STANDARD';

  factory RegulationQueryResponse.fromJson(Map<String, dynamic> json) {
    List<String> parseStringList(dynamic raw) {
      if (raw is! List) return const [];
      return raw
          .map((item) {
            if (item is String) return item;
            if (item is Map) {
              return (item['label'] ?? item['query'] ?? item['text'] ?? '')
                  .toString();
            }
            return item?.toString() ?? '';
          })
          .where((s) => s.trim().isNotEmpty)
          .toList();
    }

    List<T> parseObjectList<T>(
      dynamic raw,
      T Function(Map<String, dynamic>) builder,
    ) {
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((e) => builder(Map<String, dynamic>.from(e)))
          .toList();
    }

    final rawIntent = json['intentAnalysis'];
    final rawGuidance = json['noDirectRuleGuidance'];
    final sourceType =
        json['knowledgeSourceType']?.toString() ?? 'STATUTORY_LAW';
    final defaultSourceLabel = sourceType == 'PROFESSIONAL_KB'
        ? '工安專業知識庫（專業術語與管理方法・非國家法規）'
        : sourceType == 'OWNER_STANDARD'
        ? '已授權業主規範庫（須經授權存取）'
        : '國家法規知識庫（法定強制義務）';

    return RegulationQueryResponse(
      status: json['status']?.toString() ?? 'unknown',
      answer: json['answer']?.toString() ?? '',
      answerMode: json['answerMode']?.toString() ?? '',
      llmStatus: json['llmStatus']?.toString() ?? '',
      directMatchStatus:
          json['directMatchStatus']?.toString() ?? 'DIRECT_MATCH',
      knowledgeSourceType: sourceType,
      knowledgeSourceLabel:
          json['knowledgeSourceLabel']?.toString() ?? defaultSourceLabel,
      legalVsAdvisoryNotice: json['legalVsAdvisoryNotice']?.toString() ?? '',
      ownerStandardStatus: json['ownerStandardStatus']?.toString(),
      intentAnalysis: rawIntent is Map
          ? QaIntentAnalysis.fromJson(Map<String, dynamic>.from(rawIntent))
          : null,
      noDirectRuleGuidance: rawGuidance is Map
          ? NoDirectRuleGuidance.fromJson(
              Map<String, dynamic>.from(rawGuidance),
            )
          : null,
      professionalKnowledgeEntries: parseObjectList(
        json['professionalKnowledgeEntries'],
        ProfessionalKnowledgeEntry.fromJson,
      ),
      keyRequirements: parseObjectList(
        json['keyRequirements'],
        KeyRequirementItem.fromJson,
      ),
      applicableConditions: parseStringList(json['applicableConditions']),
      exceptions: parseStringList(json['exceptions']),
      safetyNotes: parseStringList(json['safetyNotes']),
      citations: parseObjectList(
        json['citations'],
        RegulationCitation.fromJson,
      ),
      highlights: parseObjectList(
        json['highlights'],
        TextHighlightSpan.fromJson,
      ),
      attachments: parseObjectList(
        json['attachments'],
        RegulationAttachment.fromJson,
      ),
      clarificationOptions: parseStringList(json['clarificationOptions']),
      verificationStatus: json['verificationStatus']?.toString() ?? '',
      verificationNotes: parseStringList(json['verificationNotes']),
      queryLogId: json['queryLogId']?.toString(),
      knowledgeBaseVersion: json['knowledgeBaseVersion']?.toString(),
      lastSyncedAt: json['lastSyncedAt']?.toString(),
      asOfDate: json['asOfDate']?.toString(),
      queryMode: json['queryMode']?.toString(),
      responseTime: (json['responseTime'] as num?)?.toInt(),
      disclaimer:
          json['disclaimer']?.toString() ??
          '本查詢結果依據全國法規資料庫公開條文整理，僅供現場快速查閱參考，實際執行仍須依最新官方公告條文辦理。',
    );
  }

  List<TextHighlightSpan> highlightsForArticle(String articleId) {
    return highlights.where((h) => h.articleId == articleId).toList();
  }
}

class QaHistoryEntry {
  final String query;
  final String queryMode;
  final String? asOfDate;
  final DateTime queriedAt;

  const QaHistoryEntry({
    required this.query,
    required this.queryMode,
    this.asOfDate,
    required this.queriedAt,
  });

  Map<String, dynamic> toJson() => {
    'query': query,
    'queryMode': queryMode,
    'asOfDate': asOfDate,
    'queriedAt': queriedAt.toIso8601String(),
  };

  factory QaHistoryEntry.fromJson(Map<String, dynamic> json) {
    return QaHistoryEntry(
      query: json['query']?.toString() ?? '',
      queryMode: json['queryMode']?.toString() ?? 'current',
      asOfDate: json['asOfDate']?.toString(),
      queriedAt:
          DateTime.tryParse(json['queriedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  static String encodeList(List<QaHistoryEntry> entries) =>
      jsonEncode(entries.map((e) => e.toJson()).toList());

  static List<QaHistoryEntry> decodeList(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map>()
        .map((e) => QaHistoryEntry.fromJson(Map<String, dynamic>.from(e)))
        .where((e) => e.query.trim().isNotEmpty)
        .toList();
  }
}

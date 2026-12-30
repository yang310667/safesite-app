import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

/// Four-level ESG traffic light aligned with Day 6 specification:
/// - green: 達標 (backend GREEN)
/// - orange: 接近警戒門檻 (backend YELLOW — SafeSite custom 80% warning threshold)
/// - red: 未達標 (backend RED)
/// - gray: 無資料或尚未載入 (backend GRAY or API error)
enum EsgTrafficLight { green, orange, red, gray }

extension EsgTrafficLightX on EsgTrafficLight {
  static EsgTrafficLight fromBackend(String? raw) {
    switch ((raw ?? '').trim().toUpperCase()) {
      case 'GREEN':
        return EsgTrafficLight.green;
      case 'YELLOW':
      case 'ORANGE':
        return EsgTrafficLight.orange;
      case 'RED':
        return EsgTrafficLight.red;
      case 'GRAY':
      default:
        return EsgTrafficLight.gray;
    }
  }

  String get shortLabel {
    switch (this) {
      case EsgTrafficLight.green:
        return '達標';
      case EsgTrafficLight.orange:
        return '接近警戒門檻';
      case EsgTrafficLight.red:
        return '未達標';
      case EsgTrafficLight.gray:
        return '無資料';
    }
  }

  Color get color {
    switch (this) {
      case EsgTrafficLight.green:
        return AppColors.success;
      case EsgTrafficLight.orange:
        return const Color(0xFFEA580C); // High-contrast safety orange
      case EsgTrafficLight.red:
        return AppColors.danger;
      case EsgTrafficLight.gray:
        return AppColors.textMuted;
    }
  }

  Color get bgColor {
    switch (this) {
      case EsgTrafficLight.green:
        return AppColors.successBg;
      case EsgTrafficLight.orange:
        return const Color(0xFFFFF7ED);
      case EsgTrafficLight.red:
        return AppColors.dangerBg;
      case EsgTrafficLight.gray:
        return AppColors.surfaceSubtle;
    }
  }

  Color get borderColor {
    switch (this) {
      case EsgTrafficLight.green:
        return AppColors.successBorder;
      case EsgTrafficLight.orange:
        return const Color(0xFFFED7AA);
      case EsgTrafficLight.red:
        return AppColors.dangerBorder;
      case EsgTrafficLight.gray:
        return AppColors.border;
    }
  }

  IconData get icon {
    switch (this) {
      case EsgTrafficLight.green:
        return Icons.check_circle_rounded;
      case EsgTrafficLight.orange:
        return Icons.warning_amber_rounded;
      case EsgTrafficLight.red:
        return Icons.error_rounded;
      case EsgTrafficLight.gray:
        return Icons.help_outline_rounded;
    }
  }
}

class EsgRawSummary {
  final String numeratorLabel;
  final num numeratorValue;
  final String denominatorLabel;
  final num denominatorValue;
  final int hospitalizedCaseCount;
  final int hospitalizedPersonCount;
  final int fatalityCaseCount;
  final int fatalityPersonCount;

  const EsgRawSummary({
    required this.numeratorLabel,
    required this.numeratorValue,
    required this.denominatorLabel,
    required this.denominatorValue,
    required this.hospitalizedCaseCount,
    required this.hospitalizedPersonCount,
    required this.fatalityCaseCount,
    required this.fatalityPersonCount,
  });

  factory EsgRawSummary.fromJson(Map<String, dynamic> json) {
    return EsgRawSummary(
      numeratorLabel: json['numeratorLabel']?.toString() ?? '',
      numeratorValue: (json['numeratorValue'] as num?) ?? 0,
      denominatorLabel: json['denominatorLabel']?.toString() ?? '',
      denominatorValue: (json['denominatorValue'] as num?) ?? 0,
      hospitalizedCaseCount:
          (json['hospitalizedCaseCount'] as num?)?.toInt() ?? 0,
      hospitalizedPersonCount:
          (json['hospitalizedPersonCount'] as num?)?.toInt() ?? 0,
      fatalityCaseCount: (json['fatalityCaseCount'] as num?)?.toInt() ?? 0,
      fatalityPersonCount: (json['fatalityPersonCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class EsgKpiCardModel {
  final String code;
  final String name;
  final double? value;
  final String displayValue;
  final String unit;
  final EsgTrafficLight status;
  final String statusLabel;
  final double? target2026;
  final String target2026Label;
  final double? target2030;
  final String target2030Label;
  final double? warningThreshold2026;
  final String warningRuleNote;
  final String deltaDisplay;
  final String periodLabel;
  final String formula;
  final String caliberNote;
  final EsgRawSummary rawSummary;
  final String sourceTitle;
  final String sourceUrl;
  final int sourcePage;

  const EsgKpiCardModel({
    required this.code,
    required this.name,
    required this.value,
    required this.displayValue,
    required this.unit,
    required this.status,
    required this.statusLabel,
    required this.target2026,
    required this.target2026Label,
    required this.target2030,
    required this.target2030Label,
    required this.warningThreshold2026,
    required this.warningRuleNote,
    required this.deltaDisplay,
    required this.periodLabel,
    required this.formula,
    required this.caliberNote,
    required this.rawSummary,
    required this.sourceTitle,
    required this.sourceUrl,
    required this.sourcePage,
  });

  factory EsgKpiCardModel.fromJson(Map<String, dynamic> json) {
    final status = EsgTrafficLightX.fromBackend(json['status']?.toString());
    final rawSum = json['rawSummary'] is Map
        ? Map<String, dynamic>.from(json['rawSummary'] as Map)
        : <String, dynamic>{};
    return EsgKpiCardModel(
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      value: (json['value'] as num?)?.toDouble(),
      displayValue: json['displayValue']?.toString() ?? '無資料',
      unit: json['unit']?.toString() ?? '',
      status: status,
      statusLabel: json['statusLabel']?.toString() ?? status.shortLabel,
      target2026: (json['target2026'] as num?)?.toDouble(),
      target2026Label: json['target2026Label']?.toString() ?? '',
      target2030: (json['target2030'] as num?)?.toDouble(),
      target2030Label: json['target2030Label']?.toString() ?? '',
      warningThreshold2026: (json['warningThreshold2026'] as num?)?.toDouble(),
      warningRuleNote: json['warningRuleNote']?.toString() ?? '',
      deltaDisplay: json['deltaDisplay']?.toString() ?? '',
      periodLabel: json['periodLabel']?.toString() ?? '',
      formula: json['formula']?.toString() ?? '',
      caliberNote: json['caliberNote']?.toString() ?? '',
      rawSummary: EsgRawSummary.fromJson(rawSum),
      sourceTitle: json['sourceTitle']?.toString() ?? '',
      sourceUrl: json['sourceUrl']?.toString() ?? '',
      sourcePage: (json['sourcePage'] as num?)?.toInt() ?? 0,
    );
  }

  /// Placeholder GRAY cards shown ONLY when API fails or before data loads.
  /// Strictly never fabricates numeric values (`value == null`, `displayValue == '無資料'`).
  static List<EsgKpiCardModel> emptyPlaceholders({String reason = '無資料'}) {
    const emptyRaw = EsgRawSummary(
      numeratorLabel: '',
      numeratorValue: 0,
      denominatorLabel: '',
      denominatorValue: 0,
      hospitalizedCaseCount: 0,
      hospitalizedPersonCount: 0,
      fatalityCaseCount: 0,
      fatalityPersonCount: 0,
    );
    return [
      EsgKpiCardModel(
        code: 'INCIDENT_RATE_PER_1000',
        name: '營建工地事件及事故發生千人率',
        value: null,
        displayValue: '—',
        unit: '‰',
        status: EsgTrafficLight.gray,
        statusLabel: reason,
        target2026: 3.7,
        target2026Label: '< 3.7 ‰',
        target2030: 3.2,
        target2030Label: '< 3.2 ‰',
        warningThreshold2026: 2.96,
        warningRuleNote: '自訂預警門檻：達 2026 年度目標 80%（2.96 ‰）顯示橘燈（非 ESG 正式目標）',
        deltaDisplay: '',
        periodLabel: '2026 年度累計',
        formula: '(住院＋死亡事故件數 ÷ 統計人數) × 1,000',
        caliberNote: '',
        rawSummary: emptyRaw,
        sourceTitle: '公開 ESG 永續報告書參考基準',
        sourceUrl: '',
        sourcePage: 171,
      ),
      EsgKpiCardModel(
        code: 'FATALITY_CASES',
        name: '營建工地職災死亡事故',
        value: null,
        displayValue: '—',
        unit: '件',
        status: EsgTrafficLight.gray,
        statusLabel: reason,
        target2026: 0,
        target2026Label: '0 件',
        target2030: 0,
        target2030Label: '0 件',
        warningThreshold2026: null,
        warningRuleNote: '零死亡目標：0 件為綠燈，任一死亡事故即為紅燈',
        deltaDisplay: '',
        periodLabel: '2026 年度累計',
        formula: '統計期間營建工地職災死亡事故累計件數',
        caliberNote: '',
        rawSummary: emptyRaw,
        sourceTitle: '公開 ESG 永續報告書參考基準',
        sourceUrl: '',
        sourcePage: 171,
      ),
      EsgKpiCardModel(
        code: 'MAJOR_INJURY_FREQ_RATE',
        name: '營建工地重大職災發生頻率',
        value: null,
        displayValue: '—',
        unit: '次/百萬工時',
        status: EsgTrafficLight.gray,
        statusLabel: reason,
        target2026: 0.77,
        target2026Label: '< 0.77 次/百萬工時',
        target2030: 0.77,
        target2030Label: '< 0.77 次/百萬工時',
        warningThreshold2026: 0.616,
        warningRuleNote: '自訂預警門檻：達 2026 年度目標 80%（0.62）顯示橘燈（非 ESG 正式目標）',
        deltaDisplay: '',
        periodLabel: '2026 年度累計',
        formula: '(住院＋死亡人次 ÷ 總經歷工時) × 1,000,000',
        caliberNote: '',
        rawSummary: emptyRaw,
        sourceTitle: '公開 ESG 永續報告書參考基準',
        sourceUrl: '',
        sourcePage: 171,
      ),
    ];
  }
}

class MonthlyEsgTrendPoint {
  final int month;
  final String periodLabel;
  final int statisticalHeadcount;
  final double totalWorkHours;
  final int hospitalizedCaseCount;
  final int fatalityCaseCount;
  final double? incidentRatePerThousand;
  final double? majorInjuryFrequencyRate;
  final bool hasMissingData;

  const MonthlyEsgTrendPoint({
    required this.month,
    required this.periodLabel,
    required this.statisticalHeadcount,
    required this.totalWorkHours,
    required this.hospitalizedCaseCount,
    required this.fatalityCaseCount,
    required this.incidentRatePerThousand,
    required this.majorInjuryFrequencyRate,
    required this.hasMissingData,
  });

  double? valueForMetric(String metricCode) {
    switch (metricCode) {
      case 'INCIDENT_RATE_PER_1000':
        return incidentRatePerThousand;
      case 'FATALITY_CASES':
        return hasMissingData &&
                statisticalHeadcount == 0 &&
                totalWorkHours == 0
            ? null
            : fatalityCaseCount.toDouble();
      case 'MAJOR_INJURY_FREQ_RATE':
        return majorInjuryFrequencyRate;
      default:
        return null;
    }
  }

  factory MonthlyEsgTrendPoint.fromJson(Map<String, dynamic> json) {
    return MonthlyEsgTrendPoint(
      month: (json['month'] as num?)?.toInt() ?? 1,
      periodLabel: json['periodLabel']?.toString() ?? '',
      statisticalHeadcount:
          (json['statisticalHeadcount'] as num?)?.toInt() ?? 0,
      totalWorkHours: (json['totalWorkHours'] as num?)?.toDouble() ?? 0,
      hospitalizedCaseCount:
          (json['hospitalizedCaseCount'] as num?)?.toInt() ?? 0,
      fatalityCaseCount: (json['fatalityCaseCount'] as num?)?.toInt() ?? 0,
      incidentRatePerThousand: (json['incidentRatePerThousand'] as num?)
          ?.toDouble(),
      majorInjuryFrequencyRate: (json['majorInjuryFrequencyRate'] as num?)
          ?.toDouble(),
      hasMissingData: json['hasMissingData'] == true,
    );
  }
}

class EsgOverviewModel {
  final int year;
  final String period;
  final String periodLabel;
  final String regionFilter;
  final bool isDemoData;
  final String disclaimer;
  final String warningThresholdDisclaimer;
  final String sourceTitle;
  final String sourceUrl;
  final int sourcePage;
  final String? lastUpdatedAt;
  final List<EsgKpiCardModel> kpis;
  final List<MonthlyEsgTrendPoint> monthlyTrends;

  const EsgOverviewModel({
    required this.year,
    required this.period,
    required this.periodLabel,
    required this.regionFilter,
    required this.isDemoData,
    required this.disclaimer,
    required this.warningThresholdDisclaimer,
    required this.sourceTitle,
    required this.sourceUrl,
    required this.sourcePage,
    required this.lastUpdatedAt,
    required this.kpis,
    required this.monthlyTrends,
  });

  factory EsgOverviewModel.fromJson(Map<String, dynamic> json) {
    final rawKpis = json['kpis'] as List? ?? const [];
    final rawTrends = json['monthlyTrends'] as List? ?? const [];
    final src = json['sourceReference'] is Map
        ? Map<String, dynamic>.from(json['sourceReference'] as Map)
        : <String, dynamic>{};

    return EsgOverviewModel(
      year: (json['year'] as num?)?.toInt() ?? 2026,
      period: json['period']?.toString() ?? 'YTD',
      periodLabel: json['periodLabel']?.toString() ?? '2026 全年累計 (YTD)',
      regionFilter: json['regionFilter']?.toString() ?? 'NORTH',
      isDemoData: json['isDemoData'] != false,
      disclaimer: json['disclaimer']?.toString() ?? '',
      warningThresholdDisclaimer:
          json['warningThresholdDisclaimer']?.toString() ?? '',
      sourceTitle: src['title']?.toString() ?? '',
      sourceUrl: src['url']?.toString() ?? '',
      sourcePage: (src['page'] as num?)?.toInt() ?? 171,
      lastUpdatedAt: json['lastUpdatedAt']?.toString(),
      kpis: rawKpis
          .whereType<Map>()
          .map((e) => EsgKpiCardModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      monthlyTrends: rawTrends
          .whereType<Map>()
          .map(
            (e) => MonthlyEsgTrendPoint.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
    );
  }
}

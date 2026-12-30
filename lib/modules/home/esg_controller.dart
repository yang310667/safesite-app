import 'package:get/get.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/auth_session_controller.dart';
import '../../data/models/esg_models.dart';
import '../../data/repositories/esg_repository.dart';

/// Manages the Home ESG Safety Performance Dashboard state for the active region.
///
/// Guarantees:
/// - Never substitutes fake numbers when API fails; surfaces explicit error / GRAY state.
/// - Immediately clears previous region's cached metrics whenever switching regions or logging out.
class EsgController extends GetxController {
  final EsgRepository _repository;
  final AuthSessionController _authSession;

  EsgController(this._repository, this._authSession);

  final Rxn<EsgOverviewModel> overview = Rxn<EsgOverviewModel>();
  final RxBool isLoading = false.obs;
  final RxnString errorMessage = RxnString();
  final RxInt selectedYear = 2026.obs;

  List<EsgKpiCardModel> get kpis {
    final data = overview.value;
    if (data != null && data.kpis.isNotEmpty) {
      return data.kpis;
    }
    if (isLoading.value) {
      return EsgKpiCardModel.emptyPlaceholders(reason: '載入中');
    }
    return EsgKpiCardModel.emptyPlaceholders(
      reason: errorMessage.value != null ? '查詢失敗' : '無資料',
    );
  }

  List<MonthlyEsgTrendPoint> get monthlyTrends =>
      overview.value?.monthlyTrends ?? const [];

  @override
  void onInit() {
    super.onInit();
    _authSession.registerRegionalHooks(
      onClearPreviousRegion: clearRegionalData,
      onLoadNewRegion: (regionId) => loadOverview(regionId: regionId),
    );
    if (_authSession.isLoggedIn) {
      loadOverview(regionId: _authSession.activeRegionId);
    }
  }

  void clearRegionalData() {
    overview.value = null;
    errorMessage.value = null;
  }

  Future<void> loadOverview({String? regionId}) async {
    final targetRegion = (regionId ?? _authSession.activeRegionId)
        .trim()
        .toUpperCase();
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final result = await _repository.getOverview(
        regionId: targetRegion,
        year: selectedYear.value,
        period: 'YTD',
      );
      // Guard against stale async responses after rapid region switch
      if (_authSession.activeRegionId.toUpperCase() == targetRegion ||
          !_authSession.isLoggedIn) {
        overview.value = result;
      }
    } on ApiException catch (e) {
      overview.value = null;
      errorMessage.value = e.message;
    } catch (_) {
      overview.value = null;
      errorMessage.value = '無法載入 ESG 安全績效資料，請確認網路連線後重試。';
    } finally {
      isLoading.value = false;
    }
  }
}

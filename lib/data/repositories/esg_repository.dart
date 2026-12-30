import '../../core/network/esg_api_service.dart';
import '../models/esg_models.dart';

abstract class EsgRepository {
  Future<EsgOverviewModel> getOverview({
    required String regionId,
    int year = 2026,
    String period = 'YTD',
  });
}

class WorkerEsgRepository implements EsgRepository {
  final EsgApiService _apiService;

  WorkerEsgRepository(this._apiService);

  @override
  Future<EsgOverviewModel> getOverview({
    required String regionId,
    int year = 2026,
    String period = 'YTD',
  }) {
    return _apiService.fetchOverview(
      regionId: regionId,
      year: year,
      period: period,
    );
  }
}

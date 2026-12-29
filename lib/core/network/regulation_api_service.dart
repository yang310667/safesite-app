import '../../data/models/regulation_qa_models.dart';
import 'api_client.dart';

/// Direct client for the existing SafeSite Cloudflare Worker RAG Regulation API.
/// Reuses the live backend endpoints without duplicating LLM calls or API keys.
class RegulationApiService {
  final ApiClient _apiClient;

  RegulationApiService(this._apiClient);

  static const String healthEndpoint = '/api/health';
  static const String queryEndpoint = '/api/regulations/query';

  Future<WorkerHealthStatus> checkHealth() async {
    final json = await _apiClient.getJson(healthEndpoint);
    return WorkerHealthStatus.fromJson(json);
  }

  Future<RegulationQueryResponse> queryRegulations({
    required String query,
    RegulationQueryMode mode = RegulationQueryMode.current,
    String? asOfDate,
  }) async {
    final payload = <String, dynamic>{
      'query': query.trim(),
      'queryMode': mode.apiValue,
    };
    if (asOfDate != null && asOfDate.trim().isNotEmpty) {
      payload['asOfDate'] = asOfDate.trim();
    }

    final json = await _apiClient.postJson(queryEndpoint, body: payload);
    return RegulationQueryResponse.fromJson(json);
  }
}

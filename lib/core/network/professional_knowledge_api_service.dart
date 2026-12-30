import '../../data/models/regulation_qa_models.dart';
import 'api_client.dart';

/// Client for the separated Professional Safety Knowledge Base API on the shared Worker.
/// Strictly separated from statutory regulation endpoints (/api/regulations/*).
class ProfessionalKnowledgeApiService {
  final ApiClient _apiClient;

  ProfessionalKnowledgeApiService(this._apiClient);

  static const String listEndpoint = '/api/knowledge/professional';

  Future<ProfessionalKnowledgeListResponse> fetchList({
    String? query,
    String? category,
    String? dataType,
    String? reviewStatus,
  }) async {
    final params = <String, dynamic>{};
    if (query != null && query.trim().isNotEmpty) {
      params['q'] = query.trim();
    }
    if (category != null && category.isNotEmpty && category != 'ALL') {
      params['category'] = category;
    }
    if (dataType != null && dataType.isNotEmpty && dataType != 'ALL') {
      params['dataType'] = dataType;
    }
    if (reviewStatus != null &&
        reviewStatus.isNotEmpty &&
        reviewStatus != 'ALL') {
      params['reviewStatus'] = reviewStatus;
    }

    final json = await _apiClient.getJson(
      listEndpoint,
      queryParameters: params,
    );
    return ProfessionalKnowledgeListResponse.fromJson(json);
  }
}

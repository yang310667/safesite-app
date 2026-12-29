import '../../core/network/regulation_api_service.dart';
import '../../core/storage/local_storage_service.dart';
import '../models/regulation_qa_models.dart';

abstract class RegulationRepository {
  Future<WorkerHealthStatus> checkHealth();

  Future<RegulationQueryResponse> queryRegulations({
    required String query,
    RegulationQueryMode mode = RegulationQueryMode.current,
    String? asOfDate,
  });

  Future<List<QaHistoryEntry>> loadHistory();
  Future<List<QaHistoryEntry>> addHistory(QaHistoryEntry entry);
  Future<void> clearHistory();
}

class DefaultRegulationRepository implements RegulationRepository {
  static const String _historyStorageKey = 'safesite_qa_history_v1';
  static const int _maxHistoryItems = 15;

  final RegulationApiService _apiService;
  final KeyValueStorage _storage;

  DefaultRegulationRepository({
    required RegulationApiService apiService,
    required KeyValueStorage storage,
  }) : _apiService = apiService,
       _storage = storage;

  @override
  Future<WorkerHealthStatus> checkHealth() => _apiService.checkHealth();

  @override
  Future<RegulationQueryResponse> queryRegulations({
    required String query,
    RegulationQueryMode mode = RegulationQueryMode.current,
    String? asOfDate,
  }) {
    return _apiService.queryRegulations(
      query: query,
      mode: mode,
      asOfDate: asOfDate,
    );
  }

  @override
  Future<List<QaHistoryEntry>> loadHistory() async {
    try {
      final raw = await _storage.getString(_historyStorageKey);
      if (raw == null || raw.isEmpty) return const [];
      return QaHistoryEntry.decodeList(raw);
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<List<QaHistoryEntry>> addHistory(QaHistoryEntry entry) async {
    final existing = List<QaHistoryEntry>.from(await loadHistory());
    existing.removeWhere(
      (item) =>
          item.query.trim() == entry.query.trim() &&
          item.queryMode == entry.queryMode &&
          (item.asOfDate ?? '') == (entry.asOfDate ?? ''),
    );
    existing.insert(0, entry);
    final trimmed = existing.take(_maxHistoryItems).toList();
    await _storage.setString(
      _historyStorageKey,
      QaHistoryEntry.encodeList(trimmed),
    );
    return trimmed;
  }

  @override
  Future<void> clearHistory() async {
    await _storage.remove(_historyStorageKey);
  }
}

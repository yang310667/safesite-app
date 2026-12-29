import '../../core/network/contractor_worker_api_service.dart';
import '../models/contractor_model.dart';
import '../models/worker_attendance_model.dart';

/// Repository contract for Contractors backed by Cloudflare Worker + D1.
abstract class ContractorRepository {
  Future<PaginatedContractorsResponse> fetchContractors({
    int page = 1,
    int pageSize = 20,
    String? zoneId,
    String? q,
  });

  Future<ContractorDetailModel> fetchContractorDetail(String id);

  Future<PaginatedWorkersResponse> fetchContractorWorkers(
    String contractorId, {
    int page = 1,
    int pageSize = 50,
  });
}

class WorkerContractorRepository implements ContractorRepository {
  final ContractorWorkerApiService _apiService;

  WorkerContractorRepository(this._apiService);

  @override
  Future<PaginatedContractorsResponse> fetchContractors({
    int page = 1,
    int pageSize = 20,
    String? zoneId,
    String? q,
  }) {
    return _apiService.listContractors(
      page: page,
      pageSize: pageSize,
      zoneId: zoneId,
      q: q,
    );
  }

  @override
  Future<ContractorDetailModel> fetchContractorDetail(String id) {
    return _apiService.getContractorDetail(id);
  }

  @override
  Future<PaginatedWorkersResponse> fetchContractorWorkers(
    String contractorId, {
    int page = 1,
    int pageSize = 50,
  }) {
    return _apiService.listContractorWorkers(
      contractorId,
      page: page,
      pageSize: pageSize,
    );
  }
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/auth_session_controller.dart';
import '../../core/storage/demo_auth_session.dart';
import '../../data/models/contractor_model.dart';
import '../../data/models/worker_attendance_model.dart';
import '../../data/repositories/attendance_repository.dart';
import '../../data/repositories/contractor_repository.dart';
import '../contractors/contractors_controller.dart';

class AttendanceController extends GetxController {
  final AttendanceRepository _attendanceRepo;
  final ContractorRepository _contractorRepo;
  final DemoAuthSessionService _authSession;

  AttendanceController(
    this._attendanceRepo,
    this._contractorRepo,
    this._authSession,
  );

  final Rxn<AttendanceSummaryModel> summary = Rxn<AttendanceSummaryModel>();
  final RxList<WorkerAttendanceModel> workers = <WorkerAttendanceModel>[].obs;
  final RxList<SiteZoneOption> zones = <SiteZoneOption>[
    ...SiteZoneOption.defaults,
  ].obs;
  final RxList<ContractorModel> contractorOptions = <ContractorModel>[].obs;

  final RxBool isLoading = false.obs;
  final RxBool isLoadingMore = false.obs;
  final RxBool isMutatingAttendance = false.obs;
  final RxString errorMessage = ''.obs;

  // Filters
  final TextEditingController searchTextController = TextEditingController();
  final FocusNode searchFocusNode = FocusNode();
  final RxString searchQuery = ''.obs;
  final RxString selectedContractorId = ''.obs;
  final RxString selectedZoneId = ''.obs;
  final RxString selectedAttendanceStatus = ''.obs;
  final RxBool onlyPendingQualification = false.obs;

  // Pagination
  final RxInt currentPage = 1.obs;
  final RxInt totalPages = 1.obs;
  final RxInt totalWorkersMatched = 0.obs;

  Timer? _searchDebounce;
  int _idempotencySeq = 0;

  bool get hasMore => currentPage.value < totalPages.value;
  bool get hasDemoAuth => _authSession.hasAuthorization;
  String get activeUserId => _authSession.userId;

  bool get hasActiveFilters =>
      searchQuery.value.trim().isNotEmpty ||
      selectedContractorId.value.isNotEmpty ||
      selectedZoneId.value.isNotEmpty ||
      selectedAttendanceStatus.value.isNotEmpty ||
      onlyPendingQualification.value;

  @override
  void onInit() {
    super.onInit();
    if (Get.isRegistered<AuthSessionController>()) {
      final auth = Get.find<AuthSessionController>();
      auth.registerRegionalHooks(
        onClearPreviousRegion: clearRegionalData,
        onLoadNewRegion: (_) => refreshAll(),
      );
      if (auth.isLoggedIn) {
        refreshAll();
      }
    } else {
      refreshAll();
    }
  }

  void clearRegionalData() {
    summary.value = null;
    workers.clear();
    zones.clear();
    contractorOptions.clear();
    searchTextController.clear();
    searchQuery.value = '';
    selectedContractorId.value = '';
    selectedZoneId.value = '';
    selectedAttendanceStatus.value = '';
    onlyPendingQualification.value = false;
    errorMessage.value = '';
    totalWorkersMatched.value = 0;
    currentPage.value = 1;
    totalPages.value = 1;
  }

  @override
  void onClose() {
    _searchDebounce?.cancel();
    searchTextController.dispose();
    searchFocusNode.dispose();
    super.onClose();
  }

  Future<void> refreshAll() async {
    isLoading.value = true;
    errorMessage.value = '';
    currentPage.value = 1;
    try {
      final results = await Future.wait<dynamic>([
        _attendanceRepo.fetchSummary(),
        _attendanceRepo.fetchWorkers(
          page: 1,
          pageSize: 25,
          contractorId: _nullIfEmpty(selectedContractorId.value),
          zoneId: _nullIfEmpty(selectedZoneId.value),
          q: _nullIfEmpty(searchQuery.value),
          attendanceStatus: _nullIfEmpty(selectedAttendanceStatus.value),
          qualificationStatus: onlyPendingQualification.value
              ? 'NEEDS_ATTENTION'
              : null,
        ),
        _loadContractorFilterOptions(),
      ]);

      final sumBundle =
          results[0]
              as ({AttendanceSummaryModel summary, List<SiteZoneOption> zones});
      final workersRes = results[1] as PaginatedWorkersResponse;

      summary.value = sumBundle.summary;
      if (sumBundle.zones.isNotEmpty) {
        zones.assignAll(sumBundle.zones);
      }
      totalWorkersMatched.value = workersRes.total;
      currentPage.value = workersRes.page;
      totalPages.value = workersRes.totalPages;
      workers.assignAll(workersRes.workers);
    } on ApiException catch (e) {
      errorMessage.value = e.message;
    } catch (_) {
      errorMessage.value = '無法連線至進場管理伺服器，請確認網路狀態後重試。';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _loadContractorFilterOptions() async {
    if (contractorOptions.isNotEmpty) return;
    try {
      final res = await _contractorRepo.fetchContractors(page: 1, pageSize: 50);
      contractorOptions.assignAll(res.contractors);
    } catch (_) {
      // Non-blocking: worker list still works without dropdown options
    }
  }

  Future<void> loadWorkers({bool reset = true}) async {
    if (reset) {
      isLoading.value = true;
      errorMessage.value = '';
      currentPage.value = 1;
    } else {
      if (isLoadingMore.value || !hasMore) return;
      isLoadingMore.value = true;
    }

    final targetPage = reset ? 1 : currentPage.value + 1;
    try {
      final res = await _attendanceRepo.fetchWorkers(
        page: targetPage,
        pageSize: 25,
        contractorId: _nullIfEmpty(selectedContractorId.value),
        zoneId: _nullIfEmpty(selectedZoneId.value),
        q: _nullIfEmpty(searchQuery.value),
        attendanceStatus: _nullIfEmpty(selectedAttendanceStatus.value),
        qualificationStatus: onlyPendingQualification.value
            ? 'NEEDS_ATTENTION'
            : null,
      );
      totalWorkersMatched.value = res.total;
      currentPage.value = res.page;
      totalPages.value = res.totalPages;
      if (reset) {
        workers.assignAll(res.workers);
      } else {
        workers.addAll(res.workers);
      }
    } on ApiException catch (e) {
      errorMessage.value = e.message;
    } catch (_) {
      errorMessage.value = '載入人員名單失敗，請稍後重試。';
    } finally {
      isLoading.value = false;
      isLoadingMore.value = false;
    }
  }

  void onSearchChanged(String value) {
    searchQuery.value = value;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      loadWorkers(reset: true);
    });
  }

  void setContractorFilter(String contractorId) {
    selectedContractorId.value = contractorId;
    loadWorkers(reset: true);
  }

  void setZoneFilter(String zoneId) {
    selectedZoneId.value = selectedZoneId.value == zoneId ? '' : zoneId;
    loadWorkers(reset: true);
  }

  void setAttendanceStatusFilter(String status) {
    selectedAttendanceStatus.value = selectedAttendanceStatus.value == status
        ? ''
        : status;
    loadWorkers(reset: true);
  }

  void togglePendingQualification() {
    onlyPendingQualification.value = !onlyPendingQualification.value;
    loadWorkers(reset: true);
  }

  void clearFilters() {
    searchFocusNode.unfocus();
    searchTextController.clear();
    searchQuery.value = '';
    selectedContractorId.value = '';
    selectedZoneId.value = '';
    selectedAttendanceStatus.value = '';
    onlyPendingQualification.value = false;
    loadWorkers(reset: true);
  }

  Future<WorkerDetailModel> loadWorkerDetail(String workerId) {
    return _attendanceRepo.fetchWorkerDetail(workerId);
  }

  /// Day 4: Resolves scanned QR payload or manual worker code from backend D1.
  Future<QrResolveResponseModel> resolveWorkerQr({
    String? qrPayload,
    String? manualCode,
  }) {
    return _attendanceRepo.resolveQr(
      qrPayload: qrPayload,
      manualCode: manualCode,
    );
  }

  String _nextIdempotencyKey(String action, String workerId) {
    _idempotencySeq += 1;
    return 'mob-$action-$workerId-${DateTime.now().millisecondsSinceEpoch}-$_idempotencySeq';
  }

  /// Executes protected Demo Check-In with idempotency key & in-flight guard.
  Future<AttendanceMutationResult> performCheckIn({
    required String workerId,
    required String zoneId,
    String note = '',
  }) async {
    if (isMutatingAttendance.value) {
      throw const ApiException('正在處理進出場請求，請勿重複點擊。');
    }
    isMutatingAttendance.value = true;
    try {
      final res = await _attendanceRepo.checkIn(
        workerId: workerId,
        zoneId: zoneId,
        idempotencyKey: _nextIdempotencyKey('in', workerId),
        note: note,
      );
      summary.value = res.summary;
      await _syncRelatedListsAfterMutation();
      return res;
    } finally {
      isMutatingAttendance.value = false;
    }
  }

  /// Executes protected Demo Check-Out with idempotency key & in-flight guard.
  Future<AttendanceMutationResult> performCheckOut({
    required String workerId,
    String? attendanceId,
    String note = '',
  }) async {
    if (isMutatingAttendance.value) {
      throw const ApiException('正在處理進出場請求，請勿重複點擊。');
    }
    isMutatingAttendance.value = true;
    try {
      final res = await _attendanceRepo.checkOut(
        workerId: workerId,
        attendanceId: attendanceId,
        idempotencyKey: _nextIdempotencyKey('out', workerId),
        note: note,
      );
      summary.value = res.summary;
      await _syncRelatedListsAfterMutation();
      return res;
    } finally {
      isMutatingAttendance.value = false;
    }
  }

  Future<void> _syncRelatedListsAfterMutation() async {
    await loadWorkers(reset: true);
    if (Get.isRegistered<ContractorsController>()) {
      unawaited(Get.find<ContractorsController>().loadContractors(reset: true));
    }
  }

  String? _nullIfEmpty(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

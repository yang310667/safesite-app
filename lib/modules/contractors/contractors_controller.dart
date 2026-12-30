import 'dart:async';
import 'package:get/get.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/auth_session_controller.dart';
import '../../data/models/contractor_model.dart';
import '../../data/repositories/contractor_repository.dart';

class ContractorsController extends GetxController {
  final ContractorRepository _contractorRepo;

  ContractorsController(this._contractorRepo);

  final RxList<ContractorModel> contractors = <ContractorModel>[].obs;
  final RxList<SiteZoneOption> zones = <SiteZoneOption>[
    ...SiteZoneOption.defaults,
  ].obs;

  final RxBool isLoading = false.obs;
  final RxBool isLoadingMore = false.obs;
  final RxString errorMessage = ''.obs;
  final RxString dateTaipei = ''.obs;

  final RxString searchQuery = ''.obs;
  final RxString selectedZoneId = ''.obs;

  final RxInt currentPage = 1.obs;
  final RxInt totalPages = 1.obs;
  final RxInt totalCount = 0.obs;

  Timer? _searchDebounce;

  bool get hasMore => currentPage.value < totalPages.value;

  @override
  void onInit() {
    super.onInit();
    if (Get.isRegistered<AuthSessionController>()) {
      final auth = Get.find<AuthSessionController>();
      auth.registerRegionalHooks(
        onClearPreviousRegion: clearRegionalData,
        onLoadNewRegion: (_) => loadContractors(reset: true),
      );
      if (auth.isLoggedIn) {
        loadContractors(reset: true);
      }
    } else {
      loadContractors(reset: true);
    }
  }

  void clearRegionalData() {
    contractors.clear();
    zones.clear();
    searchQuery.value = '';
    selectedZoneId.value = '';
    errorMessage.value = '';
    totalCount.value = 0;
    currentPage.value = 1;
    totalPages.value = 1;
  }

  @override
  void onClose() {
    _searchDebounce?.cancel();
    super.onClose();
  }

  Future<void> loadContractors({bool reset = true}) async {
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
      final res = await _contractorRepo.fetchContractors(
        page: targetPage,
        pageSize: 10,
        zoneId: selectedZoneId.value.isEmpty ? null : selectedZoneId.value,
        q: searchQuery.value.trim().isEmpty ? null : searchQuery.value.trim(),
      );
      if (res.zones.isNotEmpty) {
        zones.assignAll(res.zones);
      }
      dateTaipei.value = res.dateTaipei;
      totalCount.value = res.total;
      currentPage.value = res.page;
      totalPages.value = res.totalPages;

      if (reset) {
        contractors.assignAll(res.contractors);
      } else {
        contractors.addAll(res.contractors);
      }
    } on ApiException catch (e) {
      errorMessage.value = e.message;
    } catch (_) {
      errorMessage.value = '載入承攬商資料失敗，請確認網路連線後重試。';
    } finally {
      isLoading.value = false;
      isLoadingMore.value = false;
    }
  }

  void onSearchChanged(String value) {
    searchQuery.value = value;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      loadContractors(reset: true);
    });
  }

  void selectZone(String zoneId) {
    selectedZoneId.value = selectedZoneId.value == zoneId ? '' : zoneId;
    loadContractors(reset: true);
  }

  void clearFilters() {
    searchQuery.value = '';
    selectedZoneId.value = '';
    loadContractors(reset: true);
  }

  Future<ContractorDetailModel> loadContractorDetail(String contractorId) {
    return _contractorRepo.fetchContractorDetail(contractorId);
  }
}

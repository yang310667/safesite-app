import 'package:get/get.dart';
import '../../core/network/api_client.dart';
import '../../core/network/auth_api_service.dart';
import '../../core/network/contractor_worker_api_service.dart';
import '../../core/network/esg_api_service.dart';
import '../../core/network/photo_api_service.dart';
import '../../core/network/regulation_api_service.dart';
import '../../core/storage/auth_session_controller.dart';
import '../../core/storage/demo_auth_session.dart';
import '../../core/storage/local_storage_service.dart';
import '../../core/storage/mascot_preference_controller.dart';
import '../../core/storage/photo_file_storage_service.dart';
import '../../core/storage/r2_upload_gateway.dart';
import '../../core/storage/secure_token_storage.dart';
import '../routes/app_routes.dart';
import '../../data/repositories/attendance_repository.dart';
import '../../data/repositories/contractor_repository.dart';
import '../../data/repositories/esg_repository.dart';
import '../../data/repositories/photo_repository.dart';
import '../../data/repositories/regulation_repository.dart';
import '../../modules/attendance/attendance_controller.dart';
import '../../modules/contractors/contractors_controller.dart';
import '../../modules/home/esg_controller.dart';
import '../../modules/photos/photos_controller.dart';
import '../../modules/qa/qa_controller.dart';
import '../routes/main_shell_view.dart';

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    // Core services
    final storage = Get.put<KeyValueStorage>(
      LocalStorageService(),
      permanent: true,
    );
    final demoAuthSession = Get.put<DemoAuthSessionService>(
      DemoAuthSessionService(),
      permanent: true,
    );
    final mascotPref = Get.put<MascotPreferenceController>(
      MascotPreferenceController(storage),
      permanent: true,
    );
    mascotPref.loadPreference();
    final apiClient = Get.put<ApiClient>(ApiClient(), permanent: true);

    // Day 6 + Day 8 Auth, OS Secure Storage & Global 401 Timeout Handling
    final secureTokenStorage = Get.put<SecureTokenStorage>(
      PlatformSecureTokenStorage(),
      permanent: true,
    );
    final authApiService = Get.put<AuthApiService>(
      AuthApiService(apiClient),
      permanent: true,
    );
    final authSession = Get.put<AuthSessionController>(
      AuthSessionController(
        authApiService,
        storage,
        demoAuthSession,
        secureStorage: secureTokenStorage,
        onSessionExpiredRedirect: (reason) async {
          await Get.offAllNamed<dynamic>(AppRoutes.login);
          Get.snackbar(
            '工作階段已失效',
            reason,
            snackPosition: SnackPosition.BOTTOM,
            duration: const Duration(seconds: 4),
          );
        },
      ),
      permanent: true,
    );
    apiClient.onUnauthorized = authSession.handleSessionExpired;

    // Day 6 ESG Safety Performance API
    final esgApiService = Get.put<EsgApiService>(
      EsgApiService(apiClient, authSession),
      permanent: true,
    );

    final regulationApiService = Get.put<RegulationApiService>(
      RegulationApiService(apiClient),
      permanent: true,
    );
    final photoApiService = Get.put<PhotoApiService>(
      PhotoApiService(apiClient),
      permanent: true,
    );
    final contractorWorkerApiService = Get.put<ContractorWorkerApiService>(
      ContractorWorkerApiService(apiClient, demoAuthSession),
      permanent: true,
    );
    final photoFileStorage = Get.put<PhotoFileStorageService>(
      PhotoFileStorageService(),
      permanent: true,
    );
    final r2Gateway = Get.put<PhotoCloudUploadGateway>(
      WorkerR2PhotoGateway(photoApiService, demoAuthSession),
      permanent: true,
    );

    // Repositories
    final esgRepo = Get.put<EsgRepository>(
      WorkerEsgRepository(esgApiService),
      permanent: true,
    );
    final regulationRepo = Get.put<RegulationRepository>(
      DefaultRegulationRepository(
        apiService: regulationApiService,
        storage: storage,
      ),
      permanent: true,
    );
    final photoRepo = Get.put<PhotoRepository>(
      LocalPhotoRepository(
        storage: storage,
        fileStorage: photoFileStorage,
        cloudUploadGateway: r2Gateway,
      ),
      permanent: true,
    );
    final contractorRepo = Get.put<ContractorRepository>(
      WorkerContractorRepository(contractorWorkerApiService),
      permanent: true,
    );
    final attendanceRepo = Get.put<AttendanceRepository>(
      WorkerAttendanceRepository(contractorWorkerApiService),
      permanent: true,
    );

    // Controllers
    Get.put<MainShellController>(MainShellController(), permanent: true);
    Get.put<EsgController>(
      EsgController(esgRepo, authSession),
      permanent: true,
    );
    Get.put<QaController>(QaController(regulationRepo), permanent: true);
    Get.put<PhotosController>(PhotosController(photoRepo), permanent: true);
    Get.put<ContractorsController>(
      ContractorsController(contractorRepo),
      permanent: true,
    );
    Get.put<AttendanceController>(
      AttendanceController(attendanceRepo, contractorRepo, demoAuthSession),
      permanent: true,
    );
  }
}

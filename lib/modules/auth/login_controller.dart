import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/routes/app_routes.dart';
import '../../app/routes/main_shell_view.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/auth_session_controller.dart';
import '../../data/models/auth_models.dart';

enum LoginMode { demo, formal }

/// Controller for Day 6 Regional Login Page.
///
/// Security guarantees:
/// - Demo mode (default) auto-fills ONLY the 3 public sandbox demo credentials
///   (`demo_north`, `demo_central`, `demo_south`) with masked password display.
/// - Formal mode NEVER auto-fills credentials and clears any previous input on switch.
class LoginController extends GetxController {
  final AuthSessionController _sessionController;

  LoginController(this._sessionController);

  final Rx<LoginMode> loginMode = LoginMode.demo.obs;
  final RxString selectedRegionId = 'NORTH'.obs;
  final RxBool obscurePassword = true.obs;
  final RxBool isSubmitting = false.obs;
  final RxnString errorMessage = RxnString();

  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  List<RegionInfo> get regions => _sessionController.availableRegions;

  RegionInfo get selectedRegionInfo {
    final id = selectedRegionId.value;
    return regions.firstWhere(
      (r) => r.id == id,
      orElse: () => RegionInfo.fallbackRegions.first,
    );
  }

  @override
  void onInit() {
    super.onInit();
    _applyDemoPresetForRegion(selectedRegionId.value);
    _sessionController.refreshRegionsCatalog();
  }

  @override
  void onClose() {
    usernameController.dispose();
    passwordController.dispose();
    super.onClose();
  }

  void setLoginMode(LoginMode mode) {
    if (loginMode.value == mode) return;
    loginMode.value = mode;
    errorMessage.value = null;
    obscurePassword.value = true;
    if (mode == LoginMode.demo) {
      _applyDemoPresetForRegion(selectedRegionId.value);
    } else {
      // Security requirement: formal mode NEVER auto-fills username or password.
      usernameController.clear();
      passwordController.clear();
    }
  }

  void selectRegion(String regionId) {
    final normalized = regionId.trim().toUpperCase();
    selectedRegionId.value = normalized;
    errorMessage.value = null;
    if (loginMode.value == LoginMode.demo) {
      _applyDemoPresetForRegion(normalized);
    }
  }

  void toggleObscurePassword() {
    obscurePassword.value = !obscurePassword.value;
  }

  void _applyDemoPresetForRegion(String regionId) {
    final preset = DemoRegionPreset.byRegionId(regionId);
    usernameController.text = preset.username;
    passwordController.text = preset.sandboxPassword;
  }

  Future<void> submitLogin() async {
    if (isSubmitting.value) return;
    final username = usernameController.text.trim();
    final password = passwordController.text;

    if (username.isEmpty || password.isEmpty) {
      errorMessage.value = '請輸入帳號與密碼。';
      return;
    }

    isSubmitting.value = true;
    errorMessage.value = null;
    try {
      await _sessionController.login(
        username: username,
        password: password,
        regionId: loginMode.value == LoginMode.demo
            ? selectedRegionId.value
            : null,
      );
      if (Get.isRegistered<MainShellController>()) {
        Get.find<MainShellController>().selectTab(0);
      }
      await Get.offAllNamed<dynamic>(AppRoutes.home);
    } on ApiException catch (e) {
      errorMessage.value = e.message;
    } catch (_) {
      errorMessage.value = '登入時發生未預期錯誤，請確認網路連線後再試。';
    } finally {
      isSubmitting.value = false;
    }
  }
}

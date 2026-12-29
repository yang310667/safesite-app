import 'package:get/get.dart';

/// Runtime-only in-memory authorization session shared by Day 2 Photos Cloud Sync
/// and Day 3 Protected Demo Attendance Check-In / Check-Out.
///
/// SECURITY:
/// - Never hardcode any token or secret in source code or APK.
/// - Token lives strictly in runtime memory and is cleared on logout/restart.
class DemoAuthSessionService extends GetxService {
  final RxString _token = ''.obs;
  final RxString _userId = 'demo-inspector'.obs;

  String get token => _token.value.trim();
  String get userId =>
      _userId.value.trim().isEmpty ? 'demo-inspector' : _userId.value.trim();
  bool get hasAuthorization => token.isNotEmpty;

  RxString get tokenObs => _token;
  RxString get userIdObs => _userId;

  void setAuthorization({required String token, required String userId}) {
    _token.value = token.trim();
    _userId.value = userId.trim().isEmpty ? 'demo-inspector' : userId.trim();
  }

  void clearAuthorization() {
    _token.value = '';
  }
}

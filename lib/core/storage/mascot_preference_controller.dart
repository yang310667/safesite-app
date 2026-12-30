import 'package:get/get.dart';
import 'local_storage_service.dart';

/// Persists user preference for the Home screen black cat mascot animation.
/// Stored locally only; makes zero network requests.
class MascotPreferenceController extends GetxService {
  static const String _storageKey = 'safesite_mascot_animation_enabled_v1';

  final KeyValueStorage _storage;
  final RxBool isEnabled = true.obs;

  MascotPreferenceController(this._storage);

  Future<void> loadPreference() async {
    final saved = await _storage.getString(_storageKey);
    if (saved == 'false') {
      isEnabled.value = false;
    } else if (saved == 'true') {
      isEnabled.value = true;
    }
  }

  Future<void> setEnabled(bool enabled) async {
    isEnabled.value = enabled;
    await _storage.setString(_storageKey, enabled ? 'true' : 'false');
  }
}

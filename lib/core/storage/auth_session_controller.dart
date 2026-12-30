import 'dart:convert';
import 'package:get/get.dart';
import '../../data/models/auth_models.dart';
import '../network/auth_api_service.dart';
import 'demo_auth_session.dart';
import 'local_storage_service.dart';

typedef RegionalResetCallback = void Function();
typedef RegionalReloadCallback = Future<void> Function(String regionId);

/// Manages authenticated user session, active region scope, and cross-region cache isolation.
///
/// Key guarantees:
/// - Formal accounts and Demo sandbox accounts have strictly isolated permissions.
/// - Switching regions re-verifies authorization on the backend AND clears all previous
///   region's in-memory UI state and cached data before loading the target region.
class AuthSessionController extends GetxService {
  static const String _storageKey = 'safesite_auth_session_v1';

  final AuthApiService _authApi;
  final KeyValueStorage _storage;
  final DemoAuthSessionService _demoAuthSession;

  AuthSessionController(
    this._authApi,
    this._storage,
    this._demoAuthSession, {
    AuthSessionModel? initialSession,
  }) {
    if (initialSession != null) {
      session.value = initialSession;
      _syncLegacyWriteSession(initialSession);
    }
  }

  final Rxn<AuthSessionModel> session = Rxn<AuthSessionModel>();
  final RxList<RegionInfo> availableRegions = RxList<RegionInfo>(
    RegionInfo.fallbackRegions,
  );
  final RxBool isRestoringSession = false.obs;
  final RxBool isSwitchingRegion = false.obs;

  final List<RegionalResetCallback> _resetListeners = [];
  final List<RegionalReloadCallback> _reloadListeners = [];

  bool get isLoggedIn => session.value != null && !session.value!.isExpired;
  String get token => session.value?.token ?? '';
  AuthUserProfile? get currentUser => session.value?.user;
  RegionInfo? get activeRegion => session.value?.activeRegion;
  String get activeRegionId => activeRegion?.id ?? 'NORTH';
  String get activeRegionName => activeRegion?.name ?? '北區';
  String get activeSiteName => activeRegion?.siteName ?? '';
  bool get isDemoMode => session.value?.user.isDemo ?? true;
  bool get isFormalMode => isLoggedIn && !isDemoMode;
  List<RegionInfo> get authorizedRegions =>
      session.value?.authorizedRegions ?? const [];

  /// Registers callbacks invoked whenever the user switches regions or logs out.
  void registerRegionalHooks({
    required RegionalResetCallback onClearPreviousRegion,
    required RegionalReloadCallback onLoadNewRegion,
  }) {
    _resetListeners.add(onClearPreviousRegion);
    _reloadListeners.add(onLoadNewRegion);
  }

  /// Fetches live region catalog from `/api/regions` (falls back gracefully if offline).
  Future<void> refreshRegionsCatalog() async {
    try {
      final fetched = await _authApi.fetchRegions();
      if (fetched.isNotEmpty) {
        availableRegions.assignAll(fetched);
      }
    } catch (_) {
      // Keep fallback regions so login screen remains usable.
    }
  }

  /// Restores saved session on startup and re-verifies with `/api/auth/me`.
  Future<bool> restoreSession() async {
    isRestoringSession.value = true;
    try {
      final raw = await _storage.getString(_storageKey);
      if (raw == null || raw.trim().isEmpty) {
        return false;
      }
      final saved = AuthSessionModel.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
      if (saved.token.isEmpty || saved.isExpired) {
        await _storage.remove(_storageKey);
        return false;
      }
      final verified = await _authApi.fetchMe(saved.token);
      await _applySession(verified, triggerReload: true);
      return true;
    } catch (_) {
      await _storage.remove(_storageKey);
      session.value = null;
      _demoAuthSession.clearAuthorization();
      return false;
    } finally {
      isRestoringSession.value = false;
    }
  }

  /// Authenticates with `/api/auth/login` (supports both Demo & Formal accounts).
  Future<AuthSessionModel> login({
    required String username,
    required String password,
    String? regionId,
  }) async {
    // Always wipe any residual data from a prior session first.
    _notifyClearAllRegionalCaches();
    final nextSession = await _authApi.login(
      username: username,
      password: password,
      regionId: regionId,
    );
    await _applySession(nextSession, triggerReload: true);
    return nextSession;
  }

  /// Switches active region with mandatory backend verification & full cache wipe.
  ///
  /// - In Demo mode: revokes old session, clears all caches, and authenticates the
  ///   target region's sandbox Demo account via `/api/auth/login`.
  /// - In Formal mode: calls `/api/auth/switch-region` (backend verifies RBAC
  ///   `user_region_assignments` and returns HTTP 403 if unauthorized), clears all
  ///   caches, and reloads all modules for the new region.
  Future<void> switchRegion(String targetRegionId) async {
    final normalized = targetRegionId.trim().toUpperCase();
    if (normalized.isEmpty || normalized == activeRegionId) return;
    final current = session.value;
    if (current == null) return;

    isSwitchingRegion.value = true;
    try {
      AuthSessionModel nextSession;
      if (current.user.isDemo) {
        final preset = DemoRegionPreset.byRegionId(normalized);
        final oldToken = current.token;
        // Re-authenticate on backend first to ensure target region succeeds
        nextSession = await _authApi.login(
          username: preset.username,
          password: preset.sandboxPassword,
          regionId: preset.regionId,
        );
        // Revoke previous region's demo session best-effort
        await _authApi.logout(oldToken);
      } else {
        // Formal account: strictly verified by backend RBAC against user_region_assignments
        nextSession = await _authApi.switchRegion(
          token: current.token,
          regionId: normalized,
        );
      }

      // Mandatory Day 6 rule: clear previous region's UI state & caches before loading new region!
      _notifyClearAllRegionalCaches();
      await _applySession(nextSession, triggerReload: true);
    } finally {
      isSwitchingRegion.value = false;
    }
  }

  /// Logs out cleanly: revokes remote session, clears persisted token & wipes all regional state.
  Future<void> logout() async {
    final currentToken = token;
    session.value = null;
    _demoAuthSession.clearAuthorization();
    _notifyClearAllRegionalCaches();
    await _storage.remove(_storageKey);
    if (currentToken.isNotEmpty) {
      await _authApi.logout(currentToken);
    }
  }

  Future<void> _applySession(
    AuthSessionModel nextSession, {
    required bool triggerReload,
  }) async {
    session.value = nextSession;
    _syncLegacyWriteSession(nextSession);
    await _storage.setString(_storageKey, jsonEncode(nextSession.toJson()));
    if (triggerReload) {
      await _notifyReloadAllRegionalModules(nextSession.activeRegion.id);
    }
  }

  void _syncLegacyWriteSession(AuthSessionModel s) {
    // Only roles with write privileges receive session write authorization;
    // VIEWER / CONTRACTOR formal accounts remain strictly read-only.
    if (s.user.canPerformSiteWrites && s.token.isNotEmpty) {
      _demoAuthSession.setAuthorization(
        token: s.token,
        userId: s.user.username,
      );
    } else {
      _demoAuthSession.clearAuthorization();
    }
  }

  void _notifyClearAllRegionalCaches() {
    for (final cb in _resetListeners) {
      try {
        cb();
      } catch (_) {}
    }
  }

  Future<void> _notifyReloadAllRegionalModules(String regionId) async {
    await Future.wait(
      _reloadListeners.map((cb) async {
        try {
          await cb(regionId);
        } catch (_) {}
      }),
    );
  }
}

import 'dart:convert';
import 'package:get/get.dart';
import '../../data/models/auth_models.dart';
import '../network/auth_api_service.dart';
import 'demo_auth_session.dart';
import 'local_storage_service.dart';
import 'secure_token_storage.dart';

typedef RegionalResetCallback = void Function();
typedef RegionalReloadCallback = Future<void> Function(String regionId);
typedef SessionExpiredRedirectCallback = Future<void> Function(String reason);

/// Manages authenticated user session, active region scope, secure token persistence,
/// role-based capability helpers, and cross-region cache isolation.
///
/// Security guarantees (Day 6 + Day 8):
/// - Session Bearer token is stored strictly in OS encrypted storage (`SecureTokenStorage`),
///   NEVER in plaintext SharedPreferences.
/// - Formal accounts and Demo sandbox accounts have strictly isolated permissions.
/// - Switching regions, switching accounts, logging out, or hitting HTTP 401 session timeout
///   immediately clears all previous region's in-memory UI state and cached data.
class AuthSessionController extends GetxService {
  static const String _metadataKey = 'safesite_auth_session_meta_v2';
  static const String _legacyStorageKey = 'safesite_auth_session_v1';
  static const String _secureTokenKey = 'safesite_session_bearer_token_v1';

  final AuthApiService _authApi;
  final KeyValueStorage _storage;
  final DemoAuthSessionService _demoAuthSession;
  final SecureTokenStorage _secureStorage;

  /// Optional UI navigation callback triggered on HTTP 401 session expiration/revocation.
  SessionExpiredRedirectCallback? onSessionExpiredRedirect;

  AuthSessionController(
    this._authApi,
    this._storage,
    this._demoAuthSession, {
    SecureTokenStorage? secureStorage,
    AuthSessionModel? initialSession,
    this.onSessionExpiredRedirect,
  }) : _secureStorage = secureStorage ?? PlatformSecureTokenStorage() {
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
  final RxnString lastExpiredNotice = RxnString();

  bool _handlingExpiry = false;
  final List<RegionalResetCallback> _resetListeners = [];
  final List<RegionalReloadCallback> _reloadListeners = [];

  bool get isLoggedIn => session.value != null && !session.value!.isExpired;
  String get token => session.value?.token ?? '';
  AuthUserProfile? get currentUser => session.value?.user;
  RegionInfo? get activeRegion => session.value?.activeRegion;
  String get activeRegionId => activeRegion?.id ?? 'NORTH';
  String get activeRegionName => activeRegion?.name ?? '北區';
  String get activeSiteName => activeRegion?.siteName ?? '';
  bool get isDemoMode => session.value?.user.isDemoGuest ?? true;
  bool get isFormalMode => isLoggedIn && !isDemoMode;
  List<RegionInfo> get authorizedRegions =>
      session.value?.authorizedRegions ?? const [];
  List<String> get permissions => session.value?.permissions ?? const [];

  // Role & Permission UI gating helpers (Backend Worker always remains authoritative!)
  bool hasPermission(String code) => permissions.contains(code);
  bool get isGeneralUser => currentUser?.isGeneralUser ?? false;
  bool get canAccessPhotos => currentUser?.canAccessPhotos ?? true;
  bool get canAccessContractors => currentUser?.canAccessContractors ?? true;
  bool get canMutatePhotos => currentUser?.canMutatePhotos ?? false;
  bool get canMutateAttendance => currentUser?.canMutateAttendance ?? false;

  /// Registers callbacks invoked whenever the user switches regions, switches accounts, or logs out.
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

  /// Restores saved session on startup (from SecureTokenStorage) and re-verifies with `/api/auth/me`.
  Future<bool> restoreSession() async {
    isRestoringSession.value = true;
    try {
      String? savedToken = await _secureStorage.read(_secureTokenKey);
      String? rawMeta = await _storage.getString(_metadataKey);

      // Migrate legacy v1 session token out of plaintext SharedPreferences if present
      if ((savedToken == null || savedToken.isEmpty) && rawMeta == null) {
        final legacyRaw = await _storage.getString(_legacyStorageKey);
        if (legacyRaw != null && legacyRaw.trim().isNotEmpty) {
          final legacy = AuthSessionModel.fromJson(
            Map<String, dynamic>.from(jsonDecode(legacyRaw) as Map),
          );
          if (legacy.token.isNotEmpty && !legacy.isExpired) {
            savedToken = legacy.token;
            await _secureStorage.write(_secureTokenKey, savedToken);
            await _storage.setString(
              _metadataKey,
              jsonEncode(legacy.toMetadataJson()),
            );
          }
          await _storage.remove(_legacyStorageKey);
        }
      }

      if (savedToken == null || savedToken.trim().isEmpty) {
        await _clearPersistedSession();
        return false;
      }

      if (rawMeta != null && rawMeta.trim().isNotEmpty) {
        final parsed = AuthSessionModel.fromJson(
          Map<String, dynamic>.from(jsonDecode(rawMeta) as Map),
          fallbackToken: savedToken,
        );
        if (parsed.isExpired) {
          await _clearPersistedSession();
          return false;
        }
      }

      final verified = await _authApi.fetchMe(savedToken);
      await _applySession(verified, triggerReload: true);
      return true;
    } catch (_) {
      await _clearPersistedSession();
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
    lastExpiredNotice.value = null;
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

  /// Allows formal authenticated users to change their own password via `/api/auth/change-password`.
  Future<void> changeOwnPassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final current = session.value;
    if (current == null || current.token.isEmpty) {
      throw Exception('尚未登入，無法修改密碼。');
    }
    if (current.user.isDemoGuest) {
      throw Exception('公開示範帳號不可變更共用密碼。');
    }
    await _authApi.changePassword(
      token: current.token,
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    // Refresh local profile so mustChangePassword flag clears if set
    if (current.user.mustChangePassword) {
      final updatedUser = AuthUserProfile.fromJson({
        ...current.user.toJson(),
        'mustChangePassword': false,
      });
      final updatedSession = current.copyWith(user: updatedUser);
      await _applySession(updatedSession, triggerReload: false);
    }
  }

  /// Switches active region with mandatory backend verification & full cache wipe.
  Future<void> switchRegion(String targetRegionId) async {
    final normalized = targetRegionId.trim().toUpperCase();
    if (normalized.isEmpty || normalized == activeRegionId) return;
    final current = session.value;
    if (current == null) return;

    isSwitchingRegion.value = true;
    try {
      AuthSessionModel nextSession;
      if (current.user.isDemoGuest) {
        final preset = DemoRegionPreset.byRegionId(normalized);
        final oldToken = current.token;
        nextSession = await _authApi.login(
          username: preset.username,
          password: preset.sandboxPassword,
          regionId: preset.regionId,
        );
        await _authApi.logout(oldToken);
      } else {
        nextSession = await _authApi.switchRegion(
          token: current.token,
          regionId: normalized,
        );
      }

      _notifyClearAllRegionalCaches();
      await _applySession(nextSession, triggerReload: true);
    } finally {
      isSwitchingRegion.value = false;
    }
  }

  /// Handles global HTTP 401 session expiration or remote revocation (e.g. account disabled
  /// or permissions changed by admin). Wipes token + all regional caches immediately.
  Future<void> handleSessionExpired(String reason) async {
    if (_handlingExpiry || session.value == null) return;
    _handlingExpiry = true;
    try {
      lastExpiredNotice.value = reason;
      session.value = null;
      _demoAuthSession.clearAuthorization();
      _notifyClearAllRegionalCaches();
      await _clearPersistedSession();
      if (onSessionExpiredRedirect != null) {
        await onSessionExpiredRedirect!(reason);
      }
    } finally {
      _handlingExpiry = false;
    }
  }

  /// Logs out cleanly: revokes remote session, clears secure token & wipes all regional state.
  Future<void> logout() async {
    final currentToken = token;
    session.value = null;
    _demoAuthSession.clearAuthorization();
    _notifyClearAllRegionalCaches();
    await _clearPersistedSession();
    if (currentToken.isNotEmpty) {
      await _authApi.logout(currentToken);
    }
  }

  Future<void> _clearPersistedSession() async {
    await _secureStorage.delete(_secureTokenKey);
    await _storage.remove(_metadataKey);
    await _storage.remove(_legacyStorageKey);
  }

  Future<void> _applySession(
    AuthSessionModel nextSession, {
    required bool triggerReload,
  }) async {
    session.value = nextSession;
    _syncLegacyWriteSession(nextSession);
    await _secureStorage.write(_secureTokenKey, nextSession.token);
    await _storage.setString(
      _metadataKey,
      jsonEncode(nextSession.toMetadataJson()),
    );
    await _storage.remove(_legacyStorageKey);
    if (triggerReload) {
      await _notifyReloadAllRegionalModules(nextSession.activeRegion.id);
    }
  }

  void _syncLegacyWriteSession(AuthSessionModel s) {
    // Grant session Bearer write authorization to roles allowed to mutate photos or attendance;
    // backend Worker remains authoritative for route-level enforcement!
    if ((s.user.canPerformSiteWrites || s.user.isContractor) &&
        s.token.isNotEmpty) {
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

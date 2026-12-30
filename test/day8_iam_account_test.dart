import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:safesite_app/app/routes/main_shell_view.dart';
import 'package:safesite_app/core/network/api_client.dart';
import 'package:safesite_app/core/network/auth_api_service.dart';
import 'package:safesite_app/core/storage/auth_session_controller.dart';
import 'package:safesite_app/core/storage/demo_auth_session.dart';
import 'package:safesite_app/core/storage/local_storage_service.dart';
import 'package:safesite_app/core/storage/secure_token_storage.dart';
import 'package:safesite_app/data/models/auth_models.dart';
import 'package:safesite_app/data/models/esg_models.dart';
import 'package:safesite_app/data/repositories/esg_repository.dart';
import 'package:safesite_app/modules/auth/account_profile_view.dart';
import 'package:safesite_app/modules/home/esg_controller.dart';
import 'package:safesite_app/modules/home/home_dashboard_view.dart';

class _InMemoryStorage implements KeyValueStorage {
  final Map<String, String> data = {};

  @override
  Future<String?> getString(String key) async => data[key];

  @override
  Future<void> remove(String key) async => data.remove(key);

  @override
  Future<void> setString(String key, String value) async => data[key] = value;
}

class _FakeEsgRepo implements EsgRepository {
  @override
  Future<EsgOverviewModel> getOverview({
    required String regionId,
    int year = 2026,
    String period = 'YTD',
  }) async {
    return EsgOverviewModel.fromJson({
      'year': year,
      'period': period,
      'periodLabel': '2026 年度累計',
      'regionId': regionId,
      'kpis': EsgKpiCardModel.emptyPlaceholders()
          .map(
            (e) => {
              'code': e.code,
              'name': e.name,
              'unit': e.unit,
              'value': 0,
              'target2026Label': e.target2026Label,
              'target2030Label': e.target2030Label,
              'status': 'GREEN',
            },
          )
          .toList(),
      'monthlyTrends': const [],
      'lastUpdatedAt': '2026-12-30T00:00:00Z',
    });
  }
}

class _FakeWidgetAuthApi extends AuthApiService {
  _FakeWidgetAuthApi() : super(ApiClient());

  bool changePasswordCalled = false;

  @override
  Future<AuthSessionModel> login({
    required String username,
    required String password,
    String? regionId,
  }) async {
    final isGeneral = username == 'worker_north';
    final isDemo = username.startsWith('demo_');
    return AuthSessionModel.fromJson({
      'ok': true,
      'token': 'tok-secure-${isGeneral ? 'general' : 'formal'}-abcdef123456',
      'expiresAt': DateTime.now()
          .add(const Duration(hours: 12))
          .toIso8601String(),
      'user': {
        'id': isGeneral ? 'USR-GEN-NORTH' : 'USR-EHS-NORTH',
        'username': username,
        'displayName': isGeneral ? '陳志明（北區一般人員）' : '林雅婷（北區工安）',
        'companyName': '晶曜廠務工安處',
        'contractorId': isGeneral ? 'CTR-001' : null,
        'roleCode': isGeneral ? 'GENERAL_USER' : 'SAFETY_OFFICER',
        'roleName': isGeneral ? '一般人員' : '工安人員',
        'safetyTierCode': isGeneral ? 'FIELD_WORKER' : 'TIER_2',
        'safetyTierName': isGeneral ? '現場作業人員（非管理職）' : '第二級：安全管理中心／專任工安人員',
        'primaryRegionId': 'NORTH',
        'primaryRegionName': '北區',
        'primarySiteId': 'SITE-FAB-X1',
        'primarySiteName': '新竹先進製程晶圓廠新建工程 (Fab-X1)',
        'assignedRegionIds': ['NORTH'],
        'assignedProjectIds': ['SITE-FAB-X1'],
        'status': 'ACTIVE',
        'isDemo': isDemo,
        'mustChangePassword': false,
      },
      'authorizedRegions': [RegionInfo.fallbackRegions.first.toJson()],
      'activeRegion': RegionInfo.fallbackRegions.first.toJson(),
      'permissions': isGeneral
          ? ['PAGE_HOME', 'PAGE_REGULATIONS', 'PAGE_ATTENDANCE_SELF']
          : [
              'PAGE_HOME',
              'PAGE_REGULATIONS',
              'PAGE_PHOTOS',
              'PAGE_CONTRACTORS',
              'PAGE_ATTENDANCE',
              'DATA_CREATE_PHOTO',
              'DATA_CREATE_ATTENDANCE',
            ],
    });
  }

  @override
  Future<void> changePassword({
    required String token,
    required String currentPassword,
    required String newPassword,
  }) async {
    changePasswordCalled = true;
  }

  @override
  Future<void> logout(String token) async {}
}

class _Day8MockAdapter implements HttpClientAdapter {
  bool failNextProtectedWith401 = false;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.path;
    final headers = {
      Headers.contentTypeHeader: ['application/json; charset=utf-8'],
    };

    if (failNextProtectedWith401 && !path.contains('/api/auth/login')) {
      failNextProtectedWith401 = false;
      return ResponseBody.fromString(
        jsonEncode({'ok': false, 'error': '登入工作階段已過期或遭撤銷，請重新登入。'}),
        401,
        headers: headers,
      );
    }

    if (path.contains('/api/auth/login')) {
      return ResponseBody.fromString(
        jsonEncode({
          'ok': true,
          'token': 'tok-secure-formal-abcdef123456',
          'expiresAt': DateTime.now()
              .add(const Duration(hours: 12))
              .toIso8601String(),
          'user': {
            'id': 'USR-EHS-NORTH',
            'username': 'ehs_north',
            'displayName': '林雅婷（北區工安）',
            'companyName': '晶曜廠務工安處',
            'contractorId': null,
            'roleCode': 'SAFETY_OFFICER',
            'roleName': '工安人員',
            'primaryRegionId': 'NORTH',
            'primaryRegionName': '北區',
            'primarySiteId': 'SITE-FAB-X1',
            'primarySiteName': '新竹先進製程晶圓廠新建工程 (Fab-X1)',
            'assignedRegionIds': ['NORTH'],
            'status': 'ACTIVE',
            'isDemo': false,
            'mustChangePassword': false,
          },
          'authorizedRegions': [RegionInfo.fallbackRegions.first.toJson()],
          'activeRegion': RegionInfo.fallbackRegions.first.toJson(),
          'permissions': ['PAGE_HOME', 'PAGE_REGULATIONS'],
        }),
        200,
        headers: headers,
      );
    }

    return ResponseBody.fromString(
      jsonEncode({'ok': true, 'loggedOut': true}),
      200,
      headers: headers,
    );
  }
}

void main() {
  setUp(() {
    Get.testMode = true;
    Get.reset();
  });

  tearDown(() {
    Get.reset();
  });

  test(
    'Day 8: Bearer token is persisted ONLY in SecureTokenStorage, never plaintext KeyValueStorage',
    () async {
      final adapter = _Day8MockAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://test.safesite.local'))
        ..httpClientAdapter = adapter;
      final apiClient = ApiClient(customDio: dio);
      final authApi = AuthApiService(apiClient);
      final plainStorage = _InMemoryStorage();
      final secureStorage = InMemorySecureTokenStorage();
      final demoSession = DemoAuthSessionService();

      final auth = AuthSessionController(
        authApi,
        plainStorage,
        demoSession,
        secureStorage: secureStorage,
      );

      await auth.login(
        username: 'ehs_north',
        password: 'ValidPassword#1',
        regionId: 'NORTH',
      );

      final storedToken = await secureStorage.read(
        'safesite_session_bearer_token_v1',
      );
      expect(storedToken, contains('tok-secure-formal'));

      final rawMeta =
          await plainStorage.getString('safesite_auth_session_meta_v2') ?? '';
      expect(rawMeta, isNotEmpty);
      expect(rawMeta.contains('tok-secure-formal'), isFalse);

      await auth.logout();
      expect(
        await secureStorage.read('safesite_session_bearer_token_v1'),
        isNull,
      );
      expect(
        await plainStorage.getString('safesite_auth_session_meta_v2'),
        isNull,
      );
    },
  );

  test(
    'Day 8: Global HTTP 401 triggers session timeout, wipes regional caches & redirects',
    () async {
      final adapter = _Day8MockAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://test.safesite.local'))
        ..httpClientAdapter = adapter;
      final apiClient = ApiClient(customDio: dio);
      final authApi = AuthApiService(apiClient);
      final plainStorage = _InMemoryStorage();
      final secureStorage = InMemorySecureTokenStorage();
      final demoSession = DemoAuthSessionService();

      var cachesCleared = false;
      String? redirectReason;

      final auth = AuthSessionController(
        authApi,
        plainStorage,
        demoSession,
        secureStorage: secureStorage,
        onSessionExpiredRedirect: (reason) async {
          redirectReason = reason;
        },
      );
      apiClient.onUnauthorized = auth.handleSessionExpired;
      auth.registerRegionalHooks(
        onClearPreviousRegion: () => cachesCleared = true,
        onLoadNewRegion: (_) async {},
      );

      await auth.login(
        username: 'ehs_north',
        password: 'ValidPassword#1',
        regionId: 'NORTH',
      );
      cachesCleared = false;

      adapter.failNextProtectedWith401 = true;
      await expectLater(
        () => authApi.fetchMe(auth.token),
        throwsA(isA<ApiException>()),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(auth.isLoggedIn, isFalse);
      expect(cachesCleared, isTrue);
      expect(redirectReason, contains('工作階段已過期或遭撤銷'));
      expect(
        await secureStorage.read('safesite_session_bearer_token_v1'),
        isNull,
      );
    },
  );

  testWidgets(
    'Day 8: AccountProfileView shows role/region/site and allows formal password change',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 1300);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeAuthApi = _FakeWidgetAuthApi();
      final auth = Get.put<AuthSessionController>(
        AuthSessionController(
          fakeAuthApi,
          _InMemoryStorage(),
          DemoAuthSessionService(),
          secureStorage: InMemorySecureTokenStorage(),
        ),
      );

      await auth.login(
        username: 'ehs_north',
        password: 'ValidPassword#1',
        regionId: 'NORTH',
      );

      await tester.pumpWidget(const GetMaterialApp(home: AccountProfileView()));
      await tester.pumpAndSettle();

      expect(find.text('個人帳號與安全'), findsOneWidget);
      expect(find.text('林雅婷（北區工安）'), findsOneWidget);
      expect(find.text('工安人員 (SAFETY_OFFICER)'), findsOneWidget);
      expect(find.text('正式帳號'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('profile_current_pwd_field')),
        'ValidPassword#1',
      );
      await tester.enterText(
        find.byKey(const Key('profile_new_pwd_field')),
        'NewStrongPass#2027',
      );
      await tester.enterText(
        find.byKey(const Key('profile_confirm_pwd_field')),
        'NewStrongPass#2027',
      );
      await tester.ensureVisible(
        find.byKey(const Key('profile_submit_pwd_btn')),
      );
      await tester.tap(find.byKey(const Key('profile_submit_pwd_btn')));
      await tester.pumpAndSettle();

      expect(fakeAuthApi.changePasswordCalled, isTrue);
      expect(find.textContaining('密碼已更新'), findsOneWidget);
    },
  );

  testWidgets(
    'Day 8: GENERAL_USER sees only AI QA and personal attendance on HomeDashboardView',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeAuthApi = _FakeWidgetAuthApi();
      final auth = Get.put<AuthSessionController>(
        AuthSessionController(
          fakeAuthApi,
          _InMemoryStorage(),
          DemoAuthSessionService(),
          secureStorage: InMemorySecureTokenStorage(),
        ),
      );
      Get.put<MainShellController>(MainShellController());
      Get.put<EsgController>(EsgController(_FakeEsgRepo(), auth));

      await auth.login(
        username: 'worker_north',
        password: 'WorkerPassword#1',
        regionId: 'NORTH',
      );

      await tester.pumpWidget(const GetMaterialApp(home: HomeDashboardView()));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('home_profile_btn')), findsOneWidget);
      expect(find.byKey(const Key('home_feature_entry_1')), findsOneWidget);
      expect(find.byKey(const Key('home_feature_entry_4')), findsOneWidget);
      expect(find.byKey(const Key('home_feature_entry_2')), findsNothing);
      expect(find.byKey(const Key('home_feature_entry_3')), findsNothing);
    },
  );
}

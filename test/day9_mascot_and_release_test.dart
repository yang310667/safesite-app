import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:safesite_app/app/routes/main_shell_view.dart';
import 'package:safesite_app/core/network/api_client.dart';
import 'package:safesite_app/core/network/auth_api_service.dart';
import 'package:safesite_app/core/storage/auth_session_controller.dart';
import 'package:safesite_app/core/storage/demo_auth_session.dart';
import 'package:safesite_app/core/storage/local_storage_service.dart';
import 'package:safesite_app/core/storage/mascot_preference_controller.dart';
import 'package:safesite_app/core/storage/secure_token_storage.dart';
import 'package:safesite_app/data/models/auth_models.dart';
import 'package:safesite_app/data/models/esg_models.dart';
import 'package:safesite_app/data/repositories/esg_repository.dart';
import 'package:safesite_app/modules/auth/account_profile_view.dart';
import 'package:safesite_app/modules/home/esg_controller.dart';
import 'package:safesite_app/modules/home/home_dashboard_view.dart';
import 'package:safesite_app/modules/home/widgets/black_cat_mascot.dart';

class _MemStorage implements KeyValueStorage {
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

void main() {
  setUp(() {
    Get.testMode = true;
    Get.reset();
  });

  tearDown(() {
    Get.reset();
  });

  testWidgets(
    'Day 9: BlackCatMascot animates, responds to tap with hearts, pauses on background & respects Reduce Motion',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: BlackCatMascot(
                isHomeTabActive: true,
                enabled: true,
                randomSeed: 7,
                allowRepeatInTests: true,
              ),
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('home_black_cat_mascot')), findsOneWidget);
      expect(find.text('SafeSite 巡檢小黑貓'), findsOneWidget);

      // Pump several animation frames (running + edge turnaround + state changes)
      for (int i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 120));
      }

      // Tap cat -> cute heart burst & safety cheer bubble appears!
      await tester.tap(find.byKey(const Key('black_cat_tap_target')));
      await tester.pump();
      expect(find.byKey(const Key('black_cat_heart_bubble')), findsOneWidget);

      // Background lifecycle stops ticker cleanly
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();

      // Leaving Home tab stops ticker cleanly
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: BlackCatMascot(
                isHomeTabActive: false,
                enabled: true,
                allowRepeatInTests: true,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // System Reduce Motion disables animation loop & shows notice
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: Scaffold(
              body: Center(
                child: BlackCatMascot(
                  isHomeTabActive: true,
                  enabled: true,
                  allowRepeatInTests: true,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('已依系統減少動態'), findsOneWidget);
    },
  );

  testWidgets(
    'Day 9: Mascot toggle in AccountProfileView persists preference & hides mascot on Home',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final storage = _MemStorage();
      final mascotPref = Get.put<MascotPreferenceController>(
        MascotPreferenceController(storage),
      );
      final initialSession = AuthSessionModel.fromJson({
        'token': 'tok-demo-mascot-test-123456',
        'expiresAt': DateTime.now()
            .add(const Duration(hours: 12))
            .toIso8601String(),
        'user': {
          'id': 'USR-DEMO-NORTH',
          'username': 'demo_north',
          'displayName': '北區工安示範帳號',
          'companyName': 'SafeSite 北區示範',
          'roleCode': 'SAFETY_OFFICER',
          'roleName': '工安人員',
          'primaryRegionId': 'NORTH',
          'primaryRegionName': '北區',
          'primarySiteId': 'SITE-FAB-X1',
          'primarySiteName': '新竹 Fab-X1',
          'assignedRegionIds': ['NORTH'],
          'status': 'ACTIVE',
          'isDemo': true,
          'mustChangePassword': false,
        },
        'authorizedRegions': [RegionInfo.fallbackRegions.first.toJson()],
        'activeRegion': RegionInfo.fallbackRegions.first.toJson(),
        'permissions': ['PAGE_HOME', 'PAGE_REGULATIONS'],
      });

      final auth = Get.put<AuthSessionController>(
        AuthSessionController(
          AuthApiService(ApiClient()),
          storage,
          DemoAuthSessionService(),
          secureStorage: InMemorySecureTokenStorage(),
          initialSession: initialSession,
        ),
      );
      Get.put<MainShellController>(MainShellController());
      Get.put<EsgController>(EsgController(_FakeEsgRepo(), auth));

      // Verify Home shows mascot initially
      await tester.pumpWidget(const GetMaterialApp(home: HomeDashboardView()));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home_black_cat_mascot')), findsOneWidget);

      // Open AccountProfileView & toggle mascot OFF
      await tester.pumpWidget(const GetMaterialApp(home: AccountProfileView()));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('profile_mascot_toggle')), findsOneWidget);
      await tester.tap(find.byKey(const Key('profile_mascot_toggle')));
      await tester.pumpAndSettle();

      expect(mascotPref.isEnabled.value, isFalse);
      expect(
        await storage.getString('safesite_mascot_animation_enabled_v1'),
        'false',
      );

      // Return to Home -> mascot cleanly hidden!
      await tester.pumpWidget(const GetMaterialApp(home: HomeDashboardView()));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home_black_cat_mascot')), findsNothing);
    },
  );
}

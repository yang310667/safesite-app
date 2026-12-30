import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/storage/auth_session_controller.dart';
import '../../modules/attendance/attendance_view.dart';
import '../../modules/contractors/contractors_view.dart';
import '../../modules/home/home_dashboard_view.dart';
import '../../modules/photos/photos_view.dart';
import '../../modules/qa/qa_controller.dart';
import '../../modules/qa/qa_view.dart';
import '../theme/app_colors.dart';

class MainShellController extends GetxController {
  static const int tabHome = 0;
  static const int tabQa = 1;
  static const int tabPhotos = 2;
  static const int tabContractors = 3;
  static const int tabAttendance = 4;

  // Stores logical tab id (`tabHome`..`tabAttendance`) so dynamic role filtering never corrupts active screen
  final RxInt currentIndex = tabHome.obs;

  void selectTab(int logicalTabId) {
    if (logicalTabId < tabHome || logicalTabId > tabAttendance) return;
    if (Get.isRegistered<AuthSessionController>()) {
      final auth = Get.find<AuthSessionController>();
      if (logicalTabId == tabPhotos && !auth.canAccessPhotos) return;
      if (logicalTabId == tabContractors && !auth.canAccessContractors) return;
    }
    final enteringQaFromOtherTab =
        logicalTabId == tabQa && currentIndex.value != tabQa;
    currentIndex.value = logicalTabId;
    // Day 7: Re-entering QA from Home or any other tab starts with a clean query state.
    if (enteringQaFromOtherTab && Get.isRegistered<QaController>()) {
      Get.find<QaController>().resetForFreshEntry();
    }
  }
}

class _ShellTabSpec {
  final int logicalId;
  final NavigationDestination destination;

  const _ShellTabSpec({required this.logicalId, required this.destination});
}

class MainShellView extends GetView<MainShellController> {
  const MainShellView({super.key});

  static const List<Widget> _pages = [
    HomeDashboardView(),
    QaView(),
    PhotosView(),
    ContractorsView(),
    AttendanceView(),
  ];

  List<_ShellTabSpec> _visibleTabs(AuthSessionController? auth) {
    final canPhotos = auth?.canAccessPhotos ?? true;
    final canContractors = auth?.canAccessContractors ?? true;
    final isGeneral = auth?.isGeneralUser ?? false;

    return [
      const _ShellTabSpec(
        logicalId: MainShellController.tabHome,
        destination: NavigationDestination(
          icon: Icon(Icons.dashboard_outlined),
          selectedIcon: Icon(Icons.dashboard_rounded),
          label: '首頁',
        ),
      ),
      const _ShellTabSpec(
        logicalId: MainShellController.tabQa,
        destination: NavigationDestination(
          icon: Icon(Icons.gavel_outlined),
          selectedIcon: Icon(Icons.gavel_rounded),
          label: '法規快查',
        ),
      ),
      if (canPhotos)
        const _ShellTabSpec(
          logicalId: MainShellController.tabPhotos,
          destination: NavigationDestination(
            icon: Icon(Icons.photo_camera_outlined),
            selectedIcon: Icon(Icons.photo_camera_rounded),
            label: '照片紀錄',
          ),
        ),
      if (canContractors)
        const _ShellTabSpec(
          logicalId: MainShellController.tabContractors,
          destination: NavigationDestination(
            icon: Icon(Icons.business_outlined),
            selectedIcon: Icon(Icons.business_rounded),
            label: '承攬商',
          ),
        ),
      _ShellTabSpec(
        logicalId: MainShellController.tabAttendance,
        destination: NavigationDestination(
          icon: const Icon(Icons.badge_outlined),
          selectedIcon: const Icon(Icons.badge_rounded),
          label: isGeneral ? '個人進場' : '人員進場',
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final auth = Get.isRegistered<AuthSessionController>()
        ? Get.find<AuthSessionController>()
        : null;

    return Obx(() {
      // Touch auth.session so NavigationBar reacts immediately when switching roles/accounts
      final _ = auth?.session.value;
      final tabs = _visibleTabs(auth);
      final activeLogical = controller.currentIndex.value;
      final navIdx = tabs.indexWhere((t) => t.logicalId == activeLogical);
      final effectiveNavIndex = navIdx >= 0 ? navIdx : 0;
      final effectivePageIndex = tabs[effectiveNavIndex].logicalId;

      return Scaffold(
        body: IndexedStack(index: effectivePageIndex, children: _pages),
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: NavigationBar(
            selectedIndex: effectiveNavIndex,
            onDestinationSelected: (idx) =>
                controller.selectTab(tabs[idx].logicalId),
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            destinations: tabs.map((t) => t.destination).toList(),
          ),
        ),
      );
    });
  }
}

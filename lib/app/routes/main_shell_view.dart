import 'package:flutter/material.dart';
import 'package:get/get.dart';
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

  // Day 6: Default post-login tab is Home (ESG Safety Performance + 4 core entries)
  final RxInt currentIndex = tabHome.obs;

  void selectTab(int index) {
    if (index < 0 || index > tabAttendance) return;
    final enteringQaFromOtherTab =
        index == tabQa && currentIndex.value != tabQa;
    currentIndex.value = index;
    // Day 7: Re-entering QA from Home or any other tab starts with a clean query state.
    // Opening an article detail route and pressing Back does NOT invoke selectTab,
    // so the current query and answer remain preserved.
    if (enteringQaFromOtherTab && Get.isRegistered<QaController>()) {
      Get.find<QaController>().resetForFreshEntry();
    }
  }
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

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Scaffold(
        body: IndexedStack(
          index: controller.currentIndex.value,
          children: _pages,
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: NavigationBar(
            selectedIndex: controller.currentIndex.value,
            onDestinationSelected: controller.selectTab,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard_rounded),
                label: '首頁',
              ),
              NavigationDestination(
                icon: Icon(Icons.gavel_outlined),
                selectedIcon: Icon(Icons.gavel_rounded),
                label: '法規快查',
              ),
              NavigationDestination(
                icon: Icon(Icons.photo_camera_outlined),
                selectedIcon: Icon(Icons.photo_camera_rounded),
                label: '照片紀錄',
              ),
              NavigationDestination(
                icon: Icon(Icons.business_outlined),
                selectedIcon: Icon(Icons.business_rounded),
                label: '承攬商',
              ),
              NavigationDestination(
                icon: Icon(Icons.badge_outlined),
                selectedIcon: Icon(Icons.badge_rounded),
                label: '人員進場',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

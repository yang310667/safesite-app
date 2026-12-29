import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../modules/attendance/attendance_view.dart';
import '../../modules/contractors/contractors_view.dart';
import '../../modules/photos/photos_view.dart';
import '../../modules/qa/qa_view.dart';
import '../theme/app_colors.dart';

class MainShellController extends GetxController {
  // Default to index 0: 法規快查
  final RxInt currentIndex = 0.obs;

  void selectTab(int index) {
    currentIndex.value = index;
  }
}

class MainShellView extends GetView<MainShellController> {
  const MainShellView({super.key});

  static const List<Widget> _pages = [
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
            destinations: const [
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

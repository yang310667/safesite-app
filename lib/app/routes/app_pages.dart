import 'package:get/get.dart';
import 'app_routes.dart';
import 'main_shell_view.dart';

class AppPages {
  AppPages._();

  static final List<GetPage<dynamic>> pages = [
    GetPage<dynamic>(name: AppRoutes.home, page: () => const MainShellView()),
  ];
}

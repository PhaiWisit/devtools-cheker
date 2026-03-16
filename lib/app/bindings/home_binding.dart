import 'package:get/get.dart';

import '../../controllers/home_controller.dart';
import '../../core/util/command_runner.dart';

class HomeBinding extends Bindings {
  @override
  void dependencies() {
    // Register permanently so HomeController (fenix) can always resolve it.
    if (!Get.isRegistered<CommandRunner>()) {
      Get.put<CommandRunner>(CommandRunner(), permanent: true);
    }
    Get.lazyPut<HomeController>(
      () => HomeController(Get.find<CommandRunner>()),
      fenix: true,
    );
  }
}

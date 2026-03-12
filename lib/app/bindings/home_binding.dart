import 'package:get/get.dart';

import '../../controllers/home_controller.dart';
import '../../core/util/command_runner.dart';

class HomeBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CommandRunner>(() => CommandRunner());
    Get.lazyPut<HomeController>(
      () => HomeController(Get.find<CommandRunner>()),
      fenix: true,
    );
  }
}

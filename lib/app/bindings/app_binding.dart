import 'package:get/get.dart';
import '../controllers/app_controller.dart';
import '../../data/repositories/repositories.dart';
class AppBinding extends Bindings {
  @override void dependencies(){
    Get.put<AppController>(AppController(HiveStore()),permanent:true);
  }
}

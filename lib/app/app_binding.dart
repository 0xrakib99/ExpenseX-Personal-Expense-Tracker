import 'package:get/get.dart';
import 'package:expensex/presentation/controllers/app_controller.dart';
import 'package:expensex/data/local/hive_store.dart';
// Composition root: data-layer HiveStore is injected into the
// presentation controller, which only knows the domain Store contract.
class AppBinding extends Bindings {
  @override void dependencies(){
    if(!Get.isRegistered<AppController>()){
      Get.put<AppController>(AppController(HiveStore()),permanent:true);
    }
  }
}

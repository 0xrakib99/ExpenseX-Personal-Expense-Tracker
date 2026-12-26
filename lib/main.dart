import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:expensex/app/app_binding.dart';
import 'package:expensex/data/local/hive_store.dart';
import 'package:expensex/presentation/controllers/app_controller.dart';
import 'package:expensex/app/app_routes.dart';
import 'package:expensex/core/localization/translations.dart';
import 'package:expensex/core/theme/app_theme.dart';
import 'package:expensex/presentation/views/splash/splash_view.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await initializeDateFormatting('bn');
  await initializeDateFormatting('en');
  Get.put<AppController>(AppController(HiveStore()),permanent:true);
  runApp(const ExpenseXApp());
}
class ExpenseXApp extends StatelessWidget {
  const ExpenseXApp({super.key});
  @override Widget build(BuildContext context){
    return ScreenUtilInit(designSize:const Size(390,844),
      minTextAdapt:true,splitScreenMode:true,
      builder:(context,child){
        final c=Get.find<AppController>();
        // Simple user choices (language, theme) rebuild the app shell
        // reactively; navigation and screen state are preserved.
        return Obx(()=>GetMaterialApp(
          title:'ExpenseX',debugShowCheckedModeBanner:false,
          translations:AppTranslations(),
          locale:c.lang.value=='en'
            ?const Locale('en','US'):const Locale('bn','BD'),
          fallbackLocale:const Locale('bn','BD'),
          theme:AppTheme.light(),darkTheme:AppTheme.dark(),
          themeMode:c.dark.value?ThemeMode.dark:ThemeMode.light,
          initialBinding:AppBinding(),
          getPages:AppRoutes.pages,
          home:const SplashView()));
      });
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'app/bindings/app_binding.dart';
import 'app/controllers/app_controller.dart';
import 'app/routes/app_routes.dart';
import 'app/services/translations.dart';
import 'core/theme/app_theme.dart';
import 'modules/splash/splash_view.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await initializeDateFormatting('bn');
  await initializeDateFormatting('en');
  runApp(const ExpenseXApp());
}
class ExpenseXApp extends StatelessWidget {
  const ExpenseXApp({super.key});
  @override Widget build(BuildContext context){
    return ScreenUtilInit(designSize:const Size(390,844),
      minTextAdapt:true,splitScreenMode:true,
      builder:(context,child){
        final c=Get.isRegistered<AppController>()
          ?Get.find<AppController>():null;
        return GetMaterialApp(
          title:'ExpenseX',debugShowCheckedModeBanner:false,
          translations:AppTranslations(),
          locale:c?.lang.value=='en'
            ?const Locale('en','US'):const Locale('bn','BD'),
          fallbackLocale:const Locale('bn','BD'),
          theme:AppTheme.light(),darkTheme:AppTheme.dark(),
          themeMode:(c?.dark.value??false)?ThemeMode.dark:ThemeMode.light,
          initialBinding:AppBinding(),
          getPages:AppRoutes.pages,
          home:const SplashView());
      });
  }
}

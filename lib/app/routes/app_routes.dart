import 'package:get/get.dart';
import '../../modules/budget/budget_view.dart';
import '../../modules/categories/categories_view.dart';
import '../../modules/dashboard/dashboard_view.dart';
import '../../modules/onboarding/onboarding_view.dart';
import '../../modules/reports/reports_view.dart';
import '../../modules/settings/settings_view.dart';
import '../../modules/splash/splash_view.dart';
import '../../modules/transactions/transactions_view.dart';
class AppRoutes {
  static const splash='/'; static const onboarding='/onboarding';
  static const main='/main'; static const history='/history';
  static const categories='/categories'; static const budget='/budget';
  static const reports='/reports'; static const settings='/settings';
  static final pages=[
    GetPage(name:splash,page:()=>const SplashView()),
    GetPage(name:onboarding,page:()=>const OnboardingView()),
    GetPage(name:main,page:()=>const MainView()),
    GetPage(name:history,page:()=>const TransactionsView()),
    GetPage(name:categories,page:()=>const CategoriesView()),
    GetPage(name:budget,page:()=>const BudgetView()),
    GetPage(name:reports,page:()=>const ReportsView()),
    GetPage(name:settings,page:()=>const SettingsView()),
  ];
}

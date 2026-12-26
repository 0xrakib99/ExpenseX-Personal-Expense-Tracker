import 'package:get/get.dart';
import 'package:expensex/presentation/views/budget/budget_view.dart';
import 'package:expensex/presentation/views/categories/categories_view.dart';
import 'package:expensex/presentation/views/dashboard/dashboard_view.dart';
import 'package:expensex/presentation/views/analytics/analytics_view.dart';
import 'package:expensex/presentation/views/settings/settings_view.dart';
import 'package:expensex/presentation/views/splash/splash_view.dart';
import 'package:expensex/presentation/views/transactions/transactions_view.dart';
class AppRoutes {
  static const splash='/';
  static const main='/main'; static const history='/history';
  static const categories='/categories'; static const budget='/budget';
  static const analytics='/analytics'; static const settings='/settings';
  static final pages=[
    GetPage(name:splash,page:()=>const SplashView()),
    GetPage(name:main,page:()=>const MainView()),
    GetPage(name:history,page:()=>const TransactionsView()),
    GetPage(name:categories,page:()=>const CategoriesView()),
    GetPage(name:budget,page:()=>const BudgetView()),
    GetPage(name:analytics,page:()=>const AnalyticsView()),
    GetPage(name:settings,page:()=>const SettingsView()),
  ];
}

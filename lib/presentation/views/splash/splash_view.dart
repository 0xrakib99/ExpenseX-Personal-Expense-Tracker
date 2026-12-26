import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:expensex/presentation/controllers/app_controller.dart';
import 'package:expensex/presentation/views/dashboard/dashboard_view.dart';
import 'package:expensex/presentation/views/settings/lock_view.dart';

class SplashView extends StatefulWidget {
  const SplashView({super.key});
  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> {
  @override
  void initState() {
    super.initState();
    _go();
  }

  Future<void> _go() async {
    final c = Get.find<AppController>();
    await Future.wait([
      c.load(),
      Future<void>.delayed(const Duration(milliseconds: 1100)),
    ]);
    await c.notifications.init();
    if (!mounted) return;
    if (c.lockEnabled.value) {
      Get.offAll(() => const LockView());
    } else {
      Get.offAll(() => const MainView());
    }
  }

  // Rakib's logo, responsive with ScreenUtil: centred, contained and
  // never full-screen, so it does not look too big or get cropped.
  @override
  Widget build(BuildContext context) {
    final logoSize = 240.w;
    return Scaffold(
      body: Container(
        width: MediaQuery.sizeOf(context).width,
        height: MediaQuery.sizeOf(context).height,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2A0A5E), Color(0xFF12042B)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 40.w),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(52.r),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF7C3AED).withValues(alpha: 0.45),
                      blurRadius: 36.r,
                      offset: Offset(0, 14.h),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(52.r),
                  child: Image.asset(
                    'assets/icon/expensex_splash.jpg',
                    key: const Key('splashLogo'),
                    width: logoSize,
                    height: logoSize,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

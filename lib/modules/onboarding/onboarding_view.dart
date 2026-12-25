import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/controllers/app_controller.dart';
import '../../core/theme/app_theme.dart';
import '../dashboard/dashboard_view.dart';

/// First-launch intro (v10). Always dark premium, matching the Home /
/// Activity design, whichever theme the app itself is set to. Shown once
/// (persisted `onboarded` flag, see SplashView); Settings can replay it.
class OnboardingView extends StatefulWidget {
  const OnboardingView({super.key, this.replay = false});

  /// True when opened again from Settings: finishing just goes back,
  /// it does not reset anything.
  final bool replay;

  @override
  State<OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends State<OnboardingView> {
  static const _bg = Color(0xFF0D0618);
  static const _card = Color(0xFF1B1230);
  static const _cardLine = Color(0xFF2E2150);
  static const _muted = Color(0xFFB9B3CC);

  final _page = PageController();
  final _name = TextEditingController();
  int _index = 0;
  bool _finishing = false;

  @override
  void dispose() {
    _page.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    await Get.find<AppController>().completeOnboarding(_name.text);
    if (!mounted) return;
    if (widget.replay) {
      Get.back();
    } else {
      Get.offAll(() => const MainView());
    }
  }

  void _next() {
    if (_index < 2) {
      _page.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = <({Widget art, String title, String body})>[
      (
        art: const _TrackArt(),
        title: 'onboard1Title'.tr,
        body: 'onboard1Body'.tr,
      ),
      (
        art: const _VoiceArt(),
        title: 'onboard2Title'.tr,
        body: 'onboard2Body'.tr,
      ),
      (
        art: const _AnalyticsArt(),
        title: 'onboard3Title'.tr,
        body: 'onboard3Body'.tr,
      ),
    ];
    final last = _index == pages.length - 1;
    return Scaffold(
      backgroundColor: _bg,
      body: Stack(
        children: [
          // One soft purple glow, top corner only — the rest stays plain.
          Positioned(
            top: -120,
            right: -80,
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppTheme.purple.withValues(alpha: .35),
                    AppTheme.purple.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppTheme.lime,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.account_balance_wallet_rounded,
                          color: Colors.black,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Flexible(
                        child: Text(
                          'ExpenseX',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: _finish,
                        style: TextButton.styleFrom(
                          foregroundColor: _muted,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        child: Text(
                          'skip'.tr,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _page,
                      onPageChanged: (i) => setState(() => _index = i),
                      itemCount: pages.length,
                      itemBuilder: (_, i) => _Page(
                        art: pages[i].art,
                        title: pages[i].title,
                        body: pages[i].body,
                      ),
                    ),
                  ),
                  if (last) ...[
                    TextField(
                      controller: _name,
                      style: const TextStyle(color: Colors.white),
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _finish(),
                      decoration: InputDecoration(
                        labelText: 'nameOptional'.tr,
                        labelStyle: const TextStyle(color: _muted),
                        prefixIcon: const Icon(
                          Icons.person_outline,
                          color: _muted,
                        ),
                        filled: true,
                        fillColor: _card,
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(color: _cardLine),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(
                            color: AppTheme.lime,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Row(
                    children: [
                      for (var i = 0; i < pages.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          width: _index == i ? 26 : 8,
                          height: 8,
                          margin: const EdgeInsets.only(right: 6),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(99),
                            color: _index == i
                                ? AppTheme.lime
                                : Colors.white.withValues(alpha: .22),
                          ),
                        ),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton(
                            onPressed: _next,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.lime,
                              foregroundColor: Colors.black,
                              minimumSize: const Size(0, 54),
                              padding: EdgeInsets.symmetric(
                                horizontal: last ? 24 : 24,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(99),
                              ),
                              textStyle: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    last ? 'getStarted'.tr : 'next'.tr,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(Icons.arrow_forward_rounded),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Page extends StatelessWidget {
  const _Page({required this.art, required this.title, required this.body});
  final Widget art;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final artHeight = (box.maxHeight * .58).clamp(255.0, 300.0);
        return SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 18),
              SizedBox(
                height: artHeight,
                width: box.maxWidth,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.topCenter,
                  child: SizedBox(width: box.maxWidth, child: art),
                ),
              ),
              const SizedBox(height: 30),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                body,
                style: const TextStyle(
                  color: _OnboardingViewState._muted,
                  fontSize: 15.5,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}

BoxDecoration _artCard() => BoxDecoration(
  color: _OnboardingViewState._card,
  borderRadius: BorderRadius.circular(24),
  border: Border.all(color: _OnboardingViewState._cardLine),
);

/// Page 1: a small piece of the real Home screen — purple balance card
/// over two transaction rows.
class _TrackArt extends StatelessWidget {
  const _TrackArt();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF8B5CF6), AppTheme.purpleDark],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'availableFunds'.tr,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: .8),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                '৳ 24,850',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 29,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _miniStat(
                      Icons.arrow_downward_rounded,
                      'income'.tr,
                      '৳ 30,000',
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _miniStat(
                      Icons.arrow_upward_rounded,
                      'expense'.tr,
                      '৳ 5,150',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _txRow(
          Icons.shopping_basket_rounded,
          AppTheme.lime,
          'categories'.tr,
          '- ৳ 450',
          AppTheme.expenseDark,
        ),
        const SizedBox(height: 8),
        _txRow(
          Icons.work_rounded,
          const Color(0xFFB79CFF),
          'income'.tr,
          '+ ৳ 30,000',
          AppTheme.incomeDark,
        ),
      ],
    );
  }

  Widget _miniStat(IconData icon, String label, String amount) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .18),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: Colors.white, size: 15),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .75),
                    fontSize: 11.5,
                  ),
                ),
                Text(
                  amount,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _txRow(
    IconData icon,
    Color tint,
    String label,
    String amount,
    Color amountColor,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: _artCard(),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: tint.withValues(alpha: .16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: tint, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            amount,
            style: TextStyle(
              color: amountColor,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// Page 2: say it, check it, save it — speech bubble, mic, confirm chip.
class _VoiceArt extends StatelessWidget {
  const _VoiceArt();

  @override
  Widget build(BuildContext context) {
    const bars = [14.0, 26.0, 40.0, 24.0, 46.0, 30.0, 18.0, 36.0, 22.0, 12.0];
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          decoration: _artCard(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < bars.length; i++)
                    Container(
                      width: 5,
                      height: bars[i],
                      margin: const EdgeInsets.only(right: 7),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(99),
                        color: i.isEven
                            ? AppTheme.lime
                            : const Color(0xFF8B5CF6),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'voiceHint'.tr,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  height: 1.4,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.lime,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.lime.withValues(alpha: .35),
                    blurRadius: 24,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Icon(
                Icons.mic_rounded,
                color: Colors.black,
                size: 36,
              ),
            ),
            const SizedBox(width: 14),
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: _OnboardingViewState._card,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: _OnboardingViewState._cardLine),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppTheme.lime,
                      size: 18,
                    ),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        'voiceConfirmTitle'.tr,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Page 3: spending bars with the current bar in lime, budget progress.
class _AnalyticsArt extends StatelessWidget {
  const _AnalyticsArt();

  @override
  Widget build(BuildContext context) {
    const heights = [.35, .55, .42, .72, .5, .88, .64];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      decoration: _artCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  'spending'.tr,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.lime.withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  'thisMonth'.tr,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.lime,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 88,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < heights.length; i++) ...[
                  if (i > 0) const SizedBox(width: 12),
                  Expanded(
                    child: FractionallySizedBox(
                      heightFactor: heights[i],
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(8),
                          ),
                          color: i == 5
                              ? AppTheme.lime
                              : const Color(0xFF4A3A75),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Flexible(
                child: Text(
                  'yourBudget'.tr,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  '68% ${'used'.tr}',
                  textAlign: TextAlign.right,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _OnboardingViewState._muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: const LinearProgressIndicator(
              value: .68,
              minHeight: 10,
              backgroundColor: Color(0xFF2E2150),
              valueColor: AlwaysStoppedAnimation(AppTheme.lime),
            ),
          ),
        ],
      ),
    );
  }
}

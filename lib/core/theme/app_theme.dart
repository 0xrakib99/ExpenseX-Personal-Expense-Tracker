import 'package:flutter/material.dart';

/// Premium lime-on-dark design (v2), polished in both Light and Dark.
class AppTheme {
  static const lime = Color(0xFFB8F135);
  static const purple = Color(0xFF7C4DFF);
  static const purpleDark = Color(0xFF4A24B8);
  static const income = Color(0xFF22C55E);
  static const incomeDark = Color(0xFF4ADE80);
  static const expense = Color(0xFFEF4444);
  static const expenseDark = Color(0xFFF87171);

  static Color incomeColor(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark ? incomeDark : income;
  static Color expenseColor(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark ? expenseDark : expense;

  static ThemeData light() => _base(Brightness.light);
  static ThemeData dark() => _base(Brightness.dark);

  static ThemeData _base(Brightness b) {
    final dark = b == Brightness.dark;
    final scheme = ColorScheme.fromSeed(seedColor: lime, brightness: b)
        .copyWith(
      primary: dark ? lime : const Color(0xFF5B8C00),
      onPrimary: dark ? Colors.black : Colors.white,
      secondary: purple,
      surface: dark ? const Color(0xFF161B16) : Colors.white,
      onSurface: dark ? const Color(0xFFF2F5EC) : const Color(0xFF17200F),
      outlineVariant: dark ? const Color(0xFF2A332A) : const Color(0xFFE2E8D5),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: b,
      scaffoldBackgroundColor:
          dark ? const Color(0xFF0B0F0B) : const Color(0xFFF6F8EF),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: scheme.onSurface,
        titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: .2,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surface,
        margin: const EdgeInsets.only(bottom: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: .6)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: dark ? const Color(0xFF10150F) : Colors.white,
        indicatorColor: lime.withValues(alpha: dark ? .9 : .55),
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        filled: true,
        fillColor: scheme.surface,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      chipTheme: ChipThemeData(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        side: BorderSide(color: scheme.outlineVariant),
        backgroundColor: scheme.surface,
        selectedColor: lime,
        labelStyle: TextStyle(
          color: scheme.onSurface,
          fontWeight: FontWeight.w700,
          fontSize: 12,
          letterSpacing: .6,
        ),
        secondaryLabelStyle: const TextStyle(
          color: Colors.black,
          fontWeight: FontWeight.w800,
          fontSize: 12,
          letterSpacing: .6,
        ),
        showCheckmark: false,
      ),
      // StadiumBorder, not CircleBorder: a circle shape also applies to
      // FloatingActionButton.extended and squeezes its icon+label outside
      // the button. On a square icon-only FAB a stadium still looks round;
      // on an extended FAB it becomes a proper pill containing the label.
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: lime,
        foregroundColor: Colors.black,
        elevation: 4,
        shape: StadiumBorder(),
      ),
    );
  }
}

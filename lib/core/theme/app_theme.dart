import 'package:flutter/material.dart';
class AppTheme {
  static const purple=Color(0xFF6C3CE9);
  static const purpleDark=Color(0xFF4A24B8);
  static ThemeData light()=>_base(Brightness.light);
  static ThemeData dark()=>_base(Brightness.dark);
  static ThemeData _base(Brightness b){
    final scheme=ColorScheme.fromSeed(seedColor:purple,brightness:b);
    return ThemeData(useMaterial3:true,colorScheme:scheme,brightness:b,
      scaffoldBackgroundColor:b==Brightness.light?const Color(0xFFF7F5FC):const Color(0xFF14101F),
      cardTheme:CardThemeData(elevation:0,shape:RoundedRectangleBorder(
        borderRadius:BorderRadius.circular(20),
        side:BorderSide(color:scheme.outlineVariant.withValues(alpha:.5)))),
      inputDecorationTheme:InputDecorationTheme(border:OutlineInputBorder(
        borderRadius:BorderRadius.circular(16)),filled:true),
      filledButtonTheme:FilledButtonThemeData(style:FilledButton.styleFrom(
        minimumSize:const Size(48,52),shape:RoundedRectangleBorder(
        borderRadius:BorderRadius.circular(16)))),
      chipTheme:ChipThemeData(shape:RoundedRectangleBorder(
        borderRadius:BorderRadius.circular(20))));
  }
}

import 'package:intl/intl.dart';
import '../constants/app_constants.dart';
/// Masked amount shown when hide-balance is on (same for every amount,
/// so the mask never leaks how large the real amount is).
const maskedAmount='••••';
String moneyOrMasked(int minor,String currency,bool hidden)=>
  hidden?maskedAmount:money(minor,currency);
/// Signed row amount (+income / -expense), fully masked when hidden
/// (no sign either, so nothing about the amount leaks).
String signedMoneyOrMasked(int minor,String currency,bool hidden,
    {required bool income})=>
  hidden?maskedAmount:'${income?'+':'-'}${money(minor,currency)}';
/// Mask digit groups inside read-only free text (e.g. voice heard-text)
/// when hidden. Editable input fields are never passed through this.
String maskDigitsInText(String text,bool hidden)=>hidden
  ?text.replaceAll(RegExp(r'[0-9০-৯]+(?:[.,][0-9০-৯]+)?'),maskedAmount)
  :text;
String money(int minor,String currency){
  final sym=AppConstants.currencies[currency]??currency;
  final v=minor/100;
  final fmt=NumberFormat('#,##0.##');
  final sign=v<0?'-':'';
  return '$sign$sym${fmt.format(v.abs())}';
}
int? parseAmountMinor(String s){
  final v=double.tryParse(s.trim().replaceAll(',',''));
  if(v==null||v<=0||v>999999999) return null;
  return (v*100).round();
}
String fmtDate(DateTime d,String lang)=>DateFormat('d MMM yyyy',lang=='bn'?'bn':'en').format(d);

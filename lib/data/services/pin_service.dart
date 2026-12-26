import 'dart:convert';
import 'package:crypto/crypto.dart';
class PinService {
  static bool validPin(String pin)=>RegExp(r'^\d{4,6}$').hasMatch(pin);
  static String hash(String pin,String salt)=>
    sha256.convert(utf8.encode('$salt:$pin')).toString();
  static bool verify(String pin,String salt,String expected)=>
    validPin(pin)&&hash(pin,salt)==expected;
}

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
class NotificationService {
  final _plugin=FlutterLocalNotificationsPlugin();
  bool _ready=false;
  Future<void> init() async {
    if(kIsWeb) return;
    try{
      await _plugin.initialize(settings:const InitializationSettings(
        android:AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS:DarwinInitializationSettings()));
      _ready=true;
    }catch(_){}
  }
  Future<bool> requestPermission() async {
    if(kIsWeb) return false;
    try{
      final android=_plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
      return await android?.requestNotificationsPermission()??false;
    }catch(_){ return false; }
  }
  Future<void> showBudgetWarning(String title,String body) async {
    if(kIsWeb||!_ready) return;
    try{
      await _plugin.show(id:1001,title:title,body:body,
        notificationDetails:const NotificationDetails(
          android:AndroidNotificationDetails('budget','Budget',
            channelDescription:'Budget warnings',
            importance:Importance.high,priority:Priority.high),
          iOS:DarwinNotificationDetails()));
    }catch(_){}
  }
}

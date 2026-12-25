import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../app/controllers/app_controller.dart';
import '../../app/services/pin_service.dart';
import '../../core/constants/app_constants.dart';
import '../categories/categories_view.dart';
import 'lock_view.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});
  @override Widget build(BuildContext context){
    final c=Get.find<AppController>();
    return Scaffold(appBar:AppBar(title:Text('settings'.tr)),
      body:Obx((){
        final lang=c.lang.value; final dark=c.dark.value;
        final cur=c.currency.value; final name=c.profileName.value;
        final lock=c.lockEnabled.value; final bio=c.biometricEnabled.value;
        final voiceLang=c.voiceLang.value;
        return ListView(padding:const EdgeInsets.all(16),children:[
          Card(child:ListTile(
            leading:CircleAvatar(child:Text(name.isEmpty?'E':name[0].toUpperCase())),
            title:Text(name.isEmpty?'ExpenseX':name),
            subtitle:Text('profileName'.tr),
            trailing:const Icon(Icons.edit_outlined),
            onTap:()=>_editName(context,c))),
          const SizedBox(height:12),
          Card(child:Column(children:[
            Padding(padding:const EdgeInsets.fromLTRB(16,12,16,4),
              child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Row(children:[const Icon(Icons.language),const SizedBox(width:16),
                  Text('language'.tr)]),
                const SizedBox(height:10),
                SizedBox(width:double.infinity,child:SegmentedButton<String>(
                  segments:const [ButtonSegment(value:'bn',label:Text('বাংলা')),
                    ButtonSegment(value:'en',label:Text('English'))],
                  selected:{lang},
                  onSelectionChanged:(s)=>c.setLang(s.first))),
              ])),
            Padding(padding:const EdgeInsets.fromLTRB(16,12,16,4),
              child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Row(children:[const Icon(Icons.mic_outlined),const SizedBox(width:16),
                  Text('voiceLangLabel'.tr)]),
                const SizedBox(height:10),
                SizedBox(width:double.infinity,child:SegmentedButton<String>(
                  key:const Key('voiceLangSetting'),
                  segments:[ButtonSegment(value:'auto',label:Text('voiceLangAuto'.tr)),
                    const ButtonSegment(value:'bn',label:Text('বাংলা')),
                    const ButtonSegment(value:'en',label:Text('English'))],
                  selected:{voiceLang},
                  onSelectionChanged:(s)=>c.setVoiceLang(s.first))),
              ])),
            Padding(padding:const EdgeInsets.fromLTRB(16,12,16,12),
              child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Row(children:[const Icon(Icons.brightness_6_outlined),
                  const SizedBox(width:16),Text('theme'.tr)]),
                const SizedBox(height:10),
                SizedBox(width:double.infinity,child:SegmentedButton<bool>(
                  segments:[ButtonSegment(value:false,label:Text('light'.tr),
                      icon:const Icon(Icons.light_mode_outlined)),
                    ButtonSegment(value:true,label:Text('dark'.tr),
                      icon:const Icon(Icons.dark_mode_outlined))],
                  selected:{dark},
                  onSelectionChanged:(s)=>c.setDark(s.first))),
              ])),
            ListTile(leading:const Icon(Icons.currency_exchange),
              title:Text('currency'.tr),
              trailing:DropdownButton<String>(value:cur,
                items:AppConstants.currencies.keys.map((k)=>
                  DropdownMenuItem(value:k,child:Text('$k ${AppConstants.currencies[k]}')))
                  .toList(),
                onChanged:(v){ if(v!=null) c.setCurrency(v); })),
            ListTile(leading:const Icon(Icons.category_outlined),
              title:Text('categories'.tr),
              trailing:const Icon(Icons.chevron_right),
              onTap:()=>Get.to(()=>const CategoriesView())),
          ])),
          const SizedBox(height:12),
          Card(child:Column(children:[
            ListTile(leading:const Icon(Icons.notifications_outlined),
              title:Text('notifications'.tr),
              subtitle:Text('allowNotifications'.tr),
              trailing:const Icon(Icons.chevron_right),
              onTap:() async {
                final ok=await c.notifications.requestPermission();
                Get.snackbar('ExpenseX',ok?'saved'.tr:'notifications'.tr);
              }),
            ListTile(leading:const Icon(Icons.lock_outline),
              title:Text('appLock'.tr),
              subtitle:Text(lock?'changePin'.tr:'setPin'.tr),
              trailing:const Icon(Icons.chevron_right),
              onTap:()=>_setPin(context,c)),
            if(lock) ...[
              SwitchListTile(secondary:const Icon(Icons.fingerprint),
                title:Text('biometric'.tr),value:bio,
                onChanged:(v) async {
                  if(v&&!await c.biometricAvailable()){
                    Get.snackbar('ExpenseX','biometric'.tr); return;
                  }
                  await c.setBiometric(v);
                }),
              ListTile(leading:const Icon(Icons.lock_clock_outlined),
                title:Text('lockNow'.tr),
                onTap:()=>Get.offAll(()=>const LockView())),
              ListTile(leading:const Icon(Icons.lock_open_outlined),
                title:Text('disableLock'.tr),onTap:() async {
                  if(await _verifyPinDialog(context,c)){
                    await c.disableLock();
                    Get.snackbar('ExpenseX','saved'.tr);
                  }
                }),
            ],
          ])),
          const SizedBox(height:12),
          Card(child:Column(children:[
            ListTile(leading:const Icon(Icons.backup_outlined),
              title:Text('exportBackup'.tr),
              trailing:const Icon(Icons.share_outlined),
              onTap:()=>_exportBackup(c)),
            ListTile(leading:const Icon(Icons.restore_outlined),
              title:Text('importBackup'.tr),
              trailing:const Icon(Icons.folder_open_outlined),
              onTap:()=>_importFile(context,c)),
            ListTile(leading:const Icon(Icons.content_paste_outlined),
              title:Text('pasteBackup'.tr),
              trailing:const Icon(Icons.chevron_right),
              onTap:()=>_importPaste(context,c)),
          ])),
          const SizedBox(height:12),
          Card(child:Column(children:[
            ListTile(leading:const Icon(Icons.info_outline),
              title:Text('about'.tr),
              subtitle:Text('${'aboutBody'.tr}\n${'version'.tr}')),
          ])),
        ]);
      }));
  }
  Future<void> _editName(BuildContext context,AppController c) async {
    final ctrl=TextEditingController(text:c.profileName.value);
    await Get.dialog(AlertDialog(title:Text('profileName'.tr),
      content:TextField(controller:ctrl,decoration:InputDecoration(
        labelText:'yourName'.tr)),
      actions:[TextButton(onPressed:()=>Get.back(),child:Text('cancel'.tr)),
        FilledButton(onPressed:() async {
          await c.setProfileName(ctrl.text); Get.back();
        },child:Text('save'.tr))]));
  }
  Future<bool> _verifyPinDialog(BuildContext context,AppController c) async {
    final ctrl=TextEditingController();
    final ok=await Get.dialog<bool>(AlertDialog(title:Text('enterPin'.tr),
      content:TextField(controller:ctrl,obscureText:true,
        keyboardType:TextInputType.number,maxLength:6,
        decoration:InputDecoration(hintText:'pinHint'.tr)),
      actions:[TextButton(onPressed:()=>Get.back(result:false),
          child:Text('cancel'.tr)),
        FilledButton(onPressed:() async {
          final v=await c.verifyPin(ctrl.text);
          Get.back(result:v);
          if(!v) Get.snackbar('ExpenseX','wrongPin'.tr);
        },child:Text('unlock'.tr))]));
    return ok??false;
  }
  Future<void> _setPin(BuildContext context,AppController c) async {
    if(c.lockEnabled.value&&!await _verifyPinDialog(context,c)) return;
    final ctrl=TextEditingController(); final form=GlobalKey<FormState>();
    await Get.dialog(AlertDialog(title:Text('setPin'.tr),
      content:Form(key:form,child:TextFormField(controller:ctrl,
        obscureText:true,keyboardType:TextInputType.number,maxLength:6,
        decoration:InputDecoration(labelText:'enterPin'.tr,hintText:'pinHint'.tr),
        validator:(v)=>PinService.validPin(v??'')?null:'pinInvalid'.tr)),
      actions:[TextButton(onPressed:()=>Get.back(),child:Text('cancel'.tr)),
        FilledButton(onPressed:() async {
          if(!form.currentState!.validate()) return;
          await c.setPin(ctrl.text); Get.back();
          Get.snackbar('ExpenseX','saved'.tr);
        },child:Text('save'.tr))]));
  }
  Future<void> _exportBackup(AppController c) async {
    final text=c.exportBackup();
    if(kIsWeb){
      await SharePlus.instance.share(ShareParams(files:[
        XFile.fromData(Uint8List.fromList(utf8.encode(text)),
          name:'expensex-backup.json',mimeType:'application/json')],
        subject:'ExpenseX backup'));
      return;
    }
    final dir=await getTemporaryDirectory();
    final f=File('${dir.path}/expensex-backup.json');
    await f.writeAsString(text);
    await SharePlus.instance.share(ShareParams(
      files:[XFile(f.path,mimeType:'application/json')],
      subject:'ExpenseX backup'));
  }
  Future<void> _importFile(BuildContext context,AppController c) async {
    try{
      final files=await FilePicker.pickFiles(type:FileType.custom,
        allowedExtensions:['json']);
      if(files.isEmpty) return;
      final text=await files.first.xFile.readAsString();
      if(!context.mounted) return;
      await _preview(context,c,text);
    }catch(_){
      Get.snackbar('ExpenseX','invalidBackup'.tr);
    }
  }
  Future<void> _importPaste(BuildContext context,AppController c) async {
    final ctrl=TextEditingController();
    await Get.dialog(AlertDialog(title:Text('pasteBackup'.tr),
      content:TextField(controller:ctrl,maxLines:8,
        decoration:const InputDecoration(hintText:'{...}')),
      actions:[TextButton(onPressed:()=>Get.back(),child:Text('cancel'.tr)),
        FilledButton(onPressed:() async {
          Get.back();
          await _preview(context,c,ctrl.text);
        },child:Text('importPreview'.tr))]));
  }
  Future<void> _preview(BuildContext context,AppController c,String text) async {
    try{
      final r=c.previewImport(text);
      await Get.dialog(AlertDialog(title:Text('importPreview'.tr),
        content:Text('${'importConfirm'.tr}\n\n'
          '${r.added} ${'added'.tr}\n${r.updated} ${'updated'.tr}\n'
          '${r.unchanged} ${'unchanged'.tr}'),
        actions:[TextButton(onPressed:()=>Get.back(),child:Text('cancel'.tr)),
          FilledButton(onPressed:() async {
            await c.applyImport(r); Get.back();
            Get.snackbar('ExpenseX','saved'.tr);
          },child:Text('restore'.tr))]));
    }catch(_){
      Get.snackbar('ExpenseX','invalidBackup'.tr);
    }
  }
}

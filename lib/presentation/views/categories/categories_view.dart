import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:expensex/presentation/controllers/app_controller.dart';
import 'package:expensex/domain/entities/models.dart';
import 'package:expensex/presentation/widgets/common_widgets.dart';

class CategoriesView extends StatelessWidget {
  const CategoriesView({super.key});
  @override Widget build(BuildContext context){
    final c=Get.find<AppController>();
    return Scaffold(appBar:AppBar(title:Text('categories'.tr)),
      body:Obx((){
        final cats=c.aliveCategories; final lang=c.lang.value;
        return ListView.builder(padding:const EdgeInsets.all(16),
          itemCount:cats.length,itemBuilder:(_,i){
            final cat=cats[i];
            return Card(child:ListTile(
              leading:CircleAvatar(
                backgroundColor:Color(cat.colorValue).withValues(alpha:.15),
                child:Icon(categoryIcon(cat.iconKey),
                  color:Color(cat.colorValue))),
              title:Text(cat.name(lang)),
              subtitle:cat.isCustom?Text('custom'.tr):null,
              trailing:Row(mainAxisSize:MainAxisSize.min,children:[
                IconButton(icon:const Icon(Icons.edit_outlined),
                  tooltip:'edit'.tr,
                  onPressed:()=>Get.to(()=>CategoryFormView(existing:cat))),
                IconButton(icon:const Icon(Icons.delete_outline),
                  tooltip:'delete'.tr,onPressed:() async {
                    if(await confirmDelete(context)){
                      final ok=await c.deleteCategory(cat);
                      Get.snackbar('ExpenseX',ok?'deleted'.tr:'inUse'.tr);
                    }
                  }),
              ])));
          });
      }),
      floatingActionButton:LimeExtendedFab(
        onPressed:()=>Get.to(()=>const CategoryFormView()),
        label:'addCategory'.tr));
  }
}
class CategoryFormView extends StatefulWidget {
  const CategoryFormView({super.key,this.existing});
  final Category? existing;
  @override State<CategoryFormView> createState()=>_CategoryFormViewState();
}
class _CategoryFormViewState extends State<CategoryFormView> {
  final _form=GlobalKey<FormState>();
  late final _en=TextEditingController(text:widget.existing?.nameEn??'');
  late final _bn=TextEditingController(text:widget.existing?.nameBn??'');
  late String _icon=widget.existing?.iconKey??'other';
  late int _color=widget.existing?.colorValue??categoryColors.first;
  @override Widget build(BuildContext context){
    final c=Get.find<AppController>();
    return Scaffold(appBar:AppBar(title:Text(widget.existing==null
        ?'addCategory'.tr:'editCategory'.tr)),
      body:Form(key:_form,child:ListView(padding:const EdgeInsets.all(20),
        children:[
          TextFormField(controller:_en,decoration:InputDecoration(
            labelText:'nameEn'.tr),
            validator:(v)=>(v==null||v.trim().isEmpty)?'titleRequired'.tr:null),
          const SizedBox(height:16),
          TextFormField(controller:_bn,decoration:InputDecoration(
            labelText:'nameBn'.tr),
            validator:(v)=>(v==null||v.trim().isEmpty)?'titleRequired'.tr:null),
          const SizedBox(height:20),
          Wrap(spacing:10,runSpacing:10,children:[
            for(final k in categoryIconKeys)
              ChoiceChip(label:Icon(categoryIcon(k)),selected:_icon==k,
                onSelected:(_)=>setState(()=>_icon=k))]),
          const SizedBox(height:20),
          Wrap(spacing:12,children:[
            for(final col in categoryColors)
              InkWell(onTap:()=>setState(()=>_color=col),
                child:CircleAvatar(backgroundColor:Color(col),radius:22,
                  child:_color==col?const Icon(Icons.check,color:Colors.white):null))]),
          const SizedBox(height:28),
          FilledButton(onPressed:() async {
            if(!_form.currentState!.validate()) return;
            final now=DateTime.now();
            final cat=widget.existing?.copyWith(nameEn:_en.text.trim(),
                nameBn:_bn.text.trim(),iconKey:_icon,colorValue:_color,
                updatedAt:now) ??
              Category(id:newId('cat'),nameEn:_en.text.trim(),
                nameBn:_bn.text.trim(),iconKey:_icon,colorValue:_color,
                isCustom:true,updatedAt:now);
            await c.saveCategory(cat); Get.back();
            Get.snackbar('ExpenseX','saved'.tr);
          },child:Text('save'.tr)),
        ])));
  }
}

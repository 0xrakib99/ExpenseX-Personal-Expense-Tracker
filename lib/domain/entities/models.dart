enum TxType { income, expense }

TxType txTypeFrom(String? s) => s == 'income' ? TxType.income : TxType.expense;

class Tx {
  Tx({required this.id, required this.type, required this.amountMinor,
    required this.categoryId, required this.title, this.note = '',
    required this.date, required this.updatedAt, this.deleted = false});
  final String id; final TxType type; final int amountMinor;
  final String categoryId; final String title; final String note;
  final DateTime date; final DateTime updatedAt; final bool deleted;
  int get signedMinor => type == TxType.income ? amountMinor : -amountMinor;
  Tx copyWith({TxType? type,int? amountMinor,String? categoryId,String? title,
    String? note,DateTime? date,DateTime? updatedAt,bool? deleted}) => Tx(
    id:id,type:type??this.type,amountMinor:amountMinor??this.amountMinor,
    categoryId:categoryId??this.categoryId,title:title??this.title,
    note:note??this.note,date:date??this.date,
    updatedAt:updatedAt??this.updatedAt,deleted:deleted??this.deleted);
  Map<String,dynamic> toJson()=>{'id':id,'type':type.name,'amountMinor':amountMinor,
    'categoryId':categoryId,'title':title,'note':note,
    'date':date.toIso8601String(),'updatedAt':updatedAt.toIso8601String(),'deleted':deleted};
  factory Tx.fromJson(Map<String,dynamic> j)=>Tx(id:j['id'] as String,
    type:txTypeFrom(j['type'] as String?),amountMinor:(j['amountMinor'] as num).toInt(),
    categoryId:j['categoryId'] as String? ?? 'other',title:j['title'] as String? ?? '',
    note:j['note'] as String? ?? '',date:DateTime.parse(j['date'] as String),
    updatedAt:DateTime.parse(j['updatedAt'] as String),deleted:j['deleted'] as bool? ?? false);
}

class Category {
  Category({required this.id,required this.nameEn,required this.nameBn,
    required this.iconKey,required this.colorValue,this.isCustom=false,
    required this.updatedAt,this.deleted=false});
  final String id,nameEn,nameBn,iconKey; final int colorValue;
  final bool isCustom,deleted; final DateTime updatedAt;
  String name(String lang)=> lang=='bn' ? nameBn : nameEn;
  Category copyWith({String? nameEn,String? nameBn,String? iconKey,int? colorValue,
    DateTime? updatedAt,bool? deleted})=>Category(id:id,nameEn:nameEn??this.nameEn,
    nameBn:nameBn??this.nameBn,iconKey:iconKey??this.iconKey,
    colorValue:colorValue??this.colorValue,isCustom:isCustom,
    updatedAt:updatedAt??this.updatedAt,deleted:deleted??this.deleted);
  Map<String,dynamic> toJson()=>{'id':id,'nameEn':nameEn,'nameBn':nameBn,
    'iconKey':iconKey,'colorValue':colorValue,'isCustom':isCustom,
    'updatedAt':updatedAt.toIso8601String(),'deleted':deleted};
  factory Category.fromJson(Map<String,dynamic> j)=>Category(id:j['id'] as String,
    nameEn:j['nameEn'] as String? ?? '',nameBn:j['nameBn'] as String? ?? '',
    iconKey:j['iconKey'] as String? ?? 'other',
    colorValue:(j['colorValue'] as num?)?.toInt() ?? 0xFF6C3CE9,
    isCustom:j['isCustom'] as bool? ?? false,
    updatedAt:DateTime.parse(j['updatedAt'] as String),deleted:j['deleted'] as bool? ?? false);
}

class Budget {
  Budget({required this.id,required this.monthKey,this.categoryId,
    required this.amountMinor,required this.updatedAt,this.deleted=false});
  final String id,monthKey; final String? categoryId;
  final int amountMinor; final DateTime updatedAt; final bool deleted;
  Budget copyWith({int? amountMinor,DateTime? updatedAt,bool? deleted})=>Budget(
    id:id,monthKey:monthKey,categoryId:categoryId,
    amountMinor:amountMinor??this.amountMinor,updatedAt:updatedAt??this.updatedAt,
    deleted:deleted??this.deleted);
  Map<String,dynamic> toJson()=>{'id':id,'monthKey':monthKey,'categoryId':categoryId,
    'amountMinor':amountMinor,'updatedAt':updatedAt.toIso8601String(),'deleted':deleted};
  factory Budget.fromJson(Map<String,dynamic> j)=>Budget(id:j['id'] as String,
    monthKey:j['monthKey'] as String,categoryId:j['categoryId'] as String?,
    amountMinor:(j['amountMinor'] as num).toInt(),
    updatedAt:DateTime.parse(j['updatedAt'] as String),deleted:j['deleted'] as bool? ?? false);
}

String monthKeyOf(DateTime d)=>'${d.year.toString().padLeft(4,'0')}-${d.month.toString().padLeft(2,'0')}';
int _idCounter=0;
String newId(String prefix)=>'$prefix-${DateTime.now().microsecondsSinceEpoch}-${_idCounter++}';

List<Category> defaultCategories(){
  final t=DateTime.fromMillisecondsSinceEpoch(0);
  Category c(String id,String en,String bn,String icon,int color)=>
    Category(id:id,nameEn:en,nameBn:bn,iconKey:icon,colorValue:color,updatedAt:t);
  return [
    c('food','Food','খাবার','food',0xFFFF7043),
    c('shopping','Shopping','কেনাকাটা','shopping',0xFFAB47BC),
    c('transport','Transport','পরিবহন','transport',0xFF42A5F5),
    c('education','Education','শিক্ষা','education',0xFF26A69A),
    c('health','Health','স্বাস্থ্য','health',0xFFEF5350),
    c('entertainment','Entertainment','বিনোদন','entertainment',0xFFFFCA28),
    c('bills','Bills','বিল','bills',0xFF5C6BC0),
    c('salary','Salary','বেতন','salary',0xFF66BB6A),
    c('business','Business','ব্যবসা','business',0xFF8D6E63),
    c('other','Other','অন্যান্য','other',0xFF78909C),
  ];
}

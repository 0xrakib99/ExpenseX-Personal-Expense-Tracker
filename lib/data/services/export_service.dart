import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:expensex/domain/entities/models.dart';

class ExportService {
  static String _pdfMoney(int minor,String currency){
    final sign=minor<0?'-':'';
    return '$sign$currency ${(minor.abs()/100).toStringAsFixed(2)}';
  }
  static String _esc(String s)=>'"${s.replaceAll('"','""')}"';
  static String csv(List<Tx> txs,Map<String,Category> cats,String lang){
    final b=StringBuffer('Date,Type,Title,Category,Amount,Note\n');
    final sorted=[...txs]..sort((a,b)=>a.date.compareTo(b.date));
    for(final t in sorted){
      b.writeln([t.date.toIso8601String().substring(0,10),t.type.name,
        _esc(t.title),_esc(cats[t.categoryId]?.name(lang)??t.categoryId),
        (t.signedMinor/100).toStringAsFixed(2),_esc(t.note)].join(','));
    }
    return b.toString();
  }
  static Future<Uint8List> pdf({required List<Tx> txs,
      required Map<String,Category> cats,required String lang,
      required String currency,required String title,
      required int income,required int expense}) async {
    final doc=pw.Document();
    final sorted=[...txs]..sort((a,b)=>a.date.compareTo(b.date));
    doc.addPage(pw.MultiPage(pageFormat:PdfPageFormat.a4,build:(c)=>[
      pw.Text('ExpenseX - $title',style:pw.TextStyle(
        fontSize:20,fontWeight:pw.FontWeight.bold,color:PdfColor.fromInt(0xFF6C3CE9))),
      pw.SizedBox(height:8),
      pw.Text('Income: ${_pdfMoney(income,currency)}   '
        'Expense: ${_pdfMoney(expense,currency)}   '
        'Balance: ${_pdfMoney(income-expense,currency)}'),
      pw.SizedBox(height:12),
      pw.TableHelper.fromTextArray(
        headers:['Date','Type','Title','Category','Amount'],
        data:sorted.map((t)=>[t.date.toIso8601String().substring(0,10),
          t.type.name,t.title,cats[t.categoryId]?.nameEn??t.categoryId,
          _pdfMoney(t.signedMinor,currency)]).toList()),
    ]));
    return doc.save();
  }
}

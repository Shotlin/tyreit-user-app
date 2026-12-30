import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart';
import '../data/partners.dart';
import '../data/catalog.dart';
import '../data/config.dart';
import 'rules.dart';
import 'store.dart';

/// [i] >= 0: that service partner's tyre invoice. -1: Tyre It's own service invoice. Two sellers, two legal documents (FIN-03).
List<(String, int)> invoiceRows(Order o, int i) {
  final all = [for (final x in o.subs) ...x.lines];
  if (i >= 0) return [for (final l in o.subs[i].lines) ('${l.qty} x ${tyreBySku(l.sku).name}, ${tyreBySku(l.sku).size}', l.qty * l.price)];
  // Tubes are not fitted or balanced, so the count is of tyres only; the same rule as the bill.
  final fitted = all.fold(0, (n, l) => tyreBySku(l.sku).isTube ? n : n + l.qty);
  return [
    if (o.bill.fitting > 0) ('Fitting, $fitted tyres', o.bill.fitting),
    for (final x in extras.where((x) => o.extras.contains(x.id) && extraQty(all, x.id) > 0)) (x.name, x.price * (x.perTyre ? extraQty(all, x.id) : 1)),
    if (o.bill.fee > 0) (o.service == Service.pickup ? 'Pickup and drop' : 'Delivery', o.bill.fee),
  ];
}

Future<Uint8List> invoicePdf(Order o, int i) {
  final rows = invoiceRows(o, i), total = rows.fold(0, (n, r) => n + r.$2), ink = PdfColor.fromHex('4B0D16'), at = DateTime.fromMillisecondsSinceEpoch(o.at);
  String rs(int n) => 'Rs. ${inr(n)}';
  Widget line(String a, String b, {bool bold = false}) => Container(padding: const EdgeInsets.symmetric(vertical: 9), decoration: BoxDecoration(border: Border(bottom: BorderSide(color: PdfColor.fromHex('E9D5C5')))), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(a, style: TextStyle(fontWeight: bold ? FontWeight.bold : null)), Text(b, style: TextStyle(fontWeight: bold ? FontWeight.bold : null))]));
  final doc = Document(title: 'Sample invoice ${o.id}')
    ..addPage(Page(
        pageFormat: PdfPageFormat.a4,
        build: (_) => DefaultTextStyle(
            style: TextStyle(color: ink, fontSize: 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(i >= 0 ? 'Service partner, ${partnerById(o.subs[i].seller).area}' : 'Tyre It', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)), Text('tyre it', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: PdfColor.fromHex('E0301E')))]),
              SizedBox(height: 6),
              Text('${i >= 0 ? 'Tyre invoice' : 'Service invoice'}   Order ${o.id}   ${at.day}/${at.month}/${at.year}'),
              SizedBox(height: 18),
              Container(padding: const EdgeInsets.all(12), color: PdfColor.fromHex('FFF0D2'), child: Text('SAMPLE, not a tax invoice. The GST number, invoice number and tax split come from the billing system at launch.', style: TextStyle(fontWeight: FontWeight.bold))),
              SizedBox(height: 18),
              for (final r in rows) line(r.$1, rs(r.$2)),
              line('Total, GST included', rs(total), bold: true),
            ]))));
  return doc.save();
}

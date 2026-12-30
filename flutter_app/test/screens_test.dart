// Opens every page of the app in debug mode at small, normal and desktop sizes and in Hindi. Any overflow or exception fails.
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tyreit/core/actions.dart';
import 'package:tyreit/core/feel.dart';
import 'package:tyreit/core/i18n.dart';
import 'package:tyreit/core/rules.dart';
import 'package:tyreit/core/store.dart';
import 'package:tyreit/data/config.dart';
import 'package:tyreit/router.dart';
import 'package:tyreit/ui/side.dart';
import 'package:tyreit/ui/theme.dart';

const sku = 'amazer-1658014', sku2 = 'ultima-1658014';

Future<void> fonts() async {
  for (final (f, a) in [('Anek', 'AnekLatin'), ('AnekExt', 'AnekExt'), ('AnekDeva', 'AnekDeva'), ('Kalam', 'Kalam'), ('KalamDeva', 'KalamDeva')]) {
    final file = File('assets/fonts/$a.ttf');
    if (file.existsSync()) await (FontLoader(f)..addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())))).load();
  }
}

Order order(String id, Service v, Stage st, {Pay pay = Pay.paid, bool? ask}) => Order(id: id, at: DateTime.now().millisecondsSinceEpoch, subs: [SubOrder('sp1', const [Line(sku, 2, 4299)], st), SubOrder('sp3', const [Line(sku2, 1, 3599)], st)], service: v, date: dayKey(nextDays(3).last), slot: v == Service.delivery ? Config.windows.first : Config.slots[2], address: v == Service.showroom ? null : store.addresses.first, extras: const ['balancing', 'alignment'], bill: const Bill(tyres: 12197, fitting: 225, fittingFree: false, extras: 619, fee: 299, total: 13340), pay: pay, ask: ask, helper: (name: 'Ravi', phone: '9876543211'), ref: 'TXN1', method: 'upi', carId: 'c1', otp: '4821');

void fill(String lang) => store.set((s) {
      s.lang = lang;
      s.seen = true;
      s.sound = false;
      s.cars = [const MyCar(id: 'c1', vehicle: 'swift', variant: 1, year: 2021, plate: 'UP93AB1234', km: '42180')];
      s.car = 'c1';
      s.user = (name: 'Asha Kumari Vishwakarma', phone: '9876543210');
      s.addresses = [const Address(id: 'a1', label: 'Home', name: 'Asha', phone: '9876543210', line: '12 Civil Lines, near Elite Crossing', pin: '284001')];
      s.cart = [const Line(sku, 4), const Line(sku2, 1)];
      s.draft = makeDraft(s);
      s.wish = [sku, sku2];
      s.compare = [sku, sku2];
      s.recent = [sku, sku2];
      s.refer = 'TYAB23CD';
      s.remind = {'pressure': DateTime.now().millisecondsSinceEpoch - 40 * 86400000};
      s.checks = [Check(carId: 'c1', at: DateTime.now().millisecondsSinceEpoch, mm: const [5, 2.4, 6, 1.2], dot: '1214')];
      s.visits = [Visit(id: 'SV1', date: dayKey(nextDays(2).last), slot: Config.slots[1], services: const ['balancing', 'nitrogen'])];
      s.tickets = [Ticket(id: 'HT1', order: 'A1', topic: 'Payment', note: 'The money left my account twice', at: 0)];
      s.orders = [order('A1', Service.pickup, Stage.transit), order('A2', Service.delivery, Stage.completed), order('A3', Service.showroom, Stage.confirmed, pay: Pay.hold), order('A4', Service.showroom, Stage.confirmed, pay: Pay.hold, ask: true), order('A5', Service.showroom, Stage.confirmed, pay: Pay.pending), order('A6', Service.showroom, Stage.confirmed, pay: Pay.failed)];
      s.hold = null;
    });
const routes = ['/', '/shop', '/orders', '/account', '/welcome', '/search', '/brands', '/size', '/add-car', '/garage', '/tyre/$sku', '/tyre/none', '/compare', '/saved', '/scan', '/choose', '/size-lab', '/cart', '/checkout', '/pay', '/pay/A4', '/waiting/A5', '/done/A1', '/order/A1', '/order/A2', '/order/A3', '/order/A4', '/order/A5', '/order/A6', '/order/none', '/track/A1', '/login', '/addresses', '/help', '/privacy', '/check', '/check?dot=2323', '/service', '/care', '/refer', '/nowhere', '/renewed', '/tyre/muscle-100020', '/tyre/tube-mrf-8010018', '/tyre/re-mrf-100020', '/tyre/zapper-9010010', '/add-car?v=splendor', '/add-car?v=truck', '/add-car?v=jcb'];

void main() {
  const only = String.fromEnvironment('ROUTE'), part = String.fromEnvironment('PART');
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    Feel.mute = true;
    await fonts();
  });
  for (final (name, size, lang) in [('small', const Size(320, 568), 'en'), ('phone', const Size(390, 844), 'hi'), ('desktop', const Size(1366, 768), 'en'), ('calm', const Size(412, 915), 'en')]) {
    if (part.isNotEmpty && part != name) continue;
    for (final r in routes) {
      if (only.isNotEmpty && r != only) continue;
      testWidgets('$name $r', (w) async {
        w.view.physicalSize = size;
        w.view.devicePixelRatio = 1;
        addTearDown(w.view.reset);
        fill(lang);
        store.set((s) => s.bench = Bench(calm: name == 'calm'));
        final bad = <String>[], was = FlutterError.onError;
        FlutterError.onError = (d) {
          String at = '';
          try {
            at = (d.stack ?? StackTrace.empty).toString().split('\n').where((l) => l.contains('package:tyreit')).take(4).join(' ').replaceAll(RegExp(' +'), ' ');
          } catch (_) {}
          final x = '${d.exception}';
          if (x.contains('overflowed')) at = d.toString().split('\n').where((l) => l.contains('.dart') || l.contains('constraints:')).take(3).join(' ');
          bad.add('${x.substring(0, x.length.clamp(0, 260)).replaceAll('\n', ' ')} | $at');
        };
        final router = makeRouter(r);
        try {
        await w.pumpWidget(MaterialApp.router(theme: theme(), routerConfig: router, builder: (_, k) => SideShell(router: router, child: k!)));
        for (var i = 0; i < 14; i++) {
          await w.pump(const Duration(milliseconds: 200));
        }
        final list = find.byType(Scrollable).hitTestable();
        if (list.evaluate().isNotEmpty) {
          for (var i = 0; i < (r == '/' ? 40 : 6); i++) {
            await w.dragFrom(Offset(size.width / 2, size.height * .6), Offset(0, -size.height * .5));
            await w.pump(const Duration(milliseconds: 250));
          }
        }
        await w.pumpWidget(const SizedBox());
        await w.pump(const Duration(seconds: 40));
        } catch (e) {
          bad.add('STOPPED $e');
        }
        FlutterError.onError = was;
        for (final b in bad.toSet().take(8)) {
          // ignore: avoid_print
          print('BAD ${b.replaceAll('\n', ' ')}');
        }
        expect(bad.toSet().length, 0);
      });
    }
    testWidgets('$name words', (w) async => debugPrint('MISSING ${jsonEncode(missing.toList())}'));
  }
}

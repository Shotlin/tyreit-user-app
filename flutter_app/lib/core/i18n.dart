import '../data/hi.dart';
import '../data/hi_client.dart';
import '../data/hi_more.dart';
import 'store.dart';

/// Strings are written in English where they are used. Anything missing in Hindi falls back to English and is caught by the tests.
final missing = <String>{};
String t(String s, [Map<String, Object>? vars]) {
  var out = s;
  if (store.lang == 'hi') {
    final h = hiClient[s] ?? hiMore[s] ?? hiBase[s];
    if (h != null) {
      out = h;
    } else {
      missing.add(s);
    }
  }
  vars?.forEach((k, v) => out = out.replaceAll('{$k}', '$v'));
  return out;
}

const _dEn = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'], _dHi = ['सोमवार', 'मंगलवार', 'बुधवार', 'गुरुवार', 'शुक्रवार', 'शनिवार', 'रविवार'], _dHiS = ['सोम', 'मंगल', 'बुध', 'गुरु', 'शुक्र', 'शनि', 'रवि'];
const _mEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'], _mHi = ['जन', 'फ़र', 'मार्च', 'अप्रैल', 'मई', 'जून', 'जुल', 'अग', 'सित', 'अक्टू', 'नव', 'दिस'];
bool get _hi => store.lang == 'hi';
String dayName(DateTime d, {bool long = false}) => _hi ? (long ? _dHi : _dHiS)[d.weekday - 1] : long ? _dEn[d.weekday - 1] : _dEn[d.weekday - 1].substring(0, 3);
String dayMonth(DateTime d) => '${d.day} ${(_hi ? _mHi : _mEn)[d.month - 1]}';
String nTyres(int n) => n == 1 ? t('1 tyre') : t('{n} tyres', {'n': n});

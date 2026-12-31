import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'tasbeha.dart';

/// ما تعلّمه التطبيق من قراءتك للتسبحة، وترتيبك الخاص لكل يوم. كله على جهازك بس.
///
/// - «بعد لحن كذا بتروح للحن كذا»: عدّاد انتقالات بسيط. مفيش موديل ولا نت ولا بيانات بتتبعت لحد.
/// - ترتيب اليوم: قايمة معرّفات ألحان لكل «كتاب|يوم»، بتتحفظ لما تدوس «حفظ ترتيبي».
class TasbehaHabits extends ChangeNotifier {
  TasbehaHabits._(this._prefs) {
    try {
      final t = jsonDecode(_prefs.getString(_kTrans) ?? '{}') as Map<String, dynamic>;
      for (final e in t.entries) {
        _trans[e.key] = {for (final x in (e.value as Map<String, dynamic>).entries) x.key: (x.value as num).toInt()};
      }
      final o = jsonDecode(_prefs.getString(_kOrders) ?? '{}') as Map<String, dynamic>;
      for (final e in o.entries) {
        _orders[e.key] = [for (final id in e.value as List) id as String];
      }
    } catch (_) {/* بيانات تالفة: نبدأ من الأول */}
  }

  static const _kTrans = 'tsb_trans';
  static const _kOrders = 'tsb_orders';
  static const _kOn = 'tsb_suggest';

  /// أقل عدد مرات، وأقل نسبة، عشان نقترح (عشان مانخمّنش).
  static const minCount = 3;
  static const minShare = .6;

  /// أقل وقت قعدته على اللحن عشان الانتقال يتحسب (عشان تمرير الشريط السريع مايبوّظش التعلّم).
  static const minDwell = Duration(seconds: 15);

  final SharedPreferences _prefs;
  final _trans = <String, Map<String, int>>{};
  final _orders = <String, List<String>>{};
  static late TasbehaHabits instance;

  static Future<void> load() async => instance = TasbehaHabits._(await SharedPreferences.getInstance());

  bool get suggestOn => _prefs.getBool(_kOn) ?? true;
  set suggestOn(bool v) {
    _prefs.setBool(_kOn, v);
    notifyListeners();
  }

  /// عدد الانتقالات اللي اتعلمها (مجموع العدّادات).
  int get learned => _trans.values.fold(0, (n, m) => n + m.values.fold(0, (a, b) => a + b));

  void clearLearned() {
    _trans.clear();
    _prefs.remove(_kTrans);
    notifyListeners();
  }

  /// سجّل إنك رحت من لحن [from] للحن [to] بعد ما قعدت عليه كفاية.
  void record(String from, String to, Duration dwell) {
    if (!suggestOn || from == to || dwell < minDwell) return;
    final m = _trans.putIfAbsent(from, () => {});
    m[to] = (m[to] ?? 0) + 1;
    // الأحدث أهم: لو العدّاد كبر، نقسّمه على اتنين عشان عادتك الجديدة تقدر تغلب القديمة
    if (m.values.fold(0, (a, b) => a + b) > 40) {
      for (final k in m.keys.toList()) {
        m[k] = (m[k]! / 2).ceil();
      }
    }
    _prefs.setString(_kTrans, jsonEncode(_trans));
  }

  /// اللحن المتوقّع بعد [from]، من بين [available] (ألحان اليوم الحالي)، أو null لو مش متأكدين أو لو هو نفسه [defaultNext]
  /// (ساعتها زرار «التالي» العادي كفاية). [count] و[total] بيتحسبوا للشرح اللي تحت الكارت.
  ({String id, int count, int total})? suggest(String from, Iterable<String> available, {String? defaultNext}) {
    if (!suggestOn) return null;
    final m = _trans[from];
    if (m == null) return null;
    final ok = available.toSet()..remove(from);
    var total = 0;
    String? best;
    var bestN = 0;
    for (final e in m.entries) {
      if (!ok.contains(e.key)) continue;
      total += e.value;
      if (e.value > bestN) {
        best = e.key;
        bestN = e.value;
      }
    }
    if (best == null || bestN < minCount || bestN / total < minShare) return null;
    if (best == defaultNext) return null;
    return (id: best, count: bestN, total: total);
  }

  // ─── ترتيب اليوم ───

  static String _key(TasbehaBook b, TasbehaDay d) => '${b.id}|${d.id}';

  bool hasOrder(TasbehaBook b, TasbehaDay d) => _orders.containsKey(_key(b, d));
  int get orderedDays => _orders.length;

  /// ألحان اليوم بترتيبك (لو محفوظ) أو الأصلي. لو فيه لحن جديد مش في ترتيبك بيتحط في آخره، ولو لحن اتشال بيتشال.
  List<TasbehaPiece> piecesOf(TasbehaBook b, TasbehaDay d) {
    final saved = _orders[_key(b, d)];
    final base = d.pieces;
    if (saved == null) return base;
    final byId = {for (final p in base) p.id: p};
    final out = [for (final id in saved) if (byId.containsKey(id)) byId[id]!];
    final seen = out.map((p) => p.id).toSet();
    return [...out, for (final p in base) if (!seen.contains(p.id)) p];
  }

  void saveOrder(TasbehaBook b, TasbehaDay d, List<String> ids) {
    _orders[_key(b, d)] = ids;
    _prefs.setString(_kOrders, jsonEncode(_orders));
    notifyListeners();
  }

  void resetOrder(TasbehaBook b, TasbehaDay d) {
    _orders.remove(_key(b, d));
    _prefs.setString(_kOrders, jsonEncode(_orders));
    notifyListeners();
  }
}

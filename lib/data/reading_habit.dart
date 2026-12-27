import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';

import 'bible.dart';

/// عادة القراءة المتعلَّمة: أوقات اليوم اللي بتقرا فيها الكتاب المقدس عادةً.
class BibleHabit {
  const BibleHabit({this.morning, this.night, required this.samples, required this.learned, this.morningTyp, this.nightTyp, this.hist = const []});

  /// وقت التذكير المقترح (دقايق من بداية اليوم)، أو null لو مش من عادتك تقرا في الفترة دي.
  final int? morning, night;

  /// الوقت اللي بتقرا فيه عادةً (الوسيط) في كل فترة.
  final int? morningTyp, nightTyp;

  /// عدد مرات القراءة اللي اتعلّمنا منها.
  final int samples;

  /// false لو لسه مفيش بيانات كفاية (بنستخدم أوقات افتراضية).
  final bool learned;

  /// توزيع القراءة على ٢٤ ساعة (وزن كل ساعة).
  final List<double> hist;
}

/// بيسجّل أوقات القراءة (على الموبايل بس) ويتعلّم منها أنسب وقتين للتذكير: صبح بدري وبليل.
///
/// ده نموذج إحصائي بسيط شغّال على الجهاز: القراءات الأحدث وزنها أكبر، وبنحسب وسيط كل فترة.
/// مفيش ذكاء اصطناعي خارجي ومفيش بيانات بتخرج من التطبيق.
class ReadingHabit {
  ReadingHabit._(this._prefs);
  final SharedPreferences _prefs;
  static late ReadingHabit instance;
  static Future<void> load() async => instance = ReadingHabit._(await SharedPreferences.getInstance());

  static const _key = 'read_times';
  static const maxEvents = 90;
  static const defaultMorning = 6 * 60;
  static const defaultNight = 21 * 60 + 30;

  /// بنقدّم التذكير على عادتك بالمدة دي.
  static const lead = 20;

  List<DateTime> get events => [
        for (final s in (_prefs.getStringList(_key) ?? const <String>[]))
          if (int.tryParse(s) != null) DateTime.fromMillisecondsSinceEpoch(int.parse(s)),
      ];

  void record({DateTime? now}) {
    final d = now ?? DateTime.now();
    final list = (_prefs.getStringList(_key) ?? <String>[])..add('${d.millisecondsSinceEpoch}');
    if (list.length > maxEvents) list.removeRange(0, list.length - maxEvents);
    _prefs.setStringList(_key, list);
  }

  BibleHabit learned({DateTime? now}) => learn(events, now ?? DateTime.now());

  /// الحساب نفسه (دالة نقية عشان الاختبار).
  static BibleHabit learn(List<DateTime> events, DateTime now) {
    final hist = List<double>.filled(24, 0);
    final morning = <(int, double)>[], night = <(int, double)>[];
    var total = 0.0;
    var n = 0;
    for (final e in events) {
      final ago = now.difference(e).inHours / 24.0;
      if (ago < 0 || ago > 60) continue;
      final w = math.pow(.97, ago).toDouble();
      final m = e.hour * 60 + e.minute;
      hist[e.hour] += w;
      total += w;
      n++;
      if (m >= 240 && m < 660) {
        morning.add((m, w));
      } else if (m >= 1140 || m < 240) {
        night.add((m < 240 ? m + 1440 : m, w));
      }
    }
    if (n < 5) {
      return BibleHabit(morning: defaultMorning, night: defaultNight, samples: n, learned: false, hist: hist);
    }
    int? med(List<(int, double)> xs) {
      xs.sort((a, b) => a.$1.compareTo(b.$1));
      final sum = xs.fold(0.0, (s, x) => s + x.$2);
      var acc = 0.0;
      for (final x in xs) {
        acc += x.$2;
        if (acc >= sum / 2) return x.$1;
      }
      return null;
    }

    bool enough(List<(int, double)> xs) {
      final w = xs.fold(0.0, (s, x) => s + x.$2);
      return w >= 2 && w / total >= .25;
    }

    final mt = enough(morning) ? med(morning) : null;
    final nt = enough(night) ? med(night) : null;
    if (mt == null && nt == null) {
      // بتقرا في أوقات تانية (الضهر مثلًا): نفكّرك بليل بالوقت الافتراضي
      return BibleHabit(night: defaultNight, samples: n, learned: true, hist: hist);
    }
    return BibleHabit(
      morning: mt == null ? null : (mt - lead).clamp(270, 660),
      night: nt == null ? null : (nt - lead).clamp(1140, 1410),
      morningTyp: mt,
      nightTyp: nt == null ? null : nt % 1440,
      samples: n,
      learned: true,
      hist: hist,
    );
  }

  /// الإصحاح اللي بعد [book]/[chapter] (بيكمّل على السفر اللي بعده، وبيرجع للأول بعد الأخير).
  static (int, int) next(int book, int chapter) {
    final b = books[book - 1];
    if (chapter < b.chapters) return (book, chapter + 1);
    return (book % books.length + 1, 1);
  }
}

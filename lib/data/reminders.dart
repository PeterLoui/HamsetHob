import '../core/synaxarium.dart';
import '../native/native_bridge.dart';
import 'bible.dart';
import 'journal.dart';
import 'reading_habit.dart';
import 'store.dart';

/// ساعة من الأجبية ليها تذكير: [prayerId] هو رقم الصلاة في assets/agpeya.json (بيفتحها الإشعار).
class PrayerHour {
  const PrayerHour(this.id, this.name, this.prayerId, this.defaultMinutes);
  final String id;
  final String name;
  final String prayerId;
  final int defaultMinutes;
}

const prayerHours = [
  PrayerHour('prime', 'صلاة باكر', 'Prime', 6 * 60),
  PrayerHour('terce', 'الساعة الثالثة', 'Terce', 9 * 60),
  PrayerHour('sext', 'الساعة السادسة', 'Sext', 12 * 60),
  PrayerHour('none', 'الساعة التاسعة', 'None', 15 * 60),
  PrayerHour('vespers', 'الغروب', 'Vespers', 18 * 60),
  PrayerHour('compline', 'النوم', 'Compline', 21 * 60),
  PrayerHour('midnight', 'نصف الليل', 'Midnight_1', 0),
];

/// تذكيرات الصلاة ومساء اليوم السابق للأعياد والأصوام.
///
/// الحساب هنا، والجدولة في أندرويد (AlarmManager)، فالتذكير بيجي والتطبيق مقفول وبعد إعادة تشغيل الموبايل.
/// بنبعت القايمة كلها كل مرة، وأندرويد بيلغي القديم ويجدول الجديد.
class Reminders {
  Reminders._();

  /// كام يوم قدّام نحسب فيها الأعياد والأصوام.
  static const horizonDays = 60;

  static const _prayerBase = 100;
  static const _feastBase = 1000;

  /// قايمة التذكيرات حسب الإعدادات. كل عنصر: id، العنوان، النص، وإما minutes (يومي) أو at (مرة واحدة بالميلي ثانية).
  static List<Map<String, Object?>> build(AppSettings s, DateTime now) {
    final out = <Map<String, Object?>>[];
    for (var i = 0; i < prayerHours.length; i++) {
      final h = prayerHours[i];
      if (!s.hourOn(h.id)) continue;
      out.add({
        'id': _prayerBase + i,
        'title': 'حان وقت ${h.name}',
        'body': 'اضغط لفتح الصلاة',
        'minutes': s.hourAt(h.id, h.defaultMinutes),
        'prayer': h.prayerId,
      });
    }
    if (s.verseReminder) {
      final at = s.verseAt >= 0 ? s.verseAt : UsageLog.instance.suggested();
      out.add({'id': 90, 'title': 'آيتك النهارده', 'body': 'اضغط تقرأ رسالة اليوم', 'minutes': at});
    }
    if (s.bibleReminder) {
      out.addAll(_bible(s));
      if (s.bibleLapse) out.addAll(lapse(lastReadDay: _lastReadDay(), now: now, days: s.bibleLapseDays, next: _nextCh()));
    }
    if (s.feastReminders) {
      final at = s.feastAt;
      for (var d = 1; d <= horizonDays; d++) {
        final day = DateTime(now.year, now.month, now.day + d);
        final c = Synaxarium.feastOrFast(day);
        if (c == null) continue;
        // مساء اليوم اللي قبله
        final when = DateTime(day.year, day.month, day.day - 1, at ~/ 60, at % 60);
        if (!when.isAfter(now)) continue;
        out.add({
          'id': _feastBase + d,
          'title': 'غداً: ${c.title}',
          'body': c.detail,
          'at': when.millisecondsSinceEpoch,
        });
      }
    }
    // تهنئة رأس السنة: أول لحظة في ١ يناير الجاي (لو قريب)، وبتفتح شاشة آية السنة
    if (s.feastReminders) {
      final ny = DateTime(now.year + 1, 1, 1);
      if (ny.difference(now).inDays <= 14) {
        out.add({
          'id': 96,
          'title': 'كل سنة وأنت طيب ${_ar(ny.year)} ✝️',
          'body': 'اختار آية سنتك واكتب نيتك',
          'at': ny.millisecondsSinceEpoch,
          'prayer': 'newyear',
          'sound': 'newyear', // رنّة جرس رأس السنة
        });
      }
    }
    return out;
  }

  static const _lapseAt = 17 * 60 + 30;

  static DateTime? _lastReadDay() {
    final keys = ReadingLog.instance.days.entries.where((e) => e.value.isNotEmpty).map((e) => e.key).toList()..sort();
    if (keys.isEmpty) return null;
    final p = keys.last.split('-').map(int.parse).toList();
    return DateTime(p[0], p[1], p[2]);
  }

  static (int, int)? _nextCh() {
    final last = BibleMarks.instance.lastRead;
    return last == null ? null : ReadingHabit.next(last.book, last.chapter);
  }

  /// تشجيع لو بطّلت تقرا: أول تذكير بعد [days] يوم من آخر قراءة (٥:٣٠ م)، وبعدها بـ ٣ أيام وبعدها بـ ٧ أيام كمان لو لسه ماقريتش.
  /// لو فات الميعاد خلاص، أول تذكير بيبقى النهاردة أو بكرة. وأي قراءة جديدة بتلغيهم (التطبيق بيعيد الحساب).
  static List<Map<String, Object?>> lapse({required DateTime? lastReadDay, required DateTime now, required int days, (int, int)? next}) {
    if (lastReadDay == null) return const [];
    final out = <Map<String, Object?>>[];
    var first = DateTime(lastReadDay.year, lastReadDay.month, lastReadDay.day + days, _lapseAt ~/ 60, _lapseAt % 60);
    while (!first.isAfter(now)) {
      first = DateTime(first.year, first.month, first.day + 1, _lapseAt ~/ 60, _lapseAt % 60);
    }
    final dayOf = DateTime(lastReadDay.year, lastReadDay.month, lastReadDay.day);
    const gaps = [0, 3, 7];
    final where = next == null ? 'أي إصحاح' : '${books[next.$1 - 1].name} ${_ar(next.$2)}';
    for (var i = 0; i < gaps.length; i++) {
      final when = DateTime(first.year, first.month, first.day + gaps[i], _lapseAt ~/ 60, _lapseAt % 60);
      final away = DateTime(when.year, when.month, when.day).difference(dayOf).inDays;
      final (title, body) = switch (i) {
        0 => ('وحشنا كتابك', 'بقالك ${_days(away)} ما قريتش. إتشجع، إصحاح واحد كفاية. كمّل من $where'),
        1 => ('متسيبش كتابك', 'بقالك ${_days(away)}. مفيش حاجة فاتت، ابدأ بإصحاح قصير النهاردة: $where'),
        _ => ('الكتاب مستنيك', 'بقالك ${_days(away)}. رجّع عادتك خطوة واحدة: $where'),
      };
      out.add({'id': 93 + i, 'title': title, 'body': body, 'at': when.millisecondsSinceEpoch, if (next != null) 'prayer': 'bible:${next.$1}.${next.$2}', 'skipIfRead': true});
    }
    return out;
  }

  static String _days(int n) => n == 1 ? 'يوم' : n == 2 ? 'يومين' : n <= 10 ? '${_ar(n)} أيام' : '${_ar(n)} يوم';
  static String _ar(int n) => n.toString().split('').map((d) => '٠١٢٣٤٥٦٧٨٩'[int.parse(d)]).join();

  /// تذكير القراءة: صبح وليل حسب عادتك (أو اللي اخترته). بيتجاهله الأندرويد لو قريت إصحاح النهاردة.
  static List<Map<String, Object?>> _bible(AppSettings s) {
    final h = ReadingHabit.instance.learned();
    final last = BibleMarks.instance.lastRead;
    final (b, c) = last == null ? (43, 1) : ReadingHabit.next(last.book, last.chapter);
    final ref = '${books[b - 1].name} ${_ar(c)}';
    Map<String, Object?> one(int id, String title, int minutes) => {
          'id': id,
          'title': title,
          'body': last == null ? 'ابدأ بـ $ref' : 'كمّل: $ref',
          'minutes': minutes,
          'prayer': 'bible:$b.$c',
          'skipIfRead': true,
        };
    final am = s.bibleMorningAt == -2 ? null : (s.bibleMorningAt >= 0 ? s.bibleMorningAt : h.morning);
    final pm = s.bibleNightAt == -2 ? null : (s.bibleNightAt >= 0 ? s.bibleNightAt : h.night);
    return [
      if (am != null) one(91, 'صباح الخير.. إصحاح واحد يبدأ بيه يومك', am),
      if (pm != null) one(92, 'قبل ما تنام.. إصحاح واحد', pm),
    ];
  }

  static Future<void> sync() => NativeBridge.scheduleReminders(build(AppSettings.instance, DateTime.now()));
}

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bible.dart';
import 'reading_habit.dart';

/// تأمل مكتوب: بتاريخه، ومربوط بآية لو اتكتب من آية.
class JournalEntry {
  const JournalEntry({required this.id, required this.at, required this.text, this.ref, this.verseText});
  final int id;
  final DateTime at;
  final String text;
  final VerseRef? ref;
  final String? verseText;

  Map<String, Object?> toJson() => {
        'id': id,
        'at': at.millisecondsSinceEpoch,
        'text': text,
        if (ref != null) 'ref': [ref!.book, ref!.chapter, ref!.verse],
        if (verseText != null) 'verse': verseText,
      };

  static JournalEntry fromJson(Map<String, dynamic> j) {
    final r = j['ref'];
    return JournalEntry(
      id: j['id'] as int,
      at: DateTime.fromMillisecondsSinceEpoch(j['at'] as int),
      text: j['text'] as String,
      ref: r is List && r.length == 3 ? VerseRef(r[0] as int, r[1] as int, r[2] as int) : null,
      verseText: j['verse'] as String?,
    );
  }
}

/// يوميات روحية خاصة: بتتحفظ على الجهاز بس.
class Journal extends ChangeNotifier {
  Journal._(this._prefs) {
    try {
      for (final o in jsonDecode(_prefs.getString('journal') ?? '[]') as List) {
        items.add(JournalEntry.fromJson((o as Map).cast<String, dynamic>()));
      }
    } catch (_) {/* بيانات تالفة: نبدأ فاضية بدل ما التطبيق يقع */}
    items.sort((a, b) => b.at.compareTo(a.at));
  }
  final SharedPreferences _prefs;
  final items = <JournalEntry>[];
  static late Journal instance;

  static Future<void> load() async => instance = Journal._(await SharedPreferences.getInstance());

  void _save() {
    _prefs.setString('journal', jsonEncode([for (final e in items) e.toJson()]));
    notifyListeners();
  }

  void add(String text, {VerseRef? ref, String? verseText, DateTime? at}) {
    final t = text.trim();
    if (t.isEmpty) return;
    final now = at ?? DateTime.now();
    items.insert(0, JournalEntry(id: now.microsecondsSinceEpoch, at: now, text: t, ref: ref, verseText: verseText));
    _save();
  }

  void update(JournalEntry e, String text) {
    final i = items.indexWhere((x) => x.id == e.id);
    final t = text.trim();
    if (i < 0 || t.isEmpty) return;
    items[i] = JournalEntry(id: e.id, at: e.at, text: t, ref: e.ref, verseText: e.verseText);
    _save();
  }

  void remove(JournalEntry e) {
    items.removeWhere((x) => x.id == e.id);
    _save();
  }

  int countIn(int year) => items.where((e) => e.at.year == year).length;
}

String _day(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// إحصائية السنة من سجل القراءة.
class YearStats {
  const YearStats({required this.year, required this.chapters, required this.distinctChapters, required this.days, required this.longestStreak, this.topBook, required this.topBookChapters, required this.journal});
  final int year;
  final int chapters, distinctChapters, days, longestStreak, topBookChapters, journal;
  final int? topBook;
}

/// سجل قراءة الكتاب المقدس: أي إصحاح اتفتح في أي يوم. بيتحفظ على الجهاز بس، وبيتقص لآخر سنتين.
class ReadingLog {
  ReadingLog._(this._prefs) {
    try {
      (jsonDecode(_prefs.getString('read_log') ?? '{}') as Map).forEach((k, v) => days[k as String] = {for (final x in v as List) x as String});
    } catch (_) {}
  }
  final SharedPreferences _prefs;
  final days = <String, Set<String>>{};
  static late ReadingLog instance;

  static Future<void> load() async => instance = ReadingLog._(await SharedPreferences.getInstance());

  /// نسجّل الإصحاح لليوم (مرة واحدة في اليوم).
  void record(int book, int chapter, {DateTime? now}) {
    final d = now ?? DateTime.now();
    final set = days.putIfAbsent(_day(d), () => <String>{});
    if (!set.add('$book.$chapter')) return;
    try {
      ReadingHabit.instance.record(now: d);
    } catch (_) {/* مش محمّل (اختبارات) */}
    final cutoff = _day(DateTime(d.year - 1, 1, 1));
    days.removeWhere((k, _) => k.compareTo(cutoff) < 0);
    _prefs.setString('read_log', jsonEncode({for (final e in days.entries) e.key: e.value.toList()}));
  }

  YearStats stats(int year, {int journal = 0}) {
    final prefix = '$year-';
    final keys = days.keys.where((k) => k.startsWith(prefix)).toList()..sort();
    var total = 0;
    final distinct = <String>{};
    final perBook = <int, int>{};
    for (final k in keys) {
      for (final c in days[k]!) {
        total++;
        if (distinct.add(c)) perBook.update(int.parse(c.split('.').first), (v) => v + 1, ifAbsent: () => 1);
      }
    }
    var best = 0, run = 0;
    DateTime? prev;
    for (final k in keys) {
      final p = k.split('-').map(int.parse).toList();
      final d = DateTime(p[0], p[1], p[2]);
      run = prev != null && DateTime(prev.year, prev.month, prev.day + 1) == d ? run + 1 : 1;
      if (run > best) best = run;
      prev = d;
    }
    int? top;
    var topN = 0;
    perBook.forEach((b, n) {
      if (n > topN) {
        top = b;
        topN = n;
      }
    });
    return YearStats(year: year, chapters: total, distinctChapters: distinct.length, days: keys.length, longestStreak: best, topBook: top, topBookChapters: topN, journal: journal);
  }
}

/// أوقات فتح التطبيق (آخر ٢١ مرة): عشان تذكير آية اليوم يتظبط على وقتك.
class UsageLog {
  UsageLog._(this._prefs);
  final SharedPreferences _prefs;
  static late UsageLog instance;

  static Future<void> load() async => instance = UsageLog._(await SharedPreferences.getInstance());

  List<int> get opens => [for (final s in (_prefs.getStringList('open_minutes') ?? const <String>[])) int.tryParse(s) ?? 0];

  void recordOpen({DateTime? now}) {
    final d = now ?? DateTime.now();
    final list = (_prefs.getStringList('open_minutes') ?? <String>[])..add('${d.hour * 60 + d.minute}');
    if (list.length > 21) list.removeRange(0, list.length - 21);
    _prefs.setStringList('open_minutes', list);
  }

  /// وقت تذكير مقترح: وسيط أوقات الفتح ناقص ١٠ دقايق (ومحصور بين ٥ الصبح و١٠ بالليل)، أو ٨ الصبح لو لسه مافيش بيانات كفاية.
  int suggested() {
    final o = opens;
    if (o.length < 5) return 8 * 60;
    final s = [...o]..sort();
    final med = s[s.length ~/ 2];
    return (med - 10).clamp(5 * 60, 22 * 60);
  }
}

import 'dart:math' as math;

import 'bible.dart';
import 'journal.dart';

/// سؤال «الآية دي من أي سفر؟».
class WhoQuestion {
  const WhoQuestion({required this.ref, required this.text, required this.options, required this.answer, this.readOn});
  final VerseRef ref;
  final String text;

  /// أرقام الأسفار الأربعة (مخلوطة).
  final List<int> options;
  final int answer;

  /// آخر يوم قريت فيه الإصحاح ده (من سجل القراءة).
  final DateTime? readOn;
}

typedef ChapterLoader = Future<List<Verse>> Function(int book, int chapter);

/// أسئلة اليوم: من إصحاحات قريتها فعلًا (سجل القراءة المحلي). نفس اليوم = نفس الأسئلة.
/// الاختيارات الغلط من نفس العهد (قديم/جديد) عشان السؤال يكون عادل.
Future<List<WhoQuestion>> buildQuestions({
  required Map<String, Set<String>> readDays,
  required DateTime today,
  int count = 3,
  ChapterLoader? loader,
}) async {
  // آخر يوم لكل إصحاح
  final last = <String, DateTime>{};
  final keys = readDays.keys.toList()..sort();
  for (final k in keys) {
    final p = k.split('-').map(int.parse).toList();
    for (final c in readDays[k]!) {
      last[c] = DateTime(p[0], p[1], p[2]);
    }
  }
  if (last.isEmpty) return const [];
  final rnd = math.Random(today.year * 10000 + today.month * 100 + today.day);
  final pool = last.keys.toList()..sort();
  pool.shuffle(rnd);
  final load = loader ?? ((b, c) => BibleRepository.instance.chapter(b, c));
  final out = <WhoQuestion>[];
  final usedBooks = <int>{};
  for (final key in pool) {
    if (out.length >= count) break;
    final parts = key.split('.').map(int.parse).toList();
    final book = parts[0], chapter = parts[1];
    // سؤال لكل سفر مرة واحدة في اليوم لو في بدائل
    if (usedBooks.contains(book) && pool.length > count * 2) continue;
    List<Verse> verses;
    try {
      verses = await load(book, chapter);
    } catch (_) {
      continue;
    }
    final bookName = books[book - 1].name;
    final good = [
      for (final v in verses)
        if (_words(v.text) >= 6 && _words(v.text) <= 28 && !v.text.contains(bookName)) v,
    ];
    if (good.isEmpty) continue;
    final v = good[rnd.nextInt(good.length)];
    final sameTestament = [for (final b in books) if ((b.number <= 39) == (book <= 39) && b.number != book) b.number]..shuffle(rnd);
    final options = [book, ...sameTestament.take(3)]..shuffle(rnd);
    usedBooks.add(book);
    out.add(WhoQuestion(ref: VerseRef(book, chapter, v.number), text: v.text, options: options, answer: book, readOn: last[key]));
  }
  return out;
}

int _words(String t) => t.trim().split(RegExp(r'\s+')).length;

Future<List<WhoQuestion>> questionsFromLog({DateTime? today}) =>
    buildQuestions(readDays: ReadingLog.instance.days, today: today ?? DateTime.now());

import 'bible.dart';
import 'journal.dart';
import 'memory.dart';
import 'net.dart' show normalizeArabic;
import 'search_all.dart';
import 'store.dart';

enum LinkKind { saved, journal, mentioned, similar }

class VerseLink {
  const VerseLink({required this.kind, required this.ref, required this.text, this.note});
  final LinkKind kind;
  final VerseRef ref;

  /// نص الآية، أو مقتطف من التأمل.
  final String text;
  final String? note;
}

const _stop = {'الذي', 'التي', 'الذين', 'الي', 'علي', 'الله', 'الرب', 'كان', 'كانت', 'ذلك', 'هذا', 'هذه', 'لكن', 'عند', 'حتي', 'قال', 'وقال', 'فقال', 'يكون', 'يكن', 'انه', 'لانه', 'بينما', 'ايضا'};

/// أطول كلمات مميزة في الآية (عشان نلاقي آيات بتشبهها).
List<String> keyWords(String text, {int n = 2}) {
  final words = normalizeArabic(text).split(RegExp(r'[^\u0621-\u064A]+')).where((w) => w.length >= 4 && !_stop.contains(w)).toSet().toList()..sort((a, b) => b.length.compareTo(a.length));
  return words.take(n).toList();
}

String _snippet(String s, [int n = 70]) => s.length <= n ? s : '${s.substring(0, n).trimRight()}…';

/// الروابط المحلية للآية: آياتك المحفوظة في نفس الإصحاح، وتأملاتك المربوطة بيها، والآيات اللي ذكرتها في تأملاتك.
/// (مفيش قاعدة مراجع متقاطعة جاهزة عندنا؛ كل ده من بيانات المستخدم نفسه على الجهاز.)
List<VerseLink> localLinks(VerseRef ref, {required Iterable<(VerseRef, String)> saved, required Iterable<JournalEntry> journal}) {
  final out = <VerseLink>[];
  final seen = <String>{};
  bool sameChapter(VerseRef r) => r.book == ref.book && r.chapter == ref.chapter;
  for (final s in saved) {
    if (s.$1 == ref || !sameChapter(s.$1) || !seen.add('s${s.$1.verse}')) continue;
    out.add(VerseLink(kind: LinkKind.saved, ref: s.$1, text: s.$2));
  }
  for (final e in journal) {
    final r = e.ref;
    final mentions = BibleRef.scan(e.text);
    if (r != null && sameChapter(r)) {
      out.add(VerseLink(kind: LinkKind.journal, ref: r, text: _snippet(e.text), note: 'تأمل كتبته'));
      // الآيات التانية اللي ذكرتها في نفس التأمل
      for (final m in mentions) {
        if (m.ref != ref && seen.add('m${m.ref.book}.${m.ref.chapter}.${m.ref.verse}')) {
          out.add(VerseLink(kind: LinkKind.mentioned, ref: m.ref, text: _snippet(e.text), note: 'مذكورة في تأمل مرتبط'));
        }
      }
    } else if (mentions.any((m) => m.ref == ref || (sameChapter(m.ref)))) {
      if (r != null) out.add(VerseLink(kind: LinkKind.mentioned, ref: r, text: _snippet(e.text), note: 'تأمل بيذكر الآية دي'));
    }
  }
  return out;
}

/// آيات بتشبه الآية في الكلمات المميزة (بحث في الكتاب نفسه، من غير الإصحاح ده).
Future<List<VerseLink>> similarLinks(VerseRef ref, String text, {int limit = 3}) async {
  final words = keyWords(text);
  if (words.isEmpty) return const [];
  try {
    final hits = await BibleRepository.instance.search(words.join(' '));
    final out = <VerseLink>[];
    for (final h in hits) {
      if (h.ref.book == ref.book && h.ref.chapter == ref.chapter) continue;
      out.add(VerseLink(kind: LinkKind.similar, ref: h.ref, text: h.text, note: 'بتشاركها «${words.join('» و«')}»'));
      if (out.length >= limit) break;
    }
    return out;
  } catch (_) {
    return const [];
  }
}

Iterable<(VerseRef, String)> savedVerses() => [
      for (final m in MemoryStore.instance?.items ?? const <MemoryVerse>[]) (m.ref, m.text),
      for (final f in Favorites.instance.items) (f.ref, f.text),
    ];

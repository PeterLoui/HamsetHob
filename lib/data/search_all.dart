import 'bible.dart';
import 'prayers.dart';
import 'net.dart' show normalizeArabic;
import 'quiz.dart';
import 'study.dart';
import '../core/synaxarium.dart';

/// نتيجة بحث محلية (من غير شبكة) في الأجبية والسنكسار والدراسة والمسابقات.
class LocalHit<T> {
  const LocalHit(this.item, this.title, this.subtitle);
  final T item;
  final String title;
  final String subtitle;
}

/// كلمات البحث: من غير تشكيل والألف والياء والتاء المربوطة موحّدين. كل الكلمات لازم تكون موجودة.
List<String> searchWords(String q) => normalizeArabic(q).split(RegExp(r'\s+')).where((w) => w.length > 1).toList();

bool _all(String text, List<String> words) => words.every(text.contains);

String _snippet(String text, String word, {int radius = 45}) {
  final flat = text.replaceAll(RegExp(r'\s+'), ' ');
  final at = normalizeArabic(flat).indexOf(word);
  if (at < 0) return flat.length > radius * 2 ? '${flat.substring(0, radius * 2)}…' : flat;
  final from = (at - radius).clamp(0, flat.length);
  final to = (at + word.length + radius).clamp(0, flat.length);
  return '${from > 0 ? '…' : ''}${flat.substring(from, to)}${to < flat.length ? '…' : ''}';
}

class LocalSearch {
  LocalSearch._();

  /// الأجبية: العنوان أو أي قسم من نص الصلاة.
  static List<LocalHit<Prayer>> prayers(Agpeya agpeya, String query, {int limit = 30}) {
    final words = searchWords(query);
    if (words.isEmpty) return const [];
    final byTitle = <LocalHit<Prayer>>[], byText = <LocalHit<Prayer>>[];
    for (final p in [...agpeya.hours, ...agpeya.others]) {
      final title = normalizeArabic('${p.title} ${p.subtitle ?? ''}');
      if (_all(title, words)) {
        byTitle.add(LocalHit(p, p.title, p.subtitle ?? ''));
        continue;
      }
      for (final s in p.sections) {
        if (_all(normalizeArabic('${s.title} ${s.text}'), words)) {
          byText.add(LocalHit(p, p.title, _snippet(s.text, words.first)));
          break;
        }
      }
    }
    return [...byTitle, ...byText].take(limit).toList();
  }

  /// فهرس الأعياد والتذكارات المعروفة (بيفتح سنكسار يومها).
  static List<LocalHit<SynaxEntry>> feasts(DateTime today, String query) {
    final words = searchWords(query);
    if (words.isEmpty) return const [];
    return [
      for (final e in Synaxarium.browse(today))
        if (_all(normalizeArabic('${e.commemoration.title} ${e.commemoration.detail}'), words))
          LocalHit(e, e.commemoration.title, e.commemoration.detail),
    ];
  }

  /// أسفار الدراسة بالاسم.
  static List<LocalHit<StudyBook>> studyBooks(StudyCatalog cat, String query) {
    final words = searchWords(query);
    if (words.isEmpty) return const [];
    return [
      for (final b in cat.books)
        if (_all(normalizeArabic('${b.name} ${b.short}'), words)) LocalHit(b, b.name, 'تفسير ومقدمة القمص أنطونيوس فكري'),
    ];
  }

  /// أسئلة المسابقات: في نص السؤال أو الإجابة.
  static List<LocalHit<QuizQuestion>> questions(QuizBank bank, String query, {int limit = 30}) {
    final words = searchWords(query);
    if (words.isEmpty) return const [];
    final out = <LocalHit<QuizQuestion>>[];
    for (final q in bank.questions) {
      final text = normalizeArabic('${q.question} ${q.answer}');
      if (_all(text, words)) {
        out.add(LocalHit(q, q.question, _snippet(q.answer, words.first)));
        if (out.length >= limit) break;
      }
    }
    return out;
  }
}

/// بيفهم مرجع الآية المكتوب باختصار: «يو 3 16» أو «مز ٥٠» أو «١كو ١٣:٤» أو «يوحنا 3:16».
class BibleRef {
  BibleRef._();

  // اختصارات متعارف عليها (من غير تشكيل وبألف موحّدة). المفتاح: [الرقم الترتيبي]+الاسم
  static const _alias = {
    'تك': 1, 'خر': 2, 'لا': 3, 'عد': 4, 'تث': 5, 'يش': 6, 'قض': 7, 'را': 8, '1صم': 9, '2صم': 10,
    '1مل': 11, '2مل': 12, '1اي': 13, '2اي': 14, 'عز': 15, 'نح': 16, 'اس': 17, 'مز': 19, 'ام': 20,
    'جا': 21, 'نش': 22, 'اش': 23, 'ار': 24, 'مرا': 25, 'حز': 26, 'دا': 27, 'هو': 28, 'عا': 30,
    'عو': 31, 'يون': 32, 'مي': 33, 'نا': 34, 'حب': 35, 'صف': 36, 'حج': 37, 'زك': 38, 'ملا': 39,
    'مت': 40, 'مر': 41, 'لو': 42, 'يو': 43, 'اع': 44, 'رو': 45, '1كو': 46, '2كو': 47, 'غل': 48,
    'اف': 49, 'في': 50, 'كو': 51, '1تس': 52, '2تس': 53, '1تي': 54, '2تي': 55, 'تي': 56, 'فل': 57,
    'عب': 58, 'يع': 59, '1بط': 60, '2بط': 61, '1يو': 62, '2يو': 63, '3يو': 64, 'يه': 65, 'رؤ': 66,
  };
  static const _ord = {'الاول': 1, 'الاولي': 1, 'الثاني': 2, 'الثانيه': 2, 'الثالث': 3, 'الثالثه': 3};
  static const _digits = '٠١٢٣٤٥٦٧٨٩';

  static String _norm(String s) => normalizeArabic(s).replaceAllMapped(RegExp('[٠-٩]'), (m) => '${_digits.indexOf(m[0]!)}');
  static String _bare(String s) => s.startsWith('ال') && s.length > 3 ? s.substring(2) : s;

  static VerseRef? parse(String query) {
    final toks = RegExp(r'[0-9]+|[^\s0-9:.,،٫/\-]+').allMatches(_norm(query)).map((m) => m[0]!).toList();
    if (toks.length < 2) return null;
    int? ord;
    if (RegExp(r'^[1-3]$').hasMatch(toks.first) && toks.length > 2 && !RegExp(r'^[0-9]').hasMatch(toks[1])) {
      ord = int.parse(toks.removeAt(0));
    }
    final word = toks.removeAt(0);
    if (RegExp(r'^[0-9]').hasMatch(word)) return null;
    var rest = toks;
    // «يوحنا الأولى» مكتوبة بالكلمات
    if (rest.isNotEmpty && _ord.containsKey(rest.first)) {
      ord = _ord[rest.first];
      rest = rest.sublist(1);
    }
    if (rest.isEmpty || rest.any((t) => !RegExp(r'^[0-9]+$').hasMatch(t))) return null;

    final key = '${ord ?? ''}$word';
    int? n = _alias[key];
    if (n == null && word.length >= 2) {
      final w = _bare(word);
      for (final b in books) {
        final name = normalizeArabic(b.name).split(' ');
        final base = _bare(name.first);
        final bOrd = name.length > 1 ? _ord[name.last] : null;
        if (!base.startsWith(w) || bOrd != ord) continue;
        n = b.number;
        break;
      }
    }
    if (n == null) return null;
    final book = books[n - 1];
    var chapter = int.parse(rest[0]);
    var verse = rest.length > 1 ? int.parse(rest[1]) : 1;
    if (book.chapters == 1 && rest.length == 1) {
      verse = chapter;
      chapter = 1;
    }
    if (chapter < 1 || chapter > book.chapters || verse < 1 || verse > 200) return null;
    return VerseRef(n, chapter, verse);
  }

  // اختصارات ممكن تتلخبط مع كلمات عادية («في ٥ : ٣٠»): بتتحسب مرجع بس لو المرجع بين قوسين
  static const _ambiguous = {'في', 'لا', 'هو', 'عد', 'نا', 'دا', 'جا', 'حب', 'مي', 'اس', 'تي', 'ام', 'را', 'عا', 'عو', 'اف', 'عب'};

  static final _scan = RegExp(
      r'((?:[1-3١-٣]\s*)?[\u0621-\u064A\u064B-\u065F]{2,}(?:\s+(?:الأولى|الاولى|الثانية|الثالثة))?)\s*([0-9٠-٩]{1,3})\s*[:：.]\s*([0-9٠-٩]{1,3})(?:\s*[-–]\s*([0-9٠-٩]{1,3}))?');

  /// بيدوّر على مراجع الآيات جوه نص عادي («يو ٣ : ١٦» أو «١كو ١٣ : ٤ - ٧»)، ويرجّع مكان كل واحد في النص.
  static List<RefMatch> scan(String text) {
    final out = <RefMatch>[];
    for (final m in _scan.allMatches(text)) {
      final bookWord = normalizeArabic(m[1]!).replaceAll(RegExp(r'[0-9\s]'), '');
      final before = m.start > 0 ? text[m.start - 1] : '';
      if (_ambiguous.contains(bookWord) && before != '(' && before != '[' && before != '«') continue;
      var start = m.start;
      var ref = parse('${m[1]} ${m[2]} ${m[3]}');
      // «ومز ٢٣ : ١» / «فيو ٣ : ١٦»: واو أو فاء العطف ملزوقة في أول الاسم
      final w = m[1]!;
      if (ref == null && w.length > 2 && (w.startsWith('و') || w.startsWith('ف')) && !RegExp(r'^[0-9١-٣]').hasMatch(w)) {
        ref = parse('${w.substring(1)} ${m[2]} ${m[3]}');
        if (ref != null) start += 1;
      }
      if (ref == null) continue;
      int? end;
      if (m[4] != null) {
        end = int.tryParse(_norm(m[4]!));
        if (end != null && end <= ref.verse) end = null;
      }
      out.add(RefMatch(start, m.end, ref, end));
    }
    return out;
  }
}

class RefMatch {
  const RefMatch(this.start, this.end, this.ref, this.endVerse);
  final int start, end;
  final VerseRef ref;
  final int? endVerse;
}

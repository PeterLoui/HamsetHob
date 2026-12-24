import 'bible.dart';
import 'memory.dart';
import 'net.dart' show normalizeArabic;
import 'store.dart';

/// وقت اليوم عند المستخدم (بيحدّد نوع الآية اللي تتقترح).
enum DaySlot { dawn, morning, afternoon, evening, night }

DaySlot slotOf(DateTime t) {
  final h = t.hour;
  if (h >= 4 && h < 8) return DaySlot.dawn;
  if (h >= 8 && h < 14) return DaySlot.morning;
  if (h >= 14 && h < 18) return DaySlot.afternoon;
  if (h >= 18 && h < 22) return DaySlot.evening;
  return DaySlot.night;
}

class _SlotTheme {
  const _SlotTheme(this.title, this.words);
  final String title;
  final List<String> words;
}

// كلمات مفتاحية بتتدوّر في نص الآيات اللي المستخدم نفسه حفظها (مش بنألف أي نص).
const _themes = {
  DaySlot.dawn: _SlotTheme('رجاء بداية اليوم', ['صباح', 'بكر', 'رجاء', 'نور', 'رحمة', 'جديد', 'أمانة']),
  DaySlot.morning: _SlotTheme('قوة وإرشاد لليوم', ['قوة', 'اتكل', 'توكل', 'معين', 'طريق', 'حكمة', 'أستطيع', 'ثبت', 'سبيل']),
  DaySlot.afternoon: _SlotTheme('ثبات في نص اليوم', ['صبر', 'ثبت', 'تعب', 'ملجأ', 'قوة', 'معونة', 'أمين', 'اتكل']),
  DaySlot.evening: _SlotTheme('شكر آخر اليوم', ['شكر', 'احمد', 'اشكر', 'صالح', 'رحمته', 'خير', 'نعمة', 'مجد']),
  DaySlot.night: _SlotTheme('سلام قبل النوم', ['سلام', 'راحة', 'نوم', 'اضطجع', 'ظل', 'حفظ', 'طمأنينة', 'لا تخف', 'تخافوا', 'يحرس']),
};

class FollowVerse {
  const FollowVerse({required this.ref, required this.text, required this.reason, required this.matched});
  final VerseRef ref;
  final String text;
  final String reason;

  /// هل الآية فيها كلمة من موضوع الوقت فعلًا، ولا بس اتختارت بالتدوير.
  final bool matched;
}

/// «آية تتبعك»: من آياتك اللي حفظتها (المفضلة وحفظ الآيات) بنختار اللي بتناسب وقت اليوم.
/// لو مفيش ولا آية فيها كلمة من موضوع الوقت، بنختار بالتدوير اليومي من نفس آياتك. لو مفيش آيات محفوظة بيرجع null.
FollowVerse? pickFollowVerse({
  required DateTime now,
  required Iterable<(VerseRef, String)> pool,
}) {
  final seen = <VerseRef>{};
  final all = [for (final p in pool) if (seen.add(p.$1)) p];
  if (all.isEmpty) return null;
  final slot = slotOf(now);
  final theme = _themes[slot]!;
  final words = [for (final w in theme.words) normalizeArabic(w)];
  bool hit(String t) {
    final n = normalizeArabic(t);
    return words.any(n.contains);
  }
  final matched = all.where((p) => hit(p.$2)).toList();
  final day = DateTime(now.year, now.month, now.day).difference(DateTime(2024)).inDays;
  final list = matched.isNotEmpty ? matched : all;
  final pick = list[(day * 7 + slot.index) % list.length];
  final reason = matched.isNotEmpty
      ? '${theme.title} · من آياتك المحفوظة'
      : 'من آياتك المحفوظة · اخترناها لك النهاردة';
  return FollowVerse(ref: pick.$1, text: pick.$2, reason: reason, matched: matched.isNotEmpty);
}

/// التجميعة الفعلية من بيانات المستخدم على الجهاز.
FollowVerse? followVerseNow([DateTime? now]) => pickFollowVerse(now: now ?? DateTime.now(), pool: [
      for (final m in MemoryStore.instance?.items ?? const <MemoryVerse>[]) (m.ref, m.text),
      for (final f in Favorites.instance.items) (f.ref, f.text),
    ]);

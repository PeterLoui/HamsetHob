import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/coptic.dart' show ar;
import '../../data/bible.dart';
import '../../data/journal.dart';
import '../../data/store.dart';
import '../theme.dart';
import '../who_feedback.dart';

/// آيات مقترحة لسنة جديدة (النص من ترجمة فاندايك، مراجَع على المصدر).
const _yearVerses = <(VerseRef, String)>[
  (VerseRef(19, 65, 11), 'كَلَّلْتَ السَّنَةَ بِجُودِكَ، وَآثَارُكَ تَقْطُرُ دَسَمًا.'),
  (VerseRef(19, 90, 12), 'إِحْصَاءَ أَيَّامِنَا هكَذَا عَلِّمْنَا فَنُؤْتَى قَلْبَ حِكْمَةٍ.'),
  (VerseRef(24, 29, 11), 'لأَنِّي عَرَفْتُ الأَفْكَارَ الَّتِي أَنَا مُفْتَكِرٌ بِهَا عَنْكُمْ، يَقُولُ الرَّبُّ، أَفْكَارَ سَلاَمٍ لاَ شَرّ، لأُعْطِيَكُمْ آخِرَةً وَرَجَاءً.'),
];

/// مفتاح «شفت شاشة رأس السنة دي» لكل سنة، عشان تظهر مرة واحدة تلقائياً.
String newYearSeenKey(int year) => 'new_year_seen_$year';

/// هل نفتح شاشة رأس السنة تلقائياً دلوقتي؟ في أول أسبوع من يناير ولسه ما اتشافتش.
Future<bool> shouldShowNewYear(DateTime now) async {
  if (now.month != 1 || now.day > 7) return false;
  final p = await SharedPreferences.getInstance();
  return !(p.getBool(newYearSeenKey(now.year)) ?? false);
}

/// رأس السنة: صليب منوّر، ملخص السنة اللي فاتت، آية للسنة الجديدة ونية تتحفظ في يومياتك.
class NewYearScreen extends StatefulWidget {
  const NewYearScreen({super.key, required this.onBack, this.year, this.pickedIndex = 0});
  final VoidCallback onBack;

  /// السنة الجديدة (للمعاينة والاختبار).
  final int? year;
  final int pickedIndex;

  @override
  State<NewYearScreen> createState() => _NewYearScreenState();
}

class _NewYearScreenState extends State<NewYearScreen> {
  late int _pick = widget.pickedIndex;
  final _intent = TextEditingController();
  bool _saved = false;
  late final int _year = widget.year ?? (DateTime.now().month == 1 ? DateTime.now().year : DateTime.now().year + 1);

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) => p.setBool(newYearSeenKey(_year), true));
  }

  @override
  void dispose() {
    _intent.dispose();
    super.dispose();
  }

  void _save() {
    final (ref, text) = _yearVerses[_pick];
    final intent = _intent.text.trim();
    Journal.instance.add(
      intent.isEmpty ? 'آية سنة ${ar(_year)}' : 'نيتي لسنة ${ar(_year)}: $intent',
      ref: ref,
      verseText: text,
      at: DateTime(_year, 1, 1, 0, 1),
    );
    if (!Favorites.instance.contains(ref)) Favorites.instance.toggle(ref, text);
    HapticFeedback.mediumImpact();
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _saved = true);
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final last = _year - 1;
    final s = ReadingLog.instance.stats(last, journal: Journal.instance.countIn(last));
    final (ref, text) = _yearVerses[_pick];
    const sky = [Color(0xFF0B1230), Color(0xFF1B2250), Color(0xFF3A2A5C)];
    return Stack(children: [
      Positioned.fill(
        child: DecoratedBox(
          decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: sky)),
          child: CustomPaint(painter: _Stars()),
        ),
      ),
      ListView(
        padding: EdgeInsets.fromLTRB(24, pad.top + 8, 24, pad.bottom + 110),
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: GestureDetector(
              onTap: widget.onBack,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: .12), borderRadius: BorderRadius.circular(20)),
                child: const Text('الرئيسية', style: TextStyle(fontSize: 13, color: Colors.white)),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Center(child: CelebrationCross(size: 120, t: widget.year != null ? .45 : null)),
          Center(child: Text(ar(_year), style: context.heading(size: 56, color: const Color(0xFFF3D98B)))),
          const SizedBox(height: 2),
          const Center(child: Text('كل سنة وأنت طيب', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.white))),
          const SizedBox(height: 6),
          Center(
            child: Text(
              s.chapters > 0 ? 'قرأت في ${ar(last)} ${ar(s.chapters)} إصحاح في ${ar(s.days)} يوم. ربنا يبارك في السنة الجاية.' : 'سنة جديدة وصفحة جديدة، وربنا معاك في كل يوم فيها.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, height: 1.7, color: Colors.white.withValues(alpha: .78)),
            ),
          ),
          const SizedBox(height: 26),
          Text('اختار آية سنتك', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white.withValues(alpha: .7))),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (var i = 0; i < _yearVerses.length; i++)
              GestureDetector(
                onTap: _saved ? null : () => setState(() => _pick = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: i == _pick ? const Color(0xFFF3D98B) : Colors.white.withValues(alpha: .1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(_yearVerses[i].$1.label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: i == _pick ? const Color(0xFF1B2250) : Colors.white)),
                ),
              ),
          ]),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .09),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFF3D98B).withValues(alpha: .35)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(text, style: context.scripture(size: 19, color: Colors.white)),
              const SizedBox(height: 10),
              Text(ref.label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFFF3D98B))),
            ]),
          ),
          const SizedBox(height: 20),
          Text('نيتي للسنة', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white.withValues(alpha: .7))),
          const SizedBox(height: 8),
          TextField(
            controller: _intent,
            enabled: !_saved,
            minLines: 2,
            maxLines: 4,
            style: const TextStyle(fontSize: 15, color: Colors.white, height: 1.6),
            decoration: InputDecoration(
              hintText: 'إيه اللي نفسك تعمله مع ربنا السنة دي؟',
              hintStyle: TextStyle(fontSize: 14, color: Colors.white.withValues(alpha: .45)),
              filled: true,
              fillColor: Colors.white.withValues(alpha: .08),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: _saved ? null : _save,
            child: Container(
              height: 54,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: _saved ? Colors.white.withValues(alpha: .14) : const Color(0xFFF3D98B), borderRadius: BorderRadius.circular(18)),
              child: Text(_saved ? 'اتحفظت في يومياتك والمفضلة ✓' : 'احفظ آية سنتي ونيتي', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _saved ? Colors.white : const Color(0xFF1B2250))),
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: TextButton.icon(
              onPressed: () => SharePlus.instance.share(ShareParams(text: 'كل سنة وأنت طيب ${ar(_year)} ✝️\n\n«$text»\n${ref.label}\n\n— همسة حب')),
              icon: const Icon(Icons.ios_share, size: 18, color: Colors.white70),
              label: const Text('شارك التهنئة', style: TextStyle(color: Colors.white70)),
            ),
          ),
        ],
      ),
    ]);
  }
}

class _Stars extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final r = math.Random(2027);
    final p = Paint();
    for (var i = 0; i < 70; i++) {
      final big = r.nextDouble() < .15;
      p.color = Colors.white.withValues(alpha: .25 + r.nextDouble() * .5);
      canvas.drawCircle(Offset(r.nextDouble() * size.width, r.nextDouble() * size.height * .8), big ? 1.8 : .9, p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/coptic.dart' show ar;
import '../../data/bible.dart';
import '../../data/who_said.dart';
import '../glass.dart';
import 'home.dart' show CopticCross;
import '../who_feedback.dart';
import '../theme.dart';

/// «الآية دي من أي سفر؟»: ٣ أسئلة في اليوم جوه كارت الرئيسية نفسه، من إصحاحات قريتها فعلًا. من غير سلاسل أيام ولا عقاب.
class WhoSaidCard extends StatefulWidget {
  const WhoSaidCard({super.key, required this.onOpenChapter, this.questions, this.startAt = 0, this.pick, this.done, this.started = false});
  final ValueChanged<VerseRef> onOpenChapter;

  /// للمعاينة والاختبار.
  final List<WhoQuestion>? questions;
  final int startAt;
  final int? pick;
  final (int, int)? done;
  final bool started;

  @override
  State<WhoSaidCard> createState() => _WhoSaidCardState();
}

class _WhoSaidCardState extends State<WhoSaidCard> {
  static const _red = Color(0xFFD9625A);
  static const _green = Color(0xFF5E9E4D);
  List<WhoQuestion>? _qs;
  late int _i = widget.startAt;
  late int? _picked = widget.pick;
  int _right = 0;
  (int, int)? _done;
  late bool _started = widget.started || widget.startAt > 0 || widget.pick != null;
  SharedPreferences? _prefs;

  static String _today() {
    final d = DateTime.now();
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    _done = widget.done;
    _load();
  }

  Future<void> _load() async {
    if (widget.questions != null) {
      setState(() => _qs = widget.questions);
      return;
    }
    _prefs = await SharedPreferences.getInstance();
    final saved = _prefs!.getString('who_done');
    if (saved != null && saved.startsWith('${_today()}:')) {
      final p = saved.split(':')[1].split('/');
      if (mounted) setState(() => _done = (int.parse(p[0]), int.parse(p[1])));
      return;
    }
    final qs = await questionsFromLog();
    if (mounted) setState(() => _qs = qs);
  }

  void _pick(WhoQuestion q, int b) {
    HapticFeedback.lightImpact();
    setState(() {
      _picked = b;
      if (b == q.answer) _right++;
    });
  }

  void _next(int n) {
    if (_i + 1 >= n) {
      final res = (_right, n);
      _prefs?.setString('who_done', '${_today()}:${res.$1}/${res.$2}');
      setState(() => _done = res);
      return;
    }
    setState(() {
      _i++;
      _picked = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (_done != null) {
      final (r, n) = _done!;
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: GlassPanel(
          radius: 18,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(children: [
            for (var k = 0; k < n; k++)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 5),
                child: Icon(k < r ? Icons.star_rounded : Icons.star_outline_rounded, size: 20, color: k < r ? c.accent : c.textFaint),
              ),
            const SizedBox(width: 6),
            Expanded(child: Text('أسئلة النهاردة: ${ar(r)} من ${ar(n)}. بكرة فيه أسئلة جديدة.', style: TextStyle(fontSize: 13, color: c.textSoft))),
          ]),
        ),
      );
    }
    final qs = _qs;
    if (qs == null || qs.isEmpty) return const SizedBox.shrink();
    if (!_started) return _intro(context, qs.length);
    final q = qs[_i];
    final answered = _picked != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassPanel(
        radius: 20,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.help_outline_rounded, size: 16, color: c.accent),
            const SizedBox(width: 6),
            Text('الآية دي من أي سفر؟', style: TextStyle(fontSize: 12.5, color: c.textFaint)),
            const Spacer(),
            for (var k = 0; k < qs.length; k++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsetsDirectional.only(start: 4),
                width: k == _i ? 18 : 7,
                height: 7,
                decoration: BoxDecoration(color: k <= _i ? c.accent : c.hairline, borderRadius: BorderRadius.circular(7)),
              ),
          ]),
          const SizedBox(height: 8),
          Text('«${q.text}»', maxLines: 4, overflow: TextOverflow.ellipsis, style: context.scripture(size: 18).copyWith(height: 1.75)),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final b in q.options)
              _Chip(
                label: books[b - 1].name,
                state: !answered ? 0 : (b == q.answer ? 1 : (b == _picked ? 2 : 3)),
                onTap: answered ? null : () => _pick(q, b),
              ),
          ]),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            alignment: Alignment.topCenter,
            child: !answered
                ? const SizedBox(width: double.infinity)
                : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    KeyedSubtree(key: ValueKey('fb$_i'), child: _feedback(context, _picked == q.answer)),
                    Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => widget.onOpenChapter(q.ref),
                          child: Text('${q.ref.label}${q.readOn != null ? ' · قريت الإصحاح يوم ${ar(q.readOn!.day)}/${ar(q.readOn!.month)}' : ''}', style: TextStyle(fontSize: 12, color: c.accent, height: 1.5)),
                        ),
                      ),
                      TextButton(
                        onPressed: () => _next(qs.length),
                        child: Text(_i + 1 < qs.length ? 'التالي ‹' : 'خلصت', style: const TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ]),
                  ),
                  ]),
          ),
        ]),
      ),
    );
  }


  Widget _intro(BuildContext context, int n) {
    final c = context.colors;
    final dark = c.isDark;
    final top = Color.alphaBlend(c.accent.withValues(alpha: dark ? .30 : .26), c.card);
    final bottom = Color.alphaBlend(c.accent.withValues(alpha: dark ? .08 : .07), c.card);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [top, bottom]),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: c.accent.withValues(alpha: .45), width: 1.1),
          ),
          child: Stack(children: [
            // علامة استفهام ضخمة باهتة + صليب، زينة ورا الكلام
            PositionedDirectional(
              end: -6,
              top: -34,
              child: Text('؟', style: TextStyle(fontSize: 170, height: 1, fontWeight: FontWeight.w900, color: c.accent.withValues(alpha: dark ? .13 : .12))),
            ),
            
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(color: c.accent.withValues(alpha: .16), borderRadius: BorderRadius.circular(20)),
                    child: Text('تحدّي النهاردة · ${ar(n)} أسئلة', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: c.accent)),
                  ),
                  const Spacer(),
                  CopticCross(size: 20, color: c.accent.withValues(alpha: .7)),
                ]),
                const SizedBox(height: 10),
                Text('الآية دي من أي سفر؟', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, height: 1.3, color: c.text)),
                const SizedBox(height: 6),
                // الفكرة ببساطة
                Text('هنعرض عليك ${ar(n)} آيات من إصحاحات قريتها قبل كده، وانت تخمّن كل آية من أنهي سفر. بتثبّت اللي قريته، من غير درجات ولا عقاب.', style: TextStyle(fontSize: 13.5, height: 1.65, color: c.textSoft)),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.mediumImpact();
                      setState(() => _started = true);
                    },
                    child: Container(
                      height: 50,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.accent,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: c.accent.withValues(alpha: .45), blurRadius: 16, offset: const Offset(0, 5))],
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text('ابدأ', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: c.onAccent)),
                        const SizedBox(width: 8),
                        Icon(Icons.arrow_back_rounded, size: 20, color: c.onAccent),
                      ]),
                    ),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  static const _encourage = [
    'كل إصحاح بتقراه بيفضل معاك.',
    'مفيش حد بيحفظ من أول مرة، المهم تكمّل.',
    'الكتاب مفتوح لك كل يوم.',
    'خطوة صغيرة كل يوم بتفرق.',
  ];
  static const _praise = ['قراءتك بتثمر.', 'كلمة ثبتت في قلبك.', 'كمّل بنفس الانتباه.'];

  Widget _feedback(BuildContext context, bool ok) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(children: [
        SizedBox(width: ok ? 92 : 115, height: 92, child: ok ? const CelebrationCross(size: 92) : const GripHand(size: 92)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(ok ? 'أحسنت!' : 'امسك أكتر.. واقرا', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: ok ? _WhoSaidCardState._green : c.accent)),
            const SizedBox(height: 3),
            Text(ok ? _praise[_i % _praise.length] : _encourage[_i % _encourage.length], style: TextStyle(fontSize: 13, height: 1.5, color: c.textSoft)),
          ]),
        ),
      ]),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.state, required this.onTap});
  final String label;

  /// ٠ قبل الإجابة، ١ الصح، ٢ اختيارك الغلط، ٣ باقي الاختيارات بعد الإجابة.
  final int state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final accent = switch (state) {
      1 => _WhoSaidCardState._green,
      2 => _WhoSaidCardState._red,
      _ => null,
    };
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: accent != null ? Color.alphaBlend(accent.withValues(alpha: .2), c.card) : c.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: accent ?? c.hairline, width: accent != null ? 1.6 : 1),
        ),
        child: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: state == 3 ? c.textFaint : c.text)),
      ),
    );
  }
}

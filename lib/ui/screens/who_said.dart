import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/coptic.dart' show ar;
import '../../data/bible.dart';
import '../../data/who_said.dart';
import '../glass.dart';
import '../theme.dart';

/// «الآية دي من أي سفر؟»: ٣ أسئلة قصيرة كل يوم من إصحاحات قريتها فعلًا. من غير سلاسل أيام ولا عقاب.
class WhoSaidScreen extends StatefulWidget {
  const WhoSaidScreen({super.key, required this.onBack, required this.onOpenChapter, this.questions, this.startAt = 0, this.pick});
  final VoidCallback onBack;
  final ValueChanged<VerseRef> onOpenChapter;

  /// للمعاينة والاختبار: أسئلة جاهزة بدل التحميل من سجل القراءة.
  final List<WhoQuestion>? questions;
  final int startAt;
  final int? pick;

  @override
  State<WhoSaidScreen> createState() => _WhoSaidScreenState();
}

class _WhoSaidScreenState extends State<WhoSaidScreen> {
  late final Future<List<WhoQuestion>> _qs = widget.questions != null ? Future.value(widget.questions) : questionsFromLog();
  late int _i = widget.startAt;
  late int? _picked = widget.pick;
  int _right = 0;

  static String _date(DateTime d) => '${ar(d.day)}/${ar(d.month)}';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final pad = MediaQuery.paddingOf(context);
    return FutureBuilder<List<WhoQuestion>>(
      future: _qs,
      builder: (context, snap) {
        final qs = snap.data;
        return ListView(
          padding: EdgeInsets.fromLTRB(22, pad.top, 22, pad.bottom + 110),
          children: [
            ScreenHeader('الآية دي من أي سفر؟', subtitle: 'من إصحاحات قريتها بنفسك', onBack: widget.onBack),
            if (qs == null)
              const Padding(padding: EdgeInsets.all(60), child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
            else if (qs.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 50),
                child: Text('الأسئلة بتتبني من الإصحاحات اللي بتقراها. افتح كام إصحاح في الكتاب المقدس وارجع.', textAlign: TextAlign.center, style: TextStyle(fontSize: 14, height: 1.7, color: c.textFaint)),
              )
            else if (_i >= qs.length)
              _summary(context, qs.length)
            else
              _question(context, qs, qs[_i]),
          ],
        );
      },
    );
  }

  Widget _dots(BuildContext context, int n) {
    final c = context.colors;
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      for (var k = 0; k < n; k++)
        AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: k == _i ? 22 : 8,
          height: 8,
          decoration: BoxDecoration(color: k <= _i ? c.accent : c.hairline, borderRadius: BorderRadius.circular(8)),
        ),
    ]);
  }

  Widget _question(BuildContext context, List<WhoQuestion> qs, WhoQuestion q) {
    final c = context.colors;
    final done = _picked != null;
    const green = Color(0xFF5E9E4D);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 4),
      _dots(context, qs.length),
      const SizedBox(height: 18),
      GlassPanel(
        radius: 22,
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('«${q.text}»', style: context.scripture(size: 23).copyWith(height: 1.8)),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            child: !done
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text('${q.ref.label}${q.readOn != null ? ' · قريت الإصحاح ده يوم ${_date(q.readOn!)}' : ''}', style: TextStyle(fontSize: 13, color: c.accent, height: 1.5)),
                  ),
          ),
        ]),
      ),
      const SizedBox(height: 16),
      for (final b in q.options)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _Option(
            label: books[b - 1].name,
            state: !done ? _OptState.idle : (b == q.answer ? _OptState.right : (b == _picked ? _OptState.wrong : _OptState.dim)),
            green: green,
            onTap: done
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _picked = b;
                      if (b == q.answer) _right++;
                    });
                  },
          ),
        ),
      if (done) ...[
        const SizedBox(height: 4),
        Row(children: [
          Expanded(
            child: OutlinedButton(onPressed: () => widget.onOpenChapter(q.ref), child: const Text('افتح الإصحاح')),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton(
              onPressed: () => setState(() {
                _i++;
                _picked = null;
              }),
              child: Text(_i + 1 < qs.length ? 'السؤال اللي بعده' : 'خلصت'),
            ),
          ),
        ]),
      ],
    ]);
  }

  Widget _summary(BuildContext context, int n) {
    final c = context.colors;
    final msg = _right == n ? 'كلها صح. إنت فعلًا بتقرا بانتباه.' : (_right == 0 ? 'ولا يهمك، مجرد ما بتشوف الآية في سفرها بتثبت.' : 'حلو. الباقي هيثبت مع القراءة.');
    return Padding(
      padding: const EdgeInsets.only(top: 30),
      child: GlassPanel(
        radius: 24,
        padding: const EdgeInsets.fromLTRB(22, 30, 22, 26),
        child: Column(children: [
          Text('${ar(_right)} من ${ar(n)}', style: context.heading(size: 44, color: c.accent)),
          const SizedBox(height: 10),
          Text(msg, textAlign: TextAlign.center, style: TextStyle(fontSize: 15, height: 1.7, color: c.textSoft)),
          const SizedBox(height: 18),
          FilledButton(onPressed: widget.onBack, child: const Text('تمام، لبكره')),
        ]),
      ),
    );
  }
}

enum _OptState { idle, right, wrong, dim }

class _Option extends StatelessWidget {
  const _Option({required this.label, required this.state, required this.green, required this.onTap});
  final String label;
  final _OptState state;
  final Color green;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (border, fill, ink) = switch (state) {
      _OptState.idle => (c.hairline, c.card, c.text),
      _OptState.right => (green, green.withValues(alpha: .16), c.text),
      _OptState.wrong => (const Color(0xFFD9625A), const Color(0xFFD9625A).withValues(alpha: .14), c.text),
      _OptState.dim => (c.hairline, c.card.withValues(alpha: .5), c.textFaint),
    };
    return Material(
      color: fill,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: border, width: state == _OptState.right || state == _OptState.wrong ? 1.6 : 1)),
          child: Row(children: [
            Expanded(child: Text(label, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: ink))),
            if (state == _OptState.right) Icon(Icons.check_circle_rounded, color: green, size: 22),
            if (state == _OptState.wrong) const Icon(Icons.cancel_rounded, color: Color(0xFFD9625A), size: 22),
          ]),
        ),
      ),
    );
  }
}

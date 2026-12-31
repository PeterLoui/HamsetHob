import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/coptic.dart' show ar;
import '../glass.dart';
import '../theme.dart';

/// كارت «التالي حسب عادتك» في آخر اللحن: اللحن اللي المستخدم متعوّد يروحله بعد اللي خلّصه.
class NextHymnCard extends StatelessWidget {
  const NextHymnCard({super.key, required this.title, required this.basis, required this.onOpen});

  /// اسم اللحن المتوقّع.
  final String title;

  /// ليه اتقترح: «رحتله ٦ مرات من ٧ بعد اللحن ده».
  final String basis;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: 'التالي حسب عادتك: $title',
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onOpen();
        },
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            color: c.accent.withValues(alpha: c.isDark ? .16 : .10),
            border: Border.all(color: c.accent.withValues(alpha: .40)),
          ),
          child: Row(children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(shape: BoxShape.circle, color: c.accent.withValues(alpha: .18)),
              child: Icon(Icons.auto_awesome, size: 20, color: c.accent),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('التالي حسب عادتك', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.accent)),
                const SizedBox(height: 2),
                Text(title, style: context.heading(size: 20)),
                const SizedBox(height: 2),
                Text(basis, style: TextStyle(fontSize: 11.5, color: c.textSoft)),
              ]),
            ),
            Icon(Icons.arrow_back_rounded, color: c.accent),
          ]),
        ),
      ),
    );
  }
}

/// ترتيب يوم بالطريقة بتاعتك: اسحب الألحان، واحفظ. بيتحفظ على جهازك بس، ومفيش حاجة بتتغيّر في باقي المستخدمين.
class TasbehaOrderScreen extends StatefulWidget {
  const TasbehaOrderScreen({
    super.key,
    required this.dayName,
    required this.bookTitle,
    required this.defaultOrder,
    required this.current,
    required this.titles,
    required this.onSave,
    required this.onReset,
    required this.onBack,
  });
  final String dayName;
  final String bookTitle;

  /// معرّفات الألحان بالترتيب الأصلي، والحالي (ممكن يكون ترتيبك المحفوظ).
  final List<String> defaultOrder;
  final List<String> current;

  /// معرّف اللحن ← اسمه.
  final Map<String, String> titles;
  final ValueChanged<List<String>> onSave;
  final VoidCallback onReset;
  final VoidCallback onBack;

  @override
  State<TasbehaOrderScreen> createState() => _TasbehaOrderScreenState();
}

class _TasbehaOrderScreenState extends State<TasbehaOrderScreen> {
  late List<String> _order = [...widget.current];

  bool get _changedFromDefault => !_same(_order, widget.defaultOrder);
  bool get _changedFromSaved => !_same(_order, widget.current);

  static bool _same(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final pad = MediaQuery.paddingOf(context);
    return ListView(
      padding: EdgeInsets.fromLTRB(24, pad.top, 24, pad.bottom + 110),
      children: [
        ScreenHeader('رتّب ${widget.dayName}', subtitle: widget.bookTitle, onBack: widget.onBack),
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: c.chip, borderRadius: BorderRadius.circular(16)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.drag_indicator, size: 18, color: c.accent),
            const SizedBox(width: 10),
            Expanded(
              child: Text('اسحب أي لحن من المقبض وحطه مكانه. الترتيب بتاعك بيتحفظ على جهازك بس، وتقدر ترجّع الأصلي في أي وقت.',
                  style: TextStyle(fontSize: 13, height: 1.6, color: c.textSoft)),
            ),
          ]),
        ),
        ReorderableListView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          onReorderItem: (a, b) {
            HapticFeedback.selectionClick();
            setState(() => _order.insert(b, _order.removeAt(a)));
          },
          children: [
            for (var i = 0; i < _order.length; i++)
              Container(
                key: ValueKey(_order[i]),
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.fromLTRB(14, 4, 6, 4),
                decoration: BoxDecoration(
                  color: c.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: widget.defaultOrder.indexOf(_order[i]) != i ? c.accent.withValues(alpha: .5) : c.hairline),
                ),
                child: Row(children: [
                  SizedBox(width: 26, child: Text(ar(i + 1), style: TextStyle(fontSize: 13, color: c.textFaint))),
                  Expanded(child: Text(widget.titles[_order[i]] ?? '', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: c.text))),
                  if (widget.defaultOrder.indexOf(_order[i]) != i)
                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Text('اتحرّك', style: TextStyle(fontSize: 11, color: c.accent)),
                    ),
                  ReorderableDragStartListener(
                    index: i,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Icon(Icons.drag_handle_rounded, color: c.textSoft),
                    ),
                  ),
                ]),
              ),
          ],
        ),
        const SizedBox(height: 14),
        GestureDetector(
          onTap: _changedFromSaved
              ? () {
                  HapticFeedback.mediumImpact();
                  widget.onSave(_order);
                }
              : null,
          child: Container(
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _changedFromSaved ? c.accent : c.chip,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text('حفظ ترتيبي', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _changedFromSaved ? c.onAccent : c.textFaint)),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: _changedFromDefault || !_same(widget.current, widget.defaultOrder) ? widget.onReset : null,
            child: const Text('رجّع الترتيب الأصلي'),
          ),
        ),
      ],
    );
  }
}

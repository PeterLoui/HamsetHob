import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/bible.dart';
import '../data/journal.dart';
import '../data/verse_links.dart';
import 'ref_text.dart';
import 'theme.dart';

/// «خريطة الآية»: الآية في النص، وحواليها آياتك المحفوظة وتأملاتك والآيات اللي بتشبهها.
/// لمسة على أي عقدة بتفتح مكانها في الكتاب.
Future<void> showVerseMap(BuildContext context, VerseRef ref, String text) {
  final open = RefScope.maybeOf(context)?.onOpen;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => VerseMapSheet(ref: ref, text: text, onOpen: open),
  );
}

class VerseMapSheet extends StatefulWidget {
  const VerseMapSheet({super.key, required this.ref, required this.text, this.onOpen, this.links});
  final VerseRef ref;
  final String text;
  final ValueChanged<VerseRef>? onOpen;

  /// للمعاينة والاختبار: روابط جاهزة بدل ما تتحسب.
  final List<VerseLink>? links;

  @override
  State<VerseMapSheet> createState() => _VerseMapSheetState();
}

class _VerseMapSheetState extends State<VerseMapSheet> {
  late final Future<List<VerseLink>> _links = _load();
  int? _sel;

  Future<List<VerseLink>> _load() async {
    if (widget.links != null) return widget.links!;
    final local = localLinks(widget.ref, saved: savedVerses(), journal: Journal.instance.items);
    final sim = await similarLinks(widget.ref, widget.text);
    return [...local, ...sim];
  }

  static Color _color(LinkKind k, AppColors c) => switch (k) {
        LinkKind.saved => const Color(0xFF5E9E4D),
        LinkKind.journal => c.accent,
        LinkKind.mentioned => const Color(0xFF6A8FD8),
        LinkKind.similar => c.textSoft,
      };

  static String _name(LinkKind k) => switch (k) {
        LinkKind.saved => 'محفوظة',
        LinkKind.journal => 'تأمل',
        LinkKind.mentioned => 'مذكورة',
        LinkKind.similar => 'مشابهة',
      };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .82),
      decoration: BoxDecoration(color: c.surface, borderRadius: const BorderRadius.vertical(top: Radius.circular(26)), border: Border.all(color: c.hairline)),
      padding: EdgeInsets.fromLTRB(18, 10, 18, 18 + MediaQuery.paddingOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 40, height: 4, decoration: BoxDecoration(color: c.hairline, borderRadius: BorderRadius.circular(4))),
        const SizedBox(height: 12),
        Text('خريطة ${widget.ref.label}', style: context.heading(size: 20)),
        const SizedBox(height: 4),
        Text('آياتك وتأملاتك المرتبطة بالآية دي', style: TextStyle(fontSize: 12, color: c.textFaint)),
        const SizedBox(height: 10),
        Flexible(
          child: FutureBuilder<List<VerseLink>>(
            future: _links,
            builder: (context, snap) {
              if (!snap.hasData) return const SizedBox(height: 220, child: Center(child: CircularProgressIndicator(strokeWidth: 2)));
              final links = snap.data!.take(8).toList();
              if (links.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Text('لسه مفيش روابط للآية دي. احفظ آيات من نفس الإصحاح أو اكتب تأمل عليها وهتظهر هنا.', textAlign: TextAlign.center, style: TextStyle(fontSize: 14, height: 1.7, color: c.textFaint)),
                );
              }
              final sel = _sel != null && _sel! < links.length ? links[_sel!] : null;
              return SingleChildScrollView(
                child: Column(children: [
                  LayoutBuilder(builder: (context, box) {
                    final w = box.maxWidth;
                    const h = 300.0;
                    final center = Offset(w / 2, h / 2);
                    final rx = w / 2 - 54, ry = h / 2 - 34;
                    final pts = [
                      for (var i = 0; i < links.length; i++)
                        center + Offset(math.cos(-math.pi / 2 + i * 2 * math.pi / links.length) * rx, math.sin(-math.pi / 2 + i * 2 * math.pi / links.length) * ry),
                    ];
                    return SizedBox(
                      height: h,
                      child: Stack(children: [
                        Positioned.fill(child: CustomPaint(painter: _Lines(center, pts, [for (final l in links) _color(l.kind, c)]))),
                        Positioned(
                          left: center.dx - 52,
                          top: center.dy - 34,
                          width: 104,
                          height: 68,
                          child: DecoratedBox(
                            decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: c.accent, width: 1.6), boxShadow: [BoxShadow(color: c.accent.withValues(alpha: .3), blurRadius: 16)]),
                            child: Center(child: Text(widget.ref.label, textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: c.text))),
                          ),
                        ),
                        for (var i = 0; i < links.length; i++)
                          Positioned(
                            left: pts[i].dx - 38,
                            top: pts[i].dy - 20,
                            width: 76,
                            height: 40,
                            child: GestureDetector(
                              onTap: () => setState(() => _sel = i),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Color.alphaBlend(_color(links[i].kind, c).withValues(alpha: _sel == i ? .28 : .14), c.card),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: _color(links[i].kind, c).withValues(alpha: _sel == i ? 1 : .6), width: _sel == i ? 1.6 : 1),
                                ),
                                child: Center(
                                  child: Text(
                                    links[i].kind == LinkKind.journal ? 'تأمل ${ar2(links[i].ref)}' : links[i].ref.label,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    style: TextStyle(fontSize: 10.5, height: 1.25, color: c.text),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ]),
                    );
                  }),
                  const SizedBox(height: 8),
                  Wrap(spacing: 14, children: [
                    for (final k in LinkKind.values)
                      if (links.any((l) => l.kind == k))
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          Container(width: 9, height: 9, decoration: BoxDecoration(color: _color(k, c), shape: BoxShape.circle)),
                          const SizedBox(width: 5),
                          Text(_name(k), style: TextStyle(fontSize: 11.5, color: c.textSoft)),
                        ]),
                  ]),
                  const SizedBox(height: 12),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 200),
                    child: sel == null
                        ? Text('المس أي عقدة تشوف تفاصيلها', style: TextStyle(fontSize: 12.5, color: c.textFaint))
                        : Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.hairline)),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('${sel.ref.label}${sel.note != null ? ' · ${sel.note}' : ''}', style: TextStyle(fontSize: 12, color: _color(sel.kind, c), fontWeight: FontWeight.w700)),
                              const SizedBox(height: 6),
                              Text(sel.text, style: TextStyle(fontSize: 14.5, height: 1.7, color: c.text)),
                              if (widget.onOpen != null)
                                Align(
                                  alignment: AlignmentDirectional.centerEnd,
                                  child: TextButton(
                                    onPressed: () {
                                      Navigator.of(context).pop();
                                      widget.onOpen!(sel.ref);
                                    },
                                    child: const Text('افتح في الكتاب'),
                                  ),
                                ),
                            ]),
                          ),
                  ),
                ]),
              );
            },
          ),
        ),
      ]),
    );
  }

  String ar2(VerseRef r) => r.label;
}

class _Lines extends CustomPainter {
  _Lines(this.center, this.pts, this.colors);
  final Offset center;
  final List<Offset> pts;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < pts.length; i++) {
      final p = Paint()
        ..color = colors[i].withValues(alpha: .5)
        ..strokeWidth = 1.6
        ..style = PaintingStyle.stroke;
      final mid = Offset.lerp(center, pts[i], .5)! + Offset((pts[i].dy - center.dy) * .08, -(pts[i].dx - center.dx) * .08);
      canvas.drawPath(Path()..moveTo(center.dx, center.dy)..quadraticBezierTo(mid.dx, mid.dy, pts[i].dx, pts[i].dy), p);
    }
  }

  @override
  bool shouldRepaint(covariant _Lines old) => true;
}

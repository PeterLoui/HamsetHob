import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/coptic.dart' show ar;
import 'screens/home.dart' show CopticCross;
import 'theme.dart';

/// أشكال الصليب: الإبهام والخط.
enum CrossStyle {
  disc('دايرة زجاجية', 32),
  ring('حلقة تقدّم', 38),
  pill('كبسولة طويلة', 66),
  glow('صليب متوهج', 30),
  beads('مسبحة', 30),
  pillBeads('كبسولة على مسبحة', 66),
  bubble('فقاعة نسبة', 32);

  const CrossStyle(this.label, this.thumb);
  final String label;
  final double thumb;
}

/// شريط تمرير سريع على يمين الشاشة بصليب قبطي صغير كإبهام: بيظهر وقت السكرول بس ويختفي بعدها.
/// السحب على الصليب بيطلع/ينزّل بسرعة في الصفحات الطويلة. بيشتغل مع أي صفحة قابلة للتمرير رأسيًا من غير ما تحتاج متحكم.
class CrossScrollbar extends StatefulWidget {
  const CrossScrollbar({super.key, required this.child, this.resetKey, this.topInset = 90, this.bottomInset = 110, this.minPages = 1.6, this.enabled = true, this.style = CrossStyle.pillBeads});
  final Widget child;

  /// لما يتغير (فتحنا شاشة تانية)، الشريط بيختفي.
  final Object? resetKey;

  /// الحدود اللي الصليب بيتحرك بينها من فوق ومن تحت.
  final double topInset, bottomInset;

  /// الشريط بيظهر بس لو طول المحتوى أكتر من كذا شاشة.
  final double minPages;

  /// لو false الشريط مايظهرش خالص (مثلًا في الرئيسية).
  final bool enabled;
  final CrossStyle style;

  @override
  State<CrossScrollbar> createState() => _CrossScrollbarState();
}

class _CrossScrollbarState extends State<CrossScrollbar> {
  ScrollPosition? _pos;
  final _frac = ValueNotifier<double>(0);
  bool _shown = false, _dragging = false;
  Timer? _hide;

  @override
  void didUpdateWidget(CrossScrollbar old) {
    super.didUpdateWidget(old);
    if (old.resetKey != widget.resetKey || old.enabled != widget.enabled) {
      _pos = null;
      _setShown(false);
    }
  }

  @override
  void dispose() {
    _hide?.cancel();
    _frac.dispose();
    super.dispose();
  }

  void _setShown(bool v) {
    if (_shown == v) return;
    setState(() => _shown = v);
  }

  void _arm() {
    _hide?.cancel();
    _hide = Timer(const Duration(milliseconds: 1400), () {
      if (!_dragging) _setShown(false);
    });
  }

  bool _onScroll(ScrollNotification n) {
    final m = n.metrics;
    if (!widget.enabled || n.depth != 0 || m.axis != Axis.vertical) return false;
    final long = m.maxScrollExtent > m.viewportDimension * (widget.minPages - 1);
    if (!long) {
      if (_shown) _setShown(false);
      return false;
    }
    final ctx = n.context;
    if (ctx != null) _pos = Scrollable.maybeOf(ctx)?.position ?? _pos;
    _frac.value = m.maxScrollExtent <= 0 ? 0 : (m.pixels / m.maxScrollExtent).clamp(0.0, 1.0);
    if (n is ScrollUpdateNotification || n is OverscrollNotification) {
      if (!_dragging) {
        _setShown(true);
        _arm();
      }
    }
    return false;
  }

  double get _track => (context.size?.height ?? 600) - widget.topInset - widget.bottomInset;

  void _drag(double dy) {
    final p = _pos;
    if (p == null || !p.hasPixels || p.maxScrollExtent <= 0) return;
    final f = (_frac.value + dy / (_track - widget.style.thumb)).clamp(0.0, 1.0);
    _frac.value = f;
    p.jumpTo(p.maxScrollExtent * f);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Stack(children: [
      NotificationListener<ScrollNotification>(onNotification: _onScroll, child: widget.child),
      Positioned(
        top: widget.topInset,
        bottom: widget.bottomInset,
        right: 0,
        width: 52,
        child: IgnorePointer(
          ignoring: !_shown,
          child: AnimatedOpacity(
            opacity: _shown ? 1 : 0,
            duration: Duration(milliseconds: _shown ? 120 : 380),
            child: LayoutBuilder(builder: (context, box) {
              final thumb = widget.style.thumb;
              return ValueListenableBuilder<double>(
                valueListenable: _frac,
                builder: (context, f, _) => Stack(clipBehavior: Clip.none, children: [
                  Positioned.fill(child: CrossTrack(style: widget.style, color: c.accent)),
                  Positioned(
                    right: widget.style == CrossStyle.pill || widget.style == CrossStyle.pillBeads ? 2 : 3,
                    top: (box.maxHeight - thumb) * f,
                    width: 40,
                    height: thumb,
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onVerticalDragStart: (_) {
                        _dragging = true;
                        _hide?.cancel();
                        HapticFeedback.selectionClick();
                      },
                      onVerticalDragUpdate: (d) => _drag(d.delta.dy),
                      onVerticalDragEnd: (_) {
                        _dragging = false;
                        _arm();
                      },
                      onVerticalDragCancel: () {
                        _dragging = false;
                        _arm();
                      },
                      child: CrossThumb(style: widget.style, frac: f, dragging: _dragging),
                    ),
                  ),
                ]),
              );
            }),
          ),
        ),
      ),
    ]);
  }
}

/// الخط اللي الصليب بيتحرك عليه.
class CrossTrack extends StatelessWidget {
  const CrossTrack({super.key, required this.style, required this.color});
  final CrossStyle style;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (style == CrossStyle.glow) return const SizedBox.shrink();
    if (style == CrossStyle.beads || style == CrossStyle.pillBeads) {
      return Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: EdgeInsets.only(right: style == CrossStyle.pillBeads ? 19.5 : 18),
          child: CustomPaint(size: const Size(5, double.infinity), painter: _Beads(color)),
        ),
      );
    }
    return Align(
      alignment: Alignment.centerRight,
      child: Padding(padding: const EdgeInsets.only(right: 19), child: Container(width: 2, decoration: BoxDecoration(color: color.withValues(alpha: .18), borderRadius: BorderRadius.circular(2)))),
    );
  }
}

class _Beads extends CustomPainter {
  _Beads(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color.withValues(alpha: .4);
    for (var y = 3.0; y < size.height; y += 13) {
      canvas.drawCircle(Offset(size.width / 2, y), y % 65 < 13 ? 3.2 : 1.7, p);
    }
  }

  @override
  bool shouldRepaint(covariant _Beads old) => old.color != color;
}

/// الإبهام: الصليب القبطي في أشكال مختلفة.
class CrossThumb extends StatelessWidget {
  const CrossThumb({super.key, required this.style, required this.frac, this.dragging = false});
  final CrossStyle style;
  final double frac;
  final bool dragging;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shadow = [BoxShadow(color: Colors.black.withValues(alpha: .28), blurRadius: 10, offset: const Offset(0, 3))];
    switch (style) {
      case CrossStyle.disc:
        return Align(
          alignment: Alignment.topCenter,
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(shape: BoxShape.circle, color: Color.alphaBlend(c.accent.withValues(alpha: .10), c.card), border: Border.all(color: c.accent.withValues(alpha: .55), width: 1.2), boxShadow: shadow),
            child: Center(child: CopticCross(size: 18, color: c.accent)),
          ),
        );
      case CrossStyle.ring:
        // حلقة بتتملي بنسبة التقدّم في الصفحة، والصليب جواها
        return Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Stack(alignment: Alignment.center, children: [
              Container(width: 38, height: 38, decoration: BoxDecoration(shape: BoxShape.circle, color: c.card.withValues(alpha: .96), boxShadow: shadow)),
              SizedBox(width: 34, height: 34, child: CircularProgressIndicator(value: frac.clamp(.02, 1.0), strokeWidth: 2.6, backgroundColor: c.hairline, color: c.accent)),
              CopticCross(size: 17, color: c.accent),
            ]),
          ),
        );
      case CrossStyle.pill:
      case CrossStyle.pillBeads:
        // كبسولة زجاجية طويلة: الصليب فوق وتحته خطين للإمساك
        return Align(
          alignment: Alignment.topCenter,
          child: Container(
            width: 30,
            height: 66,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color.alphaBlend(c.accent.withValues(alpha: .16), c.card), c.card]),
              border: Border.all(color: c.accent.withValues(alpha: .5), width: 1.2),
              boxShadow: shadow,
            ),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              CopticCross(size: 17, color: c.accent),
              const SizedBox(height: 9),
              for (var i = 0; i < 3; i++) Container(margin: const EdgeInsets.symmetric(vertical: 2.2), width: 12, height: 1.6, decoration: BoxDecoration(color: c.accent.withValues(alpha: .4), borderRadius: BorderRadius.circular(2))),
            ]),
          ),
        );
      case CrossStyle.glow:
        // صليب لوحده من غير خلفية، بتوهج ناعم
        return Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: 30,
            height: 30,
            child: DecoratedBox(
              decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: c.accent.withValues(alpha: dragging ? .75 : .5), blurRadius: dragging ? 22 : 14, spreadRadius: 1)]),
              child: Center(child: CopticCross(size: 26, color: c.accent)),
            ),
          ),
        );
      case CrossStyle.beads:
        return Align(
          alignment: Alignment.topCenter,
          child: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(shape: BoxShape.circle, color: c.accent, boxShadow: shadow),
            child: Center(child: CopticCross(size: 17, color: c.onAccent)),
          ),
        );
      case CrossStyle.bubble:
        // الدايرة الزجاجية + فقاعة نسبة على الشمال وقت السحب
        return Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(shape: BoxShape.circle, color: Color.alphaBlend(c.accent.withValues(alpha: .10), c.card), border: Border.all(color: c.accent.withValues(alpha: .55), width: 1.2), boxShadow: shadow),
            child: Center(child: CopticCross(size: 18, color: c.accent)),
          ),
          if (dragging)
            Positioned(
              right: 44,
              top: 3,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(12), boxShadow: shadow),
                child: Text('${ar((frac * 100).round())}٪', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: c.onAccent)),
              ),
            ),
        ]);
    }
  }
}

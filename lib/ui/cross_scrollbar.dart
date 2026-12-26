import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/home.dart' show CopticCross;
import 'theme.dart';

/// شريط تمرير سريع على يمين الشاشة بصليب قبطي صغير كإبهام: بيظهر وقت السكرول بس ويختفي بعدها.
/// السحب على الصليب بيطلع/ينزّل بسرعة في الصفحات الطويلة. بيشتغل مع أي صفحة قابلة للتمرير رأسيًا من غير ما تحتاج متحكم.
class CrossScrollbar extends StatefulWidget {
  const CrossScrollbar({super.key, required this.child, this.resetKey, this.topInset = 90, this.bottomInset = 110, this.minPages = 1.6});
  final Widget child;

  /// لما يتغير (فتحنا شاشة تانية)، الشريط بيختفي.
  final Object? resetKey;

  /// الحدود اللي الصليب بيتحرك بينها من فوق ومن تحت.
  final double topInset, bottomInset;

  /// الشريط بيظهر بس لو طول المحتوى أكتر من كذا شاشة.
  final double minPages;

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
    if (old.resetKey != widget.resetKey) {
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
    if (n.depth != 0 || m.axis != Axis.vertical) return false;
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
    final f = (_frac.value + dy / (_track - 32)).clamp(0.0, 1.0);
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
              const thumb = 32.0;
              return ValueListenableBuilder<double>(
                valueListenable: _frac,
                builder: (context, f, _) => Stack(children: [
                  // خط رفيع بيبيّن طول الصفحة
                  Positioned(right: 19, top: 0, bottom: 0, child: Container(width: 2, decoration: BoxDecoration(color: c.accent.withValues(alpha: .18), borderRadius: BorderRadius.circular(2)))),
                  Positioned(
                    right: 3,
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
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: Container(
                          width: thumb,
                          height: thumb,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color.alphaBlend(c.accent.withValues(alpha: .10), c.card),
                            border: Border.all(color: c.accent.withValues(alpha: .55), width: 1.2),
                            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .28), blurRadius: 10, offset: const Offset(0, 3))],
                          ),
                          child: Center(child: CopticCross(size: 18, color: c.accent)),
                        ),
                      ),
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

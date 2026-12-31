import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/coptic.dart' show ar;
import '../data/bible.dart';
import '../data/search_all.dart';
import '../data/store.dart';
import 'glass.dart';
import 'theme.dart';

/// بيوفّر فتح أصحاح من أي نص فيه مرجع (الشرح، اليوميات…). الرئيسية هي اللي بتحطه فوق الشاشات.
class RefScope extends InheritedWidget {
  const RefScope({super.key, required this.onOpen, required super.child});
  final ValueChanged<VerseRef> onOpen;

  static RefScope? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<RefScope>();

  @override
  bool updateShouldNotify(RefScope old) => false;
}

/// نص عادي بس المراجع اللي فيه («يو ٣ : ١٦») متلوّنة: لمسة تفتح الأصحاح، وضغطة مطوّلة تطلّع معاينة الآية.
class RefText extends StatefulWidget {
  const RefText(this.text, {super.key, required this.style});
  final String text;
  final TextStyle style;

  @override
  State<RefText> createState() => _RefTextState();
}

class _RefTextState extends State<RefText> {
  final _gestures = <TapGestureRecognizer>[];
  final _timers = <Timer>[];

  void _disposeGestures() {
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
    for (final g in _gestures) {
      g.dispose();
    }
    _gestures.clear();
  }

  @override
  void dispose() {
    _disposeGestures();
    super.dispose();
  }

  /// لمسة = فتح الأصحاح، وضغطة مطوّلة (نص ثانية تقريبًا) = معاينة الآية.
  TapGestureRecognizer _recognizer(RefMatch m, RefScope? scope) {
    var held = false;
    Offset pos = Offset.zero;
    Timer? timer;
    final tap = TapGestureRecognizer()
      ..onTapDown = (d) {
        held = false;
        pos = d.globalPosition;
        timer?.cancel();
        timer = Timer(const Duration(milliseconds: 450), () {
          held = true;
          if (!mounted) return;
          HapticFeedback.selectionClick();
          showVersePreview(context, m.ref, endVerse: m.endVerse, at: pos, onOpen: scope?.onOpen);
        });
        _timers.add(timer!);
      }
      ..onTapUp = (_) {
        timer?.cancel();
      }
      ..onTapCancel = () {
        timer?.cancel();
      }
      ..onTap = () {
        if (!held) scope?.onOpen(m.ref);
      };
    _gestures.add(tap);
    return tap;
  }

  @override
  Widget build(BuildContext context) {
    final matches = BibleRef.scan(widget.text);
    _disposeGestures();
    if (matches.isEmpty) return Text(widget.text, style: widget.style);
    final c = context.colors;
    final scope = RefScope.maybeOf(context);
    final spans = <InlineSpan>[];
    var at = 0;
    for (final m in matches) {
      if (m.start > at) spans.add(TextSpan(text: widget.text.substring(at, m.start)));
      spans.add(TextSpan(
        text: widget.text.substring(m.start, m.end),
        style: TextStyle(
          color: c.accent,
          fontWeight: FontWeight.w700,
          decoration: TextDecoration.underline,
          decorationStyle: TextDecorationStyle.dotted,
          decorationColor: c.accent,
        ),
        recognizer: _recognizer(m, scope),
      ));
      at = m.end;
    }
    if (at < widget.text.length) spans.add(TextSpan(text: widget.text.substring(at)));
    return Text.rich(TextSpan(style: widget.style, children: spans));
  }
}

/// معاينة آية: بطاقة زجاجية بتطلع جنب مكان الضغط، بنص الآية وأزرار فتح ونسخ ومفضلة.
void showVersePreview(BuildContext context, VerseRef ref, {int? endVerse, required Offset at, ValueChanged<VerseRef>? onOpen}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  late OverlayEntry entry;
  void close() => entry.remove();
  final size = MediaQuery.sizeOf(context);
  final width = (size.width - 32).clamp(240.0, 380.0);
  final left = (at.dx - width / 2).clamp(16.0, size.width - width - 16);
  final above = at.dy > size.height * .5;
  entry = OverlayEntry(
    builder: (ctx) => Stack(children: [
      Positioned.fill(
        child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: close, child: ColoredBox(color: Colors.black.withValues(alpha: .3))),
      ),
      Positioned(
        left: left,
        width: width,
        top: above ? null : at.dy + 26,
        bottom: above ? size.height - at.dy + 20 : null,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutBack,
          builder: (_, t, child) => Opacity(
            opacity: t.clamp(0.0, 1.0),
            child: Transform.scale(scale: .92 + .08 * t, alignment: above ? Alignment.bottomCenter : Alignment.topCenter, child: child),
          ),
          child: _PreviewCard(
            ref: ref,
            endVerse: endVerse,
            onClose: close,
            onOpen: onOpen == null ? null : () {
              close();
              onOpen(ref);
            },
          ),
        ),
      ),
    ]),
  );
  overlay.insert(entry);
}

class _PreviewCard extends StatefulWidget {
  const _PreviewCard({required this.ref, required this.endVerse, required this.onClose, required this.onOpen});
  final VerseRef ref;
  final int? endVerse;
  final VoidCallback onClose;
  final VoidCallback? onOpen;

  @override
  State<_PreviewCard> createState() => _PreviewCardState();
}

class _PreviewCardState extends State<_PreviewCard> {
  late final Future<String> _text = _load();

  String get _label {
    final r = widget.ref;
    final e = widget.endVerse;
    return e == null ? r.label : '${r.bookName} ${ar(r.chapter)} : ${ar(r.verse)} – ${ar(e)}';
  }

  Future<String> _load() async {
    final verses = await BibleRepository.instance.chapter(widget.ref.book, widget.ref.chapter);
    final end = widget.endVerse ?? widget.ref.verse;
    final picked = verses.where((v) => v.number >= widget.ref.verse && v.number <= end).toList();
    if (picked.isEmpty) throw StateError('no verse');
    return picked.map((v) => widget.endVerse == null ? v.text : '${ar(v.number)}  ${v.text}').join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: Colors.transparent,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: c.isDark ? .45 : .16), blurRadius: 26, offset: const Offset(0, 10)),
            BoxShadow(color: c.accent.withValues(alpha: .14), blurRadius: 24, spreadRadius: -4),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 26, sigmaY: 26),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [
                  c.card.withValues(alpha: c.isDark ? .78 : .86),
                  c.card.withValues(alpha: c.isDark ? .62 : .74),
                ]),
                border: Border.all(color: c.accent.withValues(alpha: .55)),
              ),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(Icons.menu_book, size: 16, color: c.accent),
                  const SizedBox(width: 6),
                  Expanded(child: Text(_label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: c.accent))),
                ]),
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 220),
                  child: FutureBuilder<String>(
                    future: _text,
                    builder: (context, snap) {
                      if (snap.connectionState != ConnectionState.done) {
                        return const Padding(padding: EdgeInsets.symmetric(vertical: 18), child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))));
                      }
                      if (snap.hasError) {
                        return Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text('تعذّر تحميل الآية، اتأكد من النت', style: TextStyle(fontSize: 13, color: c.textSoft)));
                      }
                      return SingleChildScrollView(child: Text(snap.data!, style: context.scripture(size: 17).copyWith(height: 1.8)));
                    },
                  ),
                ),
                const SizedBox(height: 12),
                FutureBuilder<String>(
                  future: _text,
                  builder: (context, snap) {
                    final text = snap.data;
                    return Row(children: [
                      if (widget.onOpen != null)
                        Expanded(
                          child: Material(
                            color: c.accent,
                            borderRadius: BorderRadius.circular(18),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: widget.onOpen,
                              child: Container(
                                height: 36,
                                alignment: Alignment.center,
                                child: Text('افتح الأصحاح', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: c.isDark ? const Color(0xFF241A04) : Colors.white)),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(width: 8),
                      RoundAction(
                        icon: Icon(Icons.copy, size: 18, color: c.textSoft),
                        tooltip: 'نسخ',
                        onTap: text == null ? () {} : () {
                          Clipboard.setData(ClipboardData(text: '$text\n— $_label'));
                          widget.onClose();
                          ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(content: Text('تم نسخ الآية')));
                        },
                      ),
                      ListenableBuilder(
                        listenable: Favorites.instance,
                        builder: (context, _) {
                          final saved = Favorites.instance.contains(widget.ref);
                          return RoundAction(
                            icon: Icon(saved ? Icons.favorite : Icons.favorite_border, size: 18, color: saved ? c.saint : c.textSoft),
                            tooltip: 'حفظ في المفضلة',
                            onTap: text == null ? () {} : () => Favorites.instance.toggle(widget.ref, text),
                          );
                        },
                      ),
                    ]);
                  },
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

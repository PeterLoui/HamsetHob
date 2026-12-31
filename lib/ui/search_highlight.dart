import 'package:flutter/material.dart';

import '../data/net.dart' show normalizeArabic;
import '../data/search_all.dart' show searchWords;
import 'theme.dart';

/// تظليل كلمات البحث جوه النص الكامل. المطابقة بنفس قواعد البحث (من غير تشكيل، والألف والياء والتاء موحّدين)،
/// والتظليل بيتحط على النص الأصلي بتشكيله.
class SearchHighlight {
  SearchHighlight._();

  /// فترات التظليل [من، إلى) في النص الأصلي، مدموجة ومرتبة.
  static List<(int, int)> ranges(String text, String query) {
    final words = searchWords(query);
    if (words.isEmpty || text.isEmpty) return const [];
    final norm = StringBuffer();
    final starts = <int>[]; // موضع كل حرف مُطبَّع في النص الأصلي
    final ends = <int>[]; // نهاية الحرف الأصلي (بعد أي تشكيل بعده)
    final units = text.runes.toList();
    var pos = 0;
    for (final r in units) {
      final len = r > 0xFFFF ? 2 : 1;
      final n = normalizeArabic(String.fromCharCode(r));
      if (n.isNotEmpty) {
        norm.write(n);
        for (var k = 0; k < n.length; k++) {
          starts.add(pos);
          ends.add(pos + len);
        }
      } else if (ends.isNotEmpty) {
        // تشكيل: يتبع الحرف اللي قبله
        ends[ends.length - 1] = pos + len;
      }
      pos += len;
    }
    final flat = norm.toString();
    final out = <(int, int)>[];
    for (final w in words) {
      var from = 0;
      while (true) {
        final at = flat.indexOf(w, from);
        if (at < 0) break;
        out.add((starts[at], ends[at + w.length - 1]));
        from = at + w.length;
      }
    }
    if (out.isEmpty) return const [];
    out.sort((a, b) => a.$1.compareTo(b.$1));
    final merged = <(int, int)>[out.first];
    for (final r in out.skip(1)) {
      final last = merged.last;
      if (r.$1 <= last.$2) {
        merged[merged.length - 1] = (last.$1, r.$2 > last.$2 ? r.$2 : last.$2);
      } else {
        merged.add(r);
      }
    }
    return merged;
  }

  static bool matches(String text, String query) => ranges(text, query).isNotEmpty;

  /// نفس [Text] لكن الكلمات المطلوبة مظلّلة بلون الثيم.
  static Widget text(BuildContext context, String text, String query, {TextStyle? style, TextDirection? textDirection, VoidCallback? onClear, int? maxLines, TextOverflow? overflow}) {
    final rs = ranges(text, query);
    if (rs.isEmpty) return Text(text, style: style, textDirection: textDirection, maxLines: maxLines, overflow: overflow);
    final c = context.colors;
    final mark = TextStyle(
      backgroundColor: c.accent.withValues(alpha: c.isDark ? .34 : .26),
      fontWeight: FontWeight.w700,
    );
    final spans = <InlineSpan>[];
    var at = 0;
    for (final (a, b) in rs) {
      if (a > at) spans.add(TextSpan(text: text.substring(at, a)));
      spans.add(TextSpan(text: text.substring(a, b), style: mark));
      at = b;
    }
    if (at < text.length) spans.add(TextSpan(text: text.substring(at)));
    final t = Text.rich(TextSpan(style: style, children: spans), textDirection: textDirection, maxLines: maxLines, overflow: overflow);
    return onClear == null ? t : _TapClear(onClear: onClear, child: t);
  }

  /// بيسيب [Text] عادي بس بيمسح التظليل أول ما تلمسه (لمسة مش سحب).
  /// استخدمنا Listener عشان مانخطفش اللمسة من اللي حوالين النص (قايمة الآية مثلًا).
}

class _TapClear extends StatefulWidget {
  const _TapClear({required this.onClear, required this.child});
  final VoidCallback onClear;
  final Widget child;
  @override
  State<_TapClear> createState() => _TapClearState();
}

class _TapClearState extends State<_TapClear> {
  Offset? _down;
  @override
  Widget build(BuildContext context) => Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (e) => _down = e.position,
        onPointerUp: (e) {
          final d = _down;
          _down = null;
          if (d != null && (e.position - d).distance < 12) widget.onClear();
        },
        onPointerCancel: (_) => _down = null,
        child: widget.child,
      );
}

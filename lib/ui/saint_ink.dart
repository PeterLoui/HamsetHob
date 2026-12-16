import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../data/saint_images.dart';
import 'theme.dart';

/// صورة تذكار بتتأقلم مع جودة المصدر:
/// - لو الصورة كبيرة وواضحة بتتعرض بألوانها العادية.
/// - لو صغيرة أو منخفضة الدقة (بتبان مبكسلة) بتتعرض بأسلوب «حبر + غسلة لون»:
///   الملامح بحبر بلون الثيم (البكسلة بتختفي)، وتحتها لون الصورة الأصلي باهت ومغبّش، مع حُبيبات خفيفة.
class AdaptiveSaintPhoto extends StatefulWidget {
  const AdaptiveSaintPhoto({super.key, required this.url, this.alignment = Alignment.center});
  final String url;
  final Alignment alignment;

  /// أقل نسبة بين عرض الصورة بالبكسل وعرض مكانها على الشاشة (بالبكسل الفعلي) تتعرض بيها عادي.
  static const sharpRatio = .65;

  @override
  State<AdaptiveSaintPhoto> createState() => _AdaptiveSaintPhotoState();
}

class _Loaded {
  const _Loaded(this.bytes, this.width);
  final Uint8List bytes;
  final int width;
}

class _AdaptiveSaintPhotoState extends State<AdaptiveSaintPhoto> {
  static final _widths = <String, int>{};
  late Future<_Loaded?> _f = _load();

  @override
  void didUpdateWidget(AdaptiveSaintPhoto old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) _f = _load();
  }

  Future<_Loaded?> _load() async {
    final bytes = await SaintImages.instance.loadBytes(widget.url);
    if (bytes == null) return null;
    var w = _widths[widget.url];
    if (w == null) {
      try {
        final codec = await ui.instantiateImageCodec(bytes);
        w = (await codec.getNextFrame()).image.width;
      } catch (_) {
        return null;
      }
      _widths[widget.url] = w;
    }
    return _Loaded(bytes, w);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return FutureBuilder<_Loaded?>(
      future: _f,
      builder: (context, snap) {
        final l = snap.data;
        if (l == null) return const SizedBox.shrink();
        return LayoutBuilder(builder: (context, box) {
          Widget img() => Image.memory(l.bytes, fit: BoxFit.cover, alignment: widget.alignment, filterQuality: FilterQuality.high, gaplessPlayback: true, width: double.infinity, height: double.infinity);
          final needed = box.maxWidth * dpr;
          if (l.width >= needed * AdaptiveSaintPhoto.sharpRatio) return img();
          // التنعيم على قد التكبير: كل ما الصورة أصغر بالنسبة لمكانها كل ما المربعات أكبر ومحتاجة تنعيم أكتر
          final upscale = needed / l.width / dpr;
          return _InkPhoto(dark: c.isDark, ink: c.accent, soften: (upscale * .55).clamp(.9, 3.4), child: img());
        });
      },
    );
  }
}

class _InkPhoto extends StatelessWidget {
  const _InkPhoto({required this.dark, required this.ink, required this.soften, required this.child});
  final double soften;
  final bool dark;
  final Color ink;
  final Widget child;

  static const _k = 1.5;

  @override
  Widget build(BuildContext context) {
    final a = ink;
    // اللون الفاتح بيبقى شفاف (بيدوب في الصفحة) والغامق حبر، والعكس في الوضع الداكن
    final filter = ColorFilter.matrix(dark
        ? [0, 0, 0, 0, a.r * 255, 0, 0, 0, 0, a.g * 255, 0, 0, 0, 0, a.b * 255, .2126 * _k, .7152 * _k, .0722 * _k, 0, -40]
        : [0, 0, 0, 0, a.r * 255 * .75, 0, 0, 0, 0, a.g * 255 * .75, 0, 0, 0, 0, a.b * 255 * .75, -.2126 * _k, -.7152 * _k, -.0722 * _k, 0, 255 * (_k - .35)]);
    Widget blur(double s, Widget w) => ImageFiltered(imageFilter: ui.ImageFilter.blur(sigmaX: s, sigmaY: s, tileMode: TileMode.decal), child: w);
    return RepaintBoundary(
      child: Stack(fit: StackFit.expand, children: [
        blur(soften * 2.4, Opacity(opacity: dark ? .3 : .34, child: child)),
        blur(soften, ColorFiltered(colorFilter: filter, child: child)),
        CustomPaint(painter: _Grain(dark ? a : const Color(0xFF3A2A20))),
      ]),
    );
  }
}

class _Grain extends CustomPainter {
  _Grain(this.c);
  final Color c;
  @override
  void paint(Canvas canvas, Size s) {
    final r = math.Random(3);
    final p = Paint();
    final n = (s.width * s.height / 90).clamp(600, 4000).toInt();
    for (var i = 0; i < n; i++) {
      p.color = c.withValues(alpha: .06 + r.nextDouble() * .12);
      canvas.drawCircle(Offset(r.nextDouble() * s.width, r.nextDouble() * s.height), .7, p);
    }
  }

  @override
  bool shouldRepaint(_Grain o) => o.c != c;
}

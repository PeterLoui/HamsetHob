import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:share_plus/share_plus.dart';

import '../ui/theme.dart';

/// خامة بطاقة الآية.
enum CardMaterial {
  manuscript('مخطوطة'),
  papyrus('بردي'),
  glass('زجاج'),
  wood('خشب منقوش');

  const CardMaterial(this.label);
  final String label;
}

const double kCardW = 1080, kCardH = 1350;

/// بطاقة الآية بحجم الصورة المشاركة (١٠٨٠×١٣٥٠). [tilt] ميل الموبايل (-١…١) بيحرّك لمعة الخامة والظل.
class VerseCardView extends StatelessWidget {
  const VerseCardView({super.key, required this.material, required this.text, required this.label, required this.colors, this.tilt = Offset.zero});
  final CardMaterial material;
  final String text, label;
  final AppColors colors;
  final Offset tilt;

  TextStyle _style(double size, Color color, {FontWeight? w, List<Shadow>? shadows}) =>
      TextStyle(fontSize: size, height: 1.55, color: color, fontWeight: w, fontFamily: GoogleFonts.amiri().fontFamily, shadows: shadows);

  /// حجم الخط بحيث النص يتسع في [maxH].
  double _fit(double maxW, double maxH) {
    var size = 66.0;
    while (size > 30) {
      final tp = TextPainter(text: TextSpan(text: '«$text»', style: _style(size, Colors.black)), textAlign: TextAlign.center, textDirection: TextDirection.rtl)..layout(maxWidth: maxW);
      if (tp.height <= maxH) break;
      size -= 4;
    }
    return size;
  }

  @override
  Widget build(BuildContext context) {
    final c = colors;
    final (bg, ink, accent, sub) = switch (material) {
      CardMaterial.manuscript => (c.surface, c.text, c.accent, c.textSoft),
      CardMaterial.papyrus => (const Color(0xFF2B2117), const Color(0xFF3B2A14), const Color(0xFF8A4B1F), const Color(0xFF6B5535)),
      CardMaterial.glass => (const Color(0xFF14131C), Colors.white, const Color(0xFFFFE3A8), Colors.white70),
      CardMaterial.wood => (const Color(0xFF241B13), const Color(0xFF1C130B), const Color(0xFFE6C48A), const Color(0xFFD9BC8C)),
    };
    const pad = Rect.fromLTRB(80, 240, kCardW - 80, kCardH - 240);
    final maxW = pad.width - 130;
    final size = _fit(maxW, pad.height - 290);
    final body = Text('«$text»', textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: _style(size, ink, shadows: switch (material) {
      CardMaterial.wood => [Shadow(color: Colors.white.withValues(alpha: .28), offset: const Offset(2, 2)), Shadow(color: Colors.black.withValues(alpha: .7), offset: const Offset(-2, -2))],
      CardMaterial.glass => [Shadow(color: Colors.black.withValues(alpha: .35), blurRadius: 10)],
      _ => null,
    }));
    final ref = Text(label, style: _style(46, accent, w: FontWeight.w600, shadows: material == CardMaterial.wood ? [Shadow(color: Colors.black.withValues(alpha: .6), offset: const Offset(-1.5, -1.5))] : null));
    final brand = Text('♡  همسة حب', style: _style(40, sub));

    return ClipRect(
      child: SizedBox(
      width: kCardW,
      height: kCardH,
      child: Stack(children: [
        Positioned.fill(child: ColoredBox(color: bg)),
        if (material == CardMaterial.glass) Positioned.fill(child: CustomPaint(painter: _GlassBackdrop(tilt))),
        Positioned.fromRect(
          rect: pad,
          child: _Surface(
            material: material,
            tilt: tilt,
            colors: c,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(65, 0, 65, 0),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Spacer(),
                body,
                const Spacer(),
                ref,
                const SizedBox(height: 56),
              ]),
            ),
          ),
        ),
        Positioned(left: 0, right: 0, bottom: 150, child: Center(child: brand)),
      ]),
      ),
    );
  }
}

class _Surface extends StatelessWidget {
  const _Surface({required this.material, required this.tilt, required this.colors, required this.child});
  final CardMaterial material;
  final Offset tilt;
  final AppColors colors;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = colors;
    switch (material) {
      case CardMaterial.manuscript:
        return DecoratedBox(
          decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(24), border: Border.all(color: c.hairline.withValues(alpha: c.hairline.a * 2.2), width: 2)),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), border: Border.all(color: c.hairline.withValues(alpha: c.hairline.a * 2.2), width: 1.2)), child: child),
          ),
        );
      case CardMaterial.papyrus:
        return CustomPaint(painter: _PapyrusPainter(tilt), child: child);
      case CardMaterial.glass:
        return ClipRRect(
          borderRadius: BorderRadius.circular(48),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 36, sigmaY: 36),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(48),
                gradient: LinearGradient(begin: Alignment(-1 + tilt.dx, -1), end: Alignment(1 + tilt.dx, 1), colors: [Colors.white.withValues(alpha: .26), Colors.white.withValues(alpha: .08), Colors.white.withValues(alpha: .16)], stops: const [0, .55, 1]),
                border: Border.all(color: Colors.white.withValues(alpha: .55), width: 2.4),
              ),
              child: child,
            ),
          ),
        );
      case CardMaterial.wood:
        return CustomPaint(painter: _WoodPainter(tilt), child: child);
    }
  }
}

class _GlassBackdrop extends CustomPainter {
  _GlassBackdrop(this.tilt);
  final Offset tilt;
  @override
  void paint(Canvas canvas, Size size) {
    final dx = tilt.dx * 90, dy = tilt.dy * 90;
    void blob(Offset c, double r, Color col) => canvas.drawCircle(c, r, Paint()..shader = RadialGradient(colors: [col, col.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: c, radius: r)));
    blob(Offset(220 + dx, 300 + dy), 460, const Color(0xFFE08A3C).withValues(alpha: .85));
    blob(Offset(900 - dx, 520 - dy), 420, const Color(0xFF7A5BD6).withValues(alpha: .8));
    blob(Offset(520 + dx * .5, 1130 - dy), 520, const Color(0xFF2E9C9A).withValues(alpha: .75));
  }

  @override
  bool shouldRepaint(covariant _GlassBackdrop old) => old.tilt != tilt;
}

class _PapyrusPainter extends CustomPainter {
  _PapyrusPainter(this.tilt);
  final Offset tilt;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(11);
    // حافة غير منتظمة زي ورق البردي
    final path = Path();
    const step = 28.0;
    Offset jit(double x, double y, double s) => Offset(x + (rnd.nextDouble() - .5) * s, y + (rnd.nextDouble() - .5) * s);
    final pts = <Offset>[];
    for (var x = 0.0; x < size.width; x += step) {
      pts.add(jit(x, 0, 12));
    }
    for (var y = 0.0; y < size.height; y += step) {
      pts.add(jit(size.width, y, 12));
    }
    for (var x = size.width; x > 0; x -= step) {
      pts.add(jit(x, size.height, 12));
    }
    for (var y = size.height; y > 0; y -= step) {
      pts.add(jit(0, y, 12));
    }
    path.moveTo(pts.first.dx, pts.first.dy);
    for (final p in pts.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawShadow(path, Colors.black, 18, false);
    canvas.save();
    canvas.clipPath(path);
    canvas.drawRect(Offset.zero & size, Paint()..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: const [Color(0xFFE9D7A6), Color(0xFFD9BF86), Color(0xFFE2CC96)]).createShader(Offset.zero & size));
    // ألياف البردي: خطوط أفقية رفيعة متموجة + ألياف رأسية أخف
    final fib = Paint()..style = PaintingStyle.stroke;
    for (var y = 6.0; y < size.height; y += 7 + rnd.nextDouble() * 6) {
      fib
        ..color = const Color(0xFF8A6A32).withValues(alpha: .06 + rnd.nextDouble() * .1)
        ..strokeWidth = .8 + rnd.nextDouble() * 1.4;
      final p = Path()..moveTo(0, y);
      for (var x = 0.0; x <= size.width; x += 60) {
        p.lineTo(x, y + math.sin(x * .02 + y) * 2.2);
      }
      canvas.drawPath(p, fib);
    }
    for (var x = 10.0; x < size.width; x += 38 + rnd.nextDouble() * 40) {
      fib
        ..color = const Color(0xFF8A6A32).withValues(alpha: .05)
        ..strokeWidth = 1;
      canvas.drawLine(Offset(x, 0), Offset(x + rnd.nextDouble() * 6 - 3, size.height), fib);
    }
    // تعتيق الأطراف
    canvas.drawRect(
      Offset.zero & size,
      Paint()..shader = RadialGradient(radius: .95, colors: [Colors.transparent, const Color(0xFF6B4A1E).withValues(alpha: .38)], stops: const [.62, 1]).createShader(Offset.zero & size),
    );
    // لمعة بتتحرك مع الميل
    final sx = size.width * (.5 + tilt.dx * .6);
    canvas.drawRect(
      Offset.zero & size,
      Paint()..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Colors.transparent, Colors.white.withValues(alpha: .22), Colors.transparent], stops: [((sx - 200) / size.width).clamp(0.0, 1.0), (sx / size.width).clamp(0.0, 1.0), ((sx + 200) / size.width).clamp(0.0, 1.0)]).createShader(Offset.zero & size),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PapyrusPainter old) => old.tilt != tilt;
}

class _WoodPainter extends CustomPainter {
  _WoodPainter(this.tilt);
  final Offset tilt;

  @override
  void paint(Canvas canvas, Size size) {
    final rr = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(20));
    canvas.drawShadow(Path()..addRRect(rr), Colors.black, 22, false);
    canvas.save();
    canvas.clipRRect(rr);
    canvas.drawRect(Offset.zero & size, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF9A6A3E), Color(0xFF7E5230), Color(0xFF8E6038)]).createShader(Offset.zero & size));
    final rnd = math.Random(5);
    final p = Paint()..style = PaintingStyle.stroke;
    // عروق الخشب
    for (var i = 0; i < 90; i++) {
      final y0 = rnd.nextDouble() * size.height;
      final amp = 4 + rnd.nextDouble() * 14, f = .004 + rnd.nextDouble() * .006, ph = rnd.nextDouble() * 6;
      p
        ..color = (rnd.nextBool() ? const Color(0xFF3B2412) : const Color(0xFFC08A55)).withValues(alpha: .07 + rnd.nextDouble() * .13)
        ..strokeWidth = .8 + rnd.nextDouble() * 2.4;
      final path = Path()..moveTo(0, y0);
      for (var x = 0.0; x <= size.width; x += 24) {
        path.lineTo(x, y0 + math.sin(x * f + ph) * amp);
      }
      canvas.drawPath(path, p);
    }
    // درزة بين لوحين
    canvas.drawLine(Offset(0, size.height * .5), Offset(size.width, size.height * .5), Paint()..color = Colors.black.withValues(alpha: .35)..strokeWidth = 3);
    canvas.drawLine(Offset(0, size.height * .5 + 3), Offset(size.width, size.height * .5 + 3), Paint()..color = Colors.white.withValues(alpha: .12)..strokeWidth = 2);
    // إطار منقوش
    final fr = rr.deflate(26);
    canvas.drawRRect(fr, Paint()..style = PaintingStyle.stroke..strokeWidth = 4..color = Colors.black.withValues(alpha: .38));
    canvas.drawRRect(fr.shift(const Offset(2.5, 2.5)), Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = Colors.white.withValues(alpha: .18));
    // لمعة مع الميل
    final sx = size.width * (.5 + tilt.dx * .6);
    canvas.drawRect(
      Offset.zero & size,
      Paint()..shader = LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight, colors: [Colors.transparent, Colors.white.withValues(alpha: .16), Colors.transparent], stops: [((sx - 220) / size.width).clamp(0.0, 1.0), (sx / size.width).clamp(0.0, 1.0), ((sx + 220) / size.width).clamp(0.0, 1.0)]).createShader(Offset.zero & size),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _WoodPainter old) => old.tilt != tilt;
}

/// استوديو البطاقة: اختار الخامة، حرّك الموبايل (أو اسحب بصباعك) تشوف اللمعة، وبعدين شارك.
Future<void> showVerseCardStudio(BuildContext context, {required String text, required String label}) async {
  await GoogleFonts.pendingFonts([GoogleFonts.amiri()]);
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => VerseCardStudio(text: text, label: label),
  );
}

class VerseCardStudio extends StatefulWidget {
  const VerseCardStudio({super.key, required this.text, required this.label, this.sensors = true});
  final String text, label;

  /// للاختبار: بيقفل الاستماع لمستشعر الميل.
  final bool sensors;

  @override
  State<VerseCardStudio> createState() => _VerseCardStudioState();
}

class _VerseCardStudioState extends State<VerseCardStudio> {
  CardMaterial _m = CardMaterial.papyrus;
  Offset _tilt = Offset.zero;
  Offset _target = Offset.zero;
  StreamSubscription<AccelerometerEvent>? _sub;
  Timer? _tick;
  final _key = GlobalKey();
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    if (widget.sensors) {
      try {
        _sub = accelerometerEventStream(samplingPeriod: SensorInterval.uiInterval).listen((e) {
          // الميل يمين/شمال (x) وقدّام/ورا (y) بالنسبة للجاذبية؛ الإحداثيات بتتظبط عشان تحس بالعمق من غير مبالغة
          _target = Offset((-e.x / 6).clamp(-1.0, 1.0), ((e.y - 5) / 6).clamp(-1.0, 1.0));
        }, onError: (_) {});
      } catch (_) {}
    }
    _tick = Timer.periodic(const Duration(milliseconds: 16), (_) {
      final n = Offset.lerp(_tilt, _target, .12)!;
      if ((n - _tilt).distance > .0005 && mounted) setState(() => _tilt = n);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _share() async {
    setState(() => _sharing = true);
    try {
      final b = _key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await b.toImage(pixelRatio: 1);
      final bytes = (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/verse_card.png');
      await f.writeAsBytes(bytes);
      await SharePlus.instance.share(ShareParams(files: [XFile(f.path, mimeType: 'image/png')], text: '«${widget.text}»\n${widget.label}\n— همسة حب'));
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final size = MediaQuery.sizeOf(context);
    final maxCardH = size.height * .62;
    return Container(
      decoration: BoxDecoration(color: c.surface, borderRadius: const BorderRadius.vertical(top: Radius.circular(26)), border: Border.all(color: c.hairline)),
      padding: EdgeInsets.fromLTRB(18, 10, 18, 16 + MediaQuery.paddingOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 40, height: 4, decoration: BoxDecoration(color: c.hairline, borderRadius: BorderRadius.circular(4))),
        const SizedBox(height: 12),
        Flexible(
          child: GestureDetector(
            onPanUpdate: (d) => setState(() {
              _target = Offset((_target.dx + d.delta.dx / 120).clamp(-1.0, 1.0), (_target.dy + d.delta.dy / 120).clamp(-1.0, 1.0));
            }),
            onPanEnd: (_) => _target = Offset.zero,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxCardH),
              child: AspectRatio(
                aspectRatio: kCardW / kCardH,
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, .0012)
                    ..rotateY(_tilt.dx * .18)
                    ..rotateX(-_tilt.dy * .14),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: FittedBox(
                      child: RepaintBoundary(key: _key, child: VerseCardView(material: _m, text: widget.text, label: widget.label, colors: c, tilt: _tilt)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(spacing: 8, children: [
          for (final m in CardMaterial.values)
            ChoiceChip(label: Text(m.label), selected: _m == m, onSelected: (_) => setState(() => _m = m)),
        ]),
        const SizedBox(height: 4),
        Text('حرّك الموبايل أو اسحب على البطاقة عشان تتحرك اللمعة', style: TextStyle(fontSize: 11.5, color: c.textFaint)),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _sharing ? null : _share,
            icon: _sharing ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.ios_share, size: 18),
            label: const Text('شارك البطاقة'),
          ),
        ),
      ]),
    );
  }
}

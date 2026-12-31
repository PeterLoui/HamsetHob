import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'theme.dart';

/// رسم الصليب القبطي (مساحة ١٠٠×١٠٠) بأي Paint.
void _drawCopticCross(Canvas canvas, Paint p) {
  for (var i = 0; i < 4; i++) {
    canvas.save();
    canvas.translate(50, 50);
    canvas.rotate(i * math.pi / 2);
    canvas.translate(-50, -50);
    canvas.drawRRect(RRect.fromLTRBR(44, 20, 56, 52, const Radius.circular(2)), p);
    canvas.drawCircle(const Offset(50, 15), 6.5, p);
    canvas.drawCircle(const Offset(41.5, 21.5), 5.5, p);
    canvas.drawCircle(const Offset(58.5, 21.5), 5.5, p);
    canvas.restore();
  }
}

/// احتفال هادي بالإجابة الصح: صليب متوهج (من غير دايرة)، نوره بيتنفّس، وفيه أشعة رفيعة وشرر صغير بيطلع لفوق.
class CelebrationCross extends StatefulWidget {
  const CelebrationCross({super.key, this.size = 96, this.t});
  final double size;

  /// للمعاينة: وقت ثابت (٠…١) بدل الأنيميشن.
  final double? t;

  @override
  State<CelebrationCross> createState() => _CelebrationCrossState();
}

class _CelebrationCrossState extends State<CelebrationCross> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200));

  @override
  void initState() {
    super.initState();
    if (widget.t == null) _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final gold = c.isDark ? const Color(0xFFFFD36B) : const Color(0xFFD99A12);
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(painter: _Glow(t: widget.t ?? _c.value, color: gold, dark: c.isDark)),
      ),
    );
  }
}

class _Glow extends CustomPainter {
  _Glow({required this.t, required this.color, required this.dark});
  final double t;
  final Color color;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final ctr = size.center(Offset.zero);
    final r = size.width / 2;
    final appear = Curves.easeOut.transform((t / .3).clamp(0.0, 1.0));
    final fade = t < .75 ? 1.0 : (1 - (t - .75) / .25).clamp(0.0, 1.0) * .55 + .45;
    final grow = Curves.easeOutBack.transform((t / .28).clamp(0.0, 1.0));
    final breathe = .5 + .5 * math.sin(t * math.pi * 6 - math.pi / 2); // ٠…١
    final glowK = grow.clamp(0.0, 1.0) * (.75 + .25 * breathe) * fade;

    // أشعة رفيعة بتدور ببطء (من غير هالة مستديرة)
    final lp = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.6;
    const n = 16;
    for (var i = 0; i < n; i++) {
      final a = i * 2 * math.pi / n + t * .9;
      final long = i.isEven;
      final r0 = r * .34, r1 = r * (long ? .92 : .66) * appear;
      lp.color = color.withValues(alpha: (long ? .5 : .28) * fade * appear);
      canvas.drawLine(ctr + Offset(math.cos(a), math.sin(a)) * r0, ctr + Offset(math.cos(a), math.sin(a)) * math.max(r0, r1), lp);
    }

    // الصليب نفسه: توهج بيتبع شكله (طبقات مغبّشة) وبعدها الصليب صلب
    final cs = size.width * .38 * grow;
    canvas.save();
    canvas.translate(ctr.dx - cs / 2, ctr.dy - cs / 2);
    canvas.scale(cs / 100);
    for (final (sigma, alpha) in [(26.0, .55), (14.0, .7), (6.0, .85)]) {
      final gp = Paint()
        ..color = color.withValues(alpha: alpha * glowK)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma * (cs / 100) * (1 + .25 * breathe));
      _drawCopticCross(canvas, gp);
    }
    _drawCopticCross(canvas, Paint()..color = Color.lerp(color, Colors.white, dark ? .35 : .15)!);
    canvas.restore();

    // شرر صغير بيطلع لفوق
    final rnd = math.Random(4);
    for (var i = 0; i < 14; i++) {
      final ph = rnd.nextDouble();
      final u = ((t * 1.3 + ph) % 1.0);
      final x = ctr.dx + (rnd.nextDouble() - .5) * size.width * .8;
      final y = ctr.dy + r * .3 - u * r * 1.3;
      final a = math.sin(u * math.pi) * .8 * fade * appear;
      canvas.drawCircle(Offset(x, y), 1.2 + rnd.nextDouble() * 1.6, Paint()..color = color.withValues(alpha: a));
    }
  }

  @override
  bool shouldRepaint(covariant _Glow old) => old.t != t || old.dark != dark;
}

/// إيدين: واحدة ماسكة الكتاب المقدس والتانية ماسكة صليب خشب وضامّاه بقوة. لما الإجابة تطلع غلط، القبضة بتشتد (امسك أكتر).
class GripHand extends StatefulWidget {
  const GripHand({super.key, this.size = 96, this.t});

  /// الارتفاع (العرض = ١٫٢٥ × الارتفاع).
  final double size;

  /// للمعاينة: وقت ثابت (٠…١).
  final double? t;

  @override
  State<GripHand> createState() => _GripHandState();
}

class _GripHandState extends State<GripHand> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));

  @override
  void initState() {
    super.initState();
    if (widget.t == null) _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      width: widget.size * 1.25,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => CustomPaint(painter: _Hands(t: widget.t ?? _c.value, accent: c.isDark ? const Color(0xFFFFD36B) : const Color(0xFFC8921A), dark: c.isDark)),
      ),
    );
  }
}

class _Hands extends CustomPainter {
  _Hands({required this.t, required this.accent, required this.dark});
  final double t;
  final Color accent;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 150, size.height / 120);
    // القبضة بتشتد وترتخي مرتين: ٠ مرتخية … ١ مشدودة
    final grip = (math.sin(t * math.pi * 4 - math.pi / 2) * .5 + .5) * Curves.easeOut.transform((t / .15).clamp(0.0, 1.0));
    final shake = math.sin(t * math.pi * 18) * .8 * grip;
    final squeeze = 3.2 * grip; // الكتاب والصليب بيقربوا من بعض

    final skin = dark ? const Color(0xFFD9A57E) : const Color(0xFFD9A07A);
    final shade = Color.lerp(skin, Colors.black, .3)!;
    final fp = Paint()..color = skin;
    final fo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = shade;

    // ---------- الصليب الخشب (يمين) ----------
    canvas.save();
    canvas.translate(-squeeze * .6 + shake, 0);
    final wood1 = dark ? const Color(0xFFB9813F) : const Color(0xFFA9712F);
    final wood2 = dark ? const Color(0xFF86582A) : const Color(0xFF734A21);
    final stem = RRect.fromLTRBR(96, 4, 112, 104, const Radius.circular(3));
    final arm = RRect.fromLTRBR(76, 22, 132, 37, const Radius.circular(3));
    final crossPath = Path()..addRRect(stem)..addRRect(arm);
    canvas.drawPath(crossPath.shift(const Offset(2.5, 3)), Paint()..color = Colors.black.withValues(alpha: .3));
    final wood = Paint()
      ..shader = LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight, colors: [wood1, wood2]).createShader(const Rect.fromLTWH(76, 4, 56, 100));
    canvas.drawPath(crossPath, wood);
    // عروق الخشب + حافة مضيئة
    final grain = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .9
      ..color = Colors.black.withValues(alpha: .25);
    for (final x in [99.5, 104.0, 108.5]) {
      canvas.drawLine(Offset(x, 7), Offset(x + .8, 101), grain);
    }
    for (final y in [26.0, 30.0, 34.0]) {
      canvas.drawLine(Offset(79, y), Offset(129, y + .5), grain);
    }
    canvas.drawLine(const Offset(97.2, 6), const Offset(97.2, 102), Paint()..color = Colors.white.withValues(alpha: .22)..strokeWidth = 1.2);
    canvas.drawLine(const Offset(78, 23.2), const Offset(130, 23.2), Paint()..color = Colors.white.withValues(alpha: .22)..strokeWidth = 1.2);
    canvas.restore();

    // ---------- الكتاب المقدس (شمال) ----------
    canvas.save();
    canvas.translate(squeeze * .6 + shake, 0);
    canvas.translate(34, 56);
    canvas.rotate(-.1 + .04 * grip);
    canvas.translate(-34, -56);
    final cover = dark ? const Color(0xFF3A2A1C) : const Color(0xFF5A3A22);
    final book = RRect.fromLTRBR(8, 16, 62, 90, const Radius.circular(6));
    canvas.drawRRect(book.shift(const Offset(2, 3)), Paint()..color = Colors.black.withValues(alpha: .3));
    canvas.drawRRect(book, Paint()..color = cover);
    canvas.drawRRect(RRect.fromLTRBR(8, 16, 16, 90, const Radius.circular(5)), Paint()..color = Colors.black.withValues(alpha: .28));
    canvas.drawRRect(RRect.fromLTRBR(21, 22, 57, 84, const Radius.circular(3)), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = accent.withValues(alpha: .75));
    canvas.save();
    canvas.translate(39 - 12, 40 - 12);
    canvas.scale(24 / 100);
    _drawCopticCross(canvas, Paint()..color = accent);
    canvas.restore();
    canvas.restore();

    // ---------- اليد اللي ماسكة الكتاب (من تحت، صوابعها لافّة قدام الكتاب) ----------
    final up = -3.5 * grip;
    canvas.save();
    canvas.translate(squeeze * .6 + shake, 0);
    canvas.drawRRect(RRect.fromLTRBR(12, 88 + up * .3, 66, 120, const Radius.circular(16)), fp);
    for (var i = 0; i < 4; i++) {
      final x = 15.0 + i * 11.8;
      final r = RRect.fromLTRBR(x, 74 + up + (i == 0 || i == 3 ? 3 : 0), x + 10.5, 100 + up, const Radius.circular(5.5));
      canvas.drawRRect(r, fp);
      canvas.drawRRect(r, fo);
    }
    canvas.save();
    canvas.translate(10, 86 + up * .6);
    canvas.rotate(-.5 + .1 * grip);
    final th = RRect.fromLTRBR(-5, -2, 6, 24, const Radius.circular(5.5));
    canvas.drawRRect(th, fp);
    canvas.drawRRect(th, fo);
    canvas.restore();
    canvas.restore();

    // ---------- القبضة اللي ضامّة الصليب: أربع صوابع لافّة عرضيًا وإبهام فوقها ----------
    canvas.save();
    canvas.translate(-squeeze * .6 + shake, 0);
    final tighten = 1 - .08 * grip; // الصوابع بتضيق على الجذع
    // معصم/كف تحت الصوابع
    canvas.drawRRect(RRect.fromLTRBR(88, 90, 124, 120, const Radius.circular(14)), fp);
    for (var i = 0; i < 4; i++) {
      final y = 60.0 + i * 10.5;
      final w = (i == 0 || i == 3 ? 38.0 : 42.0) * tighten;
      final cx = 104.0;
      final r = RRect.fromLTRBR(cx - w / 2, y, cx + w / 2, y + 9.5, const Radius.circular(5));
      canvas.drawRRect(r, fp);
      canvas.drawRRect(r, fo);
    }
    // الإبهام فوق الصوابع
    canvas.save();
    canvas.translate(88, 62);
    canvas.rotate(.5 - .12 * grip);
    final th2 = RRect.fromLTRBR(-3, -4, 24 * tighten, 6, const Radius.circular(5));
    canvas.drawRRect(th2, fp);
    canvas.drawRRect(th2, fo);
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _Hands old) => old.t != t || old.dark != dark;
}

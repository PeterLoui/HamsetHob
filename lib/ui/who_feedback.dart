import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'screens/home.dart' show CopticCross;
import 'theme.dart';

/// احتفال هادي بالإجابة الصح: صليب بينوّر وحواليه هالة نور وأشعة بتدور ببطء وشرر صغير بيطلع لفوق.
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
    final gold = c.isDark ? const Color(0xFFFFD36B) : const Color(0xFFC8921A);
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = widget.t ?? _c.value;
          // الصليب بيكبر بنعومة، وبعدها بيتنفّس (نبض خفيف)
          final grow = Curves.easeOutBack.transform((t / .28).clamp(0.0, 1.0));
          final pulse = 1 + .045 * math.sin(t * math.pi * 6) * (t > .28 ? 1 : 0);
          return Stack(alignment: Alignment.center, children: [
            Positioned.fill(child: CustomPaint(painter: _Rays(t: t, color: gold))),
            Transform.scale(
              scale: grow * pulse,
              child: DecoratedBox(
                decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: gold.withValues(alpha: .7 * grow.clamp(0.0, 1.0)), blurRadius: 26 + 8 * math.sin(t * math.pi * 6), spreadRadius: 3)]),
                child: SizedBox(width: widget.size * .34, height: widget.size * .34, child: Center(child: CopticCross(size: widget.size * .34, color: gold))),
              ),
            ),
          ]);
        },
      ),
    );
  }
}

class _Rays extends CustomPainter {
  _Rays({required this.t, required this.color});
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final ctr = size.center(Offset.zero);
    final r = size.width / 2;
    final appear = Curves.easeOut.transform((t / .3).clamp(0.0, 1.0));
    final fade = t < .75 ? 1.0 : (1 - (t - .75) / .25).clamp(0.0, 1.0) * .55 + .45; // بيهدى في الآخر من غير ما يختفي
    // هالة ناعمة
    canvas.drawCircle(ctr, r * .92 * appear, Paint()..shader = RadialGradient(colors: [color.withValues(alpha: .38 * fade), color.withValues(alpha: .12 * fade), Colors.transparent], stops: const [0, .55, 1]).createShader(Rect.fromCircle(center: ctr, radius: r)));
    // أشعة رفيعة بتدور ببطء
    final p = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.8;
    const n = 16;
    for (var i = 0; i < n; i++) {
      final a = i * 2 * math.pi / n + t * .9;
      final long = i.isEven;
      final r0 = r * .30, r1 = r * (long ? .86 : .62) * appear;
      p.color = color.withValues(alpha: (long ? .55 : .32) * fade * appear);
      canvas.drawLine(ctr + Offset(math.cos(a), math.sin(a)) * r0, ctr + Offset(math.cos(a), math.sin(a)) * math.max(r0, r1), p);
    }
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
  bool shouldRepaint(covariant _Rays old) => old.t != t;
}

/// إيد ماسكة بقوة الكتاب المقدس وعليه الصليب: لما الإجابة تطلع غلط، بتشدّ قبضتها (امسك أكتر).
class GripHand extends StatefulWidget {
  const GripHand({super.key, this.size = 96, this.t});
  final double size;

  /// للمعاينة: وقت ثابت (٠…١).
  final double? t;

  @override
  State<GripHand> createState() => _GripHandState();
}

class _GripHandState extends State<GripHand> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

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
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => CustomPaint(painter: _Hand(t: widget.t ?? _c.value, accent: c.isDark ? const Color(0xFFFFD36B) : const Color(0xFFC8921A), dark: c.isDark)),
      ),
    );
  }
}

class _Hand extends CustomPainter {
  _Hand({required this.t, required this.accent, required this.dark});
  final double t;
  final Color accent;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 120, size.height / 120);
    // القبضة بتشتد مرتين: ٠ مرتخية … ١ مشدودة
    final grip = (math.sin(t * math.pi * 4 - math.pi / 2) * .5 + .5) * Curves.easeOut.transform((t / .15).clamp(0.0, 1.0));
    final shake = math.sin(t * math.pi * 16) * .9 * grip;

    // الكتاب المقدس
    canvas.save();
    canvas.translate(shake, -2 * grip);
    final cover = dark ? const Color(0xFF3A2A1C) : const Color(0xFF5A3A22);
    final book = RRect.fromLTRBR(26, 8, 86, 92, const Radius.circular(7));
    canvas.drawRRect(book.shift(const Offset(2, 3)), Paint()..color = Colors.black.withValues(alpha: .3));
    canvas.drawRRect(book, Paint()..color = cover);
    canvas.drawRRect(RRect.fromLTRBR(26, 8, 35, 92, const Radius.circular(6)), Paint()..color = Colors.black.withValues(alpha: .28)); // كعب الكتاب
    canvas.drawRRect(RRect.fromLTRBR(40, 14, 81, 86, const Radius.circular(3)), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = accent.withValues(alpha: .75));
    // الصليب القبطي على الغلاف
    canvas.save();
    canvas.translate(60.5 - 15, 38 - 15);
    canvas.scale(30 / 100);
    final cp = Paint()..color = accent;
    for (var i = 0; i < 4; i++) {
      canvas.save();
      canvas.translate(50, 50);
      canvas.rotate(i * math.pi / 2);
      canvas.translate(-50, -50);
      canvas.drawRRect(RRect.fromLTRBR(44, 20, 56, 52, const Radius.circular(2)), cp);
      canvas.drawCircle(const Offset(50, 15), 6.5, cp);
      canvas.drawCircle(const Offset(41.5, 21.5), 5.5, cp);
      canvas.drawCircle(const Offset(58.5, 21.5), 5.5, cp);
      canvas.restore();
    }
    canvas.restore();
    canvas.restore();

    // الإيد: كف تحت الكتاب، وأربع صوابع لافّة من قدام، وإبهام من الجنب
    final skin = dark ? const Color(0xFFD9A57E) : const Color(0xFFD9A07A);
    final shade = Color.lerp(skin, Colors.black, .28)!;
    final up = -4.5 * grip; // الصوابع بتتحرك لفوق وهي بتشد
    // الكف
    canvas.drawRRect(RRect.fromLTRBR(30, 84 + up * .3, 92, 118, const Radius.circular(18)), Paint()..color = skin);
    final fp = Paint()..color = skin;
    final fo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = shade;
    for (var i = 0; i < 4; i++) {
      final x = 34.0 + i * 13.5;
      final len = i == 1 || i == 2 ? 30.0 : 27.0;
      final r = RRect.fromLTRBR(x, 70 + up + (i == 0 || i == 3 ? 3 : 0), x + 12, 70 + up + len + 14, const Radius.circular(6));
      canvas.drawRRect(r, fp);
      canvas.drawRRect(r, fo);
      // مفصل
      canvas.drawLine(Offset(x + 2, 86 + up), Offset(x + 10, 86 + up), fo);
    }
    // الإبهام
    canvas.save();
    canvas.translate(24, 80 + up * .6);
    canvas.rotate(-.55 + .12 * grip);
    final th = RRect.fromLTRBR(-5, -2, 7, 28, const Radius.circular(6));
    canvas.drawRRect(th, fp);
    canvas.drawRRect(th, fo);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _Hand old) => old.t != t || old.dark != dark;
}

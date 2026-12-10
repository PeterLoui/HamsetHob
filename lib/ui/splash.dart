import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'theme.dart';

/// شاشة البداية: من لوجو التطبيق. الإطار الرفيع بيترسم، وبعدين أذرع الصليب القبطي بتنمو من النص
/// وكراتها الثلاث بتتفتح، وبعدها الاسم. بتتقفل لوحدها أو بلمسة.
class StartupSplash extends StatefulWidget {
  const StartupSplash({super.key, required this.onDone, this.duration = const Duration(milliseconds: 2900)});
  final VoidCallback onDone;
  final Duration duration;

  @override
  State<StartupSplash> createState() => _StartupSplashState();
}

class _StartupSplashState extends State<StartupSplash> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.duration);
  bool _done = false;

  @override
  void initState() {
    super.initState();
    final still = WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;
    if (still) _c.value = .82; // من غير حركة: اللوجو كامل ويطلع على طول
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed) _finish();
    });
    _c.forward();
  }

  void _finish() {
    if (_done) return;
    _done = true;
    widget.onDone();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _finish,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          // الخروج: آخر ١٢٪ بتتلاشى
          final out = Curves.easeIn.transform(((t - .88) / .12).clamp(0.0, 1.0));
          return Opacity(
            opacity: 1 - out,
            child: Container(
              color: c.surface,
              alignment: Alignment.center,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                SizedBox(
                  width: 280,
                  height: 280,
                  child: CustomPaint(painter: SplashMarkPainter(t, c.accent, c.navGlow, c.isDark)),
                ),
                const SizedBox(height: 26),
                _fade(t, .60, .82, offset: 14, child: Text('همسة حب', style: context.heading(size: 38, color: c.text))),
                const SizedBox(height: 8),
                _fade(t, .72, .90, offset: 8, child: Text('كلمة · صلاة · تأمل', style: TextStyle(fontSize: 14, letterSpacing: .5, color: c.textSoft))),
              ]),
            ),
          );
        },
      ),
    );
  }

  Widget _fade(double t, double from, double to, {required double offset, required Widget child}) {
    final p = Curves.easeOutCubic.transform(((t - from) / (to - from)).clamp(0.0, 1.0));
    return Opacity(opacity: p, child: Transform.translate(offset: Offset(0, (1 - p) * offset), child: child));
  }
}

/// رسم اللوجو متحرّك: [t] من ٠ لـ ١ (الإطار ٠–.٣٠، الأذرع .١٨–.٦٢، الكرات والوهج بعدها).
class SplashMarkPainter extends CustomPainter {
  SplashMarkPainter(this.t, this.color, this.glow, this.dark);
  final double t;
  final Color color, glow;
  final bool dark;

  double _p(double from, double to, [Curve curve = Curves.easeOutCubic]) => curve.transform(((t - from) / (to - from)).clamp(0.0, 1.0));

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 108; // نفس مساحة أيقونة التطبيق (١٠٨)
    canvas.save();
    canvas.scale(s);

    // وهج دافي ورا الصليب
    final g = _p(.45, .80);
    if (g > 0) {
      final pulse = 1 + .03 * math.sin(t * math.pi * 6);
      canvas.drawCircle(
        const Offset(54, 54),
        52 * g * pulse,
        Paint()..shader = RadialGradient(colors: [glow.withValues(alpha: (dark ? .30 : .20) * g), glow.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: const Offset(54, 54), radius: 52 * g * pulse)),
      );
    }

    // الإطار الرفيع بيترسم
    final frame = Path()..addRRect(RRect.fromLTRBR(30, 30, 78, 78, const Radius.circular(8)));
    final fp = _p(0, .30, Curves.easeInOutCubic);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..color = color;
    for (final m in frame.computeMetrics()) {
      canvas.drawPath(m.extractPath(0, m.length * fp), stroke);
    }

    // الصليب: كل ذراع ينمو من النص بتأخير بسيط، وكراته بتتفتح في آخره
    canvas.translate(33, 33);
    canvas.scale(.42);
    final fill = Paint()..color = color;
    for (var i = 0; i < 4; i++) {
      final from = .18 + i * .07;
      final grow = _p(from, from + .20);
      final pop = _p(from + .14, from + .30, Curves.easeOutBack);
      if (grow <= 0) continue;
      canvas.save();
      canvas.translate(50, 50);
      canvas.rotate(i * math.pi / 2);
      canvas.translate(-50, -50);
      canvas.save();
      canvas.translate(50, 50);
      canvas.scale(1, grow);
      canvas.translate(-50, -50);
      canvas.drawRRect(RRect.fromLTRBR(44, 20, 56, 52, const Radius.circular(2)), fill);
      canvas.restore();
      if (pop > 0) {
        for (final (c, r) in [(const Offset(50, 15), 6.5), (const Offset(41.5, 21.5), 5.5), (const Offset(58.5, 21.5), 5.5)]) {
          final at = Offset(50 + (c.dx - 50) * grow, 50 + (c.dy - 50) * grow);
          canvas.drawCircle(at, r * pop.clamp(0.0, 1.2), fill);
        }
      }
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(SplashMarkPainter old) => old.t != t || old.color != color || old.dark != dark;
}

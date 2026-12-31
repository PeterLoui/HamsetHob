import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'theme.dart';

/// «الشجرة الحية»: كل يوم قريت فيه بيزوّد ورق على الشجرة، والشجرة بتكبر بالتدريج مع عدد الأيام.
/// لو غبت، الورق القديم بس بيصفرّ بهدوء (من غير لوم ولا عدّاد سلسلة أيام).
/// الأيام والإصحاحات جاية من سجل القراءة المحلي؛ الرسم كله ثابت وبيتحسب من غير أي بيانات تانية.
class LivingTree extends StatefulWidget {
  const LivingTree({super.key, required this.days, this.height = 280, this.now, this.animate = true, this.fresh});

  /// يوم (yyyy-MM-dd) ← عدد الإصحاحات اللي اتقريت فيه.
  final Map<String, int> days;
  final double height;
  final DateTime? now;
  final bool animate;

  /// لونا الورق الجديد (بيتغيروا مع الموسم الكنسي)؛ الافتراضي أخضر.
  final (Color, Color)? fresh;

  @override
  State<LivingTree> createState() => _LivingTreeState();
}

class _LivingTreeState extends State<LivingTree> with SingleTickerProviderStateMixin {
  late final AnimationController _sway = AnimationController(vsync: this, duration: const Duration(seconds: 6));

  @override
  void initState() {
    super.initState();
    if (widget.animate) _sway.repeat();
  }

  @override
  void dispose() {
    _sway.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _sway,
          builder: (_, __) => CustomPaint(
            painter: _TreePainter(fresh: widget.fresh, days: widget.days, dark: c.isDark, now: widget.now ?? DateTime.now(), phase: _sway.value, accent: c.accent),
          ),
        ),
      ),
    );
  }
}

class _Seg {
  _Seg(this.a, this.b, this.w, this.depth);
  final Offset a, b;
  final double w;
  final int depth;
}

class _TreePainter extends CustomPainter {
  _TreePainter({this.fresh, required this.days, required this.dark, required this.now, required this.phase, required this.accent});
  final (Color, Color)? fresh;
  final Map<String, int> days;
  final bool dark;
  final DateTime now;
  final double phase;
  final Color accent;

  static DateTime _parse(String k) {
    final p = k.split('-').map(int.parse).toList();
    return DateTime(p[0], p[1], p[2]);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final entries = days.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
    final n = entries.length;
    // النمو: الجذع الأول، وبعدين الفروع الرفيعة تظهر مع زيادة الأيام (٠ … ١ عند ١٥٠ يوم)
    final g = (n / 150).clamp(0.0, 1.0);
    final u = math.min(size.height, size.width * .95);
    final ground = size.height - 24;
    final cx = size.width / 2;

    // الأرض
    final soilRect = Rect.fromCenter(center: Offset(cx, ground + 6), width: size.width * .85, height: 22);
    canvas.drawOval(soilRect, Paint()..color = (dark ? const Color(0xFF4A3B2A) : const Color(0xFFD8C7A6)).withValues(alpha: .55));

    if (n == 0) {
      // بذرة صغيرة بتستنى أول يوم
      final p = Paint()..color = dark ? const Color(0xFFB08A5A) : const Color(0xFF8A6446);
      canvas.drawOval(Rect.fromCenter(center: Offset(cx, ground), width: 16, height: 11), p);
      final sp = Paint()
        ..color = const Color(0xFF7FB069)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      canvas.drawPath(Path()..moveTo(cx, ground - 4)..quadraticBezierTo(cx + 3, ground - 16, cx + 10, ground - 20), sp);
      canvas.drawOval(Rect.fromCenter(center: Offset(cx + 12, ground - 21), width: 13, height: 8), Paint()..color = const Color(0xFF7FB069));
      return;
    }

    // الفروع: بتتولّد بشكل ثابت (seed ثابت) وبتظهر على حسب النمو
    final rnd = math.Random(7);
    final segs = <_Seg>[];
    final tips = <(Offset, double)>[];
    final trunkH = u * (.12 + .12 * math.min(1.0, g * 3));
    final maxDepth = 1 + (g * 5).floor();
    void grow(Offset from, double angle, double len, double w, int depth) {
      final sway = math.sin(phase * 2 * math.pi + depth * .8) * .012 * depth;
      final a = angle + sway;
      final to = from + Offset(math.sin(a), -math.cos(a)) * len;
      segs.add(_Seg(from, to, w, depth));
      if (depth >= maxDepth || len < u * .03) {
        tips.add((to, a));
        return;
      }
      final k = depth == 0 ? 2 : (rnd.nextDouble() < .35 ? 3 : 2);
      for (var i = 0; i < k; i++) {
        final spread = (i - (k - 1) / 2) * (.55 + rnd.nextDouble() * .2) + (rnd.nextDouble() - .5) * .25;
        grow(to, a + spread, len * (.7 + rnd.nextDouble() * .08), w * .68, depth + 1);
      }
    }

    grow(Offset(cx, ground), 0, trunkH, (5 + 6 * math.min(1.0, g * 2)) * u / 280, 0);

    // الجذع والفروع
    final wood = dark ? const Color(0xFF9A7650) : const Color(0xFF6B4A32);
    for (final s in segs) {
      final p = Paint()
        ..color = Color.lerp(wood, dark ? const Color(0xFFC9A57A) : const Color(0xFF9B7653), (s.depth / 6).clamp(0.0, 1.0))!
        ..strokeWidth = s.w
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(s.a, s.b, p);
    }

    // الورق: كل يوم قريت فيه له عنقود على طرف فرع؛ اللون بيدل على عمر اليوم
    final today = DateTime(now.year, now.month, now.day);
    Color leafColor(int age, int i) {
      final t = rnd2(i);
      if (age <= 7) return Color.lerp(fresh?.$1 ?? const Color(0xFF5E9E4D), fresh?.$2 ?? const Color(0xFF8CC063), t)!;
      if (age <= 30) return Color.lerp(const Color(0xFF8FB54F), const Color(0xFFB7BF4A), t)!;
      if (age <= 90) return Color.lerp(const Color(0xFFD1A63F), const Color(0xFFD98A3A), t)!;
      return Color.lerp(const Color(0xFFC77D3A), const Color(0xFFA9602F), t)!;
    }

    final fallen = <Offset>[];
    for (var i = 0; i < n; i++) {
      final e = entries[i];
      final age = today.difference(_parse(e.key)).inDays.clamp(0, 9999);
      if (tips.isEmpty) break;
      final (tip, ang) = tips[(i * 7919) % tips.length];
      final cnt = 3 + math.min(e.value, 4);
      for (var j = 0; j < cnt; j++) {
        final r = math.Random(i * 31 + j);
        final off = Offset((r.nextDouble() - .5) * u * .08, (r.nextDouble() - .5) * u * .08);
        final rot = ang + (r.nextDouble() - .5) * 2.4 + math.sin(phase * 2 * math.pi + i * .7) * .12;
        final pos = tip + off;
        final w = (u / 280) * (6.0 + r.nextDouble() * 4), h = w * 1.7;
        canvas.save();
        canvas.translate(pos.dx, pos.dy);
        canvas.rotate(rot);
        canvas.drawPath(
          Path()
            ..moveTo(0, 0)
            ..quadraticBezierTo(w, -h * .4, 0, -h)
            ..quadraticBezierTo(-w, -h * .4, 0, 0),
          Paint()..color = leafColor(age, i * 5 + j),
        );
        canvas.restore();
        // ورق قديم جدًا بيقع على الأرض بدل ما يفضل متعلّق
        if (age > 120 && r.nextDouble() < .35) fallen.add(Offset(cx + (r.nextDouble() - .5) * size.width * .7, ground + 4 + r.nextDouble() * 12));
      }
    }
    for (final f in fallen) {
      canvas.drawOval(Rect.fromCenter(center: f, width: 9, height: 4.5), Paint()..color = const Color(0xFFA9602F).withValues(alpha: .75));
    }

    // اتحية أول: لو قريت النهاردة، نجمة صغيرة فوق الشجرة
    if ((days[_k(today)] ?? 0) > 0 && tips.isNotEmpty) {
      var top = tips.first.$1;
      for (final t in tips) {
        if (t.$1.dy < top.dy) top = t.$1;
      }
      final glow = Paint()
        ..shader = RadialGradient(colors: [accent.withValues(alpha: .55), Colors.transparent]).createShader(Rect.fromCircle(center: top - const Offset(0, 18), radius: 22));
      canvas.drawCircle(top - const Offset(0, 18), 22, glow);
      canvas.drawCircle(top - const Offset(0, 18), 3.2, Paint()..color = accent);
    }
  }

  double rnd2(int i) => (math.sin(i * 12.9898) * 43758.5453).abs() % 1;

  static String _k(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  bool shouldRepaint(covariant _TreePainter old) => old.phase != phase || old.days != days || old.dark != dark;
}

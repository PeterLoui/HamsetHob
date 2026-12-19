import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../core/season.dart';
import 'glass.dart' show dockTabsSpan;

/// موسم الثلج: من بداية صوم الميلاد (١٦ هاتور) لحد آخر يناير.
class SnowSeason {
  static bool active(DateTime d) => NativitySeason.of(d).inFast || d.month == 12 || d.month == 1;
}

/// فرقعة الثلج: أي أيقونة تنادي [burst] بمكانها على الشاشة، والطبقة الظاهرة هي اللي بتتصرف.
class SnowController {
  static void Function(Offset global)? _sink;

  static void burst(Offset global) => _sink?.call(global);

  /// فرقعة من مركز الويدجت اللي بتتلمس.
  static void burstFrom(BuildContext context) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached) return;
    burst(box.localToGlobal(box.size.center(Offset.zero)));
  }
}

class _Flake {
  _Flake(this.x, this.y, this.r, this.v, this.ph, this.f);
  double x, y, r, v, ph, f;
}

class _Part {
  _Part(this.x, this.y, this.vx, this.vy, this.r, this.g);
  double x, y, vx, vy, r, g;
}

class _Burst {
  _Burst(this.x, this.y, this.life, this.ring, this.parts);
  final double x, y, life;
  final bool ring;
  final List<_Part> parts;
  double t = 0;
}

/// ثلج هادي بيتساقط وبيتجمع على حافة الشريط السفلي. بالنهار: ثلج ناعم على سماء جليدية.
/// بالليل (الوضع الداكن): ثلج أكتر ونسمة هوا، وقبعات ثلج على أيقونات الشريط.
class SnowLayer extends StatefulWidget {
  const SnowLayer({super.key, required this.floor, required this.dark, required this.active, this.dockK});

  /// ارتفاع الشريط السفلي (وشريط المشغّل لو ظاهر) من تحت الشاشة؛ الثلج بيتجمع فوقه.
  final double floor;
  final bool dark;

  /// الطبقة ظاهرة فعلاً (الرئيسية)؛ لو لأ مابنحسبش حاجة.
  final bool active;

  /// درجة لمّ الشريط (٠ مفتوح … ١ متلم): السند اللي الثلج قاعد عليه بيضيق مع اللمّ، وأي ثلج يفقد سنده بيقع.
  final ValueListenable<double>? dockK;

  @override
  State<SnowLayer> createState() => _SnowLayerState();
}

class _SnowLayerState extends State<SnowLayer> with SingleTickerProviderStateMixin {
  static const _cols = 72;
  final _rng = math.Random();
  final _frame = ValueNotifier<int>(0);
  late final Ticker _ticker = createTicker(_tick);
  final _pile = List<double>.filled(_cols, 0);
  final _caps = List<double>.filled(4, 0);
  final _flakes = <_Flake>[];
  final _bursts = <_Burst>[];
  final _clumps = <_Part>[];
  Size _size = Size.zero;
  double _floor = 0;
  double _t = 0;
  Duration _last = Duration.zero;
  bool _seeded = false;
  bool _still = false;

  /// الثلج بيتجمّع على كبسولة التبويبات بس، وحدودها بتتحرك مع لمّ الشريط؛ بنبعد ٢٤ عن زواياها المدوّرة.
  (double, double) _spanNow = (0, 0);
  (double, double) get _span => _spanNow;

  void _refreshSpan() {
    final (l, r) = dockTabsSpan(_size.width, widget.dockK?.value ?? 0);
    _spanNow = (l + 24, r - 24);
  }

  bool _on(int col) {
    final (x0, x1) = _span;
    final x = (col + .5) * (_size.width / _cols);
    return x >= x0 && x <= x1;
  }

  /// تلاشي الثلج عند طرفي التجمّع عشان يبان مستدير مش مقصوص.
  double _taper(int col) {
    final (x0, x1) = _span;
    final x = (col + .5) * (_size.width / _cols);
    final t = math.min((x - x0) / 28, (x1 - x) / 28).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  double get _maxPile => widget.dark ? 20 : 22;
  int get _count => widget.dark ? 100 : 80;

  @override
  void initState() {
    super.initState();
    _floor = widget.floor;
    SnowController._sink = _onBurst;
    _still = WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;
    if (!_still) _ticker.start();
  }

  @override
  void didUpdateWidget(SnowLayer old) {
    super.didUpdateWidget(old);
    if (old.dark != widget.dark) {
      _flakes.clear();
      _seeded = false;
    }
    SnowController._sink = _onBurst;
    // الشريط نزل (اتخبّى مع السكرول): الثلج المتجمّع عليه بيقع كأنه اتنفض
    if (widget.floor < old.floor - 8 && _seeded && !_size.isEmpty) _shed();
  }

  void _shed() {
    final floorY = _size.height - _floor;
    final cw = _size.width / _cols;
    for (var i = 0; i < _cols; i++) {
      final h = _pile[i];
      if (h < 1.5) continue;
      final n = h > 10 ? 3 : (h > 5 ? 2 : 1);
      for (var k = 0; k < n; k++) {
        _clumps.add(_Part(i * cw + _rnd(0, cw), floorY - _rnd(0, h), _rnd(-18, 18), _rnd(-10, 25), _rnd(1.6, 3.4) + h * .06, 1250));
      }
      _pile[i] = 0;
    }
    for (final b in _caps.asMap().keys) {
      _caps[b] = 0;
    }
    if (_still) _frame.value++;
  }

  @override
  void dispose() {
    if (SnowController._sink == _onBurst) SnowController._sink = null;
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  double _rnd(double a, double b) => a + _rng.nextDouble() * (b - a);

  _Flake _make({required bool anywhere}) {
    final r = _rnd(widget.dark ? .8 : .9, widget.dark ? 2.8 : 3.0);
    return _Flake(
      _rnd(0, _size.width),
      anywhere ? _rnd(-20, _size.height) : _rnd(-30, -4),
      r,
      _rnd(widget.dark ? 26 : 22, widget.dark ? 64 : 52) * (.55 + r / 3 * .7),
      _rnd(0, 6.28),
      _rnd(.4, 1.1),
    );
  }

  void _seed() {
    _seeded = true;
    _refreshSpan();
    _flakes.clear();
    for (var i = 0; i < _count; i++) {
      _flakes.add(_make(anywhere: true));
    }
    // بداية فيها شوية ثلج متجمّع، عشان الشكل يبان من أول لحظة
    for (var i = 0; i < _cols; i++) {
      _pile[i] = _on(i) ? _maxPile * .55 * (.65 + .35 * math.sin(i * .3)) : 0;
    }
  }

  void _onBurst(Offset global) {
    if (!widget.active || !mounted) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached) return;
    final p = box.globalToLocal(global);
    final parts = <_Part>[];
    if (widget.dark) {
      for (var i = 0; i < 12; i++) {
        final a = _rnd(-3.0, -.15), s = _rnd(70, 150);
        parts.add(_Part(p.dx, p.dy, math.cos(a) * s, math.sin(a) * s, _rnd(1.8, 3.6), 260));
      }
      _bursts.add(_Burst(p.dx, p.dy, 1.0, true, parts));
    } else {
      for (var i = 0; i < 16; i++) {
        final a = _rnd(0, 6.28), s = _rnd(40, 120);
        parts.add(_Part(p.dx, p.dy, math.cos(a) * s, math.sin(a) * s - 20, _rnd(1.2, 2.8), 50));
      }
      _bursts.add(_Burst(p.dx, p.dy, .9, false, parts));
    }
    if (_still) _frame.value++;
  }

  double _wind() => widget.dark ? math.sin(_t * .35) * math.max(0, math.sin(_t * .13)) * 70 : 0;

  void _tick(Duration now) {
    final dt = math.min(.05, (now - _last).inMicroseconds / 1e6);
    _last = now;
    if (!widget.active || _size.isEmpty) return;
    _refreshSpan();
    if (!_seeded) _seed();
    _t += dt;
    // الأرضية بتتحرك بنعومة لما الشريط يختفي أو يظهر
    _floor += (widget.floor - _floor) * math.min(1, dt * 8);
    final floorY = _size.height - _floor;
    final cw = _size.width / _cols;
    final sway = widget.dark ? 10.0 : 9.0;
    final wind = _wind();
    final land = widget.dark ? .15 : .14;
    for (final f in _flakes) {
      f.y += f.v * dt;
      f.x += (math.sin(_t * f.f + f.ph) * sway + wind) * dt;
      if (f.x < -10) f.x = _size.width + 10;
      if (f.x > _size.width + 10) f.x = -10;
      final col = (f.x / cw).floor().clamp(0, _cols - 1);
      final on = _on(col);
      // برّه الشريط: الندفة بتختفي عند خط الشريط (فوق النتوء أعلى بشوية) من غير تجمّع
      final limit = on ? floorY - _pile[col] - f.r * .4 : floorY - (col * cw > _span.$2 ? 20 : 2);
      if (f.y >= limit) {
        if (on) _pile[col] = math.min(_maxPile, _pile[col] + f.r * land);
        if (widget.dark && _rng.nextDouble() < .5) {
          final ti = (f.x / (_size.width / 4)).floor().clamp(0, 3);
          _caps[ti] = math.min(7, _caps[ti] + .05);
        }
        f
          ..x = _rnd(0, _size.width)
          ..y = _rnd(-30, -4)
          ..r = _rnd(widget.dark ? .8 : .9, widget.dark ? 2.8 : 3.0)
          ..v = _rnd(widget.dark ? 26 : 22, widget.dark ? 64 : 52) * (.55 + f.r / 3 * .7);
      }
    }
    for (var k = 0; k < 2; k++) {
      for (var i = 0; i < _cols - 1; i++) {
        final d = _pile[i] - _pile[i + 1];
        if (d.abs() > 1.2) {
          final m = d * .15;
          _pile[i] -= m;
          _pile[i + 1] += m;
        }
      }
    }
    // الثلج اللي فقد سنده (الكبسولة ضاقت): بينهار ويقع بالجاذبية من مكانه، العمود اللي على الحافة الأول
    for (var i = 0; i < _cols; i++) {
      if (_on(i) || _pile[i] <= .3) continue;
      final h = _pile[i];
      final n = (h / 3.2).ceil().clamp(1, 7);
      final away = (i + .5) * cw < (_span.$1 + _span.$2) / 2 ? -1.0 : 1.0; // بينزلق ناحية الطرف اللي اتفتح
      for (var q = 0; q < n; q++) {
        _clumps.add(_Part(i * cw + _rnd(0, cw), floorY - h * (q + _rnd(.1, .9)) / n, away * _rnd(2, 20), _rnd(0, 18), _rnd(1.3, 2.9) + h * .05, 1250));
      }
      _pile[i] = 0;
    }
    if ((widget.dockK?.value ?? 0) > .02) {
      for (var b = 0; b < _caps.length; b++) {
        if (_caps[b] > .3) {
          // قبعة الأيقونة بتقع لما الشريط يتلم
          final cell = (_size.width - 28 - 74) / 4;
          final cx = _size.width - 14 - (b + .5) * cell;
          for (var q = 0; q < 2; q++) {
            _clumps.add(_Part(cx + _rnd(-8, 8), floorY + 18, _rnd(-12, 12), _rnd(0, 10), _rnd(1.2, 2.2), 1250));
          }
          _caps[b] = 0;
        }
      }
    }
    for (final b in _bursts) {
      b.t += dt;
      for (final p in b.parts) {
        p.vy += p.g * dt;
        p.x += p.vx * dt;
        p.y += p.vy * dt;
        p.vx *= 1 - 1.4 * dt;
      }
    }
    _bursts.removeWhere((b) => b.t >= b.life);
    for (final q in _clumps) {
      q.vy += q.g * dt;
      q.vy *= 1 - .35 * dt; // مقاومة هوا خفيفة: السرعة النهائية معقولة
      q.vx *= 1 - .9 * dt;
      q.x += q.vx * dt;
      q.y += q.vy * dt;
    }
    _clumps.removeWhere((q) => q.y > _size.height + 12);
    _frame.value++;
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(builder: (context, box) {
        _size = Size(box.maxWidth, box.maxHeight);
        if (!_seeded && !_size.isEmpty) {
          _floor = widget.floor;
          _seed();
        }
        return CustomPaint(
          size: Size.infinite,
          painter: _SnowPainter(this, _frame),
        );
      }),
    );
  }
}

class _SnowPainter extends CustomPainter {
  _SnowPainter(this.s, Listenable repaint) : super(repaint: repaint);
  final _SnowLayerState s;

  @override
  void paint(Canvas canvas, Size size) {
    final dark = s.widget.dark;
    final floorY = size.height - s._floor;
    final cw = size.width / _SnowLayerState._cols;

    // لمسة خفيفة جداً: سماء جليدية بالنهار وزرقة ليلية بالليل
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark ? const [Color(0x2E1A2A5A), Color(0x00000000)] : const [Color(0x169AB8E0), Color(0x00FFFFFF)],
          stops: const [0, .7],
        ).createShader(Offset.zero & size),
    );

    final halo = Paint()..color = dark ? const Color(0x40A0BEFF) : const Color(0x3A789ACC);
    final core = Paint()..color = dark ? const Color(0xFFF6F9FF) : const Color(0xFFFFFFFF);
    for (final f in s._flakes) {
      canvas.drawCircle(Offset(f.x, f.y), f.r * 1.9, halo);
      canvas.drawCircle(Offset(f.x, f.y), f.r, core);
    }

    // الثلج المتجمّع: على الشريط بس، بطرفين مستديرين
    final path = Path();
    var first = -1, last = -1;
    for (var i = 0; i < _SnowLayerState._cols; i++) {
      if (!s._on(i)) continue;
      if (first < 0) first = i;
      last = i;
    }
    if (first >= 0) {
      path.moveTo(first * cw, floorY + 3);
      for (var i = first; i <= last; i++) {
        path.lineTo(i * cw + cw / 2, floorY - s._pile[i] * s._taper(i));
      }
      path
        ..lineTo((last + 1) * cw, floorY + 3)
        ..close();
    }
    final top = floorY - s._maxPile;
    canvas.drawShadow(path, dark ? const Color(0xAAA0BEFF) : const Color(0x886E8CB9), 3, false);
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark ? const [Color(0xFFF5F9FF), Color(0xFFB9C8E6)] : const [Color(0xFFFFFFFF), Color(0xFFE6EFF9)],
        ).createShader(Rect.fromLTWH(0, top, size.width, floorY + 3 - top)),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = dark ? const Color(0x8CFFFFFF) : const Color(0x736E8CB9),
    );

    // قبعات ثلج فوق أيقونات الشريط (بالليل بس)
    if (dark && (s.widget.dockK?.value ?? 0) < .02) {
      final cap = Paint()..color = const Color(0xFFEEF4FF);
      // الكبسولة من ١٤ لحد زرار البحث، والرئيسية مفتوحة (الكرة): القبعات على الأيقونات التلاتة التانية
      final cell = (size.width - 28 - 74) / 4;
      for (var i = 1; i < 4; i++) {
        final cx = size.width - 14 - (i + .5) * cell; // RTL: الأول على اليمين
        final w = 12 + s._caps[i] * 1.2, h = 2 + s._caps[i] * .9;
        canvas.drawArc(Rect.fromCenter(center: Offset(cx, floorY + 20), width: w * 2, height: h * 2), math.pi, math.pi, true, cap);
      }
    }

    // كتل الثلج الواقعة لما الشريط ينزل
    final cl = Paint()..color = dark ? const Color(0xFFF3F7FF) : Colors.white;
    for (final q in s._clumps) {
      canvas.drawCircle(Offset(q.x, q.y), q.r * 1.8, halo);
      canvas.drawCircle(Offset(q.x, q.y), q.r, cl);
    }

    // الفرقعات
    for (final b in s._bursts) {
      final k = b.t / b.life, a = (1 - k).clamp(0.0, 1.0);
      if (b.ring) {
        canvas.drawCircle(
          Offset(b.x, b.y),
          8 + k * 44,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2 * (1 - k) + .4
            ..color = Color.fromRGBO(235, 243, 255, a * .9),
        );
      }
      final p = Paint()..color = (dark ? const Color(0xFFF3F7FF) : Colors.white).withValues(alpha: a);
      final h = Paint()..color = (dark ? const Color(0x40A0BEFF) : const Color(0x3A789ACC)).withValues(alpha: .25 * a);
      for (final q in b.parts) {
        final r = q.r * (b.ring ? 1 : (1 - k * .5));
        canvas.drawCircle(Offset(q.x, q.y), r * 1.9, h);
        canvas.drawCircle(Offset(q.x, q.y), r, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SnowPainter old) => true;
}

import 'dart:math' as math;

/// متتبّع قيمة ناعم (فكرة مكتبة Ola): بيتحرك للهدف في وقت ثابت بمنحنى تكعيبي،
/// ولو الهدف اتغيّر في نص الحركة بيكمل من الموضع الحالي **وبنفس السرعة** من غير كسر ولا رجوع لصفر.
class Ola {
  Ola(double value, {this.time = .32}) : _from = value, _to = value;

  /// مدة الانتقال بالثواني.
  final double time;
  double _from, _to, _v = 0;
  final _sw = Stopwatch()..start();
  double _start = 0;

  double get _t => _sw.elapsedMicroseconds / 1e6 - _start;

  double get target => _to;
  bool get settled => _t >= time;

  // x(t) = a t³ + b t² + c t + d عن المسافة المتبقية، وتتحل بحيث توصل للصفر بسرعة صفر عند نهاية الوقت.
  double _rest(double x0, double v0, double t) {
    final a = (v0 * time + 2 * x0) / math.pow(time, 3);
    final b = -(2 * v0 * time + 3 * x0) / math.pow(time, 2);
    return a * t * t * t + b * t * t + v0 * t + x0;
  }

  double _restSpeed(double x0, double v0, double t) {
    final a = (v0 * time + 2 * x0) / math.pow(time, 3);
    final b = -(2 * v0 * time + 3 * x0) / math.pow(time, 2);
    return 3 * a * t * t + 2 * b * t + v0;
  }

  double get value {
    final t = _t;
    return t >= time ? _to : _to - _rest(_to - _from, _v, t);
  }

  double get _speed {
    final t = _t;
    return t >= time ? 0 : _restSpeed(_to - _from, _v, t);
  }

  /// يغيّر الهدف مع الحفاظ على الموضع والسرعة الحاليين.
  void set(double target) {
    final cur = value, sp = _speed;
    _from = cur;
    _v = sp;
    _to = target;
    _start = _sw.elapsedMicroseconds / 1e6;
  }
}

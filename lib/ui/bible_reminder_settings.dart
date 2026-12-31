import 'package:flutter/material.dart';

import '../core/coptic.dart' show ar;
import '../data/reading_habit.dart';
import '../data/reminders.dart';
import '../data/store.dart';
import 'glass.dart';
import 'theme.dart';

String _fmt(int minutes) {
  final m = minutes % 1440;
  final h = m ~/ 60, mm = m % 60;
  return '${ar(h % 12 == 0 ? 12 : h % 12)}:${ar(mm.toString().padLeft(2, '0'))} ${h < 12 ? 'ص' : 'م'}';
}

/// قسم «تذكير قراءة الكتاب المقدس» في الإعدادات: بيتعلّم من أوقات قراءتك ويوريك العادة اللي اتعلّمها.
class BibleReminderSettings extends StatefulWidget {
  const BibleReminderSettings({super.key, this.habit, this.onChanged});

  /// للمعاينة والاختبار؛ غير كده بيتحسب من سجل القراءة.
  final BibleHabit? habit;
  final VoidCallback? onChanged;

  @override
  State<BibleReminderSettings> createState() => _BibleReminderSettingsState();
}

class _BibleReminderSettingsState extends State<BibleReminderSettings> {
  final s = AppSettings.instance;

  BibleHabit get _habit => widget.habit ?? ReadingHabit.instance.learned();

  void _changed() {
    setState(() {});
    if (widget.onChanged != null) {
      widget.onChanged!();
    } else {
      Reminders.sync();
    }
  }

  Future<void> _edit({required bool morning}) async {
    final h = _habit;
    final auto = morning ? h.morning : h.night;
    final cur = morning ? s.bibleMorningAt : s.bibleNightAt;
    final c = context.colors;
    final pick = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: c.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 8),
          ListTile(
            leading: Icon(Icons.auto_awesome_rounded, color: c.accent),
            title: const Text('تلقائي'),
            subtitle: Text(auto == null ? 'مش من عادتك تقرا في الفترة دي' : 'حسب عادتك: ${_fmt(auto)}'),
            trailing: cur == -1 ? Icon(Icons.check_rounded, color: c.accent) : null,
            onTap: () => Navigator.pop(ctx, 'auto'),
          ),
          ListTile(
            leading: Icon(Icons.schedule_rounded, color: c.accent),
            title: const Text('اختار وقت بنفسك'),
            trailing: cur >= 0 ? Icon(Icons.check_rounded, color: c.accent) : null,
            onTap: () => Navigator.pop(ctx, 'pick'),
          ),
          ListTile(
            leading: Icon(Icons.notifications_off_outlined, color: c.textSoft),
            title: const Text('إيقاف'),
            trailing: cur == -2 ? Icon(Icons.check_rounded, color: c.accent) : null,
            onTap: () => Navigator.pop(ctx, 'off'),
          ),
        ]),
      ),
    );
    if (pick == null || !mounted) return;
    int v;
    if (pick == 'auto') {
      v = -1;
    } else if (pick == 'off') {
      v = -2;
    } else {
      final base = cur >= 0 ? cur : (auto ?? (morning ? ReadingHabit.defaultMorning : ReadingHabit.defaultNight));
      final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: (base ~/ 60) % 24, minute: base % 60));
      if (t == null) return;
      v = t.hour * 60 + t.minute;
    }
    morning ? s.bibleMorningAt = v : s.bibleNightAt = v;
    _changed();
  }

  String _sub({required bool morning}) {
    final h = _habit;
    final cur = morning ? s.bibleMorningAt : s.bibleNightAt;
    final auto = morning ? h.morning : h.night;
    final typ = morning ? h.morningTyp : h.nightTyp;
    if (cur == -2) return 'متوقف';
    if (cur >= 0) return _fmt(cur);
    if (auto == null) return 'متوقف تلقائيًا (مش من عادتك تقرا ${morning ? 'الصبح' : 'بليل'})';
    if (!h.learned) return 'تلقائي: ${_fmt(auto)} (وقت مبدئي لحد ما أتعلّم من قراءتك)';
    return 'تلقائي: ${_fmt(auto)}${typ != null ? ' (بتقرا غالبًا حوالي ${_fmt(typ)})' : ''}';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final h = _habit;
    Widget row(String title, IconData icon, bool morning) => InkWell(
          onTap: () => _edit(morning: morning),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            child: Row(children: [
              Icon(icon, size: 22, color: c.accent),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.text)),
                  Text(_sub(morning: morning), style: TextStyle(fontSize: 12, height: 1.4, color: c.textSoft)),
                ]),
              ),
              Icon(Icons.chevron_left, color: c.textSoft),
            ]),
          ),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      GlassPanel(
        radius: 26,
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('تذكير قراءة الكتاب المقدس', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.text)),
                  Text('إصحاح واحد في اليوم. بيتعلّم من وقت قراءتك، وما بيزعجكش لو قريت', style: TextStyle(fontSize: 12, height: 1.4, color: c.textSoft)),
                ]),
              ),
              AppSwitch(
                value: s.bibleReminder,
                label: 'تذكير قراءة الكتاب المقدس',
                onChanged: (v) {
                  s.bibleReminder = v;
                  _changed();
                },
              ),
            ]),
          ),
          if (s.bibleReminder) ...[
            Divider(height: 8, color: c.hairline),
            HabitChart(habit: h, morningAt: s.bibleMorningAt == -2 ? null : (s.bibleMorningAt >= 0 ? s.bibleMorningAt : h.morning), nightAt: s.bibleNightAt == -2 ? null : (s.bibleNightAt >= 0 ? s.bibleNightAt : h.night)),
            row('الصبح بدري', Icons.wb_twilight_rounded, true),
            row('قبل النوم', Icons.bedtime_outlined, false),
            Divider(height: 8, color: c.hairline),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: Row(children: [
                Icon(Icons.favorite_border_rounded, size: 22, color: c.accent),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('تشجيع لو بطّلت تقرا', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.text)),
                    Text(s.bibleLapse ? 'لو بقالك ${ar(s.bibleLapseDays)} أيام ما قريتش، هبعتلك «إتشجع وإقرا، متسيبش كتابك»' : 'متوقف', style: TextStyle(fontSize: 12, height: 1.4, color: c.textSoft)),
                  ]),
                ),
                AppSwitch(
                  value: s.bibleLapse,
                  label: 'تشجيع لو بطّلت تقرا',
                  onChanged: (v) {
                    s.bibleLapse = v;
                    _changed();
                  },
                ),
              ]),
            ),
            if (s.bibleLapse)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
                child: Row(children: [
                  Text('بعد', style: TextStyle(fontSize: 13, color: c.textSoft)),
                  const SizedBox(width: 10),
                  for (final d in const [2, 3, 5, 7, 10])
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: GestureDetector(
                        onTap: () {
                          s.bibleLapseDays = d;
                          _changed();
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          width: 40,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: s.bibleLapseDays == d ? c.accent : c.hairline.withValues(alpha: .5),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(ar(d), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: s.bibleLapseDays == d ? c.onAccent : c.textSoft)),
                        ),
                      ),
                    ),
                  Text('أيام', style: TextStyle(fontSize: 13, color: c.textSoft)),
                ]),
              ),
          ],
        ]),
      ),
      if (s.bibleReminder)
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
          child: Text(
            h.learned
                ? 'اتعلّمت من ${ar(h.samples)} مرة قراءة، على جهازك بس ومن غير ما أي بيانات تخرج. التذكير بييجي قبل وقتك المعتاد بـ ${ar(ReadingHabit.lead)} دقيقة، وبيتخطّى اليوم اللي قريت فيه. الإشعار بيفتح الإصحاح اللي بعد آخر واحد قريته.'
                : 'لسه ما اتعلّمتش كفاية (محتاج ٥ مرات قراءة على الأقل). لحد دلوقتي بستخدم أوقات مبدئية، وهتتظبط لوحدها كل ما تقرا.',
            style: TextStyle(fontSize: 11, height: 1.55, color: c.textFaint),
          ),
        ),
    ]);
  }
}

/// رسم صغير لأوقات قراءتك على مدار اليوم (من ٤ الفجر لـ ٤ الفجر)، وعليه علامتين لوقت التذكير.
class HabitChart extends StatelessWidget {
  const HabitChart({super.key, required this.habit, this.morningAt, this.nightAt});
  final BibleHabit habit;
  final int? morningAt, nightAt;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('عادة قراءتك', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: c.textSoft)),
        const SizedBox(height: 8),
        SizedBox(
          height: 64,
          child: CustomPaint(size: const Size(double.infinity, 64), painter: _ChartPainter(habit.hist, morningAt, nightAt, c.accent, c.hairline, Directionality.of(context) == TextDirection.rtl)),
        ),
        const SizedBox(height: 2),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          for (final t in const ['٤ ص', '١٠ ص', '٤ م', '١٠ م', '٣ ص'])
            Text(t, style: TextStyle(fontSize: 10, color: c.textFaint)),
        ]),
      ]),
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter(this.hist, this.am, this.pm, this.accent, this.line, this.rtl);
  final List<double> hist;
  final int? am, pm;
  final Color accent, line;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    // في RTL الساعة ٤ على اليمين وبنتحرك لليسار
    final slot = size.width / 24;
    final mx = hist.fold(0.0, (m, v) => v > m ? v : m);
    for (var i = 0; i < 24; i++) {
      final hour = (4 + i) % 24;
      final x = rtl ? size.width - (i + 1) * slot : i * slot;
      final v = mx == 0 ? 0.0 : hist[hour] / mx;
      final hgt = 4 + (size.height - 14) * v;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x + 1.5, size.height - hgt, slot - 3, hgt), const Radius.circular(3)),
        Paint()..color = v == 0 ? line : accent.withValues(alpha: .25 + .6 * v),
      );
    }
    void mark(int? m) {
      if (m == null) return;
      final mm = m % 1440;
      final pos = ((mm - 240) % 1440) / 1440; // ٠ عند الساعة ٤
      final x = rtl ? size.width - pos * size.width : pos * size.width;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), Paint()
        ..color = accent
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round);
      canvas.drawCircle(Offset(x, 3), 4.5, Paint()..color = accent);
      canvas.drawCircle(Offset(x, 3), 1.8, Paint()..color = Colors.white.withValues(alpha: .9));
    }

    mark(am);
    mark(pm);
  }

  @override
  bool shouldRepaint(covariant _ChartPainter old) => old.hist != hist || old.am != am || old.pm != pm;
}

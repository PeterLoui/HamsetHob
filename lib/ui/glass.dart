import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;

import 'theme.dart';

// مكوّنات الواجهة: أسطح ثابتة بخطوط رفيعة (مخطوطة في الفاتح، سهرانية في الداكن).

/// خلفية الشاشات: لون ثابت.
class Wallpaper extends StatelessWidget {
  const Wallpaper({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
        color: context.colors.surface, child: const SizedBox.expand());
  }
}

/// طبقة فوق المحتوى ورا شريط الحالة: المحتوى اللي بيطلع لفوق بيتغبّش ويختفي
/// تدريجياً بدل ما يدخل تحت الساعة والأيقونات.
class StatusBarFade extends StatelessWidget {
  const StatusBarFade({super.key});

  /// ارتفاع منطقة التلاشي تحت شريط الحالة.
  static const fade = 28.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final top = MediaQuery.paddingOf(context).top;
    if (top <= 0) return const SizedBox.shrink();
    final bg = c.surface;
    final h = top + fade;
    // تغبيش متدرّج: قوي ورا شريط الحالة وبيخف في شريطين تحته
    Widget band(double from, double to, double sigma) => Positioned(
          top: from,
          height: to - from,
          left: 0,
          right: 0,
          child: ClipRect(
            child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                child: const SizedBox.expand()),
          ),
        );
    return IgnorePointer(
      child: SizedBox(
        height: h,
        child: Stack(children: [
          band(0, top, 12),
          band(top, top + fade * .45, 6),
          band(top + fade * .45, top + fade * .8, 2.5),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    bg.withValues(alpha: .92),
                    bg.withValues(alpha: .78),
                    bg.withValues(alpha: 0)
                  ],
                  stops: [0, top / h, 1],
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// بطاقة: كارت ثابت بخط رفيع.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.radius = 28,
    this.padding = const EdgeInsets.all(20),
    this.onTap,
    this.height,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final r = BorderRadius.circular(radius.clamp(8, 16).toDouble());
    return Material(
      color: c.card,
      shape: RoundedRectangleBorder(
          borderRadius: r, side: BorderSide(color: c.hairline)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
            height: height, child: Padding(padding: padding, child: child)),
      ),
    );
  }
}

/// زر دائري صغير داخل البطاقات.
class RoundAction extends StatelessWidget {
  const RoundAction(
      {super.key,
      required this.icon,
      required this.onTap,
      required this.tooltip,
      this.color,
      this.size = 40});
  final Widget icon;
  final VoidCallback onTap;
  final String tooltip;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: Material(
        // الأيقونة لوحدها من غير دايرة، إلا لو الزرار له لون (زي التشغيل)
        color: color ?? Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child:
              SizedBox(width: size, height: size, child: Center(child: icon)),
        ),
      ),
    );
  }
}

/// زر نصي صغير (ثانوي داخل البطاقات).
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.onTap, this.filled = false});
  final String text;
  final VoidCallback? onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final r = BorderRadius.circular(8);
    return Material(
      color: filled ? c.live : c.chip,
      borderRadius: r,
      child: InkWell(
        borderRadius: r,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Text(text,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: filled ? c.onLive : c.text)),
        ),
      ),
    );
  }
}

/// رأس الشاشات: عنوان + عنوان فرعي + زر رجوع اختياري.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader(this.title,
      {super.key, this.subtitle, this.onBack, this.trailing});
  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      // مسافة في الآخر لزرار الإعدادات العائم (فوق الشمال)
      padding: const EdgeInsetsDirectional.only(top: 12, bottom: 16, end: 44),
      child: Row(children: [
        if (onBack != null) ...[
          IconButton(
            icon: Icon(Icons.arrow_back, color: c.text),
            onPressed: onBack,
            tooltip: 'رجوع',
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: context.heading(size: 26)),
            if (subtitle != null)
              Text(subtitle!,
                  style: TextStyle(fontSize: 13, color: c.textSoft)),
          ]),
        ),
        if (trailing != null) trailing!,
      ]),
    );
  }
}

/// تبويب في الشريط السفلي.
class NavTab {
  final String label;
  final Widget icon;

  /// نقطة تنبيه صغيرة على الأيقونة (فيه حاجة جديدة/مستنياك).
  final bool badge;
  const NavTab({required this.label, required this.icon, this.badge = false});
}

/// ارتفاع صف التبويبات في الشريط السفلي بدون مساحة النظام (وبدون شريط المشغّل لو ظاهر).
double bottomBarHeight(BuildContext context) => _orb + kDockGap;

const _tabsHeight = 64.0;

/// الشريط عايم: هامش جانبي ومسافة من تحت (فوق منطقة النظام).
const kDockInset = 14.0, kDockGap = 10.0;

/// الشريط السفلي: كبسولة زجاج مغبّش عايمة فيها التبويبات، والمفتوح منها حبة داخلية ناعمة بأيقونته واسمه،
/// وجنبها زرار دايري زجاجي فيه كرة متوهجة بلون الثيم (إجراء سريع).
/// اللمس على أي مكان في خانة التبويب بيفتحه، وسحب الإصبع على الشريط بيمرّ بين التبويبات.
class BottomNavBar extends StatefulWidget {
  final int selectedIndex;
  final List<NavTab> tabs;
  final ValueChanged<int> onTabSelected;

  /// ضغط على التبويب المفتوح بالفعل (يرجّعه لأول الصفحة).
  final ValueChanged<int>? onTabReselected;

  /// ضغطة مطوّلة على تبويب (اختصارات).
  final ValueChanged<int>? onTabLongPress;

  /// مكان لمسة التبويب على الشاشة (لفرقعة الثلج).
  final ValueChanged<Offset>? onTapAt;

  /// ويدجت فوق التبويبات (شريط المشغّل)؛ بيرجّع [SizedBox.shrink] لما مفيش حاجة.
  final Widget? above;

  /// الزرار الدايري الزجاجي جنب الشريط: أيقونته وإجراؤه واسمه (للقراءة بالصوت). من غيرهم مابيظهرش.
  final Widget? actionIcon;
  final VoidCallback? onAction;
  final String? actionLabel;

  const BottomNavBar({
    super.key,
    required this.selectedIndex,
    required this.tabs,
    required this.onTabSelected,
    this.onTabReselected,
    this.onTabLongPress,
    this.onTapAt,
    this.above,
    this.actionIcon,
    this.onAction,
    this.actionLabel,
  });

  @override
  State<BottomNavBar> createState() => _BottomNavBarState();
}

class _BottomNavBarState extends State<BottomNavBar> {
  int get selectedIndex => widget.selectedIndex;
  List<NavTab> get tabs => widget.tabs;

  /// وزن عرض كل تبويب: المفتوح أعرض (أيقونة واسم جوه حبة)، والباقي أيقونة بس.
  List<double> get _weights => [for (var i = 0; i < tabs.length; i++) i == selectedIndex ? kNavSelectedWeight : 1.0];

  /// التبويب تحت نقطة [dx] (بيراعي اتجاه الكتابة: الأول على اليمين في العربي) حسب العروض الحالية.
  int _indexAt(double dx, double width, bool rtl) {
    final x = (rtl ? width - dx : dx).clamp(0.0, width - .01);
    final w = _weights;
    final total = w.fold(0.0, (a, b) => a + b);
    var acc = 0.0;
    for (var i = 0; i < w.length; i++) {
      acc += w[i] / total * width;
      if (x < acc) return i;
    }
    return w.length - 1;
  }

  void _pick(double dx, double width, bool rtl) {
    final i = _indexAt(dx, width, rtl);
    if (i == selectedIndex) return;
    HapticFeedback.selectionClick();
    widget.onTabSelected(i);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final safe = MediaQuery.paddingOf(context).bottom;
    final n = tabs.length;
    const radius = 32.0, pad = 7.0;
    // زجاج بلون الورق/الخشب بتاع التطبيق، وصبغة خفيفة من لون الثيم
    final base = c.isDark ? const Color(0xFF1B1915) : c.card;
    final glass = Color.lerp(base, c.accent, c.isDark ? .08 : .05)!;
    final rim = Colors.white.withValues(alpha: c.isDark ? .16 : .9);
    final hasAction = widget.actionIcon != null;

    Widget panel(Widget child) => DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: c.isDark ? .45 : .12), blurRadius: 26, offset: const Offset(0, 10))],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [glass.withValues(alpha: c.isDark ? .5 : .62), glass.withValues(alpha: c.isDark ? .38 : .46)],
                  ),
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(color: rim, width: 1.2),
                ),
                child: child,
              ),
            ),
          ),
        );

    return Padding(
      padding: EdgeInsets.fromLTRB(kDockInset, 0, kDockInset, safe + kDockGap),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        // المشغّل: كبسولة زجاج صغيرة فوق الشريط
        if (widget.above != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: glass.withValues(alpha: c.isDark ? .5 : .66),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: rim, width: 1),
                  ),
                  child: widget.above!,
                ),
              ),
            ),
          ),
        SizedBox(
          height: _orb,
          child: Row(children: [
            Expanded(
              child: Center(
                child: SizedBox(
                  height: _tabsHeight,
                  child: panel(
                    LayoutBuilder(builder: (context, box) {
                      final w = box.maxWidth;
                      final u = w - pad * 2;
                      final wts = _weights;
                      final total = wts.fold(0.0, (a, b) => a + b);
                      final xs = <double>[];
                      var acc = pad;
                      for (final k in wts) {
                        xs.add(acc);
                        acc += k / total * u;
                      }
                      const dur = Duration(milliseconds: 360);
                      const curve = Curves.easeOutCubic;
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapUp: (d) {
                          widget.onTapAt?.call(d.globalPosition);
                          final i = _indexAt(d.localPosition.dx, w, rtl);
                          if (i == selectedIndex) {
                            widget.onTabReselected?.call(i);
                          } else {
                            _pick(d.localPosition.dx, w, rtl);
                          }
                        },
                        onLongPressStart: (d) {
                          if (widget.onTabLongPress == null) return;
                          HapticFeedback.mediumImpact();
                          widget.onTabLongPress!(_indexAt(d.localPosition.dx, w, rtl));
                        },
                        onHorizontalDragStart: (d) => _pick(d.localPosition.dx, w, rtl),
                        onHorizontalDragUpdate: (d) => _pick(d.localPosition.dx, w, rtl),
                        child: Stack(children: [
                          // الحبة الداخلية للتبويب المفتوح: بتنزلق وبتتمدّد
                          AnimatedPositionedDirectional(
                            duration: dur,
                            curve: curve,
                            start: xs[selectedIndex],
                            width: wts[selectedIndex] / total * u,
                            top: 8,
                            bottom: 8,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: c.text.withValues(alpha: c.isDark ? .1 : .065),
                                borderRadius: BorderRadius.circular(30),
                                border: Border.all(color: Colors.white.withValues(alpha: c.isDark ? .08 : .7), width: 1),
                              ),
                            ),
                          ),
                          for (var i = 0; i < n; i++)
                            AnimatedPositionedDirectional(
                              duration: dur,
                              curve: curve,
                              start: xs[i],
                              width: wts[i] / total * u,
                              top: 0,
                              bottom: 0,
                              child: Semantics(
                                selected: i == selectedIndex,
                                button: true,
                                label: tabs[i].label,
                                child: ExcludeSemantics(child: _TabCell(tab: tabs[i], selected: i == selectedIndex)),
                              ),
                            ),
                        ]),
                      );
                    }),
                  ),
                ),
              ),
            ),
            if (hasAction) ...[
              const SizedBox(width: kOrbGap),
              Semantics(
                button: true,
                label: widget.actionLabel,
                child: ExcludeSemantics(
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      widget.onAction?.call();
                    },
                    child: _GlowOrb(hue: c.accent, dark: c.isDark, icon: widget.actionIcon!),
                  ),
                ),
              ),
            ],
          ]),
        ),
      ]),
    );
  }
}

/// قطر الزرار الدايري، والمسافة بينه وبين الشريط، ووزن عرض التبويب المفتوح (الثلج بيحتاجهم عشان يظبط مكانه).
const _orb = 68.0;
const kOrbGap = 10.0, kNavSelectedWeight = 2.0;

/// الزرار الدايري الزجاجي: حلقة زجاج شفافة بحد أبيض، وجواها كرة بلون الثيم متدرّجة وفيها حبيبات لامعة ولمعة من فوق،
/// ووهج ناعم تحتها.
class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.hue, required this.dark, required this.icon});
  final Color hue;
  final bool dark;
  final Widget icon;

  @override
  Widget build(BuildContext context) {
    final onHue = ThemeData.estimateBrightnessForColor(hue) == Brightness.dark ? Colors.white : const Color(0xFF1B1405);
    final light = Color.lerp(hue, Colors.white, .34)!;
    final mid = hue;
    final deep = Color.lerp(hue, Colors.black, dark ? .2 : .14)!;
    return SizedBox(
      width: _orb,
      height: _orb,
      child: DecoratedBox(
        // الحلقة الخارجية الزجاجية + الوهج
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: dark ? .08 : .3),
          border: Border.all(color: Colors.white.withValues(alpha: dark ? .22 : .85), width: 1.2),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: dark ? .35 : .08), blurRadius: 14, offset: const Offset(0, 6)),
            BoxShadow(color: hue.withValues(alpha: dark ? .55 : .5), blurRadius: 30, spreadRadius: -6, offset: const Offset(0, 14)),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(center: const Alignment(0, -.25), radius: .95, colors: [light, mid, deep], stops: const [0, .6, 1]),
              border: Border.all(color: Colors.white.withValues(alpha: .5), width: 1),
            ),
            child: ClipOval(
              child: Stack(alignment: Alignment.center, children: [
                // حبيبات لامعة دقيقة
                Positioned.fill(child: CustomPaint(painter: _GrainPainter(seed: hue.toARGB32()))),
                // لمعة دايرية ناعمة من فوق
                Positioned(
                  top: 2,
                  child: Container(
                    width: 30,
                    height: 20,
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.all(Radius.elliptical(15, 10)),
                      gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white.withValues(alpha: .5), Colors.white.withValues(alpha: 0)]),
                    ),
                  ),
                ),
                IconTheme(data: IconThemeData(color: onHue, size: 24), child: icon),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// حبيبات ناعمة (نقط صغيرة فاتحة وغامقة) بتدّي الكرة ملمس رملي لامع. ثابتة (seed) عشان مترمرمش.
class _GrainPainter extends CustomPainter {
  _GrainPainter({required this.seed});
  final int seed;
  @override
  void paint(Canvas canvas, Size size) {
    final r = math.Random(seed);
    final light = Paint()..color = Colors.white.withValues(alpha: .55);
    final dim = Paint()..color = Colors.black.withValues(alpha: .12);
    for (var i = 0; i < 170; i++) {
      final p = Offset(r.nextDouble() * size.width, r.nextDouble() * size.height);
      canvas.drawCircle(p, .35 + r.nextDouble() * .45, i % 4 == 0 ? dim : light);
    }
  }

  @override
  bool shouldRepaint(_GrainPainter o) => o.seed != seed;
}

/// المساحة اللي الشريط السفلي بياخدها من تحت المحتوى: الصفحات بتزودها على آخر السكرول
/// عشان المحتوى يمتد تحت الزجاج المغبّش وآخر عنصر مايستخباش ورا الشريط.
class DockInset extends InheritedWidget {
  const DockInset({super.key, required this.bottom, required super.child});
  final double bottom;

  static double of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<DockInset>()?.bottom ?? 0;

  @override
  bool updateShouldNotify(DockInset old) => old.bottom != bottom;
}

/// الزيادة في ارتفاع صف الشريط عن الكبسولة (الزرار الدايري أكبر منها شوية).
const kDockLift = (_orb - _tabsHeight) / 2;

class _TabCell extends StatelessWidget {
  const _TabCell({required this.tab, required this.selected});
  final NavTab tab;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = selected ? c.text : c.textFaint;
    return Center(
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
          IconTheme(data: IconThemeData(color: color, size: 24), child: tab.icon),
          if (tab.badge && !selected)
            PositionedDirectional(
              end: -3,
              top: -2,
              child: Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle, border: Border.all(color: c.card, width: 1.5)),
              ),
            ),
        ]),
        if (selected) ...[
          const SizedBox(width: 6),
          Flexible(
            child: Text(tab.label, maxLines: 1, overflow: TextOverflow.fade, softWrap: false, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.text)),
          ),
        ],
      ]),
    );
  }
}

/// اختيار من عدة خيارات (العهد القديم/الجديد، ميلادي/قبطي، المظهر).
class AppSegmented extends StatelessWidget {
  const AppSegmented(
      {super.key,
      required this.labels,
      required this.selectedIndex,
      required this.onSelected});
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      height: 40,
      padding: const EdgeInsets.all(3),
      decoration:
          BoxDecoration(color: c.chip, borderRadius: BorderRadius.circular(10)),
      child: Row(children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: Semantics(
              selected: i == selectedIndex,
              button: true,
              child: Material(
                color: i == selectedIndex
                    ? (c.isDark ? const Color(0xFF3A342B) : c.card)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(7),
                child: InkWell(
                  borderRadius: BorderRadius.circular(7),
                  onTap: () => onSelected(i),
                  child: Center(
                    child: Text(labels[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: i == selectedIndex
                              ? FontWeight.w500
                              : FontWeight.w400,
                          color: i == selectedIndex ? c.text : c.textSoft,
                        )),
                  ),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

/// خانة البحث.
class AppSearchBar extends StatelessWidget {
  const AppSearchBar(
      {super.key,
      required this.placeholder,
      required this.onChanged,
      this.controller});
  final String placeholder;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final border = OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: c.hairline));
    return SizedBox(
      height: 48,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: TextStyle(color: c.text, fontSize: 15),
        cursorColor: c.accent,
        decoration: InputDecoration(
          hintText: placeholder,
          hintStyle: TextStyle(color: c.textFaint, fontSize: 15),
          prefixIcon: Icon(Icons.search, color: c.textFaint, size: 20),
          filled: true,
          fillColor: c.card,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          border: border,
          enabledBorder: border,
          focusedBorder:
              border.copyWith(borderSide: BorderSide(color: c.textFaint)),
        ),
      ),
    );
  }
}

/// شريحة اختيار (أقسام العظات، إعادة المحاولة).
class AppChip extends StatelessWidget {
  const AppChip(
      {super.key,
      required this.label,
      required this.onTap,
      this.selected = false});
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final r = BorderRadius.circular(8);
    return Material(
      color: selected ? c.text : c.card,
      shape: RoundedRectangleBorder(
          borderRadius: r,
          side: BorderSide(color: selected ? c.text : c.hairline)),
      child: InkWell(
        borderRadius: r,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Text(label,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: selected ? c.surface : c.text)),
        ),
      ),
    );
  }
}

/// شريط تقدّم العظة.
class AppSlider extends StatelessWidget {
  const AppSlider({super.key, required this.value, required this.onChanged});
  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SliderTheme(
      data: SliderTheme.of(context).copyWith(
        trackHeight: 3,
        activeTrackColor: c.live,
        inactiveTrackColor: c.chip,
        thumbColor: c.live,
        overlayShape: SliderComponentShape.noOverlay,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
      ),
      child: Slider(value: value, onChanged: onChanged),
    );
  }
}

/// مفتاح تشغيل/إيقاف في الإعدادات.
class AppSwitch extends StatelessWidget {
  const AppSwitch(
      {super.key,
      required this.value,
      required this.onChanged,
      required this.label});
  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: label,
      child: Switch(
        value: value,
        onChanged: onChanged,
        thumbColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? c.onLive : c.card),
        trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? c.live : c.chip),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
    );
  }
}

/// زرار أيقونة (الإصحاح السابق/التالي).
class AppIconButton extends StatelessWidget {
  const AppIconButton(
      {super.key,
      required this.icon,
      required this.label,
      required this.onTap});
  final Widget icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final r = BorderRadius.circular(10);
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: c.card,
        shape: RoundedRectangleBorder(
            borderRadius: r, side: BorderSide(color: c.hairline)),
        child: InkWell(
            borderRadius: r,
            onTap: onTap,
            child: SizedBox(width: 64, height: 48, child: Center(child: icon))),
      ),
    );
  }
}

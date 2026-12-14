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
double bottomBarHeight(BuildContext context) => _tabsHeight + kDockGap;

const _tabsHeight = 64.0;

/// الشريط عايم: هامش جانبي ومسافة من تحت (فوق منطقة النظام).
const kDockInset = 14.0, kDockGap = 10.0;

/// الشريط السفلي: كبسولة زجاج مغبّش عايمة، وفوقها نتوء ناعم بتنزلق فيه كرة متوهجة حوالين التبويب المفتوح، ووراها ضوء بيطلع من الزجاج.
/// الصف الأول (لو فيه صوت شغال) شريط المشغّل بخط تقدّم، وتحته التبويبات: الأيقونة والاسم ظاهرين دايماً.
/// اللمس على أي مكان في خانة التبويب بيفتحه، وسحب الإصبع على الصف بيمرّ بين التبويبات.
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

  /// ويدجت فوق التبويبات جوه نفس اللوح (شريط المشغّل)؛ بيرجّع [SizedBox.shrink] لما مفيش حاجة.
  final Widget? above;

  const BottomNavBar({
    super.key,
    required this.selectedIndex,
    required this.tabs,
    required this.onTabSelected,
    this.onTabReselected,
    this.onTabLongPress,
    this.onTapAt,
    this.above,
  });

  @override
  State<BottomNavBar> createState() => _BottomNavBarState();
}

class _BottomNavBarState extends State<BottomNavBar> {
  int get selectedIndex => widget.selectedIndex;
  List<NavTab> get tabs => widget.tabs;

  /// التبويب تحت نقطة [dx] من عرض الشريط [width] (بيراعي اتجاه الكتابة: الأول على اليمين في العربي).
  int _indexAt(double dx, double width, bool rtl) {
    final f = (dx / width).clamp(0.0, .9999);
    final i = (f * tabs.length).floor();
    return rtl ? tabs.length - 1 - i : i;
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
    // لون الكرة هو لون الثيم اللي اختاره المستخدم من الإعدادات
    final hue = c.accent;
    final onHue = ThemeData.estimateBrightnessForColor(hue) == Brightness.dark ? Colors.white : const Color(0xFF1B1405);
    final glass = c.isDark ? const Color(0xFF1A1814) : Colors.white;
    final tint = c.accent;
    Color tinted(double k) => Color.lerp(glass, tint, k)!;
    return Padding(
      padding: EdgeInsets.fromLTRB(kDockInset, 0, kDockInset, safe + kDockGap),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        // المشغّل: كبسولة زجاج صغيرة فوق الشريط
        if (widget.above != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: glass.withValues(alpha: c.isDark ? .5 : .66),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white.withValues(alpha: c.isDark ? .14 : .85), width: 1),
                ),
                child: widget.above!,
              ),
            ),
          ),
        LayoutBuilder(builder: (context, box) {
          final w = box.maxWidth;
          final cell = w / n;
          final target = rtl ? w - (selectedIndex + .5) * cell : (selectedIndex + .5) * cell;
          return TweenAnimationBuilder<double>(
            tween: Tween<double>(end: target),
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutCubic,
            builder: (context, cx0, _) {
              final shape = _DockShape(width: w, cell: cell, cx: cx0);
              return GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTapUp: (d) {
                  // فوق الشريط (برّه النتوء) مفيش لمس
                  if (d.localPosition.dy < kDockLift && (d.localPosition.dx - cx0).abs() > cell * .45) return;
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
                child: SizedBox(
                  height: kDockLift + _tabsHeight,
                  child: Stack(clipBehavior: Clip.none, children: [
                    // ظل الشكل كله
                    Positioned.fill(child: CustomPaint(painter: _ShadowPainter(shape, Colors.black.withValues(alpha: c.isDark ? .5 : .15)))),
                    // الضوء ورا الزجاج
                    Positioned(
                      left: shape.x - 52,
                      top: kDockLift + 9 - 46,
                      width: 104,
                      height: 92,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(colors: [
                              hue.withValues(alpha: c.isDark ? .7 : .6),
                              hue.withValues(alpha: c.isDark ? .24 : .2),
                              hue.withValues(alpha: 0),
                            ], stops: const [0, .55, 1]),
                          ),
                        ),
                      ),
                    ),
                    // الزجاج المغبّش بنفس شكل الشريط والنتوء
                    Positioned.fill(
                      child: ClipPath(
                        clipper: _DockClipper(shape),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              // زجاج مغبّش مصبوغ بلون الثيم (الأحمر الطوبي في الفاتح، والدهبي في الداكن)
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [tinted(c.isDark ? .16 : .2).withValues(alpha: c.isDark ? .55 : .62), tinted(c.isDark ? .24 : .3).withValues(alpha: c.isDark ? .42 : .46)],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _RimPainter(shape, Color.lerp(Colors.white, tint, c.isDark ? .25 : .18)!.withValues(alpha: c.isDark ? .3 : .9))))),
                    // التبويبات
                    Positioned(
                      left: 0,
                      right: 0,
                      top: kDockLift,
                      height: _tabsHeight,
                      child: Row(children: [
                        for (var i = 0; i < n; i++)
                          Expanded(
                            child: Semantics(
                              selected: i == selectedIndex,
                              button: true,
                              label: tabs[i].label,
                              child: ExcludeSemantics(child: _TabCell(tab: tabs[i], selected: i == selectedIndex)),
                            ),
                          ),
                      ]),
                    ),
                    // الكرة المتوهجة: بتنزلق جوه النتوء وبتندمج مع الشريط
                    Positioned(
                      left: shape.x - _ballR,
                      top: kDockLift + 9 - _ballR,
                      width: _ballR * 2,
                      height: _ballR * 2,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color.lerp(hue, Colors.white, .3)!, hue, Color.lerp(hue, Colors.black, .14)!],
                            ),
                            border: Border.all(color: Colors.white.withValues(alpha: .5), width: 1.2),
                            boxShadow: [BoxShadow(color: hue.withValues(alpha: .5), blurRadius: 12, spreadRadius: -1, offset: const Offset(0, 3))],
                          ),
                          child: Stack(alignment: Alignment.center, children: [
                            // لمعة دائرية ناعمة من فوق (مش مستطيل)
                            Positioned(
                              top: 3,
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(colors: [Colors.white.withValues(alpha: .55), Colors.white.withValues(alpha: .18), Colors.white.withValues(alpha: 0)], stops: const [0, .55, 1]),
                                ),
                              ),
                            ),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 220),
                              child: KeyedSubtree(
                                key: ValueKey(selectedIndex),
                                child: IconTheme(data: IconThemeData(color: onHue, size: 27), child: tabs[selectedIndex].icon),
                              ),
                            ),
                          ]),
                        ),
                      ),
                    ),
                    // اسم التبويب المفتوح تحت الكرة
                    Positioned(
                      left: shape.x - 50,
                      width: 100,
                      top: kDockLift + 9 + _ballR + 5,
                      child: IgnorePointer(
                        child: Text(tabs[selectedIndex].label,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            style: TextStyle(fontSize: 11.5, height: 1.1, fontWeight: FontWeight.w800, color: hue)),
                      ),
                    ),
                  ]),
                ),
              );
            },
          );
        }),
      ]),
    );
  }
}

const _ballR = 26.0;

/// المساحة اللي الشريط السفلي بياخدها من تحت المحتوى: الصفحات بتزودها على آخر السكرول
/// عشان المحتوى يمتد تحت الزجاج المغبّش وآخر عنصر مايستخباش ورا الشريط.
class DockInset extends InheritedWidget {
  const DockInset({super.key, required this.bottom, required super.child});
  final double bottom;

  static double of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<DockInset>()?.bottom ?? 0;

  @override
  bool updateShouldNotify(DockInset old) => old.bottom != bottom;
}

/// ارتفاع منطقة النتوء فوق الشريط (الكرة بتبرز فيها).
const kDockLift = 22.0;

/// شكل الشريط: كبسولة وفوقها نتوء دائري متحاذي مع الكرة (حلقة بعرض ٥ منها)، وبينه وبين سطح الشريط تقوّس ناعم.
class _DockShape {
  const _DockShape({required this.width, required this.cell, required this.cx});
  final double width, cell, cx;

  static const ringR = _ballR + 5; // نصف قطر النتوء حوالين الكرة
  static const fillet = 12.0; // تقوّس الوصلة مع سطح الشريط

  /// مركز النتوء والكرة: بيتحبس عشان الوصلة تبدأ بعد زاوية الشريط المدوّرة.
  double get x => cx.clamp(70.0, width - 70.0);

  Path path() {
    const t = kDockLift, cy = t + 9.0;
    final bar = Path()..addRRect(RRect.fromLTRBR(0, t, width, t + _tabsHeight, const Radius.circular(32)));
    final x = this.x;
    // نقط التماس: الوصلة مع سطح الشريط، والوصلة مع دايرة النتوء
    const dy = fillet + (cy - t); // بُعد مركز الوصلة رأسياً عن مركز النتوء
    final dx = math.sqrt((ringR + fillet) * (ringR + fillet) - dy * dy);
    final kx = ringR * dx / (ringR + fillet), ky = ringR * dy / (ringR + fillet);
    final bump = Path()
      ..moveTo(x - dx, t + 6)
      ..lineTo(x - dx, t)
      ..arcToPoint(Offset(x - kx, cy - ky), radius: const Radius.circular(fillet), clockwise: false)
      ..arcToPoint(Offset(x + kx, cy - ky), radius: const Radius.circular(ringR), clockwise: true)
      ..arcToPoint(Offset(x + dx, t), radius: const Radius.circular(fillet), clockwise: false)
      ..lineTo(x + dx, t + 6)
      ..close();
    return Path.combine(PathOperation.union, bar, bump);
  }
}

class _DockClipper extends CustomClipper<Path> {
  _DockClipper(this.shape);
  final _DockShape shape;
  @override
  Path getClip(Size size) => shape.path();
  @override
  bool shouldReclip(_DockClipper o) => o.shape.cx != shape.cx || o.shape.width != shape.width;
}

class _ShadowPainter extends CustomPainter {
  _ShadowPainter(this.shape, this.color);
  final _DockShape shape;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(shape.path().shift(const Offset(0, 10)), Paint()..color = color..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18));
  }

  @override
  bool shouldRepaint(_ShadowPainter o) => o.shape.cx != shape.cx || o.color != color;
}

class _RimPainter extends CustomPainter {
  _RimPainter(this.shape, this.color);
  final _DockShape shape;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(shape.path(), Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 1.2);
  }

  @override
  bool shouldRepaint(_RimPainter o) => o.shape.cx != shape.cx || o.color != color;
}

class _TabCell extends StatelessWidget {
  const _TabCell({required this.tab, required this.selected});
  final NavTab tab;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (selected) return const SizedBox.shrink(); // أيقونته واسمه في الكرة
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
        ...[
          Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
            IconTheme(data: IconThemeData(color: c.textSoft, size: 24), child: tab.icon),
            if (tab.badge)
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
          const SizedBox(height: 3),
        ],
        Text(tab.label, maxLines: 1, style: TextStyle(fontSize: 11.5, height: 1.1, fontWeight: FontWeight.w500, color: c.textSoft)),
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

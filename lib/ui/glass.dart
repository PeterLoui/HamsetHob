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
double bottomBarHeight(BuildContext context) => _tabsHeight;

const _tabsHeight = 64.0;

/// الشريط السفلي: لوح مسطّح ملتصق بالحافة السفلية، والتبويب المفتوح وهج شمعة بيرمش ورا أيقونته.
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

  /// التبويب تحت نقطة [dx] من عرض الصف [width] (بيراعي اتجاه الكتابة: الأول على اليمين في العربي).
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
    return Container(
      decoration: BoxDecoration(color: c.navBar, border: Border(top: BorderSide(color: c.hairline))),
      padding: EdgeInsets.only(bottom: safe),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (widget.above != null) widget.above!,
        LayoutBuilder(builder: (context, box) {
          final w = box.maxWidth;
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
            child: SizedBox(
              height: _tabsHeight,
              child: Stack(children: [
                Row(children: [
                  for (var i = 0; i < n; i++)
                    Expanded(
                      child: Semantics(
                        selected: i == selectedIndex,
                        button: true,
                        label: tabs[i].label,
                        child: ExcludeSemantics(
                            child: _TabCell(
                                tab: tabs[i], selected: i == selectedIndex)),
                      ),
                    ),
                ]),
              ]),
            ),
          );
        }),
      ]),
    );
  }
}

class _TabCell extends StatelessWidget {
  const _TabCell({required this.tab, required this.selected});
  final NavTab tab;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
        _GlowIcon(on: selected, color: c.navGlow, idle: c.textFaint, child: tab.icon),
        if (tab.badge)
          PositionedDirectional(
            end: 2,
            top: 1,
            child: Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle, border: Border.all(color: c.navBar, width: 1.5)),
            ),
          ),
      ]),
      const SizedBox(height: 2),
      Text(tab.label,
          maxLines: 1,
          style: TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
            color: selected ? c.text : c.textFaint,
          )),
    ]);
  }
}

/// أيقونة التبويب: لما يكون مفتوح بيتلوّن ويطلع وراه وهج ناعم بيرمش ببطء زي لهب الشمعة.
class _GlowIcon extends StatefulWidget {
  const _GlowIcon({required this.on, required this.color, required this.idle, required this.child});
  final bool on;
  final Color color, idle;
  final Widget child;

  @override
  State<_GlowIcon> createState() => _GlowIconState();
}

class _GlowIconState extends State<_GlowIcon> with SingleTickerProviderStateMixin {
  late final _flicker = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(_GlowIcon old) {
    super.didUpdateWidget(old);
    if (old.on != widget.on) _sync();
  }

  void _sync() {
    final still = WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;
    if (widget.on && !still) {
      _flicker.repeat(reverse: true);
    } else {
      _flicker.stop();
    }
  }

  @override
  void dispose() {
    _flicker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: widget.on ? 1 : 0),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
      builder: (context, t, _) => AnimatedBuilder(
        animation: _flicker,
        builder: (context, _) {
          // الوهج بيتنفّس بين ٨٥٪ و١٠٠٪
          final g = t * (.85 + .15 * Curves.easeInOut.transform(_flicker.value));
          return SizedBox(
            width: 44,
            height: 30,
            child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
              if (g > 0)
                Container(
                  width: 40,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.rectangle,
                    borderRadius: BorderRadius.circular(20),
                    gradient: RadialGradient(colors: [
                      widget.color.withValues(alpha: .34 * g),
                      widget.color.withValues(alpha: .12 * g),
                      widget.color.withValues(alpha: 0),
                    ], stops: const [0, .55, 1]),
                    boxShadow: [BoxShadow(color: widget.color.withValues(alpha: .28 * g), blurRadius: 16, spreadRadius: -4)],
                  ),
                ),
              IconTheme(
                data: IconThemeData(color: Color.lerp(widget.idle, widget.color, t), size: 22),
                child: widget.child,
              ),
            ]),
          );
        },
      ),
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

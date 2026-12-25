import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/services.dart' show HapticFeedback;

import 'ola.dart';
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

/// كارت زجاجي ضبابي شفاف بفريم رفيع بلون الثيم (للكروت المميزة في الرئيسية).
class FrostedCard extends StatelessWidget {
  const FrostedCard({super.key, required this.child, this.radius = 18, this.padding = const EdgeInsets.all(16), this.onTap});
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final r = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: [BoxShadow(color: c.accent.withValues(alpha: c.isDark ? .14 : .10), blurRadius: 24, spreadRadius: -4)],
      ),
      child: ClipRRect(
        borderRadius: r,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
          child: Material(
            color: Colors.transparent,
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: r,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [c.card.withValues(alpha: c.isDark ? .5 : .62), c.card.withValues(alpha: c.isDark ? .3 : .38)],
                ),
                border: Border.all(color: c.accent.withValues(alpha: c.isDark ? .6 : .5), width: 1),
              ),
              child: InkWell(onTap: onTap, borderRadius: r, child: Padding(padding: padding, child: child)),
            ),
          ),
        ),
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

/// لوح زجاج مغبّش بشكل كبسولة بنفس تصميم الشريط السفلي (المشغّل بيستخدمه).
class DockGlass extends StatelessWidget {
  const DockGlass({super.key, required this.child, this.radius = 32, this.glow = false, this.tint = 0});

  /// قد إيه نصبغ الزجاج بلون الثيم (المشغّل بيصبغه زي Opentune بلون غلافه).
  final double tint;
  final Widget child;
  final double radius;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final base = c.isDark ? const Color(0xFF1B1915) : c.card;
    final glass = Color.lerp(base, c.accent, (c.isDark ? .1 : .06) + tint)!;
    final rim = Colors.white.withValues(alpha: c.isDark ? .16 : .9);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: c.isDark ? .45 : .12), blurRadius: 26, offset: const Offset(0, 10)),
          if (glow) BoxShadow(color: c.accent.withValues(alpha: c.isDark ? .4 : .3), blurRadius: 18, spreadRadius: 1),
        ],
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


/// الشريط عايم: هامش جانبي ومسافة من تحت (فوق منطقة النظام).
const kDockInset = 14.0, kDockGap = 10.0;

/// الشريط السفلي: كبسولة زجاج مغبّش عايمة فيها التبويبات، والتبويب المفتوح بيبقى كرة زجاجية متوهجة بلون الثيم بتنزلق بين الأيقونات،
/// وجنبها زرار دايري زجاجي منفصل (البحث).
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

  /// نسخة المشغّل المدمجة: بتطلع في نص الصف (بين «الرئيسية» والبحث) لما الشريط يتلم.
  final Widget? compactAbove;

  /// الزرار الزجاجي المنفصل جنب الشريط (البحث): أيقونته وإجراؤه واسمه (للقراءة بالصوت). من غيرهم مابيظهرش.
  final Widget? actionIcon;
  final VoidCallback? onAction;
  final String? actionLabel;

  /// وضع البحث: الكبسولة بتتبدل بمربع كتابة مكانها، والزرار الدايري بيبقى «إغلاق».
  final bool searchMode;
  final TextEditingController? searchController;
  final FocusNode? searchFocus;
  final String searchHint;
  final VoidCallback? onSearchClose;

  /// وضع القراءة: الشريط كله بيتلم ناحية اليمين (تحت «الرئيسية» بس) وبيفتح تاني بسحبة للشمال.
  /// 0 = مفتوح، 1 = متلم؛ بيتحرك مع السكرول تدريجيًا (الـ shell هو اللي بيتحكم فيه).
  final ValueListenable<double>? collapse;
  final VoidCallback? onExpand;

  const BottomNavBar({
    super.key,
    required this.selectedIndex,
    required this.tabs,
    required this.onTabSelected,
    this.onTabReselected,
    this.onTabLongPress,
    this.onTapAt,
    this.above,
    this.compactAbove,
    this.actionIcon,
    this.onAction,
    this.actionLabel,
    this.searchMode = false,
    this.searchController,
    this.searchFocus,
    this.searchHint = 'ابحث',
    this.onSearchClose,
    this.collapse,
    this.onExpand,
  });

  @override
  State<BottomNavBar> createState() => _BottomNavBarState();
}

class _BottomNavBarState extends State<BottomNavBar> with TickerProviderStateMixin {
  int get selectedIndex => widget.selectedIndex;
  List<NavTab> get tabs => widget.tabs;

  // الإبهام الزجاجي بيتحرك بـ Ola: لو ضغطت تبويب تاني وسط الحركة بيكمل بسلاسة من غير ارتداد.
  late final Ola _ola = Ola(widget.selectedIndex.toDouble());
  late double _from = widget.selectedIndex.toDouble();
  late final ValueNotifier<double> _pos = ValueNotifier(widget.selectedIndex.toDouble());
  late final AnimationController _clock = AnimationController(vsync: this, duration: const Duration(milliseconds: 520))
    ..addListener(() {
      _pos.value = _ola.value;
    });

  // فتح/قفل البحث: مربع الكتابة بيتمدد من الزرار للجنب والكبسولة بتتلم ناحيته
  late final AnimationController _morph = AnimationController(vsync: this, duration: const Duration(milliseconds: 420), reverseDuration: const Duration(milliseconds: 320), value: widget.searchMode ? 1 : 0);

  static final _zero = ValueNotifier<double>(0);
  ValueListenable<double> get _k => widget.collapse ?? _zero;

  @override
  void didUpdateWidget(BottomNavBar old) {
    super.didUpdateWidget(old);
    if (old.searchMode != widget.searchMode) widget.searchMode ? _morph.forward() : _morph.reverse();
    if (old.selectedIndex != widget.selectedIndex) {
      _from = _pos.value;
      _ola.set(widget.selectedIndex.toDouble());
      _clock.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    _morph.dispose();
    _pos.dispose();
    super.dispose();
  }

  /// التبويب تحت نقطة [dx] (بيراعي اتجاه الكتابة: الأول على اليمين في العربي).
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
    const radius = _orb / 2;
    // زجاج بلون الورق/الخشب بتاع التطبيق، وصبغة خفيفة من لون الثيم
    final base = c.isDark ? const Color(0xFF1B1915) : c.card;
    final glass = Color.lerp(base, c.accent, c.isDark ? .08 : .05)!;
    final rim = Colors.white.withValues(alpha: c.isDark ? .16 : .9);
    final hasAction = widget.actionIcon != null;
    // لوح زجاج مغبّش (بيتعمل بشكل كبسولة أو دايرة)
    Widget glassBox({required Widget child, bool circle = false, bool glow = false}) => DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: circle ? null : BorderRadius.circular(radius),
            shape: circle ? BoxShape.circle : BoxShape.rectangle,
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: c.isDark ? .45 : .12), blurRadius: 26, offset: const Offset(0, 10)),
              if (glow) BoxShadow(color: c.accent.withValues(alpha: c.isDark ? .4 : .3), blurRadius: 18, spreadRadius: 1),
            ],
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
                  borderRadius: circle ? null : BorderRadius.circular(radius),
                  shape: circle ? BoxShape.circle : BoxShape.rectangle,
                  border: Border.all(color: rim, width: 1.2),
                ),
                child: child,
              ),
            ),
          ),
        );

    Widget tabsInner(double k) => Padding(
            padding: const EdgeInsets.all(6),
            child: LayoutBuilder(builder: (context, box) {
              final w = box.maxWidth;
              final cell = w / n;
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
                child: ValueListenableBuilder<double>(
                  valueListenable: _pos,
                  builder: (context, pos, _) {
                    // اللمّ (زي Opentune): الصف كله بينزلق ناحية الرئيسية لحد ما التبويب المفتوح يقف في نص الدايرة، والباقي بيخفت
                    final fromHome = (pos + .5) * cell + 6 - _miniRow / 2;
                    final dx = (rtl ? 1 : -1) * fromHome * k;
                    return Transform.translate(
                      offset: Offset(dx, 0),
                      child: Stack(clipBehavior: Clip.none, children: [
                    // الإبهام الزجاجي: بيتحرك بين الأيقونات ومعاه وهج تحته
                    // العدسة بتتمطّط: الحافة الأمامية بتسبق والخلفية بتلحق (زي Opentune) وبعدين الاتنين بيتقابلوا في التبويب
                    Builder(builder: (_) {
                      final d = _ola.target - _from;
                      final pr = d == 0 ? 1.0 : ((pos - _from) / d).clamp(0.0, 1.0);
                      final lead = _from + d * (1 - math.pow(1 - pr, 1.8));
                      final trail = _from + d * math.pow(pr, 1.8);
                      final s0 = math.min(lead, trail);
                      final e0 = math.max(lead, trail) + 1;
                      return Positioned(
                      left: (rtl ? n - e0 : s0) * cell + 2,
                      width: (e0 - s0) * cell - 4,
                      top: 0,
                      bottom: 0,
                      child: IgnorePointer(
                        child: Opacity(
                          opacity: (1 - k * 1.8).clamp(0.0, 1.0),
                          child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(radius - 6),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: c.isDark ? [const Color(0xFF38322A), const Color(0xFF262119)] : [Colors.white, const Color(0xFFF2ECE0)],
                            ),
                            border: Border.all(color: c.isDark ? Colors.white.withValues(alpha: .2) : c.accent.withValues(alpha: .4), width: 1.2),
                            boxShadow: [
                              BoxShadow(color: c.accent.withValues(alpha: c.isDark ? .5 : .4), blurRadius: 18, spreadRadius: -3, offset: const Offset(0, 8)),
                              BoxShadow(color: Colors.black.withValues(alpha: .14), blurRadius: 6, offset: const Offset(0, 2)),
                            ],
                          ),
                        ),
                        ),
                      ),
                    );
                    }),
                    Row(children: [
                      for (var i = 0; i < n; i++)
                        Expanded(
                          child: Semantics(
                            selected: i == selectedIndex,
                            button: true,
                            label: tabs[i].label,
                            child: ExcludeSemantics(child: _TabCell(tab: tabs[i], weight: (1 - (pos - i).abs()).clamp(0.0, 1.0), fold: k)),
                          ),
                        ),
                    ]),
                  ]),
                    );
                  },
                ),
              );
            }),
          );

    // مربع البحث: بيحل مكان كبسولة التبويبات
    Widget searchInner() => Row(children: [
            const SizedBox(width: 18),
            Icon(Icons.search_rounded, color: c.accent, size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: widget.searchController,
                focusNode: widget.searchFocus,
                textInputAction: TextInputAction.search,
                style: TextStyle(color: c.text, fontSize: 16),
                cursorColor: c.accent,
                decoration: InputDecoration(
                  hintText: widget.searchHint,
                  hintStyle: TextStyle(color: c.textFaint, fontSize: 15),
                  border: InputBorder.none,
                  isCollapsed: true,
                ),
              ),
            ),
            ListenableBuilder(
              listenable: widget.searchController ?? ValueNotifier(0),
              builder: (_, __) => (widget.searchController?.text.isNotEmpty ?? false)
                  ? IconButton(
                      icon: Icon(Icons.cancel, size: 20, color: c.textFaint),
                      onPressed: () => widget.searchController?.clear(),
                    )
                  : const SizedBox(width: 14),
            ),
          ]);

    final searching = widget.searchMode;
    // الكبسولة/المربع بيكبروا ويصغروا ناحية الزرار الدايري
    final anchor = rtl ? Alignment.centerLeft : Alignment.centerRight;
    // وضع القراءة: الكبسولة بتتلم لدايرة «الرئيسية» ناحية بداية الصف (اليمين في العربي)
    final home = rtl ? Alignment.centerRight : Alignment.centerLeft;

    return Padding(
      padding: EdgeInsets.fromLTRB(kDockInset, 0, kDockInset, safe + kDockGap),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        // المشغّل (فوق الشريط): بيصغر ويخفت وبينزل لنص الصف لما الشريط يتلم
        if (widget.above != null && !searching)
          AnimatedBuilder(
            animation: _k,
            builder: (context, child) {
              final k = _k.value;
              if (k >= .98) return const SizedBox.shrink();
              return Align(heightFactor: 1 - k, child: Opacity(opacity: (1 - k * 1.6).clamp(0.0, 1.0), child: child));
            },
            child: Padding(padding: const EdgeInsets.only(bottom: 8), child: widget.above!),
          ),
        SizedBox(
          height: _orb,
          child: Row(children: [
            Expanded(
              child: LayoutBuilder(builder: (context, box) {
                final full = box.maxWidth;
                // الجزء اللي بيتمدد/بيتلم ناحية الزرار الدايري، بحافة كبسولة حقيقية في كل لحظة
                Widget morphed(double width, double opacity, Widget inner, {bool glow = false, Alignment? al, Alignment? contentAl, double? height}) => Align(
                      alignment: al ?? anchor,
                      child: SizedBox(
                        width: width,
                        height: height,
                        child: glassBox(
                          glow: glow,
                          child: OverflowBox(
                            alignment: contentAl ?? al ?? anchor,
                            minWidth: full,
                            maxWidth: full,
                            child: Opacity(opacity: opacity.clamp(0.0, 1.0), child: inner),
                          ),
                        ),
                      ),
                    );
                return AnimatedBuilder(
                  animation: Listenable.merge([_morph, _k]),
                  builder: (context, _) {
                    final t = Curves.easeInOutCubic.transform(_morph.value);
                    final k = _k.value;
                    final span = full - _orb;
                    // اللمّ: الكبسولة بتضيق لدايرة «الرئيسية» (٦٤) ملزوقة بيمين الصف؛ التبويبات بتخفت بسرعة قبل ما الدايرة تضيق عليها
                    final tabsW = ui.lerpDouble(full - span * t, _miniRow, k)!;
                    final rowH = ui.lerpDouble(_orb, _miniRow, k)!;
                    final al = k > 0 ? home : anchor;
                    final inner = IgnorePointer(ignoring: k > .02, child: tabsInner(k));
                    return Stack(children: [
                      // المشغّل المدمج: بيطلع في نص الصف بين دايرة «الرئيسية» ودايرة البحث لما الشريط يتلم
                      if (widget.compactAbove != null && k > .45)
                        Positioned.fill(
                          right: rtl ? tabsW + kOrbGap : 0,
                          left: rtl ? 0 : tabsW + kOrbGap,
                          child: Opacity(
                            opacity: ((k - .45) * 2).clamp(0.0, 1.0),
                            // القص بس وهو بيتحرك (عشان ما يبانش طالع تحت الدايرة)، ولما يستقر بنشيله عشان ظل الزجاج ما يتقطعش
                            child: Builder(builder: (_) {
                              final box = OverflowBox(
                                alignment: home,
                                minWidth: full - _miniRow - kOrbGap,
                                maxWidth: full - _miniRow - kOrbGap,
                                child: SizedBox(height: _miniRow, child: widget.compactAbove),
                              );
                              return k < .98 ? ClipRect(child: box) : box;
                            }),
                          ),
                        ),
                      if (t < .98) Positioned.fill(key: const ValueKey('tabs'), child: morphed(tabsW, 1 - t * 1.6, inner, al: al, contentAl: k > 0 ? home : anchor, height: rowH)),
                      if (t > .02 || widget.searchMode) Positioned.fill(key: const ValueKey('search'), child: morphed(_orb + span * t, (t - .15) * 1.4, searchInner(), glow: true)),
                      // وهو متلم: لمسة على دايرة «الرئيسية» تفتح الشريط تاني
                      if (k > .02)
                        Positioned.fill(
                          child: Align(
                            alignment: home,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                widget.onExpand?.call();
                              },
                              child: const SizedBox(width: _miniRow, height: _miniRow),
                            ),
                          ),
                        ),
                    ]);
                  },
                );
              }),
            ),
            if (hasAction) ...[
              const SizedBox(width: kOrbGap),
              Semantics(
                button: true,
                label: searching ? 'إغلاق البحث' : widget.actionLabel,
                child: ExcludeSemantics(
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      searching ? widget.onSearchClose?.call() : widget.onAction?.call();
                    },
                    child: SizedBox(
                      width: _orb,
                      height: _orb,
                      child: AnimatedBuilder(
                        animation: _k,
                        builder: (context, child) {
                          final d = ui.lerpDouble(_orb, _miniRow, _k.value)!;
                          return Center(child: SizedBox(width: d, height: d, child: child));
                        },
                        child: glassBox(
                        circle: true,
                        glow: true,
                        child: Center(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 260),
                            transitionBuilder: (ch, a) => RotationTransition(turns: Tween(begin: .25, end: 0.0).animate(a), child: FadeTransition(opacity: a, child: ch)),
                            child: searching
                                ? Icon(Icons.close_rounded, key: const ValueKey('x'), color: c.accent, size: 25)
                                : KeyedSubtree(key: const ValueKey('s'), child: IconTheme(data: IconThemeData(color: c.accent, size: 25), child: widget.actionIcon!)),
                          ),
                        ),
                      ),
                      ),
                    ),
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

/// حدود كبسولة التبويبات أفقيًا (يمين الشاشة في العربي) حسب درجة اللمّ [k] (٠ مفتوح … ١ متلم)؛ الثلج بيستخدمها عشان يعرف فين السند.
(double, double) dockTabsSpan(double width, double k) {
  final full = width - 2 * kDockInset - (_orb + kOrbGap);
  final w = full + (_miniRow - full) * k;
  return (width - kDockInset - w, width - kDockInset);
}

/// ارتفاع صف الشريط وقطر الزرار الزجاجي، والمسافة بينهم (الثلج بيحتاجهم عشان يظبط مكانه).
const _orb = 64.0;
const _miniRow = 56.0; // قطر الدوائر وهي متلمّة (Opentune MINI_ROW)
const kOrbGap = 10.0;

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
const kDockLift = 0.0;

class _TabCell extends StatelessWidget {
  const _TabCell({required this.tab, required this.weight, this.fold = 0});

  /// 0..1: درجة اللمّ؛ بيخفّي التبويبات التانية وبيشيل الاسم وينزل الأيقونة.
  final double fold;
  final NavTab tab;

  /// 0..1: قد إيه الإبهام الزجاجي فوق التبويب ده (بيتغير تدريجيًا مع الحركة).
  final double weight;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final w = weight;
    final on = Color.lerp(c.textFaint, c.isDark ? Colors.white : c.accent, w)!;
    final f = fold;
    return Opacity(
      opacity: (w + (1 - w) * (1 - f * 1.6)).clamp(0.0, 1.0),
      child: Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Transform.translate(
          offset: Offset(0, 7 * f * w),
          child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
          Transform.scale(
            scale: 1 + .1 * w,
            child: IconTheme(data: IconThemeData(color: on, size: 23), child: tab.icon),
          ),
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
        ),
        const SizedBox(height: 2),
        Opacity(
          opacity: (1 - f * 2.5).clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, 6 * f),
            child: Text(
              tab.label,
              maxLines: 1,
              style: TextStyle(fontSize: 10.5, height: 1.1, fontWeight: w > .5 ? FontWeight.w800 : FontWeight.w500, color: Color.lerp(c.textFaint, c.text, w)),
            ),
          ),
        ),
      ]),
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
      this.controller,
      this.autofocus = false});
  final bool autofocus;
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
        autofocus: autofocus,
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

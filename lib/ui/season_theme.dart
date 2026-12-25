import 'package:flutter/material.dart';

import '../core/season.dart';
import 'theme.dart';

/// «شكل الموسم»: درجات لونية خفيفة بتتغير مع الفترة الكنسية. اختيار تصميم مش قاعدة طقسية.
enum SeasonLook {
  ordinary('أيام السنة'),
  nativity('صوم الميلاد'),
  lent('الصوم الكبير'),
  resurrection('القيامة');

  const SeasonLook(this.label);
  final String label;

  /// لونا الورق الجديد في شجرة القراءة.
  (Color, Color) get leaves => switch (this) {
        SeasonLook.ordinary => (const Color(0xFF5E9E4D), const Color(0xFF8CC063)),
        SeasonLook.nativity => (const Color(0xFF6FA8A0), const Color(0xFFA9D6CE)),
        SeasonLook.lent => (const Color(0xFF7C8F63), const Color(0xFFA9B28A)),
        SeasonLook.resurrection => (const Color(0xFF6DBB5A), const Color(0xFFF2C84B)),
      };

  /// تدرّج الخلفية خلف المحتوى (فوق الأسطح).
  List<Color> sky(bool dark) => switch (this) {
        SeasonLook.ordinary => [Colors.transparent, Colors.transparent],
        SeasonLook.nativity => dark ? const [Color(0xFF0E1A33), Color(0x00000000)] : const [Color(0xFFDCE8F5), Color(0x00FFFFFF)],
        SeasonLook.lent => dark ? const [Color(0xFF241B2E), Color(0x00000000)] : const [Color(0xFFE7DEEA), Color(0x00FFFFFF)],
        SeasonLook.resurrection => dark ? const [Color(0xFF3A2D10), Color(0x00000000)] : const [Color(0xFFFFF1C9), Color(0x00FFFFFF)],
      };
}

/// نفس ألوان التطبيق بس بلمسة الموسم على التمييز (accent) والكروت.
AppColors seasonal(AppColors base, SeasonLook look) {
  final (accentLight, accentDark, tintCard) = switch (look) {
    SeasonLook.ordinary => (null, null, null),
    SeasonLook.nativity => (const Color(0xFF1F4E8C), const Color(0xFFE8C468), const Color(0xFF8FB4E0)),
    SeasonLook.lent => (const Color(0xFF6B3FA0), const Color(0xFFC3A6E8), const Color(0xFF9A82B5)),
    SeasonLook.resurrection => (const Color(0xFFB07A00), const Color(0xFFFFD36B), const Color(0xFFF0C040)),
  };
  if (accentLight == null) return base;
  final accent = base.isDark ? accentDark! : accentLight;
  return AppColors(
    isDark: base.isDark,
    surface: base.surface,
    card: Color.lerp(base.card, tintCard, .08)!,
    navBar: base.navBar,
    hairline: Color.lerp(base.hairline, accent, .25)!,
    text: base.text,
    textSoft: base.textSoft,
    textFaint: base.textFaint,
    accent: accent,
    onAccent: base.onAccent,
    fast: base.fast,
    saint: base.saint,
    chip: base.chip,
    uiFont: base.uiFont,
    headingFont: base.headingFont,
  );
}

/// الموسم الحالي (تلقائي): صوم الميلاد وأيام العيد، الصوم الكبير والبصخة، والقيامة لحد العنصرة (٥٠ يوم).
SeasonLook seasonLookOn(DateTime date) {
  final lent = LentSeason.of(date);
  if (lent.inLent) return SeasonLook.lent;
  if (lent.offset >= 0 && lent.offset <= 49) return SeasonLook.resurrection;
  if (NativitySeason.of(date).active) return SeasonLook.nativity;
  return SeasonLook.ordinary;
}

/// ألوان اليوم: لو المستخدم اختار لون تظليل خاص (فاتح)، بنسيب لونه وناخد بس لمسة الكروت.
AppColors seasonalFor(AppColors base, DateTime date, {bool customAccent = false}) {
  final look = seasonLookOn(date);
  final out = seasonal(base, look);
  if (!customAccent || identical(out, base)) return out;
  return AppColors(
    isDark: out.isDark, surface: out.surface, card: out.card, navBar: out.navBar, hairline: base.hairline,
    text: out.text, textSoft: out.textSoft, textFaint: out.textFaint, accent: base.accent, onAccent: base.onAccent,
    fast: out.fast, saint: out.saint, chip: out.chip, uiFont: out.uiFont, headingFont: out.headingFont,
  );
}

/// تدرّج السما خلف المحتوى؛ بيظهر من فوق ويتلاشى (من غير ما يمسك لمسات).
class SeasonSky extends StatelessWidget {
  const SeasonSky({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final look = seasonLookOn(DateTime.now());
    if (look == SeasonLook.ordinary) return const SizedBox.shrink();
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.center, colors: look.sky(c.isDark))),
        child: const SizedBox.expand(),
      ),
    );
  }
}

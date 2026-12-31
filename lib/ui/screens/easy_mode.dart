import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/bible.dart';
import '../glass.dart';
import '../theme.dart';

/// «وضع الراحة»: أزرار كبيرة جدًا وخط كبير ولمس واسع، لأهم خمس حاجات (آية اليوم، إنجيل اليوم، الأجبية، التسبحة، الراديو).
/// مصمم للكبار وللاستخدام السريع. (مفيش أوامر صوتية: التعرّف على العربي محتاج خدمة إضافية ولسه ما اتجرّبش.)
class EasyScreen extends StatelessWidget {
  const EasyScreen({super.key, required this.onExit, required this.onReadings, required this.onPrayers, required this.onTasbeha, required this.onRadio, required this.onVerse, this.verse});
  final VoidCallback onExit, onReadings, onPrayers, onTasbeha, onRadio;
  final ValueChanged<VerseRef> onVerse;

  /// للمعاينة والاختبار: آية جاهزة بدل التحميل.
  final DailyVerse? verse;

  Widget _tile(BuildContext context, IconData icon, String title, String sub, VoidCallback onTap, {bool accent = false}) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: accent ? c.accent : c.card,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () {
            HapticFeedback.mediumImpact();
            onTap();
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 104),
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), border: Border.all(color: accent ? Colors.transparent : c.hairline, width: 1.4)),
            child: Row(children: [
              Icon(icon, size: 46, color: accent ? Colors.white : c.accent),
              const SizedBox(width: 18),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(title, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: accent ? Colors.white : c.text)),
                  const SizedBox(height: 2),
                  Text(sub, style: TextStyle(fontSize: 17, color: accent ? Colors.white70 : c.textSoft)),
                ]),
              ),
              Icon(Icons.chevron_left_rounded, size: 34, color: accent ? Colors.white70 : c.textFaint),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final pad = MediaQuery.paddingOf(context);
    return ListView(
      padding: EdgeInsets.fromLTRB(18, pad.top, 18, pad.bottom + 40),
      children: [
        // رأس خاص: العنوان يمين وزرار «الرئيسية» شمال على نفس الخط (من غير ترس الإعدادات العايم)
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 18),
          child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('وضع الراحة', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, height: 1.2, color: c.text)),
                Text('أزرار كبيرة وواضحة', style: TextStyle(fontSize: 15, color: c.textFaint)),
              ]),
            ),
            const SizedBox(width: 12),
            _ExitPill(onTap: onExit),
          ]),
        ),
        FutureBuilder<DailyVerse>(
          future: verse != null ? Future.value(verse) : BibleRepository.instance.dailyVerse(DateTime.now()),
          builder: (context, snap) {
            final v = snap.data;
            if (v == null) return const SizedBox(height: 40);
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: GestureDetector(
                onTap: () => onVerse(v.ref),
                child: GlassPanel(
                  radius: 24,
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('آية النهاردة', style: TextStyle(fontSize: 16, color: c.textFaint)),
                    const SizedBox(height: 6),
                    Text(v.text, style: context.scripture(size: 28).copyWith(height: 1.75)),
                    const SizedBox(height: 8),
                    Text(v.ref.label, style: TextStyle(fontSize: 19, color: c.accent, fontWeight: FontWeight.w700)),
                  ]),
                ),
              ),
            );
          },
        ),
        _tile(context, Icons.menu_book_rounded, 'قراءات اليوم', 'الإنجيل والبولس والكاثوليكون', onReadings, accent: true),
        _tile(context, Icons.access_time_rounded, 'الأجبية', 'صلوات السواعي', onPrayers),
        _tile(context, Icons.nightlight_round, 'التسبحة', 'تسبحة نصف الليل', onTasbeha),
        _tile(context, Icons.headphones_rounded, 'الراديو', 'استمع للعظات والألحان', onRadio),
        const SizedBox(height: 8),
        _ExitButton(onTap: onExit),
      ],
    );
  }
}

/// زرار «الرئيسية» الصغير في الرأس: بيقفل وضع الراحة ويرجّعك للرئيسية فورًا.
class _ExitPill extends StatelessWidget {
  const _ExitPill({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: 'خروج من وضع الراحة والرجوع للرئيسية',
      child: GestureDetector(
        onTap: () {
          HapticFeedback.mediumImpact();
          onTap();
        },
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(24)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.home_rounded, size: 22, color: c.onAccent),
            const SizedBox(width: 6),
            Text('الرئيسية', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: c.onAccent)),
          ]),
        ),
      ),
    );
  }
}

/// زرار كبير في آخر الشاشة: خروج من وضع الراحة (بيطفيه ويرجّعك للرئيسية).
class _ExitButton extends StatelessWidget {
  const _ExitButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: 'إيقاف وضع الراحة والرجوع للرئيسية',
      child: GestureDetector(
        onTap: () {
          HapticFeedback.mediumImpact();
          onTap();
        },
        child: Container(
          height: 72,
          alignment: Alignment.center,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), border: Border.all(color: c.accent, width: 2)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.power_settings_new_rounded, size: 30, color: c.accent),
            const SizedBox(width: 12),
            Text('إيقاف وضع الراحة', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: c.accent)),
          ]),
        ),
      ),
    );
  }
}

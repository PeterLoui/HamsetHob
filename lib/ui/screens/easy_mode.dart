import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/bible.dart';
import '../glass.dart';
import '../theme.dart';

/// «وضع الراحة»: أزرار كبيرة جدًا وخط كبير ولمس واسع، لأهم خمس حاجات (آية اليوم، إنجيل اليوم، الأجبية، التسبحة، الراديو).
/// مصمم للكبار وللاستخدام السريع. (مفيش أوامر صوتية: التعرّف على العربي محتاج خدمة إضافية ولسه ما اتجرّبش.)
class EasyScreen extends StatelessWidget {
  const EasyScreen({super.key, required this.onBack, required this.onReadings, required this.onPrayers, required this.onTasbeha, required this.onRadio, required this.onVerse, this.verse});
  final VoidCallback onBack, onReadings, onPrayers, onTasbeha, onRadio;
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
        ScreenHeader('وضع الراحة', subtitle: 'أزرار كبيرة وواضحة', onBack: onBack),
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
      ],
    );
  }
}

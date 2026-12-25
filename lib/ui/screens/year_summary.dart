import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/coptic.dart';
import '../../data/bible.dart';
import '../../data/journal.dart';
import '../../data/store.dart';
import '../glass.dart';
import '../living_tree.dart';
import '../season_theme.dart';
import '../theme.dart';

String yearSummaryText(YearStats s) {
  final b = StringBuffer('سنتي مع الكتاب ${ar(s.year)} 📖\n');
  b.writeln('• قرأت ${ar(s.chapters)} إصحاح في ${ar(s.days)} يوم');
  if (s.longestStreak > 1) b.writeln('• أطول سلسلة أيام متتالية: ${ar(s.longestStreak)}');
  if (s.topBook != null) b.writeln('• أكتر سفر رجعتله: ${books[s.topBook! - 1].name}');
  if (s.journal > 0) b.writeln('• كتبت ${ar(s.journal)} تأمل');
  b.write('— همسة حب');
  return b.toString();
}

/// سنتك مع الكتاب: ملخص من سجل قراءتك ويومياتك، على جهازك بس.
class YearSummaryScreen extends StatelessWidget {
  const YearSummaryScreen({super.key, required this.onBack, this.year});
  final VoidCallback onBack;
  final int? year;

  Widget _stat(BuildContext context, String big, String label) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: c.hairline)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(big, style: context.heading(size: 32, color: c.accent)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 13, color: c.textSoft)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final pad = MediaQuery.paddingOf(context);
    final y = year ?? DateTime.now().year;
    final s = ReadingLog.instance.stats(y, journal: Journal.instance.countIn(y));
    final empty = s.chapters == 0 && s.journal == 0;
    return ListView(
      padding: EdgeInsets.fromLTRB(24, pad.top, 24, pad.bottom + 110),
      children: [
        ScreenHeader('سنتك مع الكتاب', subtitle: ar(y), onBack: onBack),
        if (empty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Text('الملخص بيتبني من قراءتك ويومياتك من دلوقتي. افتح أي إصحاح واكتب تأملك وارجع تشوفه هنا.', textAlign: TextAlign.center, style: TextStyle(fontSize: 14, height: 1.7, color: c.textFaint)),
          )
        else ...[
          // الشجرة الحية: كل يوم قريت فيه بيزوّد ورق، والغياب بيصفّر الورق القديم بس (من غير لوم)
          GlassPanel(
            radius: 22,
            padding: const EdgeInsets.fromLTRB(8, 14, 8, 6),
            child: Column(children: [
              LivingTree(days: {for (final e in ReadingLog.instance.days.entries) e.key: e.value.length}, height: 270, fresh: seasonLookOn(DateTime.now()).leaves),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                child: Text('كل يوم بتقرأ فيه بيزوّد ورق على شجرتك. لو غبت، الورق القديم بس بيصفرّ بهدوء.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, height: 1.6, color: c.textFaint)),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.35,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              _stat(context, ar(s.chapters), 'إصحاح قريته'),
              _stat(context, ar(s.days), 'يوم فتحت فيه الكتاب'),
              _stat(context, ar(s.longestStreak), 'أطول سلسلة أيام'),
              _stat(context, ar(s.journal), 'تأمل كتبته'),
            ],
          ),
          if (s.topBook != null) ...[
            const SizedBox(height: 12),
            GlassPanel(
              radius: 16,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Row(children: [
                Icon(Icons.menu_book_outlined, color: c.navGlow, size: 26),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('أكتر سفر رجعتله', style: TextStyle(fontSize: 12, color: c.textFaint)),
                    Text(books[s.topBook! - 1].name, style: context.heading(size: 22)),
                    Text('${ar(s.topBookChapters)} إصحاح مختلف', style: TextStyle(fontSize: 12, color: c.textSoft)),
                  ]),
                ),
              ]),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => SharePlus.instance.share(ShareParams(text: yearSummaryText(s))),
            icon: const Icon(Icons.ios_share, size: 18),
            label: const Text('شارك ملخصك'),
          ),
        ],
      ],
    );
  }
}

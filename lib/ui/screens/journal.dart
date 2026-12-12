import 'package:flutter/material.dart';

import '../../core/coptic.dart';
import '../../data/bible.dart';
import '../../data/journal.dart';
import '../glass.dart';
import '../theme.dart';

String journalDate(DateTime d) => '${ar(d.day)} ${gregorianMonths[d.month - 1]} ${ar(d.year)}';

/// محرر التأمل (ورقة من تحت): جديد، أو تعديل، أو مربوط بآية.
Future<void> showJournalEditor(BuildContext context, {JournalEntry? entry, VerseRef? ref, String? verse}) async {
  final c = context.colors;
  final text = TextEditingController(text: entry?.text ?? '');
  final r = entry?.ref ?? ref;
  final v = entry?.verseText ?? verse;
  final out = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: c.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.viewInsetsOf(ctx).bottom + 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (r != null) ...[
          Text(r.label, style: TextStyle(fontSize: 13, color: c.accent)),
          if (v != null) Padding(padding: const EdgeInsets.only(top: 4, bottom: 10), child: Text('«$v»', maxLines: 3, overflow: TextOverflow.ellipsis, style: ctx.scripture(size: 16))),
        ],
        TextField(
          controller: text,
          autofocus: true,
          minLines: 4,
          maxLines: 9,
          textInputAction: TextInputAction.newline,
          style: TextStyle(fontSize: 16, height: 1.6, color: c.text),
          decoration: InputDecoration(hintText: 'اكتب تأملك أو صلاتك…', hintStyle: TextStyle(color: c.textFaint), border: InputBorder.none),
        ),
        const SizedBox(height: 6),
        FilledButton(onPressed: () => Navigator.pop(ctx, text.text), child: const Text('حفظ')),
      ]),
    ),
  );
  if (out == null) return;
  if (entry == null) {
    Journal.instance.add(out, ref: r, verseText: v);
  } else {
    Journal.instance.update(entry, out);
  }
}


/// يومياتي: تأملات مكتوبة بخط إيدك، بتتحفظ على الجهاز بس.
class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key, required this.onBack, this.onOpenRef, this.startRef, this.startText});
  final VoidCallback onBack;
  final ValueChanged<VerseRef>? onOpenRef;

  /// لو جاي من آية: بيفتح محرر جديد مربوط بيها.
  final VerseRef? startRef;
  final String? startText;

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.startRef != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _edit(ref: widget.startRef, verse: widget.startText);
      });
    }
  }

  Future<void> _edit({JournalEntry? entry, VerseRef? ref, String? verse}) => showJournalEditor(context, entry: entry, ref: ref, verse: verse);

  Future<void> _confirmDelete(JournalEntry e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف التأمل؟'),
        content: const Text('مش هتقدر ترجّعه.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف')),
        ],
      ),
    );
    if (ok == true) Journal.instance.remove(e);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final pad = MediaQuery.paddingOf(context);
    return ListenableBuilder(
      listenable: Journal.instance,
      builder: (context, _) {
        final items = Journal.instance.items;
        return ListView(
          padding: EdgeInsets.fromLTRB(24, pad.top, 24, pad.bottom + 110),
          children: [
            ScreenHeader('يومياتي', subtitle: items.isEmpty ? 'تأملاتك، على جهازك بس' : '${ar(items.length)} تأمل · على جهازك بس', onBack: widget.onBack),
            GlassPanel(
              radius: 16,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              onTap: () => _edit(),
              child: Row(children: [
                Icon(Icons.edit_outlined, color: c.navGlow, size: 22),
                const SizedBox(width: 12),
                Expanded(child: Text('اكتب تأمل جديد', style: TextStyle(fontSize: 16, color: c.text))),
                Icon(Icons.add, color: c.textFaint),
              ]),
            ),
            const SizedBox(height: 12),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Text('لسه مفيش تأملات. اضغط «اكتب تأمل جديد»، أو اكتب من أي آية بزرار القلم.', textAlign: TextAlign.center, style: TextStyle(fontSize: 14, height: 1.6, color: c.textFaint)),
              ),
            for (final e in items)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.hairline)),
                child: InkWell(
                  onTap: () => _edit(entry: e),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      Expanded(child: Text(journalDate(e.at), style: TextStyle(fontSize: 12, color: c.textFaint))),
                      IconButton(visualDensity: VisualDensity.compact, icon: Icon(Icons.delete_outline, size: 19, color: c.textFaint), tooltip: 'حذف', onPressed: () => _confirmDelete(e)),
                    ]),
                    if (e.ref != null)
                      GestureDetector(
                        onTap: widget.onOpenRef == null ? null : () => widget.onOpenRef!(e.ref!),
                        child: Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(e.ref!.label, style: TextStyle(fontSize: 13, color: c.accent))),
                      ),
                    if (e.verseText != null) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('«${e.verseText}»', maxLines: 2, overflow: TextOverflow.ellipsis, style: context.scripture(size: 15))),
                    Text(e.text, style: TextStyle(fontSize: 15, height: 1.6, color: c.text)),
                  ]),
                ),
              ),
          ],
        );
      },
    );
  }
}

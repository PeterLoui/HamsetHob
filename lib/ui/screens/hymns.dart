import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/coptic.dart';
import '../../data/hymn_favorites.dart';
import '../../data/net.dart' show normalizeArabic;
import '../../data/tasbeha.dart';
import '../glass.dart';
import 'alhan.dart';
import 'fasts.dart';
import '../theme.dart';

/// موعد قادم يظهر في «قادم»: اسمه، وتاريخه، والمكان اللي يفتحه.
class UpcomingOccasion {
  const UpcomingOccasion(this.title, this.date, this.bookId, this.lib);
  final String title;
  final DateTime date;
  final String bookId;

  /// 'tasbeha' أو 'hymns': المكتبة اللي فيها الكتاب.
  final String lib;
}

/// أقرب المناسبات الجاية بعد [now] (الأقرب أول): كيهك، الميلاد، الصوم الكبير، أسبوع الآلام، القيامة.
List<UpcomingOccasion> upcomingOccasions(DateTime now, {int limit = 3}) {
  final today = dateOnly(now);
  final cy = CopticDate.fromGregorian(today).year;
  final out = <UpcomingOccasion>[];
  void add(String title, DateTime d, String book, String lib) {
    if (!dateOnly(d).isBefore(today)) out.add(UpcomingOccasion(title, dateOnly(d), book, lib));
  }

  for (final y in [cy, cy + 1]) {
    add('كيهك', CopticDate(y, 4, 1).toGregorian(), 'kiahk', 'tasbeha');
    add('الميلاد', CopticDate(y, 4, 29).toGregorian(), 'feasts', 'hymns');
  }
  for (final y in [today.year, today.year + 1]) {
    final easter = copticEaster(y);
    add('الصوم الكبير', easter.subtract(const Duration(days: 55)), 'lent', 'hymns');
    add('أسبوع الآلام', easter.subtract(const Duration(days: 7)), 'lent', 'hymns');
    add('القيامة', easter, 'feasts', 'hymns');
  }
  out.sort((a, b) => a.date.compareTo(b.date));
  // نفس المناسبة مرة واحدة (أقرب موعد ليها)
  final seen = <String>{};
  return [for (final o in out) if (seen.add(o.title)) o].take(limit).toList();
}

String upcomingLabel(DateTime now, DateTime d) {
  final n = dateOnly(d).difference(dateOnly(now)).inDays;
  if (n <= 0) return 'النهارده';
  if (n == 1) return 'بكره';
  return 'بعد ${ar(n)} يوم';
}

const _palette = [
  Color(0xFF2F5D8A),
  Color(0xFF8A2F3A),
  Color(0xFF4F6B2F),
  Color(0xFF6B3F8A),
  Color(0xFFB0722B),
  Color(0xFF2F7A78),
  Color(0xFF8A5A2F),
];

/// الرئيسية بتاعة «ألحان»: النهارده، قادم، المكتبة (كروت ملوّنة)، ألحاني، آخر ما قرأت، وبحث في المكتبتين.
class HymnsHomeScreen extends StatefulWidget {
  const HymnsHomeScreen({super.key, required this.onBack, required this.onOpenBook, required this.onRead, this.now});
  final VoidCallback onBack;
  final ValueChanged<TasbehaBook> onOpenBook;
  final void Function(TasbehaBook book, TasbehaDay day, int index) onRead;

  /// للاختبار.
  final DateTime? now;

  @override
  State<HymnsHomeScreen> createState() => _HymnsHomeScreenState();
}

class _HymnsData {
  _HymnsData(this.tasbeha, this.hymns, this.favs, this.last, this.lastTasbeha);
  final TasbehaLibrary tasbeha, hymns;
  final HymnFavorites favs;
  final TasbehaPosition? last, lastTasbeha;
}

class _HymnsHomeScreenState extends State<HymnsHomeScreen> {
  late final Future<_HymnsData> _data = () async {
    final r = await Future.wait([
      TasbehaRepository.instance.load(),
      TasbehaRepository.hymns.load(),
      HymnFavorites.load(),
      TasbehaRepository.hymns.last(),
      TasbehaRepository.instance.last(),
    ]);
    return _HymnsData(r[0] as TasbehaLibrary, r[1] as TasbehaLibrary, r[2] as HymnFavorites, r[3] as TasbehaPosition?, r[4] as TasbehaPosition?);
  }();
  String _query = '';
  Timer? _debounce;

  DateTime get _now => widget.now ?? DateTime.now();

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Widget _label(String text) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 22, 0, 10),
      child: Text(text, style: context.heading(size: 19, color: c.text)),
    );
  }

  /// بطاقة قسم ملوّنة بعدد الألحان.
  Widget _card({required String title, required String sub, required Color color, required VoidCallback onTap, String? tag}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [Color.lerp(color, Colors.white, .12)!, Color.lerp(color, Colors.black, .22)!]),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .18), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (tag != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: .22), borderRadius: BorderRadius.circular(8)),
              child: Text(tag, style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w600)),
            )
          else
            const SizedBox(height: 18),
          const Spacer(),
          Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white, height: 1.25)),
          const SizedBox(height: 2),
          Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: .82))),
        ]),
      ),
    );
  }

  Widget _grid(List<Widget> cards, {double ratio = 1.35}) => GridView.count(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: ratio,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        children: cards,
      );

  static int _count(TasbehaBook b) => {for (final d in b.days) for (final p in d.pieces) p.id}.length;

  (TasbehaBook, TasbehaDay, int)? _find(TasbehaLibrary lib, String pieceId) {
    for (final b in lib.books) {
      for (final d in b.days) {
        final i = d.pieces.indexWhere((p) => p.id == pieceId);
        if (i >= 0) return (b, d, i);
      }
    }
    return null;
  }

  List<Widget> _search(_HymnsData d) {
    final c = context.colors;
    final words = normalizeArabic(_query);
    final hits = <(TasbehaBook, TasbehaDay, int, String)>[];
    final seen = <String>{};
    for (final lib in [d.hymns, d.tasbeha]) {
      for (final h in lib.search(_query, _now)) {
        if (seen.add(normalizeArabic(h.piece.title))) hits.add((h.book, h.day, h.index, h.piece.title));
      }
    }
    if (hits.isEmpty) {
      return [Padding(padding: const EdgeInsets.symmetric(vertical: 24), child: Text('مافيش لحن فيه «$words»', style: TextStyle(fontSize: 14, color: c.textSoft)))];
    }
    return [
      for (final h in hits)
        InkWell(
          onTap: () => widget.onRead(h.$1, h.$2, h.$3),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(border: Border(top: BorderSide(color: c.hairline))),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(h.$4, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: c.text)),
                  Text('${h.$1.title} · ${h.$2.name}', style: TextStyle(fontSize: 12, color: c.textFaint)),
                ]),
              ),
              Icon(Icons.chevron_left, color: c.textFaint, size: 18),
            ]),
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final pad = MediaQuery.paddingOf(context);
    final now = _now;
    return FutureBuilder<_HymnsData>(
      future: _data,
      builder: (context, snap) {
        final d = snap.data;
        return ListView(
          padding: EdgeInsets.fromLTRB(24, pad.top, 24, pad.bottom + 40),
          children: [
            ScreenHeader('ألحان', subtitle: 'ألحان الكنيسة، وبتتضاف باستمرار', onBack: widget.onBack),
            AppSearchBar(
              placeholder: 'ابحث عن لحن أو كلمة',
              onChanged: (q) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 250), () {
                  if (mounted) setState(() => _query = q.trim());
                });
              },
            ),
            if (d == null)
              const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
            else if (_query.length > 1) ...[
              const SizedBox(height: 12),
              ..._search(d),
            ] else ...[
              _label('النهارده'),
              Builder(builder: (context) {
                final (book, day) = d.tasbeha.tonight(now);
                return GlassPanel(
                  radius: 16,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  onTap: () => widget.onRead(book, day, 0),
                  child: Row(children: [
                    Icon(Icons.nightlight_outlined, color: c.navGlow, size: 26),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('تسبحة نصف الليل', style: TextStyle(fontSize: 12, color: c.textFaint)),
                        Text(day.name, style: context.heading(size: 19)),
                        Text('${book.title} · ${ar(day.pieces.length)} لحن', style: TextStyle(fontSize: 12, color: c.textSoft)),
                      ]),
                    ),
                    Text('ابدأ', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.text)),
                    Icon(Icons.chevron_left, color: c.text, size: 20),
                  ]),
                );
              }),
              _label('قادم'),
              _grid([
                for (final (i, o) in upcomingOccasions(now).indexed)
                  _card(
                    title: o.title,
                    sub: o.lib == 'tasbeha' ? 'التسبحة الكيهكية' : 'ألحان ${o.title}',
                    color: _palette[(i * 2 + 1) % _palette.length],
                    tag: upcomingLabel(now, o.date),
                    onTap: () {
                      final lib = o.lib == 'tasbeha' ? d.tasbeha : d.hymns;
                      final b = lib.book(o.bookId);
                      if (b != null) widget.onOpenBook(b);
                    },
                  ),
              ], ratio: 1.15),
              _label('مكتبة الألحان بالصوت'),
              GlassPanel(
                radius: 16,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AlhanScreen())),
                child: Row(children: [
                  Icon(Icons.headphones, color: c.navGlow, size: 26),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('ألحان بالصوت والنص والحزات', style: context.heading(size: 18)),
                      Text('ألحان قبطية وعربية · من copticalhan.com', style: TextStyle(fontSize: 12, color: c.textSoft)),
                    ]),
                  ),
                  Icon(Icons.chevron_left, color: c.text, size: 20),
                ]),
              ),
              const SizedBox(height: 10),
              GlassPanel(
                radius: 16,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FastsScreen())),
                child: Row(children: [
                  Icon(Icons.auto_stories_outlined, color: c.navGlow, size: 26),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('ألحان الأصوام', style: context.heading(size: 18)),
                      Text('نص قبطي وعربي وتسجيلات · من tasbeha.org', style: TextStyle(fontSize: 12, color: c.textSoft)),
                    ]),
                  ),
                  Icon(Icons.chevron_left, color: c.text, size: 20),
                ]),
              ),
              _label('المكتبة'),
              _grid([
                for (final (i, b) in d.hymns.books.indexed)
                  _card(
                    title: b.title,
                    sub: b.days.isEmpty ? 'قريباً' : '${ar(_count(b))} لحن',
                    color: _palette[i % _palette.length],
                    onTap: () => widget.onOpenBook(b),
                  ),
                for (final (i, b) in d.tasbeha.books.indexed)
                  _card(
                    title: b.title,
                    sub: 'التسبحة · ${ar(_count(b))} لحن',
                    color: _palette[(i + 4) % _palette.length],
                    onTap: () => widget.onOpenBook(b),
                  ),
              ]),
              ListenableBuilder(
                listenable: d.favs,
                builder: (context, _) {
                  final items = <(TasbehaBook, TasbehaDay, int, TasbehaPiece)>[];
                  for (final k in d.favs.keys) {
                    final parts = k.split('|');
                    if (parts.length != 2) continue;
                    final lib = parts[0] == 'hymns' ? d.hymns : d.tasbeha;
                    final f = _find(lib, parts[1]);
                    if (f != null) items.add((f.$1, f.$2, f.$3, f.$2.pieces[f.$3]));
                  }
                  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _label('ألحاني'),
                    if (items.isEmpty)
                      Text('اضغط ⭐ في شاشة القراءة وهتلاقي هنا ألحانك المفضلة', style: TextStyle(fontSize: 13, color: c.textFaint))
                    else
                      for (final it in items.take(8)) _row(it.$4.title, '${it.$1.title} · ${it.$2.name}', () => widget.onRead(it.$1, it.$2, it.$3)),
                  ]);
                },
              ),
              if (d.last != null || d.lastTasbeha != null) ...[
                _label('آخر ما قرأت'),
                for (final p in [d.last, d.lastTasbeha].whereType<TasbehaPosition>().take(2))
                  _row(p.day.pieces[p.index].title, '${p.book.title} · ${p.day.name}', () => widget.onRead(p.book, p.day, p.index)),
              ],
              const SizedBox(height: 16),
              Text(d.hymns.source, style: TextStyle(fontSize: 11, color: c.textFaint)),
            ],
          ],
        );
      },
    );
  }

  Widget _row(String title, String sub, VoidCallback onTap) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(border: Border(top: BorderSide(color: c.hairline))),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: c.text)),
              Text(sub, style: TextStyle(fontSize: 12, color: c.textFaint)),
            ]),
          ),
          Icon(Icons.chevron_left, color: c.textFaint, size: 18),
        ]),
      ),
    );
  }
}

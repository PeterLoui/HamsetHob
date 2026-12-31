import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/coptic.dart' show ar;
import '../../data/store.dart';
import '../../data/tasbeha.dart';
import '../../data/tasbeha_habits.dart';
import '../../native/native_bridge.dart';
import '../coptic_box.dart';
import '../glass.dart';
import '../search_highlight.dart';
import '../theme.dart';
import 'tasbeha_order.dart';

EdgeInsets _pagePadding(BuildContext context) {
  final pad = MediaQuery.paddingOf(context);
  return EdgeInsets.fromLTRB(24, pad.top, 24, pad.bottom + 32);
}

class _Row extends StatelessWidget {
  const _Row({required this.title, this.subtitle, required this.onTap, this.leading, this.badge});
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final Widget? leading;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(border: Border(top: BorderSide(color: c.hairline))),
        child: Row(children: [
          if (leading != null) ...[leading!, const SizedBox(width: 12)],
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: c.text)),
              if (subtitle != null) Text(subtitle!, style: TextStyle(fontSize: 12, color: c.textFaint)),
            ]),
          ),
          if (badge != null) ...[
            Text(badge!, style: TextStyle(fontSize: 12, color: c.accent)),
            const SizedBox(width: 8),
          ],
          Icon(Icons.chevron_left, color: c.textFaint, size: 18),
        ]),
      ),
    );
  }
}

Widget _groupLabel(BuildContext context, String text) => Padding(
      padding: const EdgeInsets.fromLTRB(0, 20, 0, 6),
      child: Text(text, style: TextStyle(fontSize: 13, color: context.colors.textFaint)),
    );

Widget _loading() => const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()));

/// صفحة «الألحان»: تسبحة الليلة (أو المناسبة)، وآخر مكان، وتحتهم الكتب مصنّفة بشارات (التسبحة، الأعياد والأصوام، رفع البخور).
class TasbehaScreen extends StatefulWidget {
  const TasbehaScreen({super.key, required this.onBack, required this.onOpenBook, required this.onRead});
  final VoidCallback onBack;

  /// true = شاشة «ألحان» (مكتبة الألحان الكنسية) بدل التسبحة.
  final ValueChanged<TasbehaBook> onOpenBook;
  final void Function(TasbehaBook book, TasbehaDay day, int index) onRead;

  @override
  State<TasbehaScreen> createState() => _TasbehaScreenState();
}

class _TasbehaScreenState extends State<TasbehaScreen> {
  late final _repo = TasbehaRepository.instance;
  late final _library = _repo.load();
  late final _last = _repo.last();
  String _query = '';
  int _group = 0; // ٠ الكل، ١ التسبحة، ٢ الأعياد والأصوام، ٣ رفع البخور والقداس
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  /// تصنيف الكتاب لشارات الصفحة.
  static int _bookGroup(TasbehaBook b) => switch (b.id) {
        'annual' || 'kiahk' => 1,
        'raising-of-incense' || 'liturgy-chants' => 3,
        _ => 2,
      };

  /// نتايج البحث مكان القائمة طول ما فيه كلمة مكتوبة.
  List<Widget> _results(TasbehaLibrary lib) {
    final c = context.colors;
    final hits = lib.search(_query, DateTime.now());
    if (hits.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Text('مافيش لحن فيه «$_query»', style: TextStyle(fontSize: 14, color: c.textSoft)),
        ),
      ];
    }
    return [
      _groupLabel(context, hits.length == 60 ? 'أول ٦٠ نتيجة' : '${ar(hits.length)} نتيجة'),
      for (final h in hits)
        _Row(
          title: h.piece.title,
          subtitle: [
            '${h.book.title} · ${h.day.name} · ${h.day.sectionOf(h.index)}',
            if (h.snippet.isNotEmpty) h.snippet.length > 90 ? '${h.snippet.substring(0, 90)}…' : h.snippet,
          ].join('\n'),
          onTap: () => widget.onRead(h.book, h.day, h.index),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return FutureBuilder<TasbehaLibrary>(
      future: _library,
      builder: (context, snap) {
        final lib = snap.data;
        return ListView(
          padding: _pagePadding(context),
          children: [
            ScreenHeader('الألحان', subtitle: 'التسبحة والأعياد ورفع البخور', onBack: widget.onBack),
            AppSearchBar(
              placeholder: 'ابحث عن لحن أو كلمة',
              onChanged: (q) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 250), () {
                  if (mounted) setState(() => _query = q.trim());
                });
              },
            ),
            const SizedBox(height: 12),
            if (lib == null)
              _loading()
            else if (_query.length > 1)
              ..._results(lib)
            else ...[
              Builder(builder: (context) {
                final occ = lib.occasion(DateTime.now());
                final (book, day) = occ == null ? lib.tonight(DateTime.now()) : (occ.book, occ.day);
                return GlassPanel(
                  radius: 14,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  onTap: () => widget.onRead(book, day, 0),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(occ == null ? 'تسبحة الليلة' : 'بمناسبة ${occ.title}', style: TextStyle(fontSize: 12, color: c.textFaint)),
                        const SizedBox(height: 2),
                        Text(day.name, style: context.heading(size: 20)),
                        Text('${book.title} · ${day.subtitle}', style: TextStyle(fontSize: 12, color: c.textSoft)),
                      ]),
                    ),
                    Text('ابدأ', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: c.text)),
                    Icon(Icons.chevron_left, color: c.text, size: 20),
                  ]),
                );
              }),
              FutureBuilder<TasbehaPosition?>(
                future: _last,
                builder: (context, s) {
                  final p = s.data;
                  if (p == null) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: _Row(
                      title: 'كمّل من حيث وقفت',
                      subtitle: '${p.day.name} · ${p.day.pieces[p.index].title}',
                      onTap: () => widget.onRead(p.book, p.day, p.index),
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 40,
                child: ListView(scrollDirection: Axis.horizontal, children: [
                  for (final (i, label) in const ['الكل', 'التسبحة', 'الأعياد والأصوام', 'رفع البخور والقداس'].indexed) ...[
                    if (i > 0) const SizedBox(width: 8),
                    AppChip(label: label, selected: _group == i, onTap: () => setState(() => _group = i)),
                  ],
                ]),
              ),
              const SizedBox(height: 6),
              for (final b in lib.books)
                if (_group == 0 || _bookGroup(b) == _group) ...[
                  _Row(
                    title: b.title,
                    subtitle: '${b.subtitle}\n${ar(b.days.length)} ${b.days.length == 1 ? 'قسم' : 'أقسام'} · ${ar(b.days.fold<int>(0, (n, d) => n + d.pieces.length))} لحن',
                    onTap: () => widget.onOpenBook(b),
                  ),
                ],
              const SizedBox(height: 16),
              Text(lib.source, style: TextStyle(fontSize: 11, color: c.textFaint)),
            ],
          ],
        );
      },
    );
  }
}

/// أيام التسبحة (السنوية أو الكيهكية)، ويوم النهارده عليه علامة.
class TasbehaBookScreen extends StatelessWidget {
  const TasbehaBookScreen({super.key, required this.book, required this.onBack, required this.onOpenDay});
  final TasbehaBook book;
  final VoidCallback onBack;
  final ValueChanged<TasbehaDay> onOpenDay;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now().weekday % 7; // الأحد = ٠
    return ListView(
      padding: _pagePadding(context),
      children: [
        ScreenHeader(book.title, subtitle: book.subtitle, onBack: onBack),
        if (book.days.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Text('الألحان دي هتتضاف هنا قريباً', textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: context.colors.textSoft)),
          ),
        for (var i = 0; i < book.days.length; i++)
          _Row(
            title: book.days[i].name,
            subtitle: book.days[i].subtitle,
            badge: book.id == 'annual' && i < 7 && i == today ? 'اليوم' : null,
            onTap: () => onOpenDay(book.days[i]),
          ),
      ],
    );
  }
}

/// فهرس اليوم: الأجزاء بالترتيب، وكل قطعة بتفتح في القارئ.
class TasbehaDayScreen extends StatelessWidget {
  const TasbehaDayScreen({super.key, required this.book, required this.day, required this.onBack, required this.onOpenPiece, this.onOpenOrder});
  final TasbehaBook book;
  final TasbehaDay day;
  final VoidCallback onBack;

  /// بيتبعت له فهرس اللحن بالترتيب الأصلي لليوم (القارئ بيحوّله لترتيبك).
  final ValueChanged<int> onOpenPiece;
  final VoidCallback? onOpenOrder;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListenableBuilder(
      listenable: TasbehaHabits.instance,
      builder: (context, _) {
        final mine = TasbehaHabits.instance.hasOrder(book, day);
        final ordered = TasbehaHabits.instance.piecesOf(book, day);
        int defIndex(TasbehaPiece p) => day.pieces.indexWhere((x) => x.id == p.id);
        final rows = <Widget>[];
        if (mine) {
          // ترتيبك: قايمة واحدة، وتحت كل لحن اسم قسمه الأصلي
          String sectionOf(TasbehaPiece p) => day.sections.firstWhere((s) => s.pieces.any((x) => x.id == p.id), orElse: () => day.sections.first).title;
          for (var i = 0; i < ordered.length; i++) {
            final p = ordered[i];
            rows.add(_Row(
              leading: SizedBox(
                width: 28,
                child: Text(ar(i + 1), style: TextStyle(fontSize: 13, color: c.textFaint, fontFeatures: const [FontFeature.tabularFigures()])),
              ),
              title: p.title,
              subtitle: sectionOf(p),
              onTap: () => onOpenPiece(defIndex(p)),
            ));
          }
        } else {
          var n = 0;
          for (final s in day.sections) {
            rows.add(_groupLabel(context, s.title));
            for (final p in s.pieces) {
              final i = n++;
              rows.add(_Row(
                leading: SizedBox(
                  width: 28,
                  child: Text(ar(i + 1), style: TextStyle(fontSize: 13, color: c.textFaint, fontFeatures: const [FontFeature.tabularFigures()])),
                ),
                title: p.title,
                onTap: () => onOpenPiece(i),
              ));
            }
          }
        }
        return ListView(
          padding: _pagePadding(context),
          children: [
            ScreenHeader(day.name, subtitle: '${book.title} · ${day.subtitle}${mine ? ' · ترتيبي' : ''}', onBack: onBack),
            Wrap(spacing: 8, runSpacing: 8, children: [
              AppChip(label: 'ابدأ من الأول', onTap: () => onOpenPiece(defIndex(ordered.first))),
              if (onOpenOrder != null) AppChip(label: mine ? 'عدّل ترتيبي' : 'رتّب اليوم', onTap: onOpenOrder!),
            ]),
            ...rows,
          ],
        );
      },
    );
  }
}

/// قراءة التسبحة قطعة قطعة: السحب أو الزرارين أو الشريط، والقبطي المعرّب تحت كل ربع لو مفعّل.
/// زرار الفهرس (أو السحب من حافة الشاشة) بيفتح لوح من الجنب فيه كل الأيام والألحان.
/// الشاشة ماتطفيش طول ما القارئ مفتوح، وحجم الخط بيتحفظ.
class TasbehaReaderScreen extends StatefulWidget {
  const TasbehaReaderScreen({super.key, required this.book, required this.day, required this.index, required this.onBack, this.highlight = ''});
  final String highlight;
  final TasbehaBook book;
  final TasbehaDay day;
  final int index;
  final VoidCallback onBack;

  @override
  State<TasbehaReaderScreen> createState() => _TasbehaReaderScreenState();
}

class _TasbehaReaderScreenState extends State<TasbehaReaderScreen> {
  String? _scrub; // اسم اللحن اللي هتوصله وأنت بتسحب الشريط
  Timer? _scrubTimer;
  double _edgeDrag = 0;
  late TasbehaBook _book = widget.book;
  late TasbehaDay _day = widget.day;
  // الألحان بترتيبك (لو رتّبت اليوم). الفهارس الخارجية (الفهرس والبحث والحفظ) دايماً بالترتيب الأصلي، والتحويل جوه هنا بس
  late List<TasbehaPiece> _pieces = TasbehaHabits.instance.piecesOf(_book, _day);
  late int _i = _fromDefault(_day, _pieces, widget.index);
  late PageController _pages = PageController(initialPage: _i);
  DateTime _pageSince = DateTime.now();

  static int _fromDefault(TasbehaDay day, List<TasbehaPiece> ordered, int defaultIndex) {
    if (defaultIndex < 0 || defaultIndex >= day.pieces.length) return 0;
    final i = ordered.indexWhere((p) => p.id == day.pieces[defaultIndex].id);
    return i < 0 ? 0 : i;
  }

  /// فهرس اللحن الحالي بالترتيب الأصلي لليوم (للحفظ والفهرس الجانبي).
  int _defaultIndexOf(int i) {
    final k = _day.pieces.indexWhere((p) => p.id == _pieces[i].id);
    return k < 0 ? i : k;
  }

  /// اسم القسم اللي فيه اللحن (من غير ما يتأثر بترتيبك).
  String _sectionFor(int i) {
    for (final s in _day.sections) {
      if (s.pieces.any((p) => p.id == _pieces[i].id)) return s.title;
    }
    return '';
  }
  late String _hl = widget.highlight;
  void _clearHl() {
    if (_hl.isNotEmpty) setState(() => _hl = '');
  }

  bool _chrome = true;
  // الأماكن اللي كنت فيها قبل ما تنتقل ليوم تاني، عشان زرار «ارجع لمكانك»
  final _history = <(TasbehaBook, TasbehaDay, int)>[];

  @override
  void initState() {
    super.initState();
    TasbehaRepository.forBook(_book).saveLast(_book, _day, _defaultIndexOf(_i));
    NativeBridge.keepScreenOn(true);
  }

  void _setScale(double v) {
    setState(() => AppSettings.instance.readingScale = (v * 20).round() / 20); // خطوات ٥٪
  }

  void _scrubTo(double v) {
    final count = _pieces.length;
    final i = (v * (count - 1)).round();
    _pages.jumpToPage(i);
    _scrubTimer?.cancel();
    setState(() => _scrub = '${_sectionFor(i)} · ${_pieces[i].title}');
    _scrubTimer = Timer(const Duration(milliseconds: 1100), () {
      if (mounted) setState(() => _scrub = null);
    });
  }

  /// خيارات القراءة: حجم الخط والقبطي المعرّب.
  void _openOptions() {
    final c = context.colors;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.surface,
      // في العرض الأفقي الارتفاع قصير: اللوح بياخد لحد الشاشة كلها ويتسحب، والخيارات في عمودين
      isScrollControlled: true,
      useSafeArea: true,
      constraints: BoxConstraints(maxWidth: math.min(MediaQuery.sizeOf(context).width, 720)),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) {
          void change(VoidCallback f) {
            f();
            setSheet(() {});
          }

          final s = AppSettings.instance.readingScale;
          final wide = MediaQuery.sizeOf(context).width > MediaQuery.sizeOf(context).height;
          final fontCol = <Widget>[
            Row(children: [
              Expanded(child: Text('حجم الخط', style: TextStyle(fontSize: 15, color: c.text))),
              AppIconButton(
                icon: Text('أ-', style: TextStyle(fontSize: 15, color: c.text)),
                label: 'تصغير الخط',
                onTap: () => change(() => _setScale(s - .1)),
              ),
              SizedBox(
                width: 56,
                child: Text('${ar((s * 100).round())}٪',
                    textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: c.textSoft)),
              ),
              AppIconButton(
                icon: Text('أ+', style: TextStyle(fontSize: 19, color: c.text)),
                label: 'تكبير الخط',
                onTap: () => change(() => _setScale(s + .1)),
              ),
            ]),
            const SizedBox(height: 4),
            Text('يسري على كل شاشات القراءة في التطبيق', style: TextStyle(fontSize: 12, color: c.textFaint)),
            const SizedBox(height: 10),
            Text('السلام لك يا مريم الحمامة الحسنة', style: context.scripture(size: 19)),
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppChip(label: 'انسخ اللحن الحالي', onTap: () {
                Navigator.of(context).pop();
                _copyCurrent();
              }),
            ),
          ];
          final langCol = <Widget>[
            for (final (label, sub, get, set) in <(String, String, bool Function(), void Function(bool))>[
              ('العربي', 'أول عمود من اليمين', () => AppSettings.instance.tasbehaArabic, (v) => AppSettings.instance.tasbehaArabic = v),
              ('القبطي', 'بالحروف القبطية', () => AppSettings.instance.tasbehaCopt, (v) => AppSettings.instance.tasbehaCopt = v),
              ('القبطي المعرّب', 'بحروف عربية', () => AppSettings.instance.showCoptic, (v) => AppSettings.instance.showCoptic = v),
            ]) ...[
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(label, style: TextStyle(fontSize: 15, color: c.text)),
                    Text(sub, style: TextStyle(fontSize: 12, color: c.textFaint)),
                  ]),
                ),
                AppSwitch(value: get(), label: label, onChanged: (_) => change(() => _toggleLang(get, set))),
              ]),
              const SizedBox(height: 10),
            ],
            Text('الترتيب من اليمين للشمال: عربي، قبطي، قبطي معرّب. لازم لغة واحدة ظاهرة على الأقل.',
                style: TextStyle(fontSize: 12, color: c.textFaint)),
          ];
          return SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(24, wide ? 12 : 20, 24, 16),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('خيارات القراءة', style: context.heading(size: 20)),
                SizedBox(height: wide ? 8 : 16),
                if (wide)
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: fontCol)),
                    const SizedBox(width: 24),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: langCol)),
                  ])
                else ...[...fontCol, const SizedBox(height: 12), ...langCol],
              ]),
            ),
          );
        },
      ),
    );
  }

  /// تبديل لغة، بشرط إن لغة واحدة على الأقل تفضل ظاهرة.
  void _toggleLang(bool Function() get, void Function(bool) set) {
    final a = AppSettings.instance;
    final on = [a.tasbehaArabic, a.tasbehaCopt, a.showCoptic].where((x) => x).length;
    if (get() && on <= 1) return;
    setState(() => set(!get()));
  }

  /// الأسطر مقسّمة لمقاطع: كل ملاحظة طقسية لوحدها، وكل ٤ أسطر عادية مقطع.
  /// المقطع بيتعرض عربي كامل وتحته القبطي في مربع منفصل، بدل ما سطر عربي يتبعه سطر قبطي.
  static List<List<TasbehaLine>> _stanzas(List<TasbehaLine> lines) {
    final out = <List<TasbehaLine>>[];
    var cur = <TasbehaLine>[];
    void flush() {
      if (cur.isNotEmpty) out.add(cur);
      cur = <TasbehaLine>[];
    }

    for (final l in lines) {
      if (l.whole) {
        flush();
        out.add([l]);
      } else if (l.rubric) {
        flush();
        out.add([l]);
      } else {
        cur.add(l);
        if (cur.length == 4) flush();
      }
    }
    flush();
    return out;
  }

  /// المقطع: العربي ثم القبطي ثم القبطي المعرّب (من اليمين للشمال). أفقياً أعمدة جنب بعض، وطولياً فوق بعض.
  /// القبطي بالحروف القبطية لسه مفيش مصدر ليه في البيانات، فبيظهر لما يتضاف.
  Widget _stanzaView(BuildContext context, List<TasbehaLine> g, bool land, bool showAr, bool coptic) {
    final cop = g.map((l) => l.coptic).whereType<String>().join('\n');
    final copt = g.map((l) => l.copt).whereType<String>().join('\n');
    final arText = g.map((l) => l.arabic).join('\n');
    final c = context.colors;
    final s = context.readingScale;
    final showCopt = AppSettings.instance.tasbehaCopt && copt.isNotEmpty;
    final showArz = coptic && cop.isNotEmpty;
    // من اليمين للشمال: عربي، قبطي، قبطي معرّب. لو اللحن مالوش لغة، بنعرض اللي موجود.
    final parts = <Widget>[
      if (showAr || (!showCopt && !showArz)) SearchHighlight.text(context, arText, _hl, style: context.scripture(size: 19), onClear: _clearHl),
      if (showCopt)
        _LangBlock(
            label: 'قبطي',
            child: SearchHighlight.text(context, copt, _hl, onClear: _clearHl,
                textDirection: TextDirection.ltr,
                style: TextStyle(fontFamily: 'NotoSansCoptic', fontSize: 17 * s, height: 1.9, color: c.text))),
      if (showArz) CopticBox(cop, label: showCopt ? 'قبطي معرّب' : 'قبطي'),
    ];
    if (parts.length == 1) return parts.first;
    if (land) {
      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var k = 0; k < parts.length; k++) ...[
          if (k > 0) const SizedBox(width: 16),
          Expanded(child: parts[k]),
        ],
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (var k = 0; k < parts.length; k++) ...[
        if (k > 0) const SizedBox(height: 8),
        parts[k],
      ],
    ]);
  }

  /// نسخ نص اللحن الحالي (العنوان والعربي، والقبطي المعرّب بعد كل مقطع لو مفعّل).
  void _copyCurrent() {
    final p = _pieces[_i];
    final a = AppSettings.instance;
    final body = _stanzas(p.lines).map((g) {
      if (g.first.rubric) return g.first.arabic;
      final parts = [
        if (a.tasbehaArabic) g.map((l) => l.arabic).join('\n'),
        if (a.tasbehaCopt) g.map((l) => l.copt).whereType<String>().join('\n'),
        if (a.showCoptic) g.map((l) => l.coptic).whereType<String>().join('\n'),
      ].where((x) => x.isNotEmpty);
      return (parts.isEmpty ? g.map((l) => l.arabic).join('\n') : parts.join('\n\n'));
    }).join('\n\n');
    Clipboard.setData(ClipboardData(text: '${p.title}\n\n$body'));
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم نسخ اللحن')));
  }

  void _go(int step) {
    final next = _i + step;
    if (next < 0 || next >= _pieces.length) return;
    _pages.animateToPage(next, duration: const Duration(milliseconds: 320), curve: const Cubic(0.22, 1, 0.36, 1));
  }

  /// قفزة من الفهرس الجانبي: لنفس اليوم بيقلب للصفحة، وليوم تاني بيبدّل اليوم كله.
  /// [record] بيحفظ مكانك الحالي عشان ترجعله، إلا لو إحنا أصلاً بنرجع.
  void _jump(TasbehaBook book, TasbehaDay day, int index, {bool record = true}) {
    if (identical(day, _day)) {
      _pages.jumpToPage(_fromDefault(_day, _pieces, index));
      return;
    }
    if (record) _history.add((_book, _day, _defaultIndexOf(_i)));
    final old = _pages;
    final ordered = TasbehaHabits.instance.piecesOf(book, day);
    final cur = _fromDefault(day, ordered, index);
    setState(() {
      _book = book;
      _day = day;
      _pieces = ordered;
      _i = cur;
      _pages = PageController(initialPage: cur);
      _pageSince = DateTime.now();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    TasbehaRepository.forBook(book).saveLast(book, day, index);
  }

  Future<void> _openIndex() async {
    final lib = await TasbehaRepository.forBook(_book).load();
    if (!mounted) return;
    await showTasbehaIndex(context, library: lib, book: _book, day: _day, index: _defaultIndexOf(_i), onPick: _jump);
  }

  /// يرجّعك للمكان اللي كنت بتقرا فيه قبل ما تنتقل ليوم تاني.
  void _jumpBack() {
    if (_history.isEmpty) return;
    final (b, d, i) = _history.removeLast();
    _jump(b, d, i, record: false);
  }

  @override
  void dispose() {
    NativeBridge.keepScreenOn(false);
    _scrubTimer?.cancel();
    _pages.dispose();
    super.dispose();
  }

  /// «التالي حسب عادتك» في آخر اللحن: لو اللحن المتوقّع غير اللي بعده بالترتيب، ومتأكدين منه كفاية.
  Widget _nextSuggestion(int i) {
    final h = TasbehaHabits.instance;
    final next = i + 1 < _pieces.length ? _pieces[i + 1].id : null;
    final s = h.suggest(_pieces[i].id, _pieces.map((p) => p.id), defaultNext: next);
    if (s == null) return const SizedBox.shrink();
    final to = _pieces.indexWhere((p) => p.id == s.id);
    if (to < 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: NextHymnCard(
        title: _pieces[to].title,
        basis: 'بعد «${_pieces[i].title}» رحتله ${ar(s.count)} مرات من ${ar(s.total)}',
        onOpen: () => _pages.animateToPage(to, duration: const Duration(milliseconds: 320), curve: const Cubic(0.22, 1, 0.36, 1)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final pad = MediaQuery.paddingOf(context);
    final count = _pieces.length;
    final coptic = AppSettings.instance.showCoptic;
    final s = context.readingScale;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final land = MediaQuery.orientationOf(context) == Orientation.landscape;
    final showAr = AppSettings.instance.tasbehaArabic;
    // في العرض الأفقي: الهيدر والفوتر مدمجين، وبلمسة على النص بيختفوا خالص
    final chrome = !land || _chrome;
    final actions = Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(
              icon: Icon(Icons.text_fields, color: c.text),
              tooltip: 'خيارات القراءة',
              onPressed: _openOptions,
            ),
            IconButton(
              icon: Icon(Icons.format_list_bulleted, color: c.text),
              tooltip: 'كل الألحان',
              onPressed: _openIndex,
            ),
          ]);
    return Stack(fit: StackFit.expand, children: [
      Padding(
      padding: EdgeInsets.fromLTRB(land ? 16 : 24, pad.top, land ? 16 : 24, land ? 2 : pad.bottom + 8),
      child: Column(children: [
        if (chrome && !land)
          ScreenHeader(
            _sectionFor(_i),
            subtitle: '${_day.name} · ${ar(_i + 1)} من ${ar(count)}',
            onBack: widget.onBack,
            trailing: actions,
          ),
        if (chrome && land)
          SizedBox(
            height: 44,
            child: Row(children: [
              IconButton(icon: Icon(Icons.arrow_back, color: c.text), onPressed: widget.onBack, tooltip: 'رجوع'),
              Expanded(
                child: Text('${_sectionFor(_i)} · ${ar(_i + 1)} من ${ar(count)}',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, color: c.textSoft)),
              ),
              actions,
              const SizedBox(width: 44),
            ]),
          ),
        // زرار الرجوع لمكانك قبل ما تنتقل ليوم تاني
        if (_history.isNotEmpty && chrome)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: c.chip,
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: _jumpBack,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Builder(builder: (context) {
                      final (_, d, i) = _history.last;
                      return Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.undo, size: 16, color: c.accent),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text('ارجع لمكانك · ${d.name} ${ar(i + 1)}',
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: c.text)),
                        ),
                      ]);
                    }),
                  ),
                ),
              ),
            ),
          ),
        Expanded(
          // مفتاح ثابت: الهيدر والفوتر بيختفوا ويظهروا في العرض الأفقي، ومن غير مفتاح فلاتر بيعيد بناء النص من أوله ويضيّع مكانك
          key: const ValueKey('tasbeha-body'),
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: land ? () => setState(() => _chrome = !_chrome) : null,
            child: PageView.builder(
            key: ValueKey('${_book.id}/${_day.id}'),
            controller: _pages,
            itemCount: count,
            onPageChanged: (i) {
              final from = _pieces[_i].id;
              TasbehaHabits.instance.record(from, _pieces[i].id, DateTime.now().difference(_pageSince));
              _pageSince = DateTime.now();
              setState(() => _i = i);
              TasbehaRepository.forBook(_book).saveLast(_book, _day, _defaultIndexOf(i));
            },
            itemBuilder: (context, i) {
              final p = _pieces[i];
              return ListView(
                padding: const EdgeInsets.only(bottom: 16),
                children: [
                  Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(p.title, style: context.heading(size: 21 * s))),
                  for (final g in _stanzas(p.lines))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: g.first.rubric
                          ? Text(g.first.arabic, style: TextStyle(fontSize: 13 * s, height: 1.7, fontWeight: FontWeight.w500, color: c.accent))
                          : _stanzaView(context, g, land, showAr, coptic),
                    ),
                  if (i == count - 1) Text(_pieces[i].id.startsWith('st_') ? 'النص: st-takla.org' : 'النص: stgeorgesaman.com', style: TextStyle(fontSize: 11, color: c.textFaint)),
                  _nextSuggestion(i),
                ],
              );
            },
          ),
          ),
        ),
        // وأنت بتسحب الشريط: اسم اللحن اللي هتوصله
        if (chrome) AnimatedOpacity(
          opacity: _scrub == null ? 0 : 1,
          duration: const Duration(milliseconds: 150),
          child: Container(
            margin: const EdgeInsets.only(top: 6),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: c.text, borderRadius: BorderRadius.circular(8)),
            child: Text(_scrub ?? ' ',
                maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: c.surface)),
          ),
        ),
        if (chrome) SizedBox(height: land ? 0 : 6),
        if (chrome) Row(children: [
          AppIconButton(icon: Icon(Icons.chevron_right, color: _i > 0 ? c.text : c.textFaint), label: 'السابق', onTap: () => _go(-1)),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: AppSlider(
                value: count > 1 ? _i / (count - 1) : 0,
                onChanged: count > 1 ? _scrubTo : (_) {},
              ),
            ),
          ),
          AppIconButton(icon: Icon(Icons.chevron_left, color: _i < count - 1 ? c.text : c.textFaint), label: 'التالي', onTap: () => _go(1)),
        ]),
      ]),
      ),
      // السحب من حافة الشاشة (ناحية البداية) لجوه بيفتح الفهرس الجانبي
      PositionedDirectional(
        start: 0,
        top: pad.top + 80,
        bottom: 120,
        width: 22,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragStart: (_) => _edgeDrag = 0,
          onHorizontalDragUpdate: (d) => _edgeDrag += rtl ? -d.delta.dx : d.delta.dx,
          onHorizontalDragEnd: (_) {
            if (_edgeDrag > 36) _openIndex();
          },
        ),
      ),
    ]);
  }
}

/// الفهرس الجانبي: لوح بيطلع من الجنب فيه السنوية والكيهكية وكل الأيام والألحان.
/// اليوم المفتوح متفرد ومكانك عليه علامة، وأي لحن بلمسة واحدة.
Future<void> showTasbehaIndex(
  BuildContext context, {
  required TasbehaLibrary library,
  required TasbehaBook book,
  required TasbehaDay day,
  required int index,
  required void Function(TasbehaBook book, TasbehaDay day, int index) onPick,
}) {
  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'إغلاق الفهرس',
    barrierColor: Colors.black.withValues(alpha: .35),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (context, _, __) => Align(
      alignment: AlignmentDirectional.centerStart,
      child: _TasbehaIndex(library: library, book: book, day: day, index: index, onPick: onPick),
    ),
    transitionBuilder: (context, anim, _, child) {
      final rtl = Directionality.of(context) == TextDirection.rtl;
      return SlideTransition(
        position: Tween(begin: Offset(rtl ? 1 : -1, 0), end: Offset.zero)
            .animate(CurvedAnimation(parent: anim, curve: const Cubic(0.22, 1, 0.36, 1))),
        child: child,
      );
    },
  );
}

class _TasbehaIndex extends StatefulWidget {
  const _TasbehaIndex({required this.library, required this.book, required this.day, required this.index, required this.onPick});
  final TasbehaLibrary library;
  final TasbehaBook book;
  final TasbehaDay day;
  final int index;
  final void Function(TasbehaBook book, TasbehaDay day, int index) onPick;

  @override
  State<_TasbehaIndex> createState() => _TasbehaIndexState();
}

class _TasbehaIndexState extends State<_TasbehaIndex> {
  late TasbehaBook _book = widget.book;
  late String? _open = widget.day.id;
  final _current = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _current.currentContext;
      if (ctx != null) Scrollable.ensureVisible(ctx, alignment: .3);
    });
  }

  void _pick(TasbehaDay day, int i) {
    Navigator.of(context).pop();
    widget.onPick(_book, day, i);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final pad = MediaQuery.paddingOf(context);
    final width = (MediaQuery.sizeOf(context).width * .86).clamp(0.0, 380.0);
    return Material(
      color: c.surface,
      child: SizedBox(
        width: width,
        height: double.infinity,
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, pad.top + 12, 16, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('كل الألحان', style: context.heading(size: 22)),
            const SizedBox(height: 12),
            // ٢٠ كتاب (السنوية والمناسبات): شريط شارات بيتسحب أفقياً
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: widget.library.books.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) => AppChip(
                  label: widget.library.books[i].title,
                  selected: identical(widget.library.books[i], _book),
                  onTap: () => setState(() {
                    _book = widget.library.books[i];
                    _open = null;
                  }),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                padding: EdgeInsets.only(bottom: pad.bottom + 24),
                children: [
                  for (final d in _book.days) ..._dayGroup(context, c, d),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }

  List<Widget> _dayGroup(BuildContext context, AppColors c, TasbehaDay d) {
    final open = _open == d.id;
    final here = identical(_book, widget.book) && identical(d, widget.day);
    final out = <Widget>[
      InkWell(
        onTap: () => setState(() => _open = open ? null : d.id),
        child: Container(
          height: 48,
          decoration: BoxDecoration(border: Border(top: BorderSide(color: c.hairline))),
          child: Row(children: [
            Expanded(
              child: Text(d.name, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: c.text)),
            ),
            if (here) Text('أنت هنا', style: TextStyle(fontSize: 12, color: c.accent)),
            const SizedBox(width: 6),
            Icon(open ? Icons.expand_less : Icons.expand_more, color: c.textFaint, size: 20),
          ]),
        ),
      ),
    ];
    if (!open) return out;
    var n = 0;
    for (final s in d.sections) {
      out.add(Padding(
        padding: const EdgeInsetsDirectional.only(start: 8, top: 10, bottom: 2),
        child: Text(s.title, style: TextStyle(fontSize: 12, color: c.textFaint)),
      ));
      for (final p in s.pieces) {
        final i = n++;
        final current = here && i == widget.index;
        out.add(InkWell(
          key: current ? _current : null,
          onTap: () => _pick(d, i),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 8, 8),
            decoration: current ? BoxDecoration(color: c.chip, borderRadius: BorderRadius.circular(8)) : null,
            child: Text(p.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 14, height: 1.5, color: current ? c.text : c.textSoft, fontWeight: current ? FontWeight.w500 : FontWeight.w400)),
          ),
        ));
      }
    }
    return out;
  }
}

/// عمود لغة بعنوان صغير (القبطي بالحروف القبطية).
class _LangBlock extends StatelessWidget {
  const _LangBlock({required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: c.accent)),
      const SizedBox(height: 4),
      child,
    ]);
  }
}

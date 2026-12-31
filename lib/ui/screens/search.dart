import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/coptic.dart' show ar;
import '../../data/bible.dart';
import '../../data/prayers.dart';
import '../../data/quiz.dart';
import '../../data/search_all.dart';
import '../../data/sermons.dart';
import '../../data/store.dart';
import '../../data/study.dart';
import '../../data/tasbeha.dart';
import '../glass.dart';
import '../search_highlight.dart';
import '../theme.dart';

/// وجهات النتايج: الشاشة بتبلّغ بالاختيار، والرئيسية هي اللي بتفتح الشاشة المناسبة.
class SearchActions {
  const SearchActions({
    required this.onVerse,
    required this.onPrayer,
    required this.onTasbeha,
    required this.onFeast,
    required this.onSermon,
    required this.onStudyBook,
    required this.onQuestion,
  });
  /// الآية / الصلاة / اللحن المفتوح من نتيجة بحث، ومعاه كلمة البحث عشان تتظلّل في النص الكامل.
  final void Function(VerseRef ref, String query) onVerse;
  final void Function(Prayer prayer, String query) onPrayer;
  final void Function(TasbehaHit hit, String query) onTasbeha;
  final ValueChanged<DateTime> onFeast;
  final ValueChanged<Sermon> onSermon;
  final ValueChanged<StudyBook> onStudyBook;
  final ValueChanged<QuizQuestion> onQuestion;
}

class _Row {
  const _Row(this.title, this.subtitle, this.onTap);
  final String title, subtitle;
  final VoidCallback onTap;
}

class _Section {
  _Section(this.name);
  final String name;
  List<_Row> rows = const [];
  bool loading = false;
  bool failed = false;
  bool expanded = false;
}

/// بحث واحد في التطبيق كله: الكتاب، والأجبية، والتسبحة، والسنكسار، والعظات، والدراسة، والمسابقات.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.onBack, required this.today, required this.actions, this.initialQuery = '', this.scope, this.controller});
  final String initialQuery;

  /// مربع الكتابة في الشريط السفلي (بيتشارك مع الـ shell)؛ لو null بيبقى المربع جوه الصفحة.
  final TextEditingController? controller;

  /// القسم اللي البحث يبدأ فيه (حسب الشاشة اللي فتحت منها)، وnull يعني كل التطبيق.
  final String? scope;
  final VoidCallback onBack;
  final DateTime today;
  final SearchActions actions;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final _controller = widget.controller ?? TextEditingController(text: widget.initialQuery);
  late String _last = _controller.text;

  void _tick() {
    if (_controller.text == _last) return;
    _last = _controller.text;
    _onChanged(_last);
  }
  late String? _scope = widget.scope;
  VerseRef? _ref;

  @override
  void initState() {
    super.initState();
    if (widget.controller != null) _controller.addListener(_tick);
    if (widget.initialQuery.trim().length >= 2) WidgetsBinding.instance.addPostFrameCallback((_) => _run(widget.initialQuery));
  }
  Timer? _debounce;
  int _gen = 0;
  String _q = '';

  final _sections = {
    for (final n in ['الكتاب المقدس', 'الأجبية', 'التسبحة', 'السنكسار والأعياد', 'العظات', 'الدراسة', 'المسابقات']) n: _Section(n),
  };

  bool _in(String name) => _scope == null || _scope == name;

  void _setScope(String? s) {
    if (s == _scope) return;
    setState(() => _scope = s);
    _run(_controller.text);
  }

  void _openRef(VerseRef r) {
    AppSettings.instance.addRecent(_controller.text);
    widget.actions.onVerse(r, '');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    if (widget.controller != null) {
      _controller.removeListener(_tick);
    } else {
      _controller.dispose();
    }
    super.dispose();
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 160), () => _run(v));
    // المرجع («يو 3 16») بيظهر فورًا من غير ما تستنى النتايج
    final r = BibleRef.parse(v);
    if (r != _ref) setState(() => _ref = r);
  }

  Future<void> _run(String q) async {
    final gen = ++_gen;
    q = q.trim();
    setState(() {
      _q = q;
      _ref = BibleRef.parse(q);
      for (final s in _sections.values) {
        s.rows = const [];
        s.failed = false;
        s.expanded = false;
        s.loading = q.length >= 2 && _in(s.name);
      }
    });
    if (q.length < 2) return;
    final a = widget.actions;

    void set(String name, List<_Row> rows, {bool failed = false}) {
      if (!mounted || gen != _gen) return;
      setState(() {
        final s = _sections[name]!;
        s.rows = rows;
        s.failed = failed;
        s.loading = false;
      });
    }

    Future<void> guard(String name, Future<List<_Row>> Function() f) async {
      if (!_in(name)) return;
      try {
        set(name, await f());
      } catch (_) {
        set(name, const [], failed: true);
      }
    }

    await Future.wait([
      guard('الكتاب المقدس', () async => [
            for (final h in await BibleRepository.instance.search(q)) _Row(h.ref.label, h.text, () => a.onVerse(h.ref, q)),
          ]),
      guard('الأجبية', () async => [
            for (final h in LocalSearch.prayers(await AgpeyaRepository.instance.load(), q)) _Row(h.title, h.subtitle, () => a.onPrayer(h.item, q)),
          ]),
      guard('التسبحة', () async {
        final lib = await TasbehaRepository.instance.load();
        return [for (final h in lib.search(q, widget.today)) _Row(h.piece.title, h.snippet.isEmpty ? '${h.book.title} — ${h.day.name}' : h.snippet, () => a.onTasbeha(h, q))];
      }),
      guard('السنكسار والأعياد', () async => [
            for (final h in LocalSearch.feasts(widget.today, q)) _Row(h.title, h.subtitle, () => a.onFeast(h.item.date)),
          ]),
      guard('العظات', () async {
        final page = await SermonRepository.instance.page(0, q, 1);
        return [for (final s in page.items) _Row(s.title, s.summary, () => a.onSermon(s))];
      }),
      guard('الدراسة', () async {
        final cat = await StudyCatalog.load();
        return [for (final h in LocalSearch.studyBooks(cat, q)) _Row(h.title, h.subtitle, () => a.onStudyBook(h.item))];
      }),
      guard('المسابقات', () async {
        final bank = await QuizBank.load();
        return [for (final h in LocalSearch.questions(bank, q)) _Row(h.title, h.subtitle, () => a.onQuestion(h.item))];
      }),
    ]);
  }

  /// قبل ما تكتب: آخر ما بحثت عنه، واختصار لآخر مكان قريته.
  Widget _idle(BuildContext context) {
    final c = context.colors;
    final recent = AppSettings.instance.searchRecent;
    final last = BibleMarks.instance.lastRead;
    Widget tile(IconData i, String t, VoidCallback onTap) => InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(border: Border(top: BorderSide(color: c.hairline))),
            child: Row(children: [
              Icon(i, size: 19, color: c.accent),
              const SizedBox(width: 12),
              Expanded(child: Text(t, style: TextStyle(fontSize: 15, color: c.text))),
            ]),
          ),
        );
    Widget head(String t, {Widget? trailing}) => Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 6),
          child: Row(children: [
            Expanded(child: Text(t, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.textFaint))),
            if (trailing != null) trailing,
          ]),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (recent.isNotEmpty) ...[
        head('آخر ما بحثت عنه',
            trailing: GestureDetector(
                onTap: () => setState(AppSettings.instance.clearRecent),
                child: Text('مسح', style: TextStyle(fontSize: 12, color: c.textFaint)))),
        for (final q in recent)
          tile(Icons.history, q, () {
            _controller.text = q;
            _controller.selection = TextSelection.collapsed(offset: q.length);
            _run(q);
          }),
      ],
      if (last != null) ...[
        head('اختصارات'),
        tile(Icons.bookmark_outline, 'كمّل من آخر مكان: ${last.label}', () => widget.actions.onVerse(last, '')),
      ],
      Padding(
        padding: const EdgeInsets.only(top: 24),
        child: Center(
          child: Text('اكتب كلمة، أو مرجع زي «يو 3 16»', textAlign: TextAlign.center, style: TextStyle(color: c.textFaint, fontSize: 13)),
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final pad = MediaQuery.paddingOf(context);
    final shown = _sections.values.where((s) => s.loading || s.rows.isNotEmpty || s.failed).toList();
    final total = _sections.values.fold<int>(0, (n, s) => n + s.rows.length);
    final anyLoading = _sections.values.any((s) => s.loading);
    return ListView(
      padding: EdgeInsets.fromLTRB(24, pad.top, 24, (widget.controller != null ? bottomBarHeight(context) + 24 : pad.bottom) + 40),
      children: [
        ScreenHeader('بحث', subtitle: 'في الكتاب والصلوات والتسبحة والسنكسار والعظات والدراسة والمسابقات', onBack: widget.onBack),
        if (widget.controller == null)
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(color: c.accent.withValues(alpha: c.isDark ? .42 : .30), blurRadius: 18, spreadRadius: 1),
                BoxShadow(color: c.accent.withValues(alpha: c.isDark ? .22 : .16), blurRadius: 38, spreadRadius: 3),
              ],
            ),
            child: AppSearchBar(placeholder: 'اكتب كلمة أو اسم قديس أو لحن', controller: _controller, onChanged: _onChanged, autofocus: widget.initialQuery.isEmpty),
          ),
        const SizedBox(height: 12),
        SizedBox(
          height: 36,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final n in [null, ..._sections.keys])
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: AppChip(label: n ?? 'الكل', selected: _scope == n, onTap: () => _setScope(n)),
              ),
          ]),
        ),
        const SizedBox(height: 6),
        if (_ref != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _openRef(_ref!),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: c.accent.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: c.accent.withValues(alpha: .6)),
                ),
                child: Row(children: [
                  Icon(Icons.north_east, size: 20, color: c.accent),
                  const SizedBox(width: 10),
                  Expanded(child: Text('افتح ${_ref!.label}', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: c.text))),
                  Text('انتقال مباشر', style: TextStyle(fontSize: 11, color: c.textFaint)),
                ]),
              ),
            ),
          ),
        if (_q.length < 2)
          _idle(context)
        else if (!anyLoading && total == 0 && _ref == null && !_sections.values.any((s) => s.failed))
          Padding(padding: const EdgeInsets.only(top: 24), child: Center(child: Text('مفيش نتايج لـ«$_q»', style: TextStyle(color: c.textSoft))))
        else
          for (final s in shown) ...[
            Padding(
              padding: const EdgeInsets.only(top: 14, bottom: 6),
              child: Row(children: [
                Text(s.name, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.accent)),
                const SizedBox(width: 8),
                if (s.loading)
                  const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 1.6))
                else if (!s.failed)
                  Text(ar(s.rows.length), style: TextStyle(fontSize: 12, color: c.textFaint)),
              ]),
            ),
            if (s.failed) Text('تعذّر البحث هنا، اتأكد من النت', style: TextStyle(fontSize: 12, color: c.textFaint)),
            for (final r in s.rows.take(s.expanded ? 40 : 3))
              InkWell(
                onTap: () {
                  AppSettings.instance.addRecent(_q);
                  r.onTap();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(border: Border(top: BorderSide(color: c.hairline))),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SearchHighlight.text(context, r.title, _q, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.text)),
                    if (r.subtitle.isNotEmpty)
                      SearchHighlight.text(context, r.subtitle, _q, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, height: 1.5, color: c.textSoft)),
                  ]),
                ),
              ),
            if (!s.expanded && s.rows.length > 3)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(onPressed: () => setState(() => s.expanded = true), child: Text('عرض ${ar(s.rows.length - 3)} كمان', style: TextStyle(color: c.textSoft))),
              ),
          ],
      ],
    );
  }
}

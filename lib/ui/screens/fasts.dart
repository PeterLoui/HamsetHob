import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;

import '../../audio/radio_player.dart';
import '../../core/coptic.dart' show ar;
import '../glass.dart';
import '../theme.dart';
import 'alhan.dart' show HymnAudioBar;

/// ألحان الأصوام — من tasbeha.org. الفهرس (العناوين والأرقام) محفوظ في التطبيق،
/// والنص والتسجيلات بتتحمّل عند الطلب من الموقع.
const tasbehaBase = 'https://tasbeha.org';
const tasbehaCredit = 'tasbeha.org — مكتبة الألحان (Tasbeha.org)';

class FastNode {
  FastNode(Map<String, dynamic> j)
      : id = j['id'] as int,
        name = j['ar'] as String,
        children = [for (final c in (j['ch'] as List? ?? const [])) FastNode(c as Map<String, dynamic>)],
        hymns = [for (final h in (j['h'] as List? ?? const [])) FastHymn(h as Map<String, dynamic>)];
  final int id;
  final String name;
  final List<FastNode> children;
  final List<FastHymn> hymns;
  int get count => hymns.length + children.fold(0, (a, c) => a + c.count);
}

class FastHymn {
  FastHymn(Map<String, dynamic> j)
      : id = j['i'] as int,
        title = j['t'] as String,
        coptic = j['c'] as String?,
        recs = (j['r'] as int?) ?? 0;
  final int id, recs;
  final String title;
  final String? coptic;
}

Future<FastNode>? _fastsCache;
Future<FastNode> loadFasts() => _fastsCache ??= rootBundle.loadString('assets/fasts_index.json').then((s) => FastNode(jsonDecode(s) as Map<String, dynamic>));

String _clean(String s) => s
    .replaceAll(RegExp(r'<[^>]+>'), '')
    .replaceAll('&amp;', '&')
    .replaceAll('&#039;', "'")
    .replaceAll('&quot;', '"')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&nbsp;', ' ')
    .trim();

class HymnLine {
  HymnLine(this.coptic, this.arabic, this.newPara);
  final String coptic, arabic;
  final bool newPara;
}

class HymnRec {
  HymnRec(this.mid, this.title, this.by, this.len);
  final String mid, title, by, len;
}

/// يقرأ صفحة اللحن: السطور (قبطي + عربي) والتسجيلات.
(List<HymnLine>, List<HymnRec>) parseHymnPage(String html) {
  final lines = <HymnLine>[];
  final paras = html.split(RegExp(r'<div class="sync-para"'));
  for (var p = 1; p < paras.length; p++) {
    var first = true;
    for (final seg in paras[p].split(RegExp(r'<div class="sync-line row"')).skip(1)) {
      final words = RegExp(r'class="w sync-coptic[^"]*"[^>]*>(.*?)</span>', dotAll: true).allMatches(seg).map((m) => _clean(m.group(1)!)).join(' ');
      final a = RegExp(r'class="sync-arabic[^"]*"[^>]*>(.*?)</div>', dotAll: true).firstMatch(seg);
      lines.add(HymnLine(words, a == null ? '' : _clean(a.group(1)!), first && p > 1));
      first = false;
    }
  }
  final recs = <HymnRec>[];
  for (final blk in html.split('<div class="hp-recs-by">').skip(1)) {
    final by = _clean(RegExp(r'<h3>(.*?)</h3>', dotAll: true).firstMatch(blk)?.group(1) ?? '');
    for (final m in RegExp(r'class="hp-rec-title" href="[^"]*mid=(\d+)">(.*?)</a>.*?(?:class="hp-rec-len">(.*?)</span>)?', dotAll: true).allMatches(blk)) {
      final tail = blk.substring(m.start, (m.end + 400).clamp(0, blk.length));
      final len = RegExp(r'hp-rec-len">(.*?)<').firstMatch(tail)?.group(1) ?? '';
      recs.add(HymnRec(m.group(1)!, _clean(m.group(2)!), by, len));
    }
  }
  return (lines, recs);
}

const _fastColors = [Color(0xFF6B4A7A), Color(0xFF2F6F73), Color(0xFF8A5A2B), Color(0xFF3F5E8C), Color(0xFF5E7A3A), Color(0xFF8C3F4F), Color(0xFF4A6B7A)];

class FastsScreen extends StatelessWidget {
  const FastsScreen({super.key, this.node});
  final FastNode? node;

  @override
  Widget build(BuildContext context) {
    if (node == null) {
      return FutureBuilder<FastNode>(
        future: loadFasts(),
        builder: (context, snap) => snap.hasData ? FastsScreen(node: snap.data) : const Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }
    final c = context.colors;
    final pad = MediaQuery.paddingOf(context);
    final n = node!;
    final root = n.id == 32;
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.fromLTRB(24, pad.top, 24, pad.bottom + 40),
        children: [
          ScreenHeader(root ? 'ألحان الأصوام' : n.name, subtitle: '${ar(n.count)} لحن · tasbeha.org', onBack: () => Navigator.pop(context)),
          for (final (i, k) in n.children.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GestureDetector(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FastsScreen(node: k))),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(colors: [Color.lerp(_fastColors[i % 7], Colors.white, .1)!, Color.lerp(_fastColors[i % 7], Colors.black, .25)!]),
                  ),
                  child: Row(children: [
                    Expanded(child: Text(k.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white))),
                    Text('${ar(k.count)} لحن', style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: .85))),
                    const SizedBox(width: 6),
                    const Icon(Icons.chevron_left, color: Colors.white, size: 20),
                  ]),
                ),
              ),
            ),
          for (final h in n.hymns)
            InkWell(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FastHymnScreen(h, n.name))),
              child: Container(
                constraints: const BoxConstraints(minHeight: 56),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(border: Border(top: BorderSide(color: c.hairline))),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(h.title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: c.text)),
                      if (h.coptic != null && h.coptic != h.title)
                        Text(h.coptic!, textDirection: TextDirection.ltr, style: GoogleFonts.notoSansCoptic(fontSize: 12, color: c.textFaint)),
                    ]),
                  ),
                  if (h.recs > 0) ...[Icon(Icons.headphones, size: 16, color: c.navGlow), const SizedBox(width: 3), Text(ar(h.recs), style: TextStyle(fontSize: 12, color: c.textFaint))],
                ]),
              ),
            ),
          if (root) ...[
            const SizedBox(height: 14),
            Text('المصدر: $tasbehaCredit — النص والتسجيلات بتتحمّل عند الطلب من الموقع.', style: TextStyle(fontSize: 11, color: c.textFaint)),
          ],
        ],
      ),
    );
  }
}

class FastHymnScreen extends StatefulWidget {
  const FastHymnScreen(this.h, this.group, {super.key});
  final FastHymn h;
  final String group;
  @override
  State<FastHymnScreen> createState() => _FastHymnState();
}

class _FastHymnState extends State<FastHymnScreen> {
  List<HymnLine> _lines = const [];
  List<HymnRec> _recs = const [];
  bool _loading = true, _failed = false;
  bool _showCoptic = true, _showArabic = true;
  HymnRec? _sel;
  double _size = 22;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final r = await http.get(Uri.parse('$tasbehaBase/hymn_library/view/${widget.h.id}')).timeout(const Duration(seconds: 25));
      if (r.statusCode != 200) throw Exception();
      final (l, rc) = parseHymnPage(utf8.decode(r.bodyBytes, allowMalformed: true));
      if (mounted) {
        setState(() {
          _lines = l;
          _recs = rc;
          _sel ??= rc.isEmpty ? null : rc.first;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _play([HymnRec? r]) async {
    final rec = r ?? _sel;
    if (rec == null) return;
    setState(() => _sel = rec);
    try {
      final res = await http.get(Uri.parse('$tasbehaBase/hymn_library/view/${widget.h.id}?mid=${rec.mid}')).timeout(const Duration(seconds: 25));
      final src = RegExp(r'<audio src="([^"]+)"').firstMatch(res.body)?.group(1);
      if (src == null) throw Exception();
      final url = Uri.parse(tasbehaBase).resolve(src).toString();
      await RadioPlayer.instance.playUrl(id: 'tb_${rec.mid}', title: widget.h.title, artist: rec.by, url: url);
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذّر تشغيل التسجيل، تأكد من الاتصال')));
    }
  }

  Widget _recsList() {
    final c = context.colors;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.only(top: 18, bottom: 6), child: Text('التسجيلات', style: context.heading(size: 17, color: c.text))),
      for (final r in _recs)
        InkWell(
          onTap: () => _play(r),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(border: Border(top: BorderSide(color: c.hairline))),
            child: Row(children: [
              Icon(_sel == r ? Icons.radio_button_checked : Icons.play_circle_outline, size: 20, color: _sel == r ? c.navGlow : c.textFaint),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(r.by, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.text)),
                  Text(r.title, textDirection: TextDirection.ltr, style: TextStyle(fontSize: 12, color: c.textFaint)),
                ]),
              ),
              Text(r.len, style: TextStyle(fontSize: 12, color: c.textFaint)),
            ]),
          ),
        ),
    ]);
  }

  Widget _text() {
    final c = context.colors;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Wrap(spacing: 8, children: [
        FilterChip(label: const Text('قبطي'), selected: _showCoptic, onSelected: (v) => setState(() => _showCoptic = v)),
        FilterChip(label: const Text('عربي'), selected: _showArabic, onSelected: (v) => setState(() => _showArabic = v)),
        IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.text_decrease), onPressed: () => setState(() => _size = (_size - 2).clamp(14, 36))),
        IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.text_increase), onPressed: () => setState(() => _size = (_size + 2).clamp(14, 36))),
      ]),
      const SizedBox(height: 8),
      for (final l in _lines)
        Padding(
          padding: EdgeInsets.only(top: l.newPara ? 18 : 4),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (_showCoptic && l.coptic.isNotEmpty)
              Text(l.coptic, textDirection: TextDirection.ltr, style: GoogleFonts.notoSansCoptic(fontSize: _size, height: 1.7, color: c.text)),
            if (_showArabic && l.arabic.isNotEmpty)
              Text(l.arabic, textDirection: TextDirection.rtl, style: context.scripture().copyWith(fontSize: _size - 3, height: 1.6, color: c.textSoft)),
          ]),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.fromLTRB(24, pad.top, 24, pad.bottom + 40),
        children: [
          ScreenHeader(widget.h.title, subtitle: widget.group, onBack: () => Navigator.pop(context)),
          if (_recs.isNotEmpty) HymnAudioBar(title: widget.h.title, onPlay: _play),
          if (_loading)
            const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
          else if (_failed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Row(children: [
                Expanded(child: Text('تعذّر تحميل اللحن، تأكد من الاتصال', style: TextStyle(color: c.textSoft))),
                TextButton(onPressed: _load, child: const Text('إعادة')),
              ]),
            )
          else ...[
            if (_recs.isNotEmpty) _recsList() else Padding(padding: const EdgeInsets.only(top: 14), child: Text('مافيش تسجيل صوتي لهذا اللحن', style: TextStyle(color: c.textFaint))),
            const SizedBox(height: 14),
            if (_lines.isEmpty) Text('مافيش نص لهذا اللحن', style: TextStyle(color: c.textFaint)) else _text(),
          ],
          const SizedBox(height: 22),
          Text('المصدر: $tasbehaCredit', style: TextStyle(fontSize: 11, color: c.textFaint)),
        ],
      ),
    );
  }
}

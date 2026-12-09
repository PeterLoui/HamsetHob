import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;

import '../../audio/radio_player.dart';
import '../../core/coptic.dart' show ar;
import '../../data/coptic_legacy.dart';
import '../glass.dart';
import '../theme.dart';

/// مكتبة الألحان — المحتوى (الصوت والنص والحزات) بيتحمّل عند الطلب من copticalhan.com،
/// والتطبيق نفسه بيحتفظ بالفهرس بس (العناوين والمسارات).
const alhanBase = 'https://copticalhan.com/';
const alhanCredit = 'copticalhan.com — كنيسة مار مرقس القبطية الأرثوذكسية، أوكلاند';

class AlhanHymn {
  AlhanHymn(Map<String, dynamic> j)
      : id = j['i'] as String,
        title = j['t'] as String,
        text = j['x'] as String?,
        english = j['e'] as String?,
        coptic = j['c'] as String?,
        images = j['m'] == null ? const [] : (j['m'] is List ? List<String>.from(j['m'] as List) : [j['m'] as String]);
  final String id, title;
  final String? text, english, coptic;
  final List<String> images;
}

class AlhanCategory {
  AlhanCategory(Map<String, dynamic> j)
      : key = j['k'] as String,
        name = j['n'] as String,
        hymns = [for (final h in j['h'] as List) AlhanHymn(h as Map<String, dynamic>)];
  final String key, name;
  final List<AlhanHymn> hymns;
}

Future<List<AlhanCategory>>? _cache;
Future<List<AlhanCategory>> loadAlhan() => _cache ??= rootBundle.loadString('assets/alhan_index.json').then(
      (s) => [for (final c in jsonDecode(s) as List) AlhanCategory(c as Map<String, dynamic>)],
    );

/// يقسّم ملف النص إلى {English, Coptic}.
Map<String, String> parseAlhanText(String raw) {
  final out = <String, String>{};
  final re = RegExp(r'\[(English|Coptic)\]\s*\n');
  final ms = re.allMatches(raw).toList();
  for (var i = 0; i < ms.length; i++) {
    final end = i + 1 < ms.length ? ms[i + 1].start : raw.length;
    out[ms[i].group(1)!] = raw.substring(ms[i].end, end).trim();
  }
  return out;
}

const _colors = [Color(0xFF7A4A6B), Color(0xFF2F6F73), Color(0xFF8A5A2B), Color(0xFF3F5E8C), Color(0xFF5E7A3A), Color(0xFF8C3F4F)];

class AlhanScreen extends StatelessWidget {
  const AlhanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      
      body: FutureBuilder<List<AlhanCategory>>(
        future: loadAlhan(),
        builder: (context, snap) {
          final cats = snap.data;
          return ListView(
            padding: EdgeInsets.fromLTRB(24, pad.top, 24, pad.bottom + 40),
            children: [
              ScreenHeader('مكتبة الألحان', subtitle: 'صوت ونص وحزات — من copticalhan.com', onBack: () => Navigator.pop(context)),
              if (cats == null)
                const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
              else ...[
                for (final (i, k) in cats.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AlhanCategoryScreen(k))),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          gradient: LinearGradient(colors: [Color.lerp(_colors[i % 6], Colors.white, .1)!, Color.lerp(_colors[i % 6], Colors.black, .25)!]),
                        ),
                        child: Row(children: [
                          Expanded(child: Text(k.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white))),
                          Text('${ar(k.hymns.length)} لحن', style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: .85))),
                          const SizedBox(width: 6),
                          const Icon(Icons.chevron_left, color: Colors.white, size: 20),
                        ]),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                Text(alhanCredit, style: TextStyle(fontSize: 11, color: c.textFaint)),
                Text('المحتوى بيتحمّل عند الطلب من الموقع ومش مخزّن في التطبيق.', style: TextStyle(fontSize: 11, color: c.textFaint)),
              ],
            ],
          );
        },
      ),
    );
  }
}

class AlhanCategoryScreen extends StatefulWidget {
  const AlhanCategoryScreen(this.cat, {super.key});
  final AlhanCategory cat;
  @override
  State<AlhanCategoryScreen> createState() => _AlhanCategoryState();
}

class _AlhanCategoryState extends State<AlhanCategoryScreen> {
  String _q = '';
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final pad = MediaQuery.paddingOf(context);
    final list = widget.cat.hymns.where((h) => _q.isEmpty || h.title.toLowerCase().contains(_q.toLowerCase())).toList();
    return Scaffold(
      
      body: ListView(
        padding: EdgeInsets.fromLTRB(24, pad.top, 24, pad.bottom + 40),
        children: [
          ScreenHeader(widget.cat.name, subtitle: '${ar(widget.cat.hymns.length)} لحن', onBack: () => Navigator.pop(context)),
          AppSearchBar(placeholder: 'ابحث في هذا القسم', onChanged: (q) => setState(() => _q = q.trim())),
          const SizedBox(height: 8),
          for (final h in list)
            InkWell(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AlhanHymnScreen(h, widget.cat.name))),
              child: Container(
                constraints: const BoxConstraints(minHeight: 56),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(border: Border(top: BorderSide(color: c.hairline))),
                child: Row(children: [
                  Expanded(child: Text(h.title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: c.text))),
                  if (h.coptic != null || h.english != null) Icon(Icons.headphones, size: 17, color: c.navGlow),
                  if (h.text != null) Padding(padding: const EdgeInsetsDirectional.only(start: 8), child: Icon(Icons.notes, size: 17, color: c.textFaint)),
                  if (h.images.isNotEmpty) Padding(padding: const EdgeInsetsDirectional.only(start: 8), child: Icon(Icons.image_outlined, size: 17, color: c.textFaint)),
                ]),
              ),
            ),
        ],
      ),
    );
  }
}

class AlhanHymnScreen extends StatefulWidget {
  const AlhanHymnScreen(this.h, this.category, {super.key});
  final AlhanHymn h;
  final String category;
  @override
  State<AlhanHymnScreen> createState() => _AlhanHymnState();
}

class _AlhanHymnState extends State<AlhanHymnScreen> {
  Map<String, String>? _text;
  bool _loadingText = false, _textFailed = false;
  bool _coptic = true;
  String? _track; // 'c' أو 'e'

  AlhanHymn get h => widget.h;

  @override
  void initState() {
    super.initState();
    _track = h.coptic != null ? 'c' : (h.english != null ? 'e' : null);
    if (h.text != null) _fetchText();
  }

  Future<void> _fetchText() async {
    setState(() {
      _loadingText = true;
      _textFailed = false;
    });
    try {
      final r = await http.get(Uri.parse('$alhanBase${h.text}')).timeout(const Duration(seconds: 20));
      if (r.statusCode != 200) throw Exception();
      final t = parseAlhanText(utf8.decode(r.bodyBytes, allowMalformed: true));
      if (mounted) setState(() => _text = t);
    } catch (_) {
      if (mounted) setState(() => _textFailed = true);
    }
    if (mounted) setState(() => _loadingText = false);
  }

  String _url(String p) => '$alhanBase${p.split('/').map(Uri.encodeComponent).join('/')}';

  void _play() {
    final p = _track == 'c' ? h.coptic : h.english;
    if (p == null) return;
    RadioPlayer.instance.playUrl(
      id: '${h.id}_$_track',
      title: h.title,
      artist: 'copticalhan.com',
      url: _url(p),
    );
  }

  bool get _isCurrent => RadioPlayer.instance.nowPlaying?.id == -2 && RadioPlayer.instance.nowPlaying?.title == h.title;

  String _fmt(Duration d) => '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  Widget _player() {
    final c = context.colors;
    final pl = RadioPlayer.instance;
    return ListenableBuilder(
      listenable: pl,
      builder: (context, _) {
        final cur = _isCurrent;
        final dur = cur ? pl.duration : Duration.zero;
        final pos = cur ? pl.position : Duration.zero;
        final max = dur.inMilliseconds.toDouble();
        return GlassPanel(
          radius: 18,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
          child: Column(children: [
            if (h.coptic != null && h.english != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: const [ButtonSegment(value: 'c', label: Text('قبطي')), ButtonSegment(value: 'e', label: Text('إنجليزي'))],
                  selected: {_track!},
                  onSelectionChanged: (s) => setState(() => _track = s.first),
                ),
              ),
            Slider(
              value: max > 0 ? pos.inMilliseconds.clamp(0, dur.inMilliseconds).toDouble() : 0,
              max: max > 0 ? max : 1,
              onChanged: cur && max > 0 ? (v) => pl.seekTo(Duration(milliseconds: v.toInt())) : null,
            ),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(_fmt(pos), style: TextStyle(fontSize: 11, color: c.textFaint)),
              Text(_fmt(dur), style: TextStyle(fontSize: 11, color: c.textFaint)),
            ]),
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              IconButton(
                tooltip: 'تكرار',
                icon: Icon(Icons.repeat, color: pl.repeat ? c.navGlow : c.textFaint),
                onPressed: () => pl.setRepeat(!pl.repeat),
              ),
              IconButton(icon: const Icon(Icons.replay_10), onPressed: cur ? () => pl.seekBy(-10) : null),
              IconButton.filled(
                iconSize: 34,
                icon: pl.loadingId == -2
                    ? const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.5))
                    : Icon(cur && pl.isPlaying ? Icons.pause : Icons.play_arrow),
                onPressed: () => cur ? pl.toggle() : _play(),
              ),
              IconButton(icon: const Icon(Icons.forward_10), onPressed: cur ? () => pl.seekBy(10) : null),
              PopupMenuButton<double>(
                tooltip: 'السرعة',
                initialValue: pl.speed,
                onSelected: pl.setSpeed,
                itemBuilder: (_) => [for (final v in [.5, .75, 1.0, 1.25, 1.5]) PopupMenuItem(value: v, child: Text('${v}x'))],
                child: Padding(padding: const EdgeInsets.all(10), child: Text('${pl.speed}x', style: TextStyle(fontWeight: FontWeight.w700, color: c.text))),
              ),
            ]),
            if (cur && pl.error != null) Text(pl.error!, style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
          ]),
        );
      },
    );
  }

  Widget _body() {
    final c = context.colors;
    if (_loadingText) return const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator()));
    if (_textFailed) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Row(children: [
          Expanded(child: Text('تعذّر تحميل النص، تأكد من الاتصال', style: TextStyle(color: c.textSoft))),
          TextButton(onPressed: _fetchText, child: const Text('إعادة')),
        ]),
      );
    }
    final t = _text;
    if (t == null) return const SizedBox.shrink();
    final hasC = t['Coptic'] != null, hasE = t['English'] != null;
    final showC = _coptic && hasC || !hasE;
    final raw = (showC ? t['Coptic'] : t['English']) ?? '';
    final body = showC
        ? Text(copticFromLegacy(raw), textDirection: TextDirection.ltr, style: GoogleFonts.notoSansCoptic(fontSize: 22, height: 1.9, color: c.text))
        : Text(raw, textDirection: TextDirection.ltr, style: TextStyle(fontSize: 18, height: 1.7, color: c.text));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (hasC && hasE)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [ButtonSegment(value: true, label: Text('ⲙⲉⲧⲣⲉⲙⲛ̀ⲭⲏⲙⲓ')), ButtonSegment(value: false, label: Text('English'))],
            selected: {showC},
            onSelectionChanged: (s) => setState(() => _coptic = s.first),
          ),
        ),
      Align(alignment: Alignment.centerLeft, child: body),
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
          ScreenHeader(h.title, subtitle: widget.category, onBack: () => Navigator.pop(context)),
          if (_track != null) _player(),
          const SizedBox(height: 14),
          _body(),
          for (final im in h.images)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => Scaffold(
                      backgroundColor: Colors.black,
                      appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white),
                      body: InteractiveViewer(maxScale: 6, child: Center(child: Image.network(_url(im)))),
                    ),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(_url(im), fit: BoxFit.fitWidth, errorBuilder: (_, __, ___) => Text('تعذّر تحميل الحزات', style: TextStyle(color: c.textSoft))),
                ),
              ),
            ),
          const SizedBox(height: 22),
          Text('المصدر: $alhanCredit', style: TextStyle(fontSize: 11, color: c.textFaint)),
          Text('الأداء: حسب ما هو منسوب في copticalhan.com', style: TextStyle(fontSize: 11, color: c.textFaint)),
        ],
      ),
    );
  }
}

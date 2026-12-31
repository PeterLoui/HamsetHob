import 'dart:ui' show ImageFilter;
import 'dart:async';

import 'package:flutter/material.dart';

import '../../audio/radio_player.dart';
import '../../core/coptic.dart';
import '../../core/synaxarium.dart';
import '../../data/bible.dart';
import '../../data/katameros.dart';
import '../../data/meditations.dart';
import '../../core/season.dart';
import '../../data/demiana.dart';
import '../../data/follow_verse.dart';
import '../../data/memory.dart';
import '../saint_ink.dart';
import '../saint_photo.dart';
import '../season_widgets.dart';
import '../../data/net.dart' show normalizeArabic;
import '../../data/saint_images.dart';
import '../../data/store.dart';
import '../../data/tasbeha.dart';
import '../../native/calendar_widget.dart';
import '../../share/verse_image.dart';
import '../fluid_light.dart';
import '../verse_map.dart';
import 'who_said_card.dart';
import '../glass.dart';
import '../icons.dart';
import '../snow.dart';
import '../theme.dart';
import '../../data/journal.dart';
import 'journal.dart' show showJournalEditor;
import 'meditation.dart';
import 'prayers.dart' show QuickTiles;

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.today,
    required this.onOpenChapter,
    required this.onOpenSynaxarium,
    required this.onOpenReadings,
    required this.onOpenFavorites,
    required this.onOpenRadio,
    required this.onOpenMeditation,
    required this.onOpenPrayers,
    required this.onOpenStations,
    required this.onOpenBooks,
    required this.onOpenTasbeha,
    required this.onOpenTonight,
    required this.onVerseLoaded,
    required this.onOpenNativity,
    required this.onOpenLent,
    required this.onOpenMemory,
    required this.onOpenSearch,
    required this.onOpenCalendar,
    required this.onOpenJournal,
    required this.onOpenNeeds,
    this.onOpenEasy,
  });

  final DateTime today;
  final ValueChanged<VerseRef> onOpenChapter;
  final VoidCallback onOpenSynaxarium, onOpenReadings, onOpenFavorites, onOpenRadio;
  final ValueChanged<Meditation> onOpenMeditation;
  final VoidCallback onOpenPrayers, onOpenStations, onOpenBooks, onOpenTasbeha;

  /// زرار تسبحة الليلة/المناسبة: بيفتح القارئ على أول لحن في اليوم.
  final void Function(TasbehaBook book, TasbehaDay day) onOpenTonight;
  final ValueChanged<DailyVerse> onVerseLoaded;
  /// وضع الراحة: زرار سريع في الرأس.
  final VoidCallback? onOpenEasy;
  final VoidCallback onOpenNativity, onOpenLent, onOpenMemory, onOpenSearch, onOpenNeeds, onOpenCalendar, onOpenJournal;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DayReadings? _readings;
  List<SaintStory>? _stories;
  FatherSaying? _saying;
  int _sayingShift = 0;
  DailyVerse? _verse;
  bool _verseFailed = false;

  // لو في أكتر من تذكار في اليوم، كارت التذكار بيقلب بينهم لوحده (وبيثبت لو تذكار واحد)
  final _ci = ValueNotifier<int>(0);
  Timer? _rot;

  @override
  void initState() {
    super.initState();
    _load();
    _rot = Timer.periodic(const Duration(seconds: 7), (_) {
      final n = _commemorations.length;
      if (n > 1) _ci.value = (_ci.value + 1) % n;
    });
  }

  @override
  void didUpdateWidget(HomeScreen old) {
    super.didUpdateWidget(old);
    if (dateOnly(old.today) != dateOnly(widget.today)) {
      // يوم جديد: نشيل تذكار ورسالة امبارح فوراً بدل ما يفضلوا ظاهرين لحد ما الجديد يتحمّل
      setState(() {
        _readings = null;
        _stories = null;
        _ci.value = 0;
        _saying = null;
        _sayingShift = 0;
        _verse = null;
      });
      _load();
    }
  }

  @override
  void dispose() {
    _rot?.cancel();
    _ci.dispose();
    _retry?.cancel();
    super.dispose();
  }

  Timer? _retry;

  Future<void> _load() async {
    _loadReadings();
    _syncCalendarWidget(); // من الجدول المحلي فوراً، وبعدها بالاسم الكامل لما القراءات توصل
    await _loadVerse();
  }

  /// ويدجت التقويم: تذكار النهارده وصورته (نفس اللي ظاهر في الصفحة).
  Future<void> _syncCalendarWidget() async {
    final day = dateOnly(widget.today);
    final com = _commemoration;
    String? url;
    try {
      url = await SaintImages.instance.imageUrl(com.wiki, com.title, widget.today);
    } catch (_) {
      url = null;
    }
    if (!mounted || dateOnly(widget.today) != day) return;
    await CalendarWidgetSync.sync(widget.today, full: com, imageUrl: url);
  }

  /// قراءات اليوم (إنجيل القداس) وسنكسار اليوم من st-demiana.com وقول للآباء. لو الشبكة مش موجودة بنجرّب تاني كل نص دقيقة.
  void _loadReadings() {
    _retry?.cancel();
    final day = dateOnly(widget.today);
    synaxariumStories(day).then((st) {
      if (mounted && dateOnly(widget.today) == day) {
        setState(() => _stories = st);
        _syncCalendarWidget();
        _warmImages();
      }
    }).catchError((_) {
      if (mounted && dateOnly(widget.today) == day) _retry = Timer(const Duration(seconds: 30), _loadReadings);
    });
    _loadSaying();
    KatamerosRepository.instance.day(day).then((r) {
      if (mounted && dateOnly(widget.today) == day) {
        setState(() => _readings = r);
        _syncCalendarWidget(); // اسم قديس اليوم من السنكسار الكامل
      }
    }).catchError((_) {
      if (mounted && dateOnly(widget.today) == day) _retry = Timer(const Duration(seconds: 30), _loadReadings);
    });
  }

  Future<void> _loadSaying({bool next = false}) async {
    if (next) _sayingShift++;
    final day = dateOnly(widget.today);
    try {
      final f = await DemianaRepository.instance.sayingFor(widget.today, shift: _sayingShift);
      if (mounted && dateOnly(widget.today) == day) setState(() => _saying = f);
    } catch (_) {/* القول إضافة: لو مش متاح مابنعرضش حاجة */}
  }

  Future<void> _loadVerse({bool forceNew = false}) async {
    setState(() => _verseFailed = false);
    final day = dateOnly(widget.today);
    try {
      final v = await BibleRepository.instance.dailyVerse(widget.today, forceNew: forceNew);
      if (!mounted || dateOnly(widget.today) != day) return;
      setState(() => _verse = v);
      widget.onVerseLoaded(v);
    } catch (_) {
      if (mounted) setState(() => _verseFailed = true);
    }
  }

  Commemoration get _commemoration {
    final local = Synaxarium.forDate(widget.today);
    final stories = _stories ?? const <SaintStory>[];
    if (local.generic && stories.isNotEmpty) {
      final more = stories.length - 1;
      return Commemoration(
        stories.first.title,
        more > 0 ? 'و${ar(more)} ${more == 1 ? 'تذكار آخر' : 'تذكارات أخرى'} في سنكسار اليوم' : 'سنكسار اليوم',
        Kind.saint,
        null, // اسم قديس من السنكسار الكامل: بتتدوّر في جدول ويكيميديا كومنز المتراجع (SaintImages)، ولو مافيش صورة الصليب
      );
    }
    return local;
  }

  /// كل تذكارات اليوم: تذكار الجدول المحلي + باقي تذكارات السنكسار الكامل (من غير تكرار).
  List<Commemoration> get _commemorations {
    final local = Synaxarium.forDate(widget.today);
    final stories = _stories ?? const <SaintStory>[];
    if (local.generic) {
      if (stories.isEmpty) return [local];
      final n = stories.length;
      return [
        for (var i = 0; i < n; i++)
          Commemoration(stories[i].title, n == 1 ? 'سنكسار اليوم' : 'تذكار ${ar(i + 1)} من ${ar(n)}', Kind.saint),
      ];
    }
    final others = stories.where((s) => !_sameCommemoration(local.title, s.title)).toList();
    if (others.isEmpty) return [local];
    return [local, for (final s in others) Commemoration(s.title, 'من سنكسار اليوم', Kind.saint)];
  }

  /// نفس التذكار بصياغتين؟ كلمات مشتركة كتير (من غير كلمات «نياحة/استشهاد/القديس…»).
  static bool _sameCommemoration(String a, String b) {
    const stop = {'نياحه', 'استشهاد', 'القديس', 'القديسه', 'الشهيد', 'الانبا', 'البابا', 'تذكار', 'عيد', 'الاب', 'مار', 'ابونا'};
    Set<String> toks(String s) => normalizeArabic(s).split(RegExp(r'\s+')).where((w) => w.length > 2 && !stop.contains(w)).toSet();
    final x = toks(a), y = toks(b);
    if (x.isEmpty || y.isEmpty) return false;
    final common = x.intersection(y).length;
    return common >= 2 || common == x.length || common == y.length;
  }

  /// نحمّل صور كل التذكارات قدام عشان التقليب ما يبانش فيه وميض.
  void _warmImages() {
    for (final c in _commemorations.skip(1)) {
      SaintImages.instance.imageUrl(c.wiki, c.title, widget.today).then((u) {
        if (u != null) SaintImages.instance.loadBytes(u);
      }).catchError((_) {});
    }
  }

  @override
  Widget build(BuildContext context) => _bookPage(context);

  /// مخطوطة/سهرانية: الرئيسية صفحة كتاب. من غير كروت إلا كارت «يُذاع الآن»،
  /// والأحمر (أو العسلي) للتاريخ القبطي وأرقام الآيات بس.
  Widget _bookPage(BuildContext context) {
    final c = context.colors;
    final today = widget.today;
    final coptic = CopticDate.fromGregorian(today);
    final v = _verse;
    final gospel = _readings?.liturgyGospel;

    final season = NativitySeason.of(today);
    final lent = LentSeason.of(today);
    final lentOn = lent.active || lent.comingSoon;
    final list = ListView(
      padding: EdgeInsets.fromLTRB(24, MediaQuery.paddingOf(context).top + 8, 24, 24 + DockInset.of(context)),
      children: [
        // أزرار الرأس دايرية بنفس شكل زرار الإعدادات (اللي عايم على الشمال)
        Row(children: [
          _TopButton(icon: Icons.calendar_month_outlined, tooltip: 'النتيجة والتقويم', onTap: widget.onOpenCalendar),
          const SizedBox(width: 8),
          _TopButton(icon: Icons.favorite_border, tooltip: 'المفضلة', onTap: widget.onOpenFavorites),
          if (widget.onOpenEasy != null) ...[
            const SizedBox(width: 8),
            _TopButton(icon: Icons.spa_outlined, tooltip: 'وضع الراحة', onTap: widget.onOpenEasy!),
          ],
        ]),
        const SizedBox(height: 12),
        // صورة قديس اليوم أو العيد ورا التاريخ والتذكار: من الشمال، بشفافية ٣٠٪، وبتتلاشى لنص الصفحة
        ValueListenableBuilder<int>(
          valueListenable: _ci,
          builder: (context, ci, _) {
            final coms = _commemorations;
            final i = ci % coms.length;
            final com = coms[i];
            return AnimatedSize(
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              clipBehavior: Clip.none, // الصورة بتمتد برّه حدود الكارت (لفوق وللجنبين)
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 700),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                child: KeyedSubtree(
                  key: ValueKey('$i|${com.title}'),
                  child: _SaintBackdrop(
          wiki: com.wiki,
          name: com.title,
          date: today,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text('${weekdayName(today)} ${ar(today.day)} ${gregorianMonths[today.month - 1]}', style: context.heading(size: 28)),
              ),
              const SizedBox(height: 2),
              Text('${ar(coptic.day)} ${coptic.monthName} ${ar(coptic.year)} للشهداء',
                  style: TextStyle(fontSize: 15, color: c.accent, fontFeatures: const [FontFeature.tabularFigures()])),
              const SizedBox(height: 8),
              InkWell(
                onTap: widget.onOpenSynaxarium,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(children: [
                    CopticCross(size: 12, color: c.textFaint),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(com.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: c.text)),
                        Text(com.detail, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: c.textFaint)),
                      ]),
                    ),
                    Icon(Icons.chevron_left, color: c.textFaint, size: 18),
                  ]),
                ),
              ),
              // نقط صغيرة بتبيّن عدد التذكارات والحالي (لو أكتر من واحد)
              if (coms.length > 1)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Row(children: [
                    for (var k = 0; k < coms.length; k++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsetsDirectional.only(end: 5),
                        width: k == i ? 16 : 5,
                        height: 5,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(3),
                          color: k == i ? c.accent : c.textFaint.withValues(alpha: .45),
                        ),
                      ),
                  ]),
                ),
          ]),
        ),
                ),
              ),
            );
          },
        ),
        if (lentOn) ...[
          LentCard(season: lent, onTap: widget.onOpenLent),
          const SizedBox(height: 4),
        ],
        _TonightTasbeha(
          today: today,
          onOpen: widget.onOpenTonight,
          nativity: !lentOn && (season.active || season.comingSoon) ? season : null,
          onNativity: widget.onOpenNativity,
        ),
        const _Ornament(),
        Text('رسالة اليوم', style: TextStyle(fontSize: 13, color: c.textFaint)),
        const SizedBox(height: 4),
        if (v != null) ...[
          GestureDetector(
            onTap: () => widget.onOpenChapter(v.ref),
            child: Text(v.text, style: context.scripture(size: 23).copyWith(height: 1.75)),
          ),
          const SizedBox(height: 6),
          // المرجع في سطر لوحده عشان اسم السفر ما يتقصش، والأزرار في سطر تحته
          Row(children: [
            Expanded(child: Text(v.ref.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, color: c.accent))),
            InkWell(
              onTap: () => widget.onOpenChapter(v.ref),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Text('النص كاملاً', style: TextStyle(fontSize: 13, color: c.textSoft)),
              ),
            ),
          ]),
          Row(children: [
            VerseActions(ref: v.ref, text: v.text),
            const Spacer(),
            RoundAction(
              icon: Icon(Icons.refresh, color: c.textFaint, size: 20),
              onTap: () => _loadVerse(forceNew: true),
              tooltip: 'رسالة أخرى',
            ),
          ]),
        ] else if (_verseFailed)
          Row(children: [
            Expanded(
              child: Text('تعذّر تحميل الرسالة، تأكد من الاتصال بالإنترنت ثم اضغط زر التحديث',
                  style: TextStyle(color: c.textSoft)),
            ),
            RoundAction(
              icon: Icon(Icons.refresh, color: c.textFaint, size: 20),
              onTap: () => _loadVerse(forceNew: true),
              tooltip: 'رسالة أخرى',
            ),
          ])
        else
          const SizedBox(height: 80, child: Center(child: CircularProgressIndicator(strokeWidth: 2))),
        if (_saying != null) ...[
          const SizedBox(height: 18),
          _SayingCard(saying: _saying!, onNext: () => _loadSaying(next: true)),
        ],
        const SizedBox(height: 14),
        _FollowVerseCard(onOpenChapter: widget.onOpenChapter),
        Builder(builder: (context) {
          // كمّل من حيث وقفت: آخر إصحاح فتحته في الكتاب المقدس
          final last = BibleMarks.instance.lastRead;
          if (last == null) return const SizedBox.shrink();
          return _PageRow(
            icon: AppIcon.bible,
            title: 'كمّل قراءتك',
            subtitle: '${last.bookName} ${ar(last.chapter)}',
            onTap: () => widget.onOpenChapter(VerseRef(last.book, last.chapter, 0)),
          );
        }),
        if (ReadingLog.instance.days.isNotEmpty) WhoSaidCard(onOpenChapter: widget.onOpenChapter),
        _PageRow(icon: AppIcon.prayer, title: 'أنا محتاج…', subtitle: 'قلقان؟ حزين؟ شاكر؟ اختار حالتك وهنطلّعلك كلمة وصلاة', onTap: widget.onOpenNeeds),
        ListenableBuilder(
          listenable: MemoryStore.instance ?? ChangeNotifier(),
          builder: (context, _) {
            final store = MemoryStore.instance;
            final due = store?.due().length ?? 0;
            final total = store?.items.length ?? 0;
            return _PageRow(
              icon: AppIcon.bible,
              title: 'حفظ الآيات',
              subtitle: total == 0 ? 'ابدأ بآية الأسبوع' : (due > 0 ? '${ar(due)} للمراجعة النهارده' : '${ar(total)} آية محفوظة'),
              onTap: widget.onOpenMemory,
            );
          },
        ),
        ListenableBuilder(
          listenable: Journal.instance,
          builder: (context, _) {
            final n = Journal.instance.items.length;
            return _PageRow(
              icon: AppIcon.study,
              title: 'يومياتي',
              subtitle: n == 0 ? 'اكتب تأملك في آية اليوم' : '${ar(n)} تأمل مكتوب',
              onTap: widget.onOpenJournal,
              last: true,
            );
          },
        ),
        const SizedBox(height: 20),
        MeditationCard(today: today, onOpen: widget.onOpenMeditation),
        const SizedBox(height: 16),
        if (gospel != null)
          _PageRow(
            icon: AppIcon.readings,
            title: 'إنجيل القداس اليوم',
            subtitle: '${gospel.book} ${ar(gospel.ref)}',
            onTap: widget.onOpenReadings,
            last: true,
          ),
        const SizedBox(height: 16),
        QuickTiles(onPrayers: widget.onOpenPrayers, onTasbeha: widget.onOpenTasbeha, onStations: widget.onOpenStations, onBooks: widget.onOpenBooks),
        const SizedBox(height: 16),
        _NowPlayingCard(onOpen: widget.onOpenRadio),
      ],
    );
    if (!season.active && !season.comingSoon && !lentOn) return list;
    // موسم الميلاد: سماء بنجوم ورا المحتوى
    return Stack(children: [
      Positioned(
        left: 0,
        right: 0,
        top: 0,
        child: lentOn
            ? SeasonSky(
                height: MediaQuery.paddingOf(context).top + 330,
                kind: lent.easterWeek ? SkyKind.easter : (lent.holyWeek ? SkyKind.passion : SkyKind.lent),
                tint: lent.easterWeek ? context.colors.navGlow : lentWeekColor(lent.inLent ? lent.week : 0, context.colors.isDark),
              )
            : SeasonSky(height: MediaQuery.paddingOf(context).top + 330, showStar: coptic.month == 4 && coptic.day == 29),
      ),
      list,
    ]);
  }
}

/// زرار دايري في رأس الرئيسية: نفس مقاس وشكل زرار الإعدادات العائم.
class _TopButton extends StatelessWidget {
  const _TopButton({required this.icon, required this.tooltip, required this.onTap});
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: tooltip,
      child: GestureDetector(
        onTap: () {
          SnowController.burstFrom(context);
          onTap();
        },
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(shape: BoxShape.circle, color: c.card.withValues(alpha: .9), border: Border.all(color: c.hairline)),
          child: Icon(icon, size: 21, color: c.textSoft),
        ),
      ),
    );
  }
}

/// صورة التذكار ورا رأس الصفحة: بتبدأ من شمال الشاشة بشفافية ٣٠٪ وبتتلاشى تدريجياً لحد نص الصفحة يمين،
/// ومن تحت كمان، فمافيش حافة واضحة. الصور من جدول متراجع (SaintImages)، ولو مافيش صورة الرأس بيفضل زي ما هو.
class _SaintBackdrop extends StatelessWidget {
  const _SaintBackdrop({required this.wiki, required this.name, required this.date, required this.child});
  final String? wiki;
  final String name;
  final DateTime date;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppSettings.instance,
      builder: (context, _) => _build(context),
    );
  }

  Widget _build(BuildContext context) {
    return FutureBuilder<String?>(
      // المفتاح بيخلّي صورة امبارح تختفي أول ما التذكار يتغيّر، مش تفضل لحد ما الجديدة تتحمّل
      key: ValueKey('$wiki|$name|${dateOnly(date)}'),
      future: SaintImages.instance.imageUrl(wiki, name, date),
      builder: (context, snap) {
        final url = snap.data;
        // لو التذكار مالوش صورة متراجعة (أو الصورة مافتحتش) بيظهر الصليب القبطي مكانها
        if (snap.connectionState != ConnectionState.done) return child;
        // تصميم الزجاج (اختياري من الإعدادات): الصورة بعرض الشاشة وبتتلاشى، والنص على كارت زجاجي تحتها
        if (url != null && AppSettings.instance.saintGlass) {
          return _GlassSaint(
            // الصورة بتتأقلم مع جودتها: واضحة بألوانها، ومنخفضة الدقة بحبر + غسلة لون
            photo: LayoutBuilder(
              builder: (context, img) => AdaptiveSaintPhoto(
                url: url,
                // أعلى شوية من التصميم القديم عشان الرأس يتحط في نص الإطار بتناسق
                alignment: SaintImages.focus(wiki, img.maxWidth, img.maxHeight) + const Alignment(0, -.25),
              ),
            ),
            child: child,
          );
        }
        // الصورة بشفافية من الشمال وبتتلاشى بتدرج خفيف ناحية اليمين، ومن فوق وتحت. مافيش صورة: الصليب القبطي
        return SaintBackdropLayer(
          dimmed: url == null,
          photo: url == null
              ? const _CrossBackdrop()
              : LayoutBuilder(
                  builder: (context, img) => SaintPhoto(
                    url: url,
                    alignment: SaintImages.focus(wiki, img.maxWidth, img.maxHeight),
                    fallback: const _CrossBackdrop(),
                  ),
                ),
          child: child,
        );
      },
    );
  }
}

/// تصميم «الصورة تذوب في الزجاج»: الصورة بعرض الشاشة وبتتلاشى من تحت،
/// والتاريخ والتذكار على كارت زجاجي ضبابي بفريم الثيم فوق آخرها.
class _GlassSaint extends StatelessWidget {
  const _GlassSaint({required this.photo, required this.child});
  final Widget photo, child;

  static const _photoH = 300.0;
  static const _overlap = 104.0; // قد إيه الكارت داخل على الصورة

  @override
  Widget build(BuildContext context) {
    // قد إيه فوق بداية الصورة لحد أعلى الشاشة (شريط الحالة + أزرار الرأس)
    final lift = MediaQuery.paddingOf(context).top + 72;
    return Stack(clipBehavior: Clip.none, children: [
      // امتداد ضبابي للصورة لفوق لحد أعلى الشاشة: ألوانها بتدوب في الخلفية من غير حافة
      Positioned(
        top: -26 - lift,
        left: -24,
        right: -24,
        height: _photoH + lift,
        child: IgnorePointer(
          child: ShaderMask(
            shaderCallback: (r) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, Colors.black, Colors.black, Colors.transparent],
              stops: [0, .55, .75, 1],
            ).createShader(r),
            blendMode: BlendMode.dstIn,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 34, sigmaY: 34, tileMode: TileMode.decal),
              child: Opacity(opacity: .5, child: photo),
            ),
          ),
        ),
      ),
      Positioned(
        top: -26, // مرفوعة عشان الرأس يتحط في المنتصف بتناسق
        left: -24,
        right: -24,
        height: _photoH,
        child: IgnorePointer(
          child: ShaderMask(
            shaderCallback: (r) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, Colors.black, Colors.black, Colors.transparent],
              stops: [0, .3, .62, 1],
            ).createShader(r),
            blendMode: BlendMode.dstIn,
            child: Opacity(opacity: .92, child: photo),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(top: _photoH - _overlap + 14),
        child: FrostedCard(padding: const EdgeInsets.fromLTRB(16, 12, 16, 6), child: child),
      ),
    ]);
  }
}

/// طبقة الصورة: من شمال الشاشة لحد ٦٢٪ من العرض، وبتمتد [lift] لفوق (لحد أعلى الشاشة)،
/// وبتتلاشى من فوق ومن تحت ومن اليمين. للمعاينة والاختبار منفصلة عن تحميل الصورة.
class SaintBackdropLayer extends StatelessWidget {
  const SaintBackdropLayer({super.key, required this.photo, required this.child, this.lift = 0, this.dimmed = false});
  final Widget photo, child;
  final double lift;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final w = (box.maxWidth + 24) * .62;
      return Stack(clipBehavior: Clip.none, children: [
        Positioned(
          top: -lift - 12,
          bottom: -8,
          left: -24, // لحد حافة الشاشة (هامش الصفحة ٢٤)
          width: w,
          child: IgnorePointer(
            child: ShaderMask(
              // من الشمال، وبتتلاشى لحد نص الصفحة يمين
              shaderCallback: (r) => const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Colors.black, Colors.black, Colors.transparent],
                stops: [0, .4, 1],
              ).createShader(r),
              blendMode: BlendMode.dstIn,
              child: ShaderMask(
                // من فوق ومن تحت بتتلاشى عشان مايبقاش فيه خط
                shaderCallback: (r) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black, Colors.black, Colors.transparent],
                  stops: [0, .08, .78, 1],
                ).createShader(r),
                blendMode: BlendMode.dstIn,
                child: Opacity(opacity: dimmed ? .4 : .46, child: photo),
              ),
            ),
          ),
        ),
        child,
      ]);
    });
  }
}

/// الصليب القبطي ورا التاريخ في الأيام اللي مالهاش صورة متراجعة: كامل من غير قص، لازق في الشمال.
class _CrossBackdrop extends StatelessWidget {
  const _CrossBackdrop();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 0, 4),
        child: Image.asset('assets/coptic_cross.png', fit: BoxFit.contain, alignment: Alignment.centerLeft),
      );
}

/// صليب قبطي صغير: كل ذراع ينتهي بثلاث كرات.
class CopticCross extends StatelessWidget {
  const CopticCross({super.key, this.size = 12, required this.color});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      SizedBox(width: size, height: size, child: CustomPaint(painter: _CopticCrossPainter(color)));
}

class _CopticCrossPainter extends CustomPainter {
  _CopticCrossPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    canvas.scale(size.width / 100, size.height / 100);
    for (var i = 0; i < 4; i++) {
      canvas.save();
      canvas.translate(50, 50);
      canvas.rotate(i * 1.5707963267948966);
      canvas.translate(-50, -50);
      canvas.drawRRect(RRect.fromLTRBR(44, 20, 56, 52, const Radius.circular(2)), p);
      canvas.drawCircle(const Offset(50, 15), 6.5, p);
      canvas.drawCircle(const Offset(41.5, 21.5), 5.5, p);
      canvas.drawCircle(const Offset(58.5, 21.5), 5.5, p);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _CopticCrossPainter old) => old.color != color;
}

/// فاصل الصفحة: خط رفيع وفي نصه صليب صغير.
class _Ornament extends StatelessWidget {
  const _Ornament();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Row(children: [
        Expanded(child: Divider(color: c.hairline)),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: CopticCross(size: 10, color: c.textFaint)),
        Expanded(child: Divider(color: c.hairline)),
      ]),
    );
  }
}

/// صف في الصفحة: أيقونة وعنوان ووصف، وفوقه خط رفيع.
class _PageRow extends StatelessWidget {
  const _PageRow({required this.icon, required this.title, required this.subtitle, required this.onTap, this.last = false});
  final AppIcon icon;
  final String title, subtitle;
  final VoidCallback onTap;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: c.hairline),
            bottom: last ? BorderSide(color: c.hairline) : BorderSide.none,
          ),
        ),
        child: Row(children: [
          AppIconView(icon, size: 20, color: c.textFaint),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: c.text)),
              Text(subtitle, style: TextStyle(fontSize: 12, color: c.textFaint)),
            ]),
          ),
          Icon(Icons.chevron_left, color: c.textFaint, size: 18),
        ]),
      ),
    );
  }
}

/// الكارت الوحيد في الصفحة: «يُذاع الآن»، أو الإذاعة لو مافيش حاجة شغالة.
class _NowPlayingCard extends StatelessWidget {
  const _NowPlayingCard({required this.onOpen});
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final player = RadioPlayer.instance;
    return GlassPanel(
      radius: 14,
      padding: const EdgeInsets.all(16),
      onTap: onOpen,
      child: ListenableBuilder(
        listenable: player,
        builder: (context, _) {
          final now = player.nowPlaying;
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // تبويب لوحده تحت مربعات الصلوات والإذاعات: صورة البابا واسم المكتبة
            Row(children: [
              PopeIcon(size: 40, color: c.text),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('المكتبة السمعية', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: c.text)),
                  Text('البابا شنودة الثالث', style: TextStyle(fontSize: 13, color: c.textSoft)),
                ]),
              ),
              Icon(Icons.chevron_left, color: c.textFaint, size: 20),
            ]),
            const SizedBox(height: 12),
            Container(height: 1, color: c.hairline),
            const SizedBox(height: 12),
            if (now != null)
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      if (player.isPlaying) ...[
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(shape: BoxShape.circle, color: c.isDark ? c.accent : c.text),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Text(player.isPlaying ? 'يُذاع الآن' : 'متوقف مؤقتاً', style: TextStyle(fontSize: 12, color: c.textFaint)),
                    ]),
                    const SizedBox(height: 2),
                    Text(now.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: c.text)),
                    Text(player.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: c.textFaint)),
                  ]),
                ),
                const SizedBox(width: 12),
                const FluidLight(spread: 18, child: PlayButton(size: 44)),
              ])
            else ...[
              Text('بث متواصل أو اختار عظة من المكتبة', style: TextStyle(fontSize: 13, color: c.textFaint)),
              const SizedBox(height: 12),
              Row(children: [
                Pill('بث متواصل', filled: true, onTap: () => player.startRadio()),
                const SizedBox(width: 8),
                Pill('تصفح العظات', onTap: onOpen),
              ]),
            ],
            if (player.error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(player.error!, style: TextStyle(fontSize: 12, color: c.textSoft)),
              ),
          ]);
        },
      ),
    );
  }
}

/// أزرار الآية: حفظ في المفضلة ومشاركة كصورة.
class VerseActions extends StatelessWidget {
  const VerseActions({super.key, required this.ref, required this.text, this.showCopy = false, this.spread = false, this.showMap = false});
  final VerseRef ref;
  final String text;
  final bool showCopy;

  /// زرار «خريطة الآية» (الروابط بين آياتك وتأملاتك).
  final bool showMap;

  /// بيوزّع الأزرار بالتساوي على عرض المكان (لوحة أدوات الآية)، بدل ما يتلموا في الطرف.
  final bool spread;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListenableBuilder(
      listenable: Favorites.instance,
      builder: (context, _) {
        final saved = Favorites.instance.contains(ref);
        final items = <Widget>[
          RoundAction(
            icon: Icon(saved ? Icons.favorite : Icons.favorite_border, color: saved ? c.saint : c.textFaint, size: 19),
            onTap: () => Favorites.instance.toggle(ref, text),
            tooltip: 'حفظ في المفضلة',
          ),
          if (MemoryStore.instance != null)
            ListenableBuilder(
              listenable: MemoryStore.instance!,
              builder: (context, _) {
                final mem = MemoryStore.instance!.contains(ref);
                return RoundAction(
                  icon: Icon(mem ? Icons.school : Icons.school_outlined, color: mem ? c.navGlow : c.textFaint, size: 19),
                  onTap: () {
                    if (mem) {
                      MemoryStore.instance!.remove(ref);
                    } else {
                      MemoryStore.instance!.add(ref, text);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اتضافت لحفظ الآيات، هتراجعها من الرئيسية')));
                    }
                  },
                  tooltip: mem ? 'شيل من حفظ الآيات' : 'احفظها للمراجعة',
                );
              },
            ),
          RoundAction(
            icon: Icon(Icons.edit_outlined, color: c.textFaint, size: 18),
            onTap: () => showJournalEditor(context, ref: ref, verse: text),
            tooltip: 'اكتب تأمل',
          ),
          RoundAction(
            icon: Icon(Icons.ios_share, color: c.textFaint, size: 18),
            onTap: () => VerseImage.share(context, ref, text),
            tooltip: 'مشاركة كصورة',
          ),
          if (showMap)
            RoundAction(
              icon: Icon(Icons.hub_outlined, color: c.textFaint, size: 18),
              onTap: () => showVerseMap(context, ref, text),
              tooltip: 'خريطة الآية',
            ),
          if (showCopy)
            RoundAction(
              icon: Icon(Icons.copy, color: c.text, size: 18),
              onTap: () => VerseImage.copy(context, ref, text),
              tooltip: 'نسخ',
            ),
        ];
        if (spread) return Row(children: [for (final w in items) Expanded(child: Center(child: w))]);
        return Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < items.length; i++) ...[if (i > 0) const SizedBox(width: 8), items[i]],
        ]);
      },
    );
  }
}

/// زر تشغيل/إيقاف ذهبي يتبع حالة المشغّل.
class PlayButton extends StatelessWidget {
  const PlayButton({super.key, this.size = 44});
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final player = RadioPlayer.instance;
    return ListenableBuilder(
      listenable: player,
      builder: (context, _) => RoundAction(
        size: size,
        color: c.live,
        tooltip: player.isPlaying ? 'إيقاف مؤقت' : 'تشغيل',
        onTap: player.toggle,
        icon: player.isBuffering || player.loadingId != null
            ? SizedBox(width: size * .45, height: size * .45, child: CircularProgressIndicator(strokeWidth: 2, color: c.onLive))
            : AppIconView(player.isPlaying ? AppIcon.pause : AppIcon.play, size: size * .5, color: c.onLive),
      ),
    );
  }
}


/// قول من أقوال الآباء تحت رسالة اليوم (من st-demiana.com).
class _SayingCard extends StatelessWidget {
  const _SayingCard({required this.saying, required this.onNext});
  final FatherSaying saying;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 8),
      decoration: BoxDecoration(border: Border(right: BorderSide(color: c.accent, width: 3))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('من أقوال الآباء', style: TextStyle(fontSize: 12, color: c.textFaint)),
        const SizedBox(height: 4),
        Text('«${saying.text}»', style: context.scripture(size: 18)),
        Row(children: [
          Expanded(child: Text(saying.father, style: TextStyle(fontSize: 13, color: c.accent))),
          RoundAction(icon: Icon(Icons.ios_share, color: c.textFaint, size: 18), onTap: () => VerseImage.shareQuote(context, saying.text, saying.father), tooltip: 'مشاركة كصورة'),
          RoundAction(icon: Icon(Icons.refresh, color: c.textFaint, size: 20), onTap: onNext, tooltip: 'قول آخر'),
        ]),
      ]),
    );
  }
}


/// زرار تسبحة الليلة: بيظهر في ليالي كيهك والأصوام والأعياد وبياخدك مباشرة لأول لحن في اليوم.
class _TonightTasbeha extends StatefulWidget {
  const _TonightTasbeha({required this.today, required this.onOpen, this.nativity, this.onNativity});
  final DateTime today;
  final void Function(TasbehaBook book, TasbehaDay day) onOpen;

  /// لو في موسم صوم الميلاد: كارته بيتحط جنب كارت التسبحة كمربعين.
  final NativitySeason? nativity;
  final VoidCallback? onNativity;

  @override
  State<_TonightTasbeha> createState() => _TonightTasbehaState();
}

class _TonightTasbehaState extends State<_TonightTasbeha> {
  final _lib = TasbehaRepository.instance.load();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final nat = widget.nativity;
    return FutureBuilder<TasbehaLibrary>(
      future: _lib,
      builder: (context, snap) {
        final t = snap.data?.occasion(widget.today);
        if (t == null) {
          // مفيش تسبحة الليلة: كارت الصوم لوحده عريض
          return nat == null
              ? const SizedBox.shrink()
              : Padding(padding: const EdgeInsets.only(bottom: 4), child: NativityCard(season: nat, onTap: widget.onNativity!));
        }
        if (nat != null) {
          // مربعين جنب بعض: الصوم يمين، وتسبحة الليلة شمال
          return Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 4),
            child: IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(child: NativityCard(season: nat, onTap: widget.onNativity!, compact: true)),
                const SizedBox(width: 10),
                Expanded(
                  child: FrostedCard(
                    padding: const EdgeInsets.all(14),
                    onTap: () => widget.onOpen(t.book, t.day),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Row(children: [
                        Icon(Icons.nights_stay_outlined, color: c.accent, size: 30),
                        const Spacer(),
                        Icon(Icons.chevron_left, color: c.textFaint),
                      ]),
                      const SizedBox(height: 10),
                      Text(t.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.text)),
                      const SizedBox(height: 2),
                      Text(t.subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: c.textSoft)),
                      const SizedBox(height: 4),
                      Text('ابدأ ›', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.accent)),
                    ]),
                  ),
                ),
              ]),
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 4),
          child: FrostedCard(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
            onTap: () => widget.onOpen(t.book, t.day),
            child: Row(children: [
              Icon(Icons.nights_stay_outlined, color: c.accent, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t.title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.text)),
                  Text(t.subtitle, style: TextStyle(fontSize: 12, color: c.textSoft)),
                ]),
              ),
              Text('ابدأ', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: c.accent)),
              Icon(Icons.chevron_left, color: c.accent, size: 20),
            ]),
          ),
        );
      },
    );
  }
}


/// «آية تتبعك»: من آياتك المحفوظة، بتتغير حسب وقت اليوم (كلمات مفتاحية في نص الآية نفسها، مفيش نص مؤلَّف).
class _FollowVerseCard extends StatelessWidget {
  const _FollowVerseCard({required this.onOpenChapter});
  final ValueChanged<VerseRef> onOpenChapter;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListenableBuilder(
      listenable: Listenable.merge([Favorites.instance, MemoryStore.instance ?? ChangeNotifier()]),
      builder: (context, _) {
        final f = followVerseNow();
        if (f == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: GestureDetector(
            onTap: () => onOpenChapter(f.ref),
            child: GlassPanel(
              radius: 18,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(Icons.auto_awesome, size: 15, color: c.accent),
                  const SizedBox(width: 6),
                  Expanded(child: Text(f.reason, style: TextStyle(fontSize: 12, color: c.textFaint))),
                ]),
                const SizedBox(height: 6),
                Text(f.text, maxLines: 4, overflow: TextOverflow.ellipsis, style: context.scripture(size: 18).copyWith(height: 1.7)),
                const SizedBox(height: 4),
                Text(f.ref.label, style: TextStyle(fontSize: 13, color: c.accent)),
              ]),
            ),
          ),
        );
      },
    );
  }
}

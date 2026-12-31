import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/coptic.dart';
import '../data/bible.dart';
import '../data/meditations.dart';
import '../data/prayers.dart';
import '../data/reminders.dart';
import '../data/updater.dart';
import '../data/store.dart';
import '../data/tasbeha.dart';
import '../native/native_bridge.dart';
import '../audio/radio_player.dart';
import 'glass.dart';
import 'icons.dart';
import 'season_theme.dart';
import 'cross_scrollbar.dart';
import 'screens/easy_mode.dart';
import 'screens/bible.dart';
import 'screens/books.dart';
import '../data/books.dart';
import 'screens/calendar.dart';
import 'screens/home.dart';
import 'screens/meditation.dart';
import 'screens/prayers.dart';
import 'screens/stations.dart';
import 'pinch_zoom.dart';
import 'update_dialog.dart';
import 'screens/journal.dart';
import 'snow.dart';
import 'splash.dart';
import '../data/tasbeha_habits.dart';
import 'screens/tasbeha_order.dart';
import 'screens/new_year.dart';
import 'screens/more.dart';
import 'screens/year_summary.dart';
import 'screens/radio.dart';
import 'screens/reading_plans.dart';
import 'screens/readings.dart';
import 'screens/tasbeha.dart';
import 'screens/study.dart';
import 'screens/nativity.dart';
import 'screens/lent.dart';
import 'screens/memory.dart';
import 'screens/search.dart';
import 'bible_map.dart';
import 'ref_text.dart';
import 'intro.dart';
import 'theme.dart';
import 'keep_awake.dart';
import 'screens/needs.dart';
import '../data/needs.dart';
import '../data/memory.dart';
import '../core/season.dart';
import '../data/study.dart';
import '../data/quiz.dart';
import '../data/reading_plans.dart';

/// شاشات فرعية تُفتح فوق التبويبات.
sealed class SubScreen {
  const SubScreen();
}

class ChapterOverlay extends SubScreen {
  const ChapterOverlay(this.ref, {this.highlight = ''});
  final VerseRef ref;

  /// كلمة البحث اللي فتحت الصفحة (تتظلّل في النص).
  final String highlight;
}

class SynaxariumBrowseOverlay extends SubScreen {
  const SynaxariumBrowseOverlay();
}

class SynaxariumOverlay extends SubScreen {
  const SynaxariumOverlay(this.date);
  final DateTime date;
}

class FavoritesOverlay extends SubScreen {
  const FavoritesOverlay();
}

class RadioOverlay extends SubScreen {
  const RadioOverlay();
}

class MeditationOverlay extends SubScreen {
  const MeditationOverlay(this.meditation);
  final Meditation meditation;
}

class PrayersOverlay extends SubScreen {
  const PrayersOverlay();
}

class AgpeyaPrayerOverlay extends SubScreen {
  const AgpeyaPrayerOverlay(this.prayer, {this.highlight = ''});
  final Prayer prayer;
  final String highlight;
}

class LiturgyOverlay extends SubScreen {
  const LiturgyOverlay(this.liturgy);
  final Liturgy liturgy;
}

class LiturgyPartOverlay extends SubScreen {
  const LiturgyPartOverlay(this.liturgy, this.parts, this.index);
  final Liturgy liturgy;
  final List<LiturgyPart> parts;
  final int index;
}

class StationsOverlay extends SubScreen {
  const StationsOverlay();
}

class BooksOverlay extends SubScreen {
  const BooksOverlay();
}

class BookCategoryOverlay extends SubScreen {
  const BookCategoryOverlay(this.category);
  final BookCategory category;
}

class BookOverlay extends SubScreen {
  const BookOverlay(this.book);
  final LibraryBook book;
}

class BookReaderOverlay extends SubScreen {
  const BookReaderOverlay(this.book);
  final LibraryBook book;
}

class ReadingPlansOverlay extends SubScreen {
  const ReadingPlansOverlay();
}

class ReadingPlanOverlay extends SubScreen {
  const ReadingPlanOverlay(this.plan);
  final ReadingPlan plan;
}

/// بيشيل مؤشر التمدد/التوهج عند حافة السكرول (السحب لتحت للبحث ليه كبسولته الخاصة).
class _NoStretchBehavior extends MaterialScrollBehavior {
  const _NoStretchBehavior();
  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) => child;
}

class SearchOverlay extends SubScreen {
  const SearchOverlay([this.query = '', this.scope, this.fromTop = false]);
  final String query;

  /// القسم اللي البحث يبدأ منه (حسب الشاشة اللي فتحته)، وnull يعني كل التطبيق.
  final String? scope;

  /// اتفتح بالسحب لتحت: بينزل من فوق بدل ما يقفز من زرار البحث.
  final bool fromTop;
}

class BibleMapOverlay extends SubScreen {
  const BibleMapOverlay();
}

class SettingsPageOverlay extends SubScreen {
  const SettingsPageOverlay(this.page);
  final String page;
}

class SettingsOverlay extends SubScreen {
  const SettingsOverlay();
}

class CalendarOverlay extends SubScreen {
  const CalendarOverlay();
}

class JournalOverlay extends SubScreen {
  const JournalOverlay();
}

class NewYearOverlay extends SubScreen {
  const NewYearOverlay();
}

class EasyOverlay extends SubScreen {
  const EasyOverlay();
}

class YearSummaryOverlay extends SubScreen {
  const YearSummaryOverlay();
}

class NeedsOverlay extends SubScreen {
  const NeedsOverlay();
}

class NeedOverlay extends SubScreen {
  const NeedOverlay(this.need);
  final Need need;
}

class MemoryOverlay extends SubScreen {
  const MemoryOverlay();
}

class MemoryReviewOverlay extends SubScreen {
  const MemoryReviewOverlay(this.queue);
  final List<MemoryVerse> queue;
}

class LentOverlay extends SubScreen {
  const LentOverlay();
}

class HolyWeekOverlay extends SubScreen {
  const HolyWeekOverlay();
}

class NativityOverlay extends SubScreen {
  const NativityOverlay();
}

class StudyBookOverlay extends SubScreen {
  const StudyBookOverlay(this.book);
  final StudyBook book;
}

class StudyGuideOverlay extends SubScreen {
  const StudyGuideOverlay(this.guide);
  final StudyGuide guide;
}

class StudyReaderOverlay extends SubScreen {
  const StudyReaderOverlay(this.docs, this.index, this.book);
  final List<StudyDoc> docs;
  final int index;
  final StudyBook? book;
}

class QuizSessionOverlay extends SubScreen {
  const QuizSessionOverlay(this.title, this.questions);
  final String title;
  final List<QuizQuestion> questions;
}

class TasbehaOverlay extends SubScreen {
  const TasbehaOverlay();
}

class TasbehaBookOverlay extends SubScreen {
  const TasbehaBookOverlay(this.book);
  final TasbehaBook book;
}

class TasbehaDayOverlay extends SubScreen {
  const TasbehaDayOverlay(this.book, this.day);
  final TasbehaBook book;
  final TasbehaDay day;
}

class TasbehaOrderOverlay extends SubScreen {
  const TasbehaOrderOverlay(this.book, this.day);
  final TasbehaBook book;
  final TasbehaDay day;
}

class TasbehaReaderOverlay extends SubScreen {
  const TasbehaReaderOverlay(this.book, this.day, this.index, {this.highlight = ''});
  final TasbehaBook book;
  final TasbehaDay day;
  final int index;
  final String highlight;
}

class Shell extends StatefulWidget {
  const Shell({super.key, required this.onThemeChanged});
  final VoidCallback onThemeChanged;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  int _tab = 0;
  // التبويبات اللي اتفتحت بتفضل محفوظة (سكرول وحالة) بدل ما تتبني من الأول كل مرة
  final _built = <int>{0};
  final _scrolls = List.generate(4, (_) => ScrollController());
  bool _dockShown = true;
  // درجة لمّ الشريط (٠ مفتوح … ١ متلم): بتمشي مع السكرول بالتدريج، ولما يقف بتكمّل لأقرب حالة
  final _dockK = ValueNotifier<double>(0);
  late final AnimationController _dockAnim = AnimationController(vsync: this, duration: const Duration(milliseconds: 320))
    ..addListener(() => _dockK.value = _dockFrom + (_dockTo - _dockFrom) * Curves.easeOutCubic.transform(_dockAnim.value));
  double _dockFrom = 0, _dockTo = 0;

  void _settleDock(double to) {
    final shown = to == 0;
    if (_dockShown != shown) setState(() => _dockShown = shown);
    if ((_dockK.value - to).abs() < .005) {
      _dockAnim.stop();
      _dockK.value = to;
      return;
    }
    _dockFrom = _dockK.value;
    _dockTo = to;
    _dockAnim.forward(from: 0);
  }
  bool _intro = !AppSettings.instance.introSeen;
  bool _splash = true;
  DateTime? _lastBack;
  final _overlays = <SubScreen>[];
  // مربع البحث بيعيش في الشريط السفلي مكان التبويبات
  final _searchCtl = TextEditingController();
  final _searchFocus = FocusNode();
  DateTime _today = DateTime.now();
  Timer? _dayTicker;
  DailyVerse? _lastVerse;

  String get _todayKey => '${_today.year}-${_today.month}-${_today.day}';

  List<NavTab> get _tabs => [
        const NavTab(label: 'الرئيسية', icon: AppIconView(AppIcon.home)),
        const NavTab(label: 'الكتاب', icon: AppIconView(AppIcon.bible)),
        NavTab(
            label: 'القراءات',
            icon: const AppIconView(AppIcon.readings),
            badge: _tab != 2 && AppSettings.instance.readingsSeen != _todayKey),
        NavTab(
            label: 'دراسة',
            icon: const AppIconView(AppIcon.study),
            badge: (MemoryStore.instance?.due().length ?? 0) > 0),
      ];

  void _go(int i) {
    setState(() {
      _tab = i;
      _built.add(i);
      _dockShown = true;
      _dockAnim.stop();
      _dockK.value = 0;
    });
    if (i == 2) AppSettings.instance.readingsSeen = _todayKey;
  }

  /// الضغط على التبويب المفتوح تاني: يرجع لأول الصفحة.
  void _toTop(int i) {
    final c = _scrolls[i];
    if (c.hasClients && c.offset > 0) {
      c.animateTo(0, duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
    }
    if (_dockK.value > 0 || !_dockShown) _settleDock(0);
  }

  /// البحث بيبدأ في القسم اللي إنت فيه (الكتاب → الكتاب المقدس…)، وتقدر تغيّره بالشرائح.
  String? _searchScope() {
    final top = _overlays.isEmpty ? null : _overlays.last;
    return switch (top) {
      ChapterOverlay() || BibleMapOverlay() => 'الكتاب المقدس',
      PrayersOverlay() || AgpeyaPrayerOverlay() || LiturgyOverlay() || LiturgyPartOverlay() => 'الأجبية',
      TasbehaOverlay() || TasbehaBookOverlay() || TasbehaDayOverlay() || TasbehaOrderOverlay() || TasbehaReaderOverlay() => 'التسبحة',
      SynaxariumOverlay() || SynaxariumBrowseOverlay() => 'السنكسار والأعياد',
      RadioOverlay() => 'العظات',
      StudyBookOverlay() || StudyGuideOverlay() || StudyReaderOverlay() => 'الدراسة',
      QuizSessionOverlay() => 'المسابقات',
      null => switch (_tab) { 1 => 'الكتاب المقدس', 3 => 'الدراسة', _ => null },
      _ => null,
    };
  }

  void _openSearch({bool fromTop = false}) => _open(SearchOverlay('', _searchScope(), fromTop));

  // ───────── السحب لتحت من أي شاشة لفتح البحث ─────────
  static const _pullThreshold = 84.0;
  final _pull = ValueNotifier<double>(0);
  bool _pullArmed = false;

  // ───────── الضغط على أعلى الشاشة يرجّع لأول الصفحة (زي iOS) ─────────
  // أندرويد مابيوصّلش لمسة شريط الحالة نفسه للتطبيق، فالمنطقة اللي تحته مباشرة (منطقة التلاشي) هي اللي بتلقط اللمس.
  ScrollPosition? _activePos;

  void _scrollTopTap() {
    ScrollPosition? p = _overlays.isEmpty ? (_scrolls[_tab].hasClients ? _scrolls[_tab].position : null) : _activePos;
    if (p == null || !p.hasPixels || p.pixels <= p.minScrollExtent + 1) return;
    p.animateTo(p.minScrollExtent, duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic);
    if (_dockK.value > 0 || !_dockShown) _settleDock(0);
  }

  bool _onPull(ScrollNotification n) {
    if (n.depth == 0 && n.metrics.axis == Axis.vertical) {
      final s = n.context == null ? null : Scrollable.maybeOf(n.context!);
      if (s != null) _activePos = s.position;
    }
    if (_overlays.isNotEmpty && _overlays.last is SearchOverlay) return false;
    if (_intro || _splash || n.metrics.axis != Axis.vertical) return false;
    final m = n.metrics;
    if (n is OverscrollNotification && n.dragDetails != null && n.overscroll < 0) {
      _pull.value += -n.overscroll;
    } else if (n is ScrollUpdateNotification && n.dragDetails != null) {
      // iOS: السكرول بيعدّي الحافة بدل ما يقف عندها
      _pull.value = m.pixels < m.minScrollExtent ? (m.minScrollExtent - m.pixels) : 0;
    } else if (n is ScrollEndNotification) {
      final fire = _pull.value >= _pullThreshold;
      _pull.value = 0;
      _pullArmed = false;
      if (fire) _openSearch(fromTop: true);
      return false;
    } else {
      return false;
    }
    if (!_pullArmed && _pull.value >= _pullThreshold) {
      _pullArmed = true;
      HapticFeedback.mediumImpact();
    } else if (_pullArmed && _pull.value < _pullThreshold) {
      _pullArmed = false;
    }
    return false;
  }

  Widget _pullHint(BuildContext context) {
    final c = context.colors;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: IgnorePointer(
        child: ValueListenableBuilder<double>(
          valueListenable: _pull,
          builder: (context, v, _) {
            if (v < 8) return const SizedBox.shrink();
            final t = (v / _pullThreshold).clamp(0.0, 1.0);
            final ready = v >= _pullThreshold;
            return Padding(
              padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 8 + 26 * t),
              child: Center(
                child: Opacity(
                  opacity: (t * 1.4).clamp(0.0, 1.0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: c.card,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: c.accent.withValues(alpha: ready ? .9 : .4)),
                      boxShadow: [BoxShadow(color: c.accent.withValues(alpha: (ready ? .5 : .25) * t), blurRadius: 22, spreadRadius: ready ? 2 : 0)],
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.search, size: 18, color: c.accent),
                      const SizedBox(width: 8),
                      Text(ready ? 'سيب للبحث' : 'اسحب للبحث',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: ready ? c.accent : c.textSoft)),
                    ]),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    if (n is ScrollUpdateNotification) {
      final d = n.scrollDelta ?? 0;
      final px = n.metrics.pixels;
      if (px <= 40) {
        if (_dockK.value > 0 && !_dockAnim.isAnimating) _settleDock(0);
      } else if (d != 0) {
        // السكرول بالإصبع: الشريط بيقفل لما تنزل ويفتح لما تطلع، بالتدريج على قد المسافة
        _dockAnim.stop();
        _dockK.value = (_dockK.value + d / 170).clamp(0.0, 1.0);
      }
    } else if (n is ScrollEndNotification) {
      if (n.metrics.pixels <= 40) {
        _settleDock(0);
      } else if (_dockK.value > 0 && _dockK.value < 1) {
        _settleDock(_dockK.value > .5 ? 1 : 0);
      } else {
        _settleDock(_dockK.value);
      }
    }
    return false;
  }

  void _shortcuts(int i) {
    final items = <(IconData, String, SubScreen)>[
      ...switch (i) {
        0 => [
            (Icons.self_improvement_outlined, 'الصلوات', const PrayersOverlay()),
            (Icons.radio_outlined, 'الراديو والعظات', const RadioOverlay()),
            (Icons.edit_note_outlined, 'يومياتي', const JournalOverlay()),
            (Icons.event_outlined, 'التقويم', const CalendarOverlay()),
          ],
        1 => [
            if (BibleMarks.instance.lastRead != null)
              (Icons.bookmark_outline, 'كمّل من آخر مكان', ChapterOverlay(BibleMarks.instance.lastRead!)),
            (Icons.search, 'بحث في الكتاب', const SearchOverlay('', 'الكتاب المقدس')),
            (Icons.favorite_border, 'المفضلة', const FavoritesOverlay()),
            (Icons.menu_book_outlined, 'خطط القراءة', const ReadingPlansOverlay()),
          ],
        2 => [
            (Icons.auto_stories_outlined, 'سنكسار النهارده', SynaxariumOverlay(_today)),
            (Icons.calendar_month_outlined, 'تصفّح السنكسار', const SynaxariumBrowseOverlay()),
          ],
        _ => [
            (Icons.map_outlined, 'خريطة الكتاب', const BibleMapOverlay()),
            (Icons.psychology_outlined, 'حفظ الآيات', const MemoryOverlay()),
            (Icons.volunteer_activism_outlined, 'محتاج إيه النهارده', const NeedsOverlay()),
          ],
      },
    ];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final c = ctx.colors;
        return SafeArea(
          child: Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: c.hairline),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text('اختصارات ${_tabs[i].label}',
                      style: TextStyle(color: c.textFaint, fontSize: 13, fontWeight: FontWeight.w600)),
                ),
              ),
              for (final it in items)
                ListTile(
                  leading: Icon(it.$1, color: c.accent),
                  title: Text(it.$2, style: TextStyle(color: c.text, fontSize: 16)),
                  onTap: () {
                    Navigator.pop(ctx);
                    _open(it.$3);
                  },
                ),
            ]),
          ),
        );
      },
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AppSettings.instance.addListener(_onSettings);
    // مؤقّت واحد لنص الليل مابيشتغلش والتطبيق في الخلفية أو الموبايل نايم، فاليوم كان بيفضل زي ما هو.
    // بنقارن التاريخ كل شوية، وكمان أول ما التطبيق يرجع للواجهة.
    _dayTicker = Timer.periodic(const Duration(seconds: 20), (_) => _checkDay());
    NativeBridge.onLaunchRef((ref) => _open(ChapterOverlay(ref)));
    // وضع الراحة شغّال: التطبيق بيفتح عليه
    if (AppSettings.instance.easyMode) _overlays.add(const EasyOverlay());
    // زرار التشغيل في ويدجت الإذاعة
    NativeBridge.onResumeRadio = RadioPlayer.instance.resumeLast;
    NativeBridge.takeResume().then((yes) {
      if (yes) RadioPlayer.instance.resumeLast();
    });
    NativeBridge.takeLaunchRef().then((ref) {
      if (ref != null) _open(ChapterOverlay(ref));
    });
    // إشعار تذكير الصلاة بيفتح الصلاة نفسها
    NativeBridge.onOpenPrayer = _openPrayerById;
    NativeBridge.takeLaunchPrayer().then((id) {
      if (id != null) _openPrayerById(id);
    });
    final s = AppSettings.instance;
    NativeBridge.scheduleMorning(s.morningEnabled, s.morningMinutes);
    Reminders.sync();
    // أول أسبوع في يناير: شاشة رأس السنة مرة واحدة
    shouldShowNewYear(DateTime.now()).then((yes) {
      if (yes && mounted && !_overlays.any((o) => o is NewYearOverlay)) _open(const NewYearOverlay());
    });
    // تحديث من GitHub: فحص عند فتح التطبيق، وإشعار «نسخة جديدة» بيفتح نفس الشاشة
    NativeBridge.onOpenUpdate = () => _checkUpdate(force: true);
    NativeBridge.takeLaunchUpdate().then((yes) {
      if (yes) _checkUpdate(force: true);
    });
    Updater.instance.init().then((_) {
      // أول ما يتفتح التطبيق: لو فيه نسخة جديدة يسأل «تحديث الآن» ولا «لاحقاً»، وبيسأل تاني في كل فتحة لحد ما يتحدّث
      if (s.autoUpdate) _checkUpdate(force: true);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkDay();
      if (RadioPlayer.instance.isPlaying) RadioPlayer.instance.refreshNotificationState(); // ممكن يكون فعّلها من الإعدادات
    } else {
      RadioPlayer.instance.saveNow(); // مكان العظة يتحفظ لو التطبيق اتقفل
    }
  }

  bool _updateShowing = false;

  /// يفحص GitHub ويعرض شاشة التحديث لو فيه نسخة أحدث. بعد «لاحقاً» مابيعرضهاش تاني في فتح التطبيق
  /// (لكن [force]، من الإشعار أو الإعدادات، بيعرضها).
  Future<void> _checkUpdate({bool force = false}) async {
    final u = await Updater.instance.check(force: force);
    if (u == null || !mounted || _updateShowing) return;
    if (!force && await Updater.instance.dismissedBuild(u.build)) return;
    if (!mounted) return;
    _updateShowing = true;
    await showUpdateDialog(context, u);
    _updateShowing = false;
  }

  Future<void> _openPrayerById(String id) async {
    if (id == 'newyear') {
      if (mounted) _open(const NewYearOverlay());
      return;
    }
    // إشعار تذكير القراءة: «bible:كتاب.إصحاح»
    if (id.startsWith('bible:')) {
      final p = id.substring(6).split('.');
      final b = int.tryParse(p.first), c = int.tryParse(p.last);
      if (b != null && c != null && mounted) _open(ChapterOverlay(VerseRef(b, c, 1)));
      return;
    }
    final agpeya = await AgpeyaRepository.instance.load();
    final prayer = agpeya.hours.where((p) => p.id == id).firstOrNull;
    if (prayer != null && mounted) _open(AgpeyaPrayerOverlay(prayer));
  }

  void _checkDay() {
    final now = DateTime.now();
    if (!mounted || dateOnly(now) == dateOnly(_today)) return;
    setState(() => _today = now);
    Reminders.sync(); // نافذة الأعياد القادمة بتتحرك مع اليوم
  }

  double _scale = AppSettings.instance.readingScale;

  /// حجم الخط اتغيّر (بالقرص أو من الخيارات): الشاشات بتقراه وقت الرسم، فنعيد بناء المحتوى.
  void _onSettings() {
    final s = AppSettings.instance.readingScale;
    if (s == _scale) return;
    _scale = s;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    AppSettings.instance.removeListener(_onSettings);
    WidgetsBinding.instance.removeObserver(this);
    _dayTicker?.cancel();
    for (final c in _scrolls) {
      c.dispose();
    }
    _dockAnim.dispose();
    _dockK.dispose();
    _searchCtl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _open(SubScreen o) {
    if (o is SearchOverlay) {
      _searchCtl.value = TextEditingValue(text: o.query, selection: TextSelection.collapsed(offset: o.query.length));
      if (o.query.isEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => _searchFocus.requestFocus());
    }
    setState(() {
      _activePos = null;
      _overlays.add(o);
      _dockShown = true;
      _dockAnim.stop();
      _dockK.value = 0;
    });
  }

  /// وضع الراحة: بيتشغّل ويفضل شغّال (التطبيق بيفتح عليه) لحد ما تضغط «الرئيسية» أو «إيقاف».
  void _enterEasy() {
    AppSettings.instance.easyMode = true;
    if (_overlays.isNotEmpty && _overlays.last is EasyOverlay) return;
    _open(const EasyOverlay());
  }

  void _exitEasy() {
    AppSettings.instance.easyMode = false;
    setState(() {
      _activePos = null;
      _overlays.clear();
    });
    _go(0);
  }

  /// «قراءات اليوم» من وضع الراحة: بنقفل شاشة الراحة ونفتح التبويب، والرجوع منه بيرجّعنا لوضع الراحة.
  void _easyReadings() {
    setState(() {
      _activePos = null;
      _overlays.clear();
    });
    _go(2);
  }

  void _back() {
    if (_overlays.isNotEmpty && _overlays.last is SearchOverlay) _searchFocus.unfocus();
    setState(() {
      _activePos = null;
      _overlays.removeLast();
    });
  }

  Future<void> _openChapterCommentary(int bibleBook, int chapter) async {
    final cat = await StudyCatalog.load();
    final book = cat.books.where((b) => b.bibleNumber == bibleBook).firstOrNull;
    if (book == null || !mounted) return;
    final docs = [if (book.intro != null) cat.intro(book), for (var i = 1; i <= book.chapters; i++) cat.chapter(book, i)];
    _open(StudyReaderOverlay(docs, (book.intro != null ? 1 : 0) + chapter - 1, book));
  }

  /// تحديث الويدجتس وإشعار القفل برسالة اليوم نفسها.
  void _syncWidgets([DailyVerse? v]) {
    final verse = v ?? _lastVerse;
    if (verse == null) return;
    _lastVerse = verse;
    final c = CopticDate.fromGregorian(_today);
    NativeBridge.updateWidgets(
      copticLabel: c.label,
      copticDay: ar(c.day),
      copticMonth: '${c.monthName} ${ar(c.year)} ش',
      verse: verse,
      lockNotification: AppSettings.instance.lockNotification,
    );
  }

  Widget _tabBody(int tab) => switch (tab) {
        0 => HomeScreen(
            today: _today,
            onOpenChapter: (r) => _open(ChapterOverlay(r)),
            onOpenSynaxarium: () => _open(SynaxariumOverlay(_today)),
            onOpenReadings: () => _go(2),
            onOpenFavorites: () => _open(const FavoritesOverlay()),
            onOpenRadio: () => _open(const RadioOverlay()),
            onOpenMeditation: (m) => _open(MeditationOverlay(m)),
            onOpenPrayers: () => _open(const PrayersOverlay()),
            onOpenStations: () => _open(const StationsOverlay()),
            onOpenBooks: () => _open(const BooksOverlay()),
            onOpenTasbeha: () => _open(const TasbehaOverlay()),
            onOpenTonight: (b, d) => _open(TasbehaReaderOverlay(b, d, 0)),
            onOpenCalendar: () => _open(const CalendarOverlay()),
            onOpenJournal: () => _open(const JournalOverlay()),
            onVerseLoaded: _syncWidgets,
            onOpenNativity: () => _open(const NativityOverlay()),
            onOpenLent: () => _open(const LentOverlay()),
            onOpenMemory: () => _open(const MemoryOverlay()),
            onOpenSearch: _openSearch,
            onOpenNeeds: () => _open(const NeedsOverlay()),
            onOpenEasy: _enterEasy,
          ),
        1 => BibleScreen(onOpenChapter: (r) => _open(ChapterOverlay(r))),
        2 => KeepAwake(active: _tab == 2 && _overlays.isEmpty, child: ReadingsScreen(today: _today, onOpenSynaxarium: (d) => _open(SynaxariumOverlay(d)))),
        _ => StudyScreen(
            onOpenBook: (b) => _open(StudyBookOverlay(b)),
            onOpenDoc: (d, i, b) => _open(StudyReaderOverlay(d, i, b)),
            onOpenGuide: (g) => _open(StudyGuideOverlay(g)),
            onOpenQuiz: (t, q) => _open(QuizSessionOverlay(t, q)),
            onOpenMap: () => _open(const BibleMapOverlay()),
          ),
      };

  /// زرار الإعدادات العائم بيظهر في كل مكان إلا في الإعدادات نفسها وشاشات القراءة الكاملة.
  bool _showGear(SubScreen? top) => switch (top) {
        SettingsOverlay() ||
        SettingsPageOverlay() ||
        EasyOverlay() ||
        ChapterOverlay() ||
        StudyReaderOverlay() ||
        TasbehaReaderOverlay() ||
        AgpeyaPrayerOverlay() ||
        LiturgyPartOverlay() ||
        BookReaderOverlay() ||
        QuizSessionOverlay() ||
        MemoryReviewOverlay() ||
        BibleMapOverlay() =>
          false,
        _ => true,
      };

  Widget _overlayBody(SubScreen o) => switch (o) {
        NewYearOverlay() => NewYearScreen(onBack: _back),
        ChapterOverlay(:final ref, :final highlight) =>
          KeepAwake(child: ChapterScreen(key: ValueKey(ref), start: ref, highlight: highlight, onBack: _back, onOpenCommentary: _openChapterCommentary)),
        SynaxariumOverlay(:final date) => SynaxariumScreen(
            start: date,
            onBack: _back,
            onBrowse: () => _open(const SynaxariumBrowseOverlay()),
          ),
        SynaxariumBrowseOverlay() => SynaxariumBrowseScreen(
            today: _today,
            onBack: _back,
            onOpenDate: (d) {
              _back();
              _open(SynaxariumOverlay(d));
            },
          ),
        FavoritesOverlay() => FavoritesScreen(onOpenChapter: (r) => _open(ChapterOverlay(r)), onBack: _back),
        RadioOverlay() => RadioScreen(onBack: _back),
        MeditationOverlay(:final meditation) => MeditationScreen(meditation: meditation, onBack: _back),
        PrayersOverlay() => PrayersScreen(
            onBack: _back,
            onOpenPrayer: (p) => _open(AgpeyaPrayerOverlay(p)),
            onOpenLiturgy: (l) => _open(LiturgyOverlay(l)),
          ),
        AgpeyaPrayerOverlay(:final prayer, :final highlight) => AgpeyaPrayerScreen(prayer: prayer, highlight: highlight, onBack: _back),
        LiturgyOverlay(:final liturgy) => LiturgyScreen(
            liturgy: liturgy,
            onBack: _back,
            onOpenPart: (parts, i) => _open(LiturgyPartOverlay(liturgy, parts, i)),
          ),
        LiturgyPartOverlay(:final liturgy, :final parts, :final index) =>
          LiturgyPartScreen(liturgy: liturgy, parts: parts, index: index, onBack: _back),
        StationsOverlay() => StationsScreen(onBack: _back),
        BooksOverlay() => BooksScreen(
            onBack: _back,
            onOpenCategory: (cat) => _open(BookCategoryOverlay(cat)),
            onOpenBook: (b) => _open(BookOverlay(b)),
          ),
        BookCategoryOverlay(:final category) =>
          BookCategoryScreen(category: category, onBack: _back, onOpenBook: (b) => _open(BookOverlay(b))),
        BookOverlay(:final book) => BookScreen(book: book, onBack: _back, onRead: () => _open(BookReaderOverlay(book))),
        BookReaderOverlay(:final book) => BookReaderScreen(book: book, onBack: _back),
        ReadingPlansOverlay() => ReadingPlansScreen(onBack: _back, onOpenPlan: (p) => _open(ReadingPlanOverlay(p))),
        ReadingPlanOverlay(:final plan) =>
          ReadingPlanScreen(plan: plan, onBack: _back, onOpenChapter: (ref) => _open(ChapterOverlay(ref))),
        BibleMapOverlay() => BibleMapScreen(onBack: _back, onVerse: (r) => _open(ChapterOverlay(r)), onOpenCommentary: _openChapterCommentary),
        SettingsPageOverlay(:final page) => MoreScreen(
            page: page,
            onBack: _back,
            onOpenPage: (_) {},
            onOpenIntro: () => setState(() => _intro = true),
            onOpenFavorites: () => _open(const FavoritesOverlay()),
            onOpenJournal: () => _open(const JournalOverlay()),
            onOpenSummary: () => _open(const YearSummaryOverlay()),
            onOpenEasy: _enterEasy,
            onOpenReadingPlans: () => _open(const ReadingPlansOverlay()),
            onSettingsChanged: () {
              widget.onThemeChanged();
              _syncWidgets();
            },
          ),
        SettingsOverlay() => MoreScreen(
            onBack: _back,
            onOpenPage: (p) => _open(SettingsPageOverlay(p)),
            onOpenIntro: () => setState(() => _intro = true),
            onOpenFavorites: () => _open(const FavoritesOverlay()),
            onOpenJournal: () => _open(const JournalOverlay()),
            onOpenSummary: () => _open(const YearSummaryOverlay()),
            onOpenEasy: _enterEasy,
            onOpenReadingPlans: () => _open(const ReadingPlansOverlay()),
            onSettingsChanged: () {
              widget.onThemeChanged();
              _syncWidgets();
            },
          ),
        CalendarOverlay() => CalendarScreen(today: _today, onBack: _back),
        JournalOverlay() => JournalScreen(onBack: _back, onOpenRef: (r) => _open(ChapterOverlay(r))),
        YearSummaryOverlay() => YearSummaryScreen(onBack: _back),
        EasyOverlay() => EasyScreen(
            onExit: _exitEasy,
            onReadings: _easyReadings,
            onPrayers: () => _open(const PrayersOverlay()),
            onTasbeha: () => _open(const TasbehaOverlay()),
            onRadio: () => _open(const RadioOverlay()),
            onVerse: (r) => _open(ChapterOverlay(r)),
          ),
        NeedsOverlay() => NeedsScreen(onBack: _back, onOpen: (n) => _open(NeedOverlay(n))),
        NeedOverlay(:final need) => NeedScreen(
            need: need,
            onBack: _back,
            onVerse: (r) => _open(ChapterOverlay(r)),
            onPrayer: _openPrayerById,
            onSermons: (q) => _open(SearchOverlay(q)),
          ),
        SearchOverlay(:final query, :final scope) => SearchScreen(
            controller: _searchCtl,
            initialQuery: query,
            scope: scope,
            onBack: _back,
            today: _today,
            actions: SearchActions(
              onVerse: (r, q) => _open(ChapterOverlay(r, highlight: q)),
              onPrayer: (p, q) => _open(AgpeyaPrayerOverlay(p, highlight: q)),
              onTasbeha: (h, q) => _open(TasbehaReaderOverlay(h.book, h.day, h.index, highlight: q)),
              onFeast: (d) => _open(SynaxariumOverlay(d)),
              onSermon: (sm) {
                RadioPlayer.instance.play(sm);
                _open(const RadioOverlay());
              },
              onStudyBook: (b) => _open(StudyBookOverlay(b)),
              onQuestion: (q) => _open(QuizSessionOverlay('سؤال من نتيجة البحث', [q])),
            ),
          ),
        MemoryOverlay() => MemoryScreen(onBack: _back, onReview: (q) => _open(MemoryReviewOverlay(q))),
        MemoryReviewOverlay(:final queue) => MemoryReviewScreen(queue: queue, onBack: _back),
        LentOverlay() => LentScreen(
            today: _today,
            onBack: _back,
            onOpenReadings: () {
              _overlays.clear();
              _go(2);
            },
            onOpenHolyWeek: () => _open(const HolyWeekOverlay()),
            onOpenVerse: () {
              final v = LentSeason.verseFor(LentSeason.of(_today));
              if (v != null) _open(ChapterOverlay(v));
            },
          ),
        HolyWeekOverlay() => HolyWeekScreen(today: _today, onBack: _back),
        NativityOverlay() => NativityScreen(
            today: _today,
            onBack: _back,
            onOpenTasbeha: () => _open(const TasbehaOverlay()),
            onOpenReadings: () {
              _overlays.clear();
              _go(2);
            },
            onOpenProphecy: () {
              final s = NativitySeason.of(_today);
              if (s.inFast) _open(ChapterOverlay(NativitySeason.verseForDay(s.dayOfFast)));
            },
          ),
        StudyBookOverlay(:final book) => StudyBookScreen(
            book: book,
            onBack: _back,
            onOpenDoc: (d, i, b) => _open(StudyReaderOverlay(d, i, b)),
            onOpenQuiz: (t, q) => _open(QuizSessionOverlay(t, q)),
          ),
        StudyGuideOverlay(:final guide) =>
          StudyGuideScreen(guide: guide, onBack: _back, onOpenDoc: (d, i, b) => _open(StudyReaderOverlay(d, i, b))),
        StudyReaderOverlay(:final docs, :final index, :final book) =>
          KeepAwake(child: StudyReaderScreen(docs: docs, index: index, book: book, onBack: _back)),
        QuizSessionOverlay(:final title, :final questions) => QuizSessionScreen(title: title, questions: questions, onBack: _back),
        TasbehaOverlay() => TasbehaScreen(
            onBack: _back,
            onOpenBook: (b) => _open(TasbehaBookOverlay(b)),
            onRead: (b, d, i) => _open(TasbehaReaderOverlay(b, d, i)),
          ),
        TasbehaBookOverlay(:final book) =>
          TasbehaBookScreen(book: book, onBack: _back, onOpenDay: (d) => _open(TasbehaDayOverlay(book, d))),
        TasbehaDayOverlay(:final book, :final day) => TasbehaDayScreen(
            book: book,
            day: day,
            onBack: _back,
            onOpenPiece: (i) => _open(TasbehaReaderOverlay(book, day, i)),
            onOpenOrder: () => _open(TasbehaOrderOverlay(book, day))),
        TasbehaOrderOverlay(:final book, :final day) => TasbehaOrderScreen(
            dayName: day.name,
            bookTitle: book.title,
            defaultOrder: [for (final p in day.pieces) p.id],
            current: [for (final p in TasbehaHabits.instance.piecesOf(book, day)) p.id],
            titles: {for (final p in day.pieces) p.id: p.title},
            onSave: (ids) {
              TasbehaHabits.instance.saveOrder(book, day, ids);
              _back();
            },
            onReset: () {
              TasbehaHabits.instance.resetOrder(book, day);
              _back();
            },
            onBack: _back),
        TasbehaReaderOverlay(:final book, :final day, :final index, :final highlight) =>
          TasbehaReaderScreen(book: book, day: day, index: index, highlight: highlight, onBack: _back),
      };

  @override
  Widget build(BuildContext context) {
    final top = _overlays.isEmpty ? null : _overlays.last;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    // مساحة الشريط السفلي: المحتوى ينتهي فوقه ولا يظهر شيء خلفه
    final barArea = bottomBarHeight(context) + safeBottom;

    return PopScope(
      // الرجوع: صفحة فرعية → اللي قبلها، تبويب تاني → الرئيسية، والرئيسية → ضغطتين للخروج
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_splash) {
          setState(() => _splash = false);
        } else if (_intro) {
          setState(() => _intro = false);
          AppSettings.instance.introSeen = true;
        } else if (_overlays.isNotEmpty) {
          _back();
        } else if (_tab != 0) {
          _go(0);
          if (AppSettings.instance.easyMode) _open(const EasyOverlay());
        } else {
          final now = DateTime.now();
          if (_lastBack != null && now.difference(_lastBack!) < const Duration(seconds: 2)) {
            SystemNavigator.pop();
            return;
          }
          _lastBack = now;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(
              content: const Text('اضغط رجوع مرة تانية للخروج', textAlign: TextAlign.center),
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
              margin: EdgeInsets.fromLTRB(60, 0, 60, barArea + 20),
            ));
        }
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        // أي نص فيه مرجع آية (الشرح…) بيفتح الأصحاح من هنا، والضغطة المطوّلة بتعمل معاينة
        body: RefScope(
          onOpen: (r) => _open(ChapterOverlay(r)),
          child: Stack(children: [
          const Positioned.fill(child: Wallpaper()),
          const Positioned.fill(child: SeasonSky()),
          Positioned.fill(
            // المحتوى بيبدأ تحت منطقة التلاشي، فالتغبيش يلمس بس اللي بيطلع لفوق وأنت بتعمل سكرول
            // قرص بإصبعين يكبّر ويصغّر خط القراءة في كل الشاشات
            // من غير تأثير التمدد بتاع أندرويد: كان بيعزل طبقة المحتوى فتضيع تغبيش الكروت الزجاجية وقت السحب لتحت
            child: ScrollConfiguration(
              behavior: const _NoStretchBehavior(),
              child: NotificationListener<ScrollNotification>(
              onNotification: _onPull,
              child: CrossScrollbar(
              resetKey: top ?? _tab,
              enabled: top != null || _tab != 0, // مايظهرش في الرئيسية
              topInset: MediaQuery.paddingOf(context).top + StatusBarFade.fade + 70,
              bottomInset: barArea + 30,
              child: PinchZoom(
              enabled: top is! BibleMapOverlay,
              child: MediaQuery(
              data: MediaQuery.of(context).copyWith(
                padding: MediaQuery.paddingOf(context).copyWith(top: MediaQuery.paddingOf(context).top + StatusBarFade.fade),
              ),
              child: Stack(children: [
                // التبويبات فاضلة في الشجرة حتى لو صفحة فرعية فوقها، فمكان السكرول والحالة مايضيعوش
                Positioned.fill(
                  child: Offstage(
                    offstage: top != null,
                    child: TickerMode(
                      enabled: top == null,
                      child: ListenableBuilder(
                        listenable: RadioPlayer.instance,
                        builder: (context, _) {
                          final p = RadioPlayer.instance;
                          final mini = DockPlayer.visible(p) ? DockPlayer.height + 10 : 0.0;
                          // المحتوى ممتد لحد حافة الشاشة تحت الكبسولة الزجاجية (عشان التغبيش يبان)،
                          // والصفحات بتزوّد DockInset على آخر السكرول
                          return DockInset(
                            bottom: barArea + mini - 8,
                            child: NotificationListener<ScrollNotification>(
                              onNotification: _onScroll,
                              child: IndexedStack(index: _tab, children: [
                                for (var i = 0; i < 4; i++)
                                  _built.contains(i)
                                      ? TickerMode(
                                          enabled: i == _tab,
                                          child: PrimaryScrollController(controller: _scrolls[i], child: _tabBody(i)),
                                        )
                                      : const SizedBox.shrink(),
                              ]),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: AnimatedSwitcher(
                    duration: Duration(milliseconds: top is SearchOverlay ? 340 : 250),
                    reverseDuration: const Duration(milliseconds: 260),
                    switchInCurve: Curves.linear,
                    switchOutCurve: Curves.linear,
                                        transitionBuilder: (child, anim) {
                      final isSearch = (child.key as ValueKey?)?.value is SearchOverlay;
                      if (!isSearch) return FadeTransition(opacity: anim, child: child);
                      // البحث بيطلع من تحت (من مكان الشريط)، ولما يتقفل بينزل ناحيته
                      final rise = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
                      return FadeTransition(
                        opacity: rise,
                        child: SlideTransition(position: Tween(begin: const Offset(0, .06), end: Offset.zero).animate(rise), child: child),
                      );
                    },
                    child: top != null
                        ? KeyedSubtree(key: ValueKey(top), child: _overlayBody(top))
                        : const SizedBox.shrink(key: ValueKey('none')),
                  ),
                ),
              ]),
            ),
            ),
            ),
            ),
            ),
          ),
          _pullHint(context),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.paddingOf(context).top + StatusBarFade.fade,
            child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: _scrollTopTap),
          ),
          // ثلج الشتا: في الرئيسية بس، وبيتجمع على حافة الشريط السفلي
          Positioned.fill(
            child: ListenableBuilder(
              listenable: RadioPlayer.instance,
              builder: (context, _) {
                final show = top == null &&
                    _tab == 0 &&
                    !_intro &&
                    !_splash &&
                    AppSettings.instance.snow &&
                    SnowSeason.active(_today);
                final mini = DockPlayer.visible(RadioPlayer.instance) ? DockPlayer.height + 10 : 0.0;
                return Offstage(
                  offstage: !show,
                  child: TickerMode(
                    enabled: show,
                    child: SnowLayer(
                      floor: _dockShown ? barArea + mini : barArea,
                      dockK: _dockK,
                      dark: context.colors.isDark,
                      active: show,
                    ),
                  ),
                );
              },
            ),
          ),
          const Positioned(left: 0, right: 0, top: 0, child: StatusBarFade()),
          // الإعدادات من أي شاشة: زرار عائم فوق الشمال (ما عدا شاشات القراءة الكاملة، عشان مايغطيش أدواتها)
          if (!_intro && _showGear(top))
            Positioned(
              // نفس خط وحافة أزرار الرأس على اليمين (المحتوى بيبدأ تحت منطقة التلاشي وبهامش ٢٤)
              left: 24,
              top: MediaQuery.paddingOf(context).top + StatusBarFade.fade + 8,
              child: Semantics(
                button: true,
                label: 'الإعدادات',
                child: GestureDetector(
                  onTap: () {
                    SnowController.burst(Offset(44, MediaQuery.paddingOf(context).top + StatusBarFade.fade + 28));
                    _open(const SettingsOverlay());
                  },
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: context.colors.card.withValues(alpha: .9),
                      border: Border.all(color: context.colors.hairline),
                    ),
                    child: Icon(Icons.settings_outlined, size: 21, color: context.colors.textSoft),
                  ),
                ),
              ),
            ),
          if (top == null || top is SearchOverlay) ...[
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: BottomNavBar(
                selectedIndex: _tab,
                collapse: _dockK,
                onExpand: () => _settleDock(0),
                tabs: _tabs,
                above: DockPlayer(onOpen: () => _open(const RadioOverlay())),
                compactAbove: DockPlayer(onOpen: () => _open(const RadioOverlay()), compact: true),
                searchMode: top is SearchOverlay,
                searchController: _searchCtl,
                searchFocus: _searchFocus,
                searchHint: 'اكتب كلمة أو اسم قديس أو لحن',
                onSearchClose: _back,
                onTabSelected: _go,
                onTabReselected: _toTop,
                onTabLongPress: _shortcuts,
                onTapAt: SnowController.burst,
                actionIcon: const Icon(Icons.search_rounded),
                actionLabel: 'بحث',
                onAction: _openSearch,
              ),
            ),
          ],
          if (_intro)
            Positioned.fill(
              child: IntroScreen(onDone: () {
                AppSettings.instance.introSeen = true;
                setState(() => _intro = false);
              }),
            ),
          if (_splash) Positioned.fill(child: StartupSplash(onDone: () => setState(() => _splash = false))),
        ]),
        ),
      ),
    );
  }
}

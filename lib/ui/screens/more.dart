import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../audio/audio_levels.dart';
import '../../audio/radio_player.dart';
import '../../core/coptic.dart';
import '../../data/tasbeha_habits.dart';
import '../../data/bible.dart';
import '../../data/image_search.dart';
import '../../data/journal.dart';
import '../../data/reminders.dart';
import '../../data/store.dart';
import '../../data/updater.dart';
import '../../native/native_bridge.dart';
import '../accent_picker.dart';
import '../../core/synaxarium.dart';
import '../../data/saint_images.dart';
import '../bible_reminder_settings.dart';
import '../glass.dart';
import '../theme.dart';
import '../update_dialog.dart';
import 'home.dart' show VerseActions;

/// المزيد: المفضلة والإعدادات وتحميل الكتاب المقدس.
class MoreScreen extends StatefulWidget {
  const MoreScreen({super.key, this.page, required this.onOpenPage, required this.onOpenFavorites, required this.onOpenJournal, required this.onOpenSummary, required this.onOpenEasy, required this.onOpenReadingPlans, required this.onSettingsChanged, required this.onOpenIntro, this.onBack});
  final VoidCallback? onBack;

  /// null = الرئيسية، أو اسم قسم (look/notify/sound/updates/offline).
  final String? page;
  final ValueChanged<String> onOpenPage;
  final VoidCallback onOpenIntro;
  final VoidCallback onOpenFavorites, onOpenJournal, onOpenSummary, onOpenEasy;
  final VoidCallback onOpenReadingPlans;
  final VoidCallback onSettingsChanged;

  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  final settings = AppSettings.instance;
  bool? _offline;
  double? _progress;
  String? _downloadError;

  @override
  void initState() {
    super.initState();
    BibleRepository.instance.isOffline().then((v) {
      if (mounted) setState(() => _offline = v);
    });
  }

  Future<void> _download() async {
    setState(() {
      _progress = 0;
      _downloadError = null;
    });
    try {
      await BibleRepository.instance.downloadOffline((p) {
        if (mounted) setState(() => _progress = p);
      });
      _offline = await BibleRepository.instance.isOffline();
    } catch (e) {
      _downloadError = 'تعذّر التحميل، حاول مرة أخرى';
    }
    if (mounted) setState(() => _progress = null);
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: settings.morningMinutes ~/ 60, minute: settings.morningMinutes % 60),
    );
    if (t == null) return;
    settings.morningMinutes = t.hour * 60 + t.minute;
    NativeBridge.scheduleMorning(settings.morningEnabled, settings.morningMinutes);
    setState(() {});
  }

  static String _fmt(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    return '${ar(h % 12 == 0 ? 12 : h % 12)}:${ar(m.toString().padLeft(2, '0'))} ${h < 12 ? 'صباحاً' : 'مساءً'}';
  }

  /// يختار وقت جديد ويرجّعه، أو null لو المستخدم لغى.
  Future<int?> _pickMinutes(int current) async {
    final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60));
    return t == null ? null : t.hour * 60 + t.minute;
  }

  /// صف التحديث: فحص يدوي، أو النسخة الجديدة لو لقيناها.
  void _pushUpdateOptions() => NativeBridge.setUpdateOptions(settings.autoUpdate, settings.betaUpdates, auto: settings.bgInstall, wifiOnly: settings.updateWifiOnly);

  /// آخر نتيجة تركيب (من أندرويد): بتفيد لو التحديث قفل من غير ما يتركّب، عشان نعرف السبب.
  Widget _installStatus() => FutureBuilder<String>(
        future: NativeBridge.installStatus(),
        builder: (context, snap) {
          final t = snap.data ?? '';
          if (t.isEmpty) return const SizedBox.shrink();
          return _item('آخر محاولة تركيب', t, () => setState(() {}));
        },
      );

  Widget _updateItem() {
    final up = Updater.instance;
    return ListenableBuilder(
      listenable: up,
      builder: (context, _) {
        final u = up.available;
        if (up.checking) return _item('جارٍ فحص التحديثات…', 'لحظة', () {});
        if (u != null) {
          return _item('نسخة جديدة ${ar(u.version)}', 'اضغط للتحديث', () => showUpdateDialog(context, u));
        }
        return _item(
          up.failed ? 'تعذّر فحص التحديثات' : 'فحص التحديثات الآن',
          up.failed
              ? 'تأكد من الاتصال بالإنترنت، واضغط للمحاولة تاني'
              : up.installed > 0
                  ? 'النسخة الحالية ${ar('2.1.${up.installed}')}'
                  : 'غير متاح على الجهاز ده',
          () async {
            final found = await up.check(force: true);
            if (!context.mounted) return;
            if (found != null) {
              showUpdateDialog(context, found);
            } else if (!up.failed) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('أنت على آخر نسخة')));
            }
          },
        );
      },
    );
  }

  Widget _hourRow(PrayerHour h) {
    final c = context.colors;
    final on = settings.hourOn(h.id);
    final at = settings.hourAt(h.id, h.defaultMinutes);
    return InkWell(
      onTap: on
          ? () async {
              final m = await _pickMinutes(at);
              if (m == null) return;
              settings.setHourAt(h.id, m);
              Reminders.sync();
            }
          : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(h.name, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.text)),
              Text(on ? '${_fmt(at)} • اضغط لتغيير الوقت' : 'متوقف', style: TextStyle(fontSize: 12, color: c.textSoft)),
            ]),
          ),
          AppSwitch(
            value: on,
            label: 'تذكير ${h.name}',
            onChanged: (v) {
              settings.setHourOn(h.id, v);
              Reminders.sync();
            },
          ),
        ]),
      ),
    );
  }

  /// أقسام الإعدادات: كل قسم صفحة فرعية (الرئيسية فيها قايمة قصيرة بس).
  static const pageTitles = {
    'look': 'المظهر والخط',
    'notify': 'التذكيرات والإشعارات',
    'sound': 'الصوت والخلفية',
    'updates': 'التحديثات',
    'offline': 'الكتاب بدون إنترنت',
  };

  int get _remindersOn =>
      prayerHours.where((h) => settings.hourOn(h.id)).length +
      [settings.bibleReminder, settings.verseReminder, settings.feastReminders, settings.morningEnabled, settings.lockNotification].where((x) => x).length;

  Widget _tile(IconData icon, String label, VoidCallback onTap) {
    final c = context.colors;
    return Expanded(
      child: GlassPanel(
        radius: 20,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        onTap: onTap,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 26, color: c.accent),
          const SizedBox(height: 7),
          Text(label, maxLines: 2, textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, height: 1.3, fontWeight: FontWeight.w600, color: c.text)),
        ]),
      ),
    );
  }

  Widget _cat(IconData icon, String title, String subtitle, String page) {
    final c = context.colors;
    return InkWell(
      onTap: () => widget.onOpenPage(page),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Row(children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: c.accent.withValues(alpha: .13), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, size: 21, color: c.accent),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.text)),
              Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: c.textSoft)),
            ]),
          ),
          Icon(Icons.chevron_left, color: c.textSoft),
        ]),
      ),
    );
  }

  List<Widget> _home(BuildContext context) {
    final c = context.colors;
    final up = Updater.instance;
    return [
      ScreenHeader('الإعدادات', onBack: widget.onBack),
      Row(children: [
        _tile(Icons.favorite_border_rounded, 'المفضلة', widget.onOpenFavorites),
        const SizedBox(width: 10),
        _tile(Icons.edit_note_rounded, 'يومياتي', widget.onOpenJournal),
        const SizedBox(width: 10),
        _tile(Icons.auto_graph_rounded, 'سنتك مع الكتاب', widget.onOpenSummary),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        _tile(Icons.checklist_rounded, 'خطط القراءة', widget.onOpenReadingPlans),
        const SizedBox(width: 10),
        _tile(Icons.spa_outlined, 'وضع الراحة', widget.onOpenEasy),
        const SizedBox(width: 10),
        _tile(Icons.explore_outlined, 'جولة تعريفية', widget.onOpenIntro),
      ]),
      _label('المظهر'),
      AppSegmented(
        labels: [for (final t in ThemeChoice.values) t.label],
        selectedIndex: settings.theme.index,
        onSelected: (i) {
          settings.theme = ThemeChoice.values[i];
          widget.onSettingsChanged();
        },
      ),
      const SizedBox(height: 14),
      _group(null, [
        _cat(Icons.palette_outlined, 'المظهر والخط', '${settings.theme.label} · ${settings.scriptureFont ? 'خط أميري' : 'خط عادي'}', 'look'),
        _cat(Icons.notifications_none_rounded, 'التذكيرات والإشعارات', _remindersOn == 0 ? 'كلها متوقفة' : '${ar(_remindersOn)} شغّالة', 'notify'),
        _cat(Icons.graphic_eq_rounded, 'الصوت والخلفية', 'الإذاعة في الخلفية والبحث في الصور', 'sound'),
        _cat(Icons.cloud_download_outlined, 'الكتاب بدون إنترنت', _offline == true ? 'محمّل على الجهاز' : 'غير محمّل', 'offline'),
        _cat(Icons.system_update_alt_rounded, 'التحديثات', '${settings.autoUpdate ? 'تلقائي' : 'يدوي'}${up.installed > 0 ? ' · ${ar('2.1.${up.installed}')}' : ''}', 'updates'),
      ]),
      const SizedBox(height: 18),
          Text(
            'النصوص: ترجمة فاندايك (bolls.life) • القطمارس والسنكسار: katameros.app • العظات: popeshenouda.org.eg • الصور: ويكيبيديا',
            style: TextStyle(fontSize: 11, height: 1.6, color: c.textFaint),
          ),
    ];
  }

  List<Widget> _look() => [
          AccentPicker(onChanged: widget.onSettingsChanged),
          const SizedBox(height: 10),
          _toggle('ضوء متزامن مع الإيقاع', 'الضوء اللي بيظهر والصوت شغال يتحرك مع الصوت نفسه. أندرويد بيطلب إذن الميكروفون، والتطبيق مابيسجّلش حاجة', settings.syncLight, (v) async {
            if (!v) {
              settings.syncLight = false;
              return;
            }
            final ok = await AudioLevels.enableSync();
            if (!ok && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('من غير الإذن الضوء هيفضل يتنفس بإيقاع هادي لوحده')));
            }
          }),
          _toggle('الثلج في الشتا', 'ثلج هادي في الرئيسية من صوم الميلاد لحد آخر يناير، وفرقعة لما تلمس أيقونة', settings.snow, (v) => settings.snow = v),
          _toggle('تصميم صورة التذكار الجديد', 'الصورة بعرض الشاشة وبتدوب في الخلفية، والتاريخ والتذكار في كارت زجاجي. لو الصورة منخفضة الجودة بتتعرض بحبر بلون الثيم بدل ما تبان مبكسلة. مقفول = التصميم القديم', settings.saintGlass, (v) => settings.saintGlass = v),
          _toggle('خط أميري للآيات', 'خط عربي جميل للنصوص المقدسة', settings.scriptureFont, (v) => settings.scriptureFont = v),
          const SizedBox(height: 10),
          _readingSize(),
          _toggle('القبطي المعرّب', 'يظهر في مربع منفصل تحت العربي في الخولاجي والتسبحة', settings.showCoptic, (v) => settings.showCoptic = v),
          _label('التسبحة'),
          ListenableBuilder(
            listenable: TasbehaHabits.instance,
            builder: (context, _) {
              final h = TasbehaHabits.instance;
              return Column(children: [
                _toggle('اقتراح اللحن التالي', 'في آخر اللحن يظهر لك اللحن اللي بتروحله عادةً بعده. بيتعلّم من قراءتك على جهازك بس', h.suggestOn, (v) => h.suggestOn = v),
                _group(null, [
                  _item('مسح الترتيب اللي اتعلمه', h.learned == 0 ? 'لسه ماتعلّمش حاجة' : 'اتعلّم ${ar(h.learned)} انتقال. المسح مابيلمسش ترتيباتك المحفوظة', () async {
                    if (h.learned == 0) return;
                    h.clearLearned();
                    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اتمسح اللي اتعلّمه')));
                  }),
                ]),
              ]);
            },
          ),
      ];

  List<Widget> _sound() => [
          _group(null, [
            _item('التشغيل التلقائي', 'في شاومي وHyperOS: فعّله عشان الإذاعة ماتقفش بعد ما تخرج', () => NativeBridge.openBackgroundSettings('autostart')),
            _item('توفير البطارية', 'اختار «بدون قيود» للتطبيق', () => NativeBridge.openBackgroundSettings('battery')),
            _item('البحث في الصور (مصدر صور التذكار)', (settings.searchFallback ? (settings.searchKey.isEmpty ? 'مفعّل من غير مفتاح (Bing)، والمفتاح اختياري لنتايج أدق' : 'مفعّل (${ImageSearch.providers[settings.searchProvider]})') : 'متوقف'), _searchSetup),
            _item('فحص صورة تذكار اليوم', 'يجرّب تحميل الصورة من ويكيميديا ويقولك السبب لو فشلت', _checkImage),
            _item('فحص أزرار شاشة القفل والإشعارات', 'يتأكد من الإذن والبطارية وقناة الإذاعة', _checkMedia),
          ]),
      ];

  List<Widget> _notify() {
    final c = context.colors;
    final time = _fmt(settings.morningMinutes);
    return [
          _label('قراءة الكتاب المقدس'),
          const BibleReminderSettings(),
          _label('آية اليوم'),
          _toggle('تذكير يومي بآية اليوم', 'إشعار بيفتح رسالة اليوم', settings.verseReminder, (v) {
            settings.verseReminder = v;
            Reminders.sync();
          }),
          if (settings.verseReminder)
            _group(null, [
              _item(
                'وقت التذكير',
                settings.verseAt < 0 ? 'تلقائي: ${_fmt(UsageLog.instance.suggested())} (حسب وقت فتحك للتطبيق)' : _fmt(settings.verseAt),
                () async {
                  final m = await _pickMinutes(settings.verseAt < 0 ? UsageLog.instance.suggested() : settings.verseAt);
                  if (m == null) return;
                  settings.verseAt = m;
                  Reminders.sync();
                },
              ),
              if (settings.verseAt >= 0)
                _item('رجّع الوقت التلقائي', 'يتظبط على وقت فتحك للتطبيق', () {
                  settings.verseAt = -1;
                  Reminders.sync();
                }),
            ]),
          _label('الأعياد والأصوام'),
          _toggle('تنبيه قبلها بيوم', 'إشعار مساء اليوم السابق للأعياد وبدايات الأصوام', settings.feastReminders, (v) {
            settings.feastReminders = v;
            Reminders.sync();
          }),
          if (settings.feastReminders)
            _group(null, [
              _item('وقت التنبيه', _fmt(settings.feastAt), () async {
                final m = await _pickMinutes(settings.feastAt);
                if (m == null) return;
                settings.feastAt = m;
                Reminders.sync();
              }),
            ]),
      _label('الصلاة'),
          _group(null, [for (final h in prayerHours) _hourRow(h)]),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
            child: Text('الضغط على الإشعار بيفتح الصلاة. التذكير ممكن يتأخر دقايق قليلة لتوفير البطارية.',
                style: TextStyle(fontSize: 11, height: 1.5, color: c.textFaint)),
          ),

      _label('الرسائل'),
          _toggle('رسالة الصباح', 'إشعار يومي برسالة اليوم', settings.morningEnabled, (v) {
            settings.morningEnabled = v;
            NativeBridge.scheduleMorning(v, settings.morningMinutes);
          }),
          if (settings.morningEnabled) _group(null, [_item('وقت الإشعار', time, _pickTime)]),
          _toggle('شاشة القفل', 'التاريخ القبطي ورسالة اليوم في إشعار هادئ', settings.lockNotification, (v) {
            settings.lockNotification = v;
            widget.onSettingsChanged();
          }),
    ];
  }

  List<Widget> _updates() => [
          _toggle('تحديث تلقائي من GitHub', 'يفحص النسخ الجديدة كل ساعة تقريباً حتى والتطبيق مقفول', settings.autoUpdate, (v) {
            settings.autoUpdate = v;
            _pushUpdateOptions();
          }),
          if (settings.autoUpdate) ...[
            _toggle('تنزيل وتركيب في الخلفية', 'أول ما تنزل نسخة جديدة تتنزّل لوحدها وتتركّب لما التطبيق يبقى مقفول ومفيش صوت شغال. لو النظام طلب موافقة بيطلع إشعار «التحديث جاهز»', settings.bgInstall, (v) async {
              settings.bgInstall = v;
              _pushUpdateOptions();
              if (v && !await NativeBridge.canInstallPackages()) {
                // لازم إذن «تثبيت التطبيقات من هذا المصدر» مرة واحدة
                await NativeBridge.openInstallSettings();
              }
            }),
            if (settings.bgInstall)
              _toggle('على الواي فاي بس', 'النسخة حوالي ١١٠ ميجا. لو مقفول بينزّل على بيانات الموبايل كمان', settings.updateWifiOnly, (v) {
                settings.updateWifiOnly = v;
                _pushUpdateOptions();
              }),
            _toggle('تضمين النسخ التجريبية', 'نسخ من فروع التطوير قبل ما تتدمج في الرئيسية', settings.betaUpdates, (v) {
              settings.betaUpdates = v;
              _pushUpdateOptions();
              Updater.instance.check(force: true);
            }),
          ],
          _group(null, [_updateItem(), _installStatus()]),
      ];

  List<Widget> _offlineList() {
    final c = context.colors;
    return [
          _group(null, [
            if (_progress != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('جارٍ التحميل… ${ar((_progress! * 100).round())}٪', style: TextStyle(color: c.text)),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(value: _progress, color: c.live, backgroundColor: c.chip),
                ]),
              )
            else if (_offline == true)
              _item('الكتاب محمّل على الجهاز ✓', 'اضغط لحذفه وتوفير المساحة', () async {
                await BibleRepository.instance.deleteOffline();
                setState(() => _offline = false);
              })
            else
              _item(_downloadError ?? 'تحميل الكتاب كاملاً', 'حوالي ٢٫٤ ميجا • يتيح القراءة والبحث بدون إنترنت', _download),
          ]),
          const SizedBox(height: 16),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final page = widget.page;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => ListView(
        padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top, 16, 24),
        children: [
          if (page == null)
            ..._home(context)
          else ...[
            ScreenHeader(pageTitles[page] ?? 'الإعدادات', onBack: widget.onBack),
            ...switch (page) {
              'look' => _look(),
              'notify' => _notify(),
              'sound' => _sound(),
              'updates' => _updates(),
              _ => _offlineList(),
            },
          ],
        ],
      ),
    );
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(10, 18, 10, 8),
        child: Text(t, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w400, color: context.colors.textFaint)),
      );

  /// حجم خط القراءة في كل الشاشات (الكتاب، الأجبية، القداس، التسبحة، السنكسار).
  Widget _readingSize() {
    final c = context.colors;
    final s = AppSettings.instance.readingScale;
    void set(double v) => setState(() => AppSettings.instance.readingScale = (v * 20).round() / 20);
    return _group(null, [
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 10, 12, 4),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('حجم خط القراءة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.text)),
              Text('يسري على كل شاشات القراءة', style: TextStyle(fontSize: 12, color: c.textSoft)),
            ]),
          ),
          AppIconButton(icon: Text('أ-', style: TextStyle(fontSize: 15, color: c.text)), label: 'تصغير الخط', onTap: () => set(s - .1)),
          SizedBox(width: 56, child: Text('${ar((s * 100).round())}٪', textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: c.textSoft))),
          AppIconButton(icon: Text('أ+', style: TextStyle(fontSize: 19, color: c.text)), label: 'تكبير الخط', onTap: () => set(s + .1)),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 2, 18, 12),
        child: Text('مثال: الله محبة، ومن يثبت في المحبة يثبت في الله', style: context.scripture(size: 18)),
      ),
    ]);
  }

  Widget _group(String? title, List<Widget> children) => GlassPanel(
        radius: 26,
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(children: children),
      );

  /// إعداد البحث في الصور (Brave): مفتاح الـAPI من حساب المستخدم، وبيتحفظ على جهازه بس.
  Future<void> _searchSetup() async {
    final key = TextEditingController(text: settings.searchKey);
    var on = settings.searchFallback;
    var provider = settings.searchProvider;
    String? result;
    final c = context.colors;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('البحث في الصور (مصدر صور التذكار)'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                'صور التذكار بتيجي من البحث في الصور بالاسم (ده الوحيد المصدر)، وبتاخد أول صورة بتتحمّل. '
                'الصورة الأولى ممكن ماتكونش للقديس الصح، فراجعها.\n\n'
                'SerpApi: اعمل حساب مجاني في serpapi.com وانسخ «API key» من الـDashboard (الخطة المجانية فيها بحوث محدودة في الشهر).\n'
                'Brave: api-dashboard.search.brave.com، خطة بحث الصور المجانية.\n'
                'المفتاح بيتحفظ على موبايلك بس، والنتيجة بتتحفظ ٣٠ يوم عشان نوفّر الحصة.',
                style: TextStyle(fontSize: 12, height: 1.7, color: c.textSoft),
              ),
              const SizedBox(height: 10),
              Wrap(spacing: 8, children: [
                for (var i = 0; i < ImageSearch.providers.length; i++)
                  ChoiceChip(label: Text(ImageSearch.providers[i]), selected: provider == i, onSelected: (_) => set(() => provider = i)),
              ]),
              const SizedBox(height: 12),
              TextField(controller: key, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'مفتاح API')),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('تفعيل'), value: on, onChanged: (v) => set(() => on = v)),
              if (result != null) SelectableText(result!, style: TextStyle(fontSize: 12, height: 1.6, color: c.text)),
            ]),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                try {
                  final links = await ImageSearch.search('مار مينا أيقونة قديس', key: key.text.trim(), provider: provider, count: 1);
                  set(() => result = links.isEmpty ? 'اشتغل، بس مفيش نتايج' : 'اشتغل ✓\n${links.first}');
                } catch (e) {
                  set(() => result = 'فشل: $e');
                }
              },
              child: const Text('جرّب'),
            ),
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            TextButton(
              onPressed: () {
                settings.searchKey = key.text;
                settings.searchFallback = on;
                settings.searchProvider = provider;
                SaintImages.instance.resetMemo();
                Navigator.pop(ctx);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  /// يجرّب تحميل صورة تذكار النهارده بنفس الطريقة وبنفس اسم التطبيق، ويعرض النتيجة (كود الرد، الحجم، أو سبب الفشل).
  Future<void> _checkImage() async {
    final com = Synaxarium.forDate(DateTime.now());
    final url = await SaintImages.instance.imageUrl(com.wiki, com.title, DateTime.now());
    final c = context.colors;
    String report;
    if (url == null) {
      report = 'مفيش صورة لتذكار النهارده (${com.title}): ${ImageSearch.configured ? 'البحث ماطلّعش صورة بتتحمّل' : 'مفعّلش البحث في الصور (محتاج مفتاح SerpApi أو Brave)'}، فبيظهر الصليب.';
    } else {
      final sw = Stopwatch()..start();
      final log = <String>[];
      // فحص الشبكة نفسها: هل ويكيميديا بتتفتح من الجهاز أصلاً؟
      try {
        final ips = await InternetAddress.lookup(Uri.parse(url).host).timeout(const Duration(seconds: 10));
        log.add('DNS ${Uri.parse(url).host}: ${ips.map((e) => e.address).take(2).join(', ')}');
      } catch (e) {
        log.add('DNS فشل: $e');
      }
      try {
        final r = await http.get(Uri.parse('https://st-takla.org/Gallery/lib/images/logo.png'), headers: SaintImages.imageHeaders).timeout(const Duration(seconds: 15));
        log.add('شعار st-takla: ${r.statusCode}');
      } catch (e) {
        log.add('شعار st-takla فشل: $e');
      }
      final bytes = await SaintImages.instance.loadBytes(url, log: log, fresh: true);
      var decoded = 'لم تتحمّل';
      if (bytes != null) {
        try {
          final codec = await ui.instantiateImageCodec(bytes);
          final f = (await codec.getNextFrame()).image;
          decoded = 'تمام: ${f.width}×${f.height} بكسل، ${(bytes.length / 1024).round()} ك.ب';
        } catch (e) {
          decoded = 'الملف مش صورة صالحة ($e)';
        }
      }
      report = '${log.isEmpty ? 'من الملف المحفوظ على الجهاز' : log.join('\n')}\n\nالنتيجة: $decoded\nالزمن: ${sw.elapsedMilliseconds} م.ث';
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('فحص صورة التذكار'),
        content: SelectableText('${com.title}\n${url ?? ''}\n\n$report', style: TextStyle(fontSize: 13, height: 1.6, color: c.text)),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('تمام'))],
      ),
    );
  }

  /// يفحص إن أزرار تشغيل الإذاعة والعظات ممكن تظهر في شاشة القفل وشريط الإشعارات، ويقول إيه اللي ناقص.
  Future<void> _checkMedia() async {
    final m = await NativeBridge.mediaStatus();
    if (!mounted) return;
    final c = context.colors;
    Widget row(bool ok, String text, {VoidCallback? fix, String fixLabel = 'إصلاح'}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            Icon(ok ? Icons.check_circle : Icons.error_outline, size: 20, color: ok ? Colors.green : c.saint),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: TextStyle(fontSize: 14, height: 1.5, color: c.text))),
            if (!ok && fix != null) TextButton(onPressed: fix, child: Text(fixLabel)),
          ]),
        );
    final notif = m?['notifications'] == true;
    final channel = (m?['channel'] as int?) ?? -1;
    final battery = m?['battery'] == true;
    final playing = RadioPlayer.instance.isPlaying;
    final mediaNotif = m?['mediaNotification'] == true;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('فحص أزرار التشغيل'),
        content: m == null
            ? const Text('الفحص متاح على أندرويد بس')
            : Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                row(notif, notif ? 'الإشعارات مفعّلة للتطبيق' : 'الإشعارات مقفولة: من غيرها مفيش أزرار', fix: NativeBridge.openNotificationSettings, fixLabel: 'فتح'),
                row(channel != 0, channel == -1 ? 'قناة الإذاعة هتتعمل أول ما تشغّل صوت' : (channel == 0 ? 'قناة «الإذاعة» مقفولة في إعدادات الإشعارات' : 'قناة «الإذاعة» شغالة'),
                    fix: NativeBridge.openNotificationSettings, fixLabel: 'فتح'),
                row(
                  mediaNotif || !playing,
                  mediaNotif
                      ? 'إشعار التشغيل ظاهر دلوقتي (فيه أزرار التحكم)'
                      : (playing ? 'الصوت شغال لكن إشعار التحكم مش ظاهر! ابعتلي النتيجة دي مع موديل الموبايل' : 'شغّل إذاعة أو عظة وافتح الفحص تاني عشان نتأكد إن إشعار التحكم بيظهر'),
                  fix: NativeBridge.openNotificationSettings,
                  fixLabel: 'فتح',
                ),
                row(battery, battery ? 'توفير البطارية مش بيقيّد التطبيق' : 'توفير البطارية ممكن يقفل الصوت بعد ما تخرج', fix: () => NativeBridge.openBackgroundSettings('battery'), fixLabel: 'فتح'),
                const SizedBox(height: 8),
                Text('الجهاز: ${m['maker']} • أندرويد ${m['sdk']}', style: TextStyle(fontSize: 12, color: c.textFaint)),
                const SizedBox(height: 6),
                Text('في شاومي وHyperOS: فعّل «التشغيل التلقائي» وثبّت التطبيق في قائمة التطبيقات الأخيرة (قفل)، لأن السحب منها بيقفل التطبيق والإشعار.',
                    style: TextStyle(fontSize: 12, height: 1.6, color: c.textSoft)),
              ]),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('تمام'))],
      ),
    );
  }

  Widget _item(String title, String subtitle, VoidCallback onTap) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.text)),
              Text(subtitle, style: TextStyle(fontSize: 12, color: c.textSoft)),
            ]),
          ),
          Icon(Icons.chevron_left, color: c.textSoft),
        ]),
      ),
    );
  }

  /// مفتاح زجاجي — خارج أي بطاقة زجاجية كما توصي الحزمة.
  Widget _toggle(String title, String subtitle, bool value, ValueChanged<bool> onChanged) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.text)),
            Text(subtitle, style: TextStyle(fontSize: 12, color: c.textSoft)),
          ]),
        ),
        AppSwitch(value: value, onChanged: onChanged, label: title),
      ]),
    );
  }
}

/// الآيات المحفوظة.
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key, required this.onOpenChapter, required this.onBack});
  final ValueChanged<VerseRef> onOpenChapter;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListenableBuilder(
      listenable: Favorites.instance,
      builder: (context, _) {
        final items = Favorites.instance.items;
        return ListView(
          padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top, 16, MediaQuery.paddingOf(context).bottom + 32),
          children: [
            ScreenHeader('المفضلة', subtitle: 'الآيات التي حفظتها', onBack: onBack),
            if (items.isEmpty)
              Text('لم تحفظ آيات بعد. اضغط ♡ بجوار رسالة اليوم أو على أي آية في الإصحاح.',
                  style: TextStyle(height: 1.6, color: c.textSoft)),
            for (final f in items) ...[
              GlassPanel(
                radius: 24,
                padding: const EdgeInsets.all(18),
                onTap: () => onOpenChapter(f.ref),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('«${f.text}»', style: context.scripture(size: 18)),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: Text(f.ref.label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.accent))),
                    VerseActions(ref: f.ref, text: f.text, showCopy: true),
                  ]),
                ]),
              ),
              const SizedBox(height: 12),
            ],
          ],
        );
      },
    );
  }
}

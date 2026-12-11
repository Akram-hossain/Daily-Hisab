import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../data/repo.dart';
import '../export/backup.dart';
import '../export/csv_export.dart';
import '../export/pdf_export.dart';
import '../l10n/strings.dart';
import '../security/lock.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import 'categories_screen.dart';
import 'info_screen.dart';
import 'limits_screen.dart';
import 'lock_screen.dart';
import 'widgets/panel.dart';
import 'widgets/sheet.dart';
import 'widgets/pressable.dart';
import 'widgets/shell.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  /// Which slow job is running, if any. Building a statement or reading a
  /// backup takes long enough on a full year to look like nothing
  /// happened, so the row that started it says so and the others wait.
  String? _busy;

  /// Runs [job] with [key] marked busy, and will not start a second one.
  /// Every one of these ends in a share sheet or a dialog, and two at once
  /// means two sheets fighting over the screen.
  Future<void> _run(String key, Future<void> Function() job) async {
    if (_busy != null) return;
    setState(() => _busy = key);
    try {
      await job();
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<(int, DateTime?, int)> _load() async {
    final count = await Repo.instance.totalEntryCount();
    final last = await lastBackupAt();
    return (count, last, Repo.instance.monthStartDay);
  }

  /// Which pane is showing. Settings grew past the point where one long
  /// scroll was findable: a dozen rows, four export actions, the category
  /// list and now budgets. Four panes, each short enough to see whole.
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final l = context.l;

    return AnimatedBuilder(
      animation: Repo.instance,
      builder: (context, _) => FutureBuilder<(int, DateTime?, int)>(
        future: _load(),
        builder: (context, snap) {
          final count = snap.data?.$1 ?? 0;
          final last = snap.data?.$2;
          final startDay = snap.data?.$3 ?? 1;

          return Column(
            children: [
              ScreenHeader(
                caption: '${l.t('app')} · ${l.t('version')} '
                    '${l.digits('1.0')}',
                title: l.t('settings'),
              ),
              _Tabs(
                index: _tab,
                onSelect: (i) => setState(() => _tab = i),
                labels: [
                  l.t('general'),
                  l.t('categories'),
                  l.t('limits'),
                  l.t('exportTab'),
                ],
              ),
              // IndexedStack rather than a switch: each pane keeps its
              // scroll position and its open state when you come back to
              // it, which a rebuilt child would lose.
              Expanded(
                child: IndexedStack(
                  index: _tab,
                  children: [
                    _general(context, startDay),
                    const CategoriesScreen(embedded: true),
                    const LimitsScreen(embedded: true),
                    _export(context, count, last),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _general(BuildContext context, int startDay) {
    final c = context.c;
    final l = context.l;
    final settings = AppSettings.instance;

    return ListView(
      padding: const EdgeInsets.only(top: 18, bottom: 110),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Column(
            children: [
              _Row(
                first: true,
                glyph: Icons.menu_book_outlined,
                title: l.t('infoBook'),
                subtitle: l.t('infoBookSub'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const InfoScreen(),
                  ),
                ),
              ),
              _ToggleRow(
                title: l.t('language'),
                left: 'English',
                right: 'বাংলা',
                rightSelected: l.isBn,
                onSelect: (right) =>
                    settings.setLang(right ? AppLang.bn : AppLang.en),
              ),
              _ThemeRow(settings: settings),
              _AccentRow(settings: settings),
              _PasscodeRow(onChanged: () => setState(() {})),
              _ValueRow(
                title: l.t('monthStartsOn'),
                value: l.isBn
                    ? '${l.digits('$startDay')} ${l.t('dayN')}'
                    : '${l.t('dayN')} ${l.digits('$startDay')}',
                onTap: () => _pickStartDay(startDay),
              ),
              _ValueRow(
                title: l.t('currency'),
                value: l.isBn ? '৳ টাকা' : '৳ BDT',
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lock_outline, size: 12, color: c.text5),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                l.t('fullyOffline').toUpperCase(),
                textAlign: TextAlign.center,
                style: AppText.captionSmall.copyWith(color: c.text5),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        const _MadeBy(),
      ],
    );
  }

  Widget _export(BuildContext context, int count, DateTime? last) {
    final c = context.c;
    final l = context.l;

    return ListView(
      padding: const EdgeInsets.only(top: 18, bottom: 110),
      children: [
        Panel(
          glass: true,
          margin: const EdgeInsets.fromLTRB(18, 0, 18, 0),
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: c.amber.withValues(alpha: 0.16),
                    ),
                    child: Icon(
                      last == null
                          ? Icons.shield_outlined
                          : Icons.verified_outlined,
                      size: 19,
                      color: c.amber,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          last == null
                              ? l.t('neverBackedUp')
                              : '${l.t('lastBackup')} ${l.shortDate(last)}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${l.digits('$count')} ${l.t('entriesOnPhone')}',
                          style: AppText.rowSub.copyWith(color: c.text3),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FutureBuilder<bool>(
                future: backupsAreEncrypted(),
                builder: (context, snap) => snap.data == true
                    ? Row(
                        children: [
                          Icon(Icons.lock_outline, size: 13, color: c.jade),
                          const SizedBox(width: 6),
                          Text(
                            l.t('backupLocked'),
                            style: AppText.rowSub.copyWith(color: c.jade),
                          ),
                        ],
                      )
                    : const SizedBox.shrink(),
              ),
              const SizedBox(height: 12),
              PrimaryButton(
                height: 46,
                label: _busy == 'backup'
                    ? l.t('preparing')
                    : l.t('backupNow'),
                icon: Icons.ios_share,
                busy: _busy == 'backup',
                onTap: _busy != null
                    ? null
                    : () => _run('backup', () async {
                          await shareBackup(asJson: true);
                          await markBackedUp();
                        }),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Column(
            children: [
              _Row(
                first: true,
                glyph: Icons.picture_as_pdf_outlined,
                title: l.t('exportPdfRow'),
                subtitle: l.t('exportPdfSub'),
                busy: _busy == 'pdf',
                onTap: () => _run('pdf', () async {
                  final start = startOfMonth(
                      DateTime.now(), Repo.instance.monthStartDay);
                  if (!mounted) return;
                  await exportPdf(context,
                      from: start, to: endOfMonthWindow(start));
                }),
              ),
              _Row(
                glyph: Icons.table_chart_outlined,
                title: l.t('exportCsvRow'),
                subtitle: l.t('exportCsvSub'),
                busy: _busy == 'csv',
                onTap: () => _run('csv', () async {
                  // Everything, not the current month: a spreadsheet is
                  // where you go to look across years.
                  await exportCsv(
                    context,
                    from: DateTime(2000),
                    to: DateTime.now().add(const Duration(days: 1)),
                    wholeHistory: true,
                  );
                }),
              ),
              _Row(
                glyph: Icons.inventory_2_outlined,
                title: l.t('backupRow'),
                subtitle: l.t('backupSub'),
                busy: _busy == 'backup',
                onTap: () => _run('backup', () async {
                  await shareBackup();
                  await markBackedUp();
                }),
              ),
              _Row(
                glyph: Icons.settings_backup_restore,
                title: l.t('restoreRow'),
                subtitle: l.t('restoreSub'),
                busy: _busy == 'restore',
                onTap: () => _run('restore', _restore),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _pickStartDay(int current) async {
    final chosen = await showAppSheet<int>(
      context,
      builder: (context) => AppSheet(
        title: context.l.t('monthStartsOn'),
        child: SizedBox(
          height: 300,
          child: ListView.builder(
            itemCount: 28,
            padding: const EdgeInsets.only(top: 6, bottom: 12),
            itemBuilder: (context, i) => ListTile(
              title: Text(context.l.digits('${i + 1}')),
              selected: i + 1 == current,
              onTap: () => Navigator.pop(context, i + 1),
            ),
          ),
        ),
      ),
    );
    if (chosen != null) {
      await Repo.instance.setSetting('month_start_day', '$chosen');
      if (mounted) setState(() {});
    }
  }

  Future<void> _restore() async {
    final l = context.l;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final result = await _read();
      if (result == null || !mounted) return;
      final (summary, data) = result;

      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l.t('restoreRow')),
          content: Text(
            '${l.digits('${summary.entries}')} '
            '${l.isBn ? 'হিসাব পাওয়া গেছে।' : 'entries found.'}\n\n'
            '${l.t('restoreWarning')}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l.t('cancel')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l.t('replaceEverything')),
            ),
          ],
        ),
      );

      if (ok != true) return;
      await applyRestore(data);
      messenger.showSnackBar(SnackBar(content: Text(l.t('restored'))));
      if (mounted) setState(() {});
    } on BackupPasscodeWrong {
      messenger.showSnackBar(
        SnackBar(content: Text(l.t('backupWrongPasscode'))),
      );
    } on FormatException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.glyph,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.first = false,
    this.busy = false,
  });

  /// A settings row names an action, so it gets the icon for that action.
  /// These used to borrow the category pictograms, which is how exporting
  /// a PDF ended up marked with a lightning bolt.
  final IconData glyph;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool first;

  /// While a share sheet or a restore is being prepared the row shows a
  /// spinner and stops answering, so a second tap cannot start the work
  /// twice.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return InkWell(
      onTap: busy ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: first ? null : Border(top: BorderSide(color: c.hair)),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: c.sunken2,
              ),
              child: Icon(glyph, size: 17, color: c.text2),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.rowTitle),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: AppText.rowSub.copyWith(color: c.text3),
                  ),
                ],
              ),
            ),
            if (busy)
              SizedBox(
                width: 15,
                height: 15,
                child: CircularProgressIndicator(
                  strokeWidth: 1.8,
                  color: c.accent,
                ),
              )
            else
              Icon(Icons.chevron_right, size: 18, color: c.text5),
          ],
        ),
      ),
    );
  }
}

class _ValueRow extends StatelessWidget {
  const _ValueRow({required this.title, required this.value, this.onTap});

  final String title;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: c.hair)),
        ),
        child: Row(
          children: [
            Expanded(child: Text(title, style: const TextStyle(fontSize: 14))),
            Text(value, style: TextStyle(fontSize: 12, color: c.text3)),
            if (onTap != null) ...[
              const SizedBox(width: 6),
              Icon(Icons.chevron_right, size: 18, color: c.text5),
            ],
          ],
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.title,
    required this.left,
    required this.right,
    required this.rightSelected,
    required this.onSelect,
  });

  final String title;
  final String left;
  final String right;
  final bool rightSelected;
  final ValueChanged<bool> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.c;

    Widget half(String label, bool isRight) {
      final selected = isRight == rightSelected;
      return Pressable(
        onTap: () => onSelect(isRight),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: selected ? c.fill : Colors.transparent,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? c.onFill : c.text3,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.hair)),
      ),
      child: Row(
        children: [
          Expanded(child: Text(title, style: const TextStyle(fontSize: 14))),
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: c.sunken2,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [half(left, false), half(right, true)],
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeRow extends StatelessWidget {
  const _ThemeRow({required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;
    final labels = {
      ThemeMode.light: l.t('lightMode'),
      ThemeMode.dark: l.t('darkMode'),
      ThemeMode.system: l.t('systemMode'),
    };

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.hair)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(l.t('appearance'),
                style: const TextStyle(fontSize: 14)),
          ),
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: c.sunken2,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final mode in ThemeMode.values)
                  Pressable(
                    onTap: () => settings.setThemeMode(mode),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: settings.themeMode == mode
                            ? c.fill
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        labels[mode]!,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: settings.themeMode == mode
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: settings.themeMode == mode
                              ? c.onFill
                              : c.text3,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The line at the foot of settings. Tapping it opens the author's GitHub
/// in the browser — the one place in the app that leaves the device, and
/// only ever when someone asks it to.
class _MadeBy extends StatelessWidget {
  const _MadeBy();

  static final _profile = Uri.parse('https://github.com/Akram-hossain');

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;
    return Center(
      child: InkWell(
        borderRadius: BorderRadius.circular(99),
        onTap: () => launchUrl(_profile, mode: LaunchMode.externalApplication),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l.t('madeBy'),
                style: AppText.rowSub.copyWith(color: c.text4),
              ),
              const Text(' ❤️ ', style: TextStyle(fontSize: 11)),
              Text(
                l.t('madeByName'),
                style: AppText.rowSub.copyWith(
                  color: c.text3,
                  decoration: TextDecoration.underline,
                  decorationColor: c.text5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The pane picker at the top of Settings. A pill that slides rather than
/// four buttons that light up: the movement is what tells you the panes
/// are one row and not four separate places.
class _Tabs extends StatelessWidget {
  const _Tabs({
    required this.index,
    required this.onSelect,
    required this.labels,
  });

  final int index;
  final ValueChanged<int> onSelect;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 0),
      child: Container(
        height: 40,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: c.sunken2,
          borderRadius: BorderRadius.circular(99),
        ),
        child: LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth / labels.length;
            return Stack(
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  left: w * index,
                  top: 0,
                  bottom: 0,
                  width: w,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.fill,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (var i = 0; i < labels.length; i++)
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onSelect(i),
                          child: Center(
                            child: Text(
                              labels[i],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'HindSiliguri',
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: i == index ? c.onFill : c.text3,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The accent picker: five swatches, the chosen one ringed.
class _AccentRow extends StatelessWidget {
  const _AccentRow({required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: c.hair))),
      child: Row(
        children: [
          Expanded(
            child: Text(
              context.l.t('themeColour'),
              style: AppText.rowTitle.copyWith(color: c.text),
            ),
          ),
          for (final choice in AccentChoice.values)
            Padding(
              padding: const EdgeInsets.only(left: 10),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => settings.setAccent(choice),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: dark ? choice.dark : choice.light,
                    border: Border.all(
                      color: settings.accent == choice ? c.text : c.hair,
                      width: settings.accent == choice ? 2.5 : 1,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Turns the passcode on, changes it, or takes it off. It reads its own
/// state rather than being handed it, because setting a passcode happens
/// on a pushed screen and the answer only comes back when that pops.
class _PasscodeRow extends StatefulWidget {
  const _PasscodeRow({required this.onChanged});

  final VoidCallback onChanged;

  @override
  State<_PasscodeRow> createState() => _PasscodeRowState();
}

class _PasscodeRowState extends State<_PasscodeRow> {
  bool _set = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final set = await Lock.instance.isSet();
    if (mounted) setState(() => _set = set);
  }

  Future<void> _create() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => LockScreen(
          mode: LockMode.create,
          onDone: () => Navigator.of(context).pop(),
        ),
      ),
    );
    await _refresh();
    widget.onChanged();
  }

  Future<void> _remove() async {
    final l = context.l;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.t('removePasscodeQ')),
        content: Text(l.t('removePasscodeBody')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.t('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.t('removePasscode')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await Lock.instance.removePasscode();
    await _refresh();
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;

    return Container(
      decoration: BoxDecoration(border: Border(top: BorderSide(color: c.hair))),
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.t('passcode'),
                  style: AppText.rowTitle.copyWith(color: c.text),
                ),
                const SizedBox(height: 3),
                Text(
                  l.t('passcodeSub'),
                  style: AppText.rowSub.copyWith(color: c.text3),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (_set) ...[
            _MiniButton(label: l.t('changePasscode'), onTap: _create),
            const SizedBox(width: 8),
            _MiniButton(label: l.t('removePasscode'), onTap: _remove),
          ] else
            _MiniButton(label: l.t('setPasscode'), onTap: _create, solid: true),
        ],
      ),
    );
  }
}

class _MiniButton extends StatelessWidget {
  const _MiniButton({
    required this.label,
    required this.onTap,
    this.solid = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: solid ? c.fill : c.sunken2,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'HindSiliguri',
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: solid ? c.onFill : c.text2,
          ),
        ),
      ),
    );
  }
}

/// Reads a backup, and if the file turns out to be locked, asks for the
/// passcode it was made with and opens it. That passcode is the one from
/// the phone that wrote the file, which need not be this phone's — which
/// is the whole point of moving a backup between devices.
extension on _SettingsScreenState {
  Future<(RestoreSummary, Map<String, Object?>)?> _read() async {
    try {
      return await readBackup();
    } on BackupLocked catch (locked) {
      if (!mounted) return null;
      final passcode = await _askBackupPasscode();
      if (passcode == null || !mounted) return null;
      final json = await openEncryptedBackup(locked.envelope, passcode);
      return parseBackup(json);
    }
  }

  Future<String?> _askBackupPasscode() {
    final l = context.l;
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.t('restoreRow')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.t('backupPasscodeNeeded')),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              autofocus: true,
              obscureText: true,
              keyboardType: TextInputType.number,
              style: const TextStyle(fontSize: 16, letterSpacing: 4),
              onSubmitted: (v) => Navigator.pop(context, v),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.t('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: Text(l.t('restoreRow')),
          ),
        ],
      ),
    );
  }
}

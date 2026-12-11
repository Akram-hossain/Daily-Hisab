import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;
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
import 'widgets/colour_sheet.dart';
import 'widgets/money.dart';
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
              _TextSizeRow(settings: settings),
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
                value: settings.currency.label(l.isBn),
                onTap: () => _pickCurrency(settings),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Caption(l.t('profileData')),
        const SizedBox(height: 10),
        Panel(
          margin: EdgeInsets.zero,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Column(
            children: [
              _Row(
                glyph: Icons.restart_alt,
                title: l.t('resetRow'),
                subtitle: l.t('resetSub'),
                first: true,
                busy: _busy == 'reset',
                onTap: _busy != null ? null : _resetRecords,
              ),
              _Row(
                glyph: Icons.delete_forever_outlined,
                title: l.t('deleteRow'),
                subtitle: l.t('deleteSub'),
                danger: true,
                busy: _busy == 'delete',
                onTap: _busy != null ? null : _deleteEverything,
              ),
            ],
          ),
        ),
        // The footer is a closing line, not another row: it needs more
        // air above it than the sections give each other.
        const SizedBox(height: 38),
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
                          _backupAge(l, last),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          last == null
                              ? l
                                  .t('neverBackedUpSub')
                                  .replaceFirst('{n}', l.digits('$count'))
                                  .replaceFirst(
                                      '{entries}',
                                      l.t(count == 1
                                          ? 'entryWord'
                                          : 'entriesWord'))
                              : l.t('backedUpSub'),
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

  /// Which symbol the figures carry. The amounts themselves are never
  /// touched — see [Currency].
  /// Clears the records. Asks once, plainly, and says what survives.
  Future<void> _resetRecords() async {
    final l = context.l;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await _confirmDanger(
      title: l.t('resetQ'),
      body: l.t('resetBody'),
      confirm: l.t('resetRow'),
    );
    if (ok != true) return;
    await _run('reset', resetRecords);
    messenger.showSnackBar(SnackBar(content: Text(l.t('resetDone'))));
  }

  /// Wipes the lot. Asks, and then — if a passcode is set — asks for it,
  /// on the same reasoning as taking the passcode off: the stranger
  /// holding your unlocked phone should not be able to do this either.
  Future<void> _deleteEverything() async {
    final l = context.l;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await _confirmDanger(
      title: l.t('deleteQ'),
      body: l.t('deleteBody'),
      confirm: l.t('deleteRow'),
    );
    if (ok != true || !mounted) return;

    if (await Lock.instance.isSet()) {
      if (!mounted) return;
      final proved = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (route) => LockScreen(
            mode: LockMode.unlock,
            onDone: () => Navigator.of(route).pop(true),
          ),
        ),
      );
      if (proved != true) return;
    }

    await _run('delete', deleteEverything);
    messenger.showSnackBar(SnackBar(content: Text(l.t('deleteDone'))));
  }

  Future<bool?> _confirmDanger({
    required String title,
    required String body,
    required String confirm,
  }) {
    final l = context.l;
    final c = context.c;
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.t('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirm, style: TextStyle(color: c.coral)),
          ),
        ],
      ),
    );
  }

  Future<void> _pickCurrency(AppSettings settings) async {
    final l = context.l;
    final chosen = await showAppSheet<Currency>(
      context,
      builder: (sheet) => AppSheet(
        title: l.t('currency'),
        child: Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final money in Currency.values)
                ListTile(
                  leading: SizedBox(
                    width: 30,
                    child: Text(
                      money.symbol,
                      textAlign: TextAlign.center,
                      style: AppText.money.copyWith(
                        fontSize: 19,
                        color: context.c.accent,
                      ),
                    ),
                  ),
                  title: Text(l.isBn ? money.nameBn : money.nameEn),
                  subtitle: Text(money.code),
                  trailing: settings.currency == money
                      ? Icon(Icons.check, size: 18, color: context.c.accent)
                      : null,
                  onTap: () => Navigator.pop(sheet, money),
                ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null) await settings.setCurrency(chosen);
  }

  Future<void> _pickStartDay(int current) async {
    final chosen = await showAppSheet<int>(
      context,
      builder: (context) => AppSheet(
        title: context.l.t('monthStartsOn'),
        child: _DialPicker(
          count: 28,
          current: current,
          label: (n) => context.l.digits('$n'),
          onPick: (n) => Navigator.pop(context, n),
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
    this.danger = false,
  });

  /// Marks a row that destroys something, so it is read as a warning
  /// before it is read as an option.
  final bool danger;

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
              child: Icon(glyph,
                  size: 17, color: danger ? c.coral : c.text2),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: danger
                        ? AppText.rowTitle.copyWith(color: c.coral)
                        : AppText.rowTitle,
                  ),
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
          _MixedSwatch(settings: settings),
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
    if (ok != true || !mounted) return;

    // And prove it. Taking the lock off is exactly the thing the lock
    // is there to stop a stranger doing, so it asks for the passcode
    // itself — a confirmation dialog anyone can tap through is not a
    // lock.
    final proved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (route) => LockScreen(
          mode: LockMode.unlock,
          onDone: () => Navigator.of(route).pop(true),
        ),
      ),
    );
    if (proved != true) return;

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


/// The sixth swatch: whatever the user mixed, or an invitation to mix
/// one. It sits with the five rather than hiding behind a separate row,
/// because it is the same decision.
class _MixedSwatch extends StatelessWidget {
  const _MixedSwatch({required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final mixed = settings.customAccent;
    final on = mixed != null;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () async {
        final picked = await showAppSheet<Color>(
          context,
          builder: (_) => ColourSheet(initial: mixed ?? c.fill),
        );
        if (picked != null) await settings.setCustomAccent(picked);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: on ? mixed : c.sunken2,
          gradient: on
              ? null
              : const SweepGradient(
                  colors: [
                    Color(0xFFE2655F),
                    Color(0xFFE5B65C),
                    Color(0xFF5FD39B),
                    Color(0xFF5BA8E8),
                    Color(0xFFB07FE8),
                    Color(0xFFE2655F),
                  ],
                ),
          border: Border.all(
            color: on ? c.text : c.hair,
            width: on ? 2.5 : 1,
          ),
        ),
        child: on
            ? null
            : Icon(Icons.add, size: 13, color: Colors.white.withValues(alpha: 0.9)),
      ),
    );
  }
}

/// How big every word in the app is. The sample line under the slider
/// is drawn at the chosen size, so the choice is visible before it is
/// applied to everything.
class _TextSizeRow extends StatelessWidget {
  const _TextSizeRow({required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;
    final scale = settings.textScale;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: c.hair))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.t('textSize'),
                        style: AppText.rowTitle.copyWith(color: c.text)),
                    const SizedBox(height: 2),
                    Text(l.t('textSizeSub'),
                        style: AppText.rowSub.copyWith(color: c.text4)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                l.digits('${(scale * 100).round()}%'),
                style: AppText.money.copyWith(color: c.accent, fontSize: 14),
              ),
            ],
          ),
          Row(
            children: [
              Text('A', style: TextStyle(fontSize: 12, color: c.text4)),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    activeTrackColor: c.fill,
                    inactiveTrackColor: c.sunken2,
                    thumbColor: c.fill,
                    overlayShape:
                        const RoundSliderOverlayShape(overlayRadius: 16),
                    thumbShape:
                        const RoundSliderThumbShape(enabledThumbRadius: 9),
                  ),
                  child: Slider(
                    value: scale,
                    min: 0.8,
                    max: 1.4,
                    // Twelve steps of five points: fine enough to find a
                    // comfortable size, coarse enough to land on one.
                    divisions: 12,
                    onChanged: settings.setTextScale,
                  ),
                ),
              ),
              Text('A', style: TextStyle(fontSize: 21, color: c.text3)),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  l.t('textSizeSample'),
                  style: AppText.rowTitle.copyWith(color: c.text3),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              // An icon, not a word: it sits beside a sample line whose
              // size is the thing being demonstrated, and a label there
              // grows with it and crowds the row.
              if (scale != 1)
                Pressable(
                  onTap: () => settings.setTextScale(1),
                  child: Tooltip(
                    message: l.t('reset'),
                    child: Container(
                      margin: const EdgeInsets.only(left: 10),
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: c.fill.withValues(alpha: 0.14),
                      ),
                      child: Icon(Icons.restart_alt_rounded,
                          size: 17, color: c.accent),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}


/// "Take your first backup", "Backed up today", "3 days ago",
/// "2 months ago" — a date tells you when, which is not the question.
/// The question is how long it has been, and whether that is too long.
String _backupAge(L l, DateTime? last) {
  if (last == null) return l.t('neverBackedUp');

  final now = DateTime.now();
  final days = DateTime(now.year, now.month, now.day)
      .difference(DateTime(last.year, last.month, last.day))
      .inDays;
  if (days <= 0) return l.t('backedUpToday');

  // Past about ten weeks, days stop meaning anything to a reader.
  final months = days ~/ 30;
  final (n, unit) = months >= 2
      ? (months, 'monthsWord')
      : (days, days == 1 ? 'dayWord' : 'daysWord');

  return l
      .t('backedUpAgo')
      .replaceFirst('{n}', l.digits('$n'))
      .replaceFirst('{unit}', l.t(unit));
}


/// A single number per row, boxed and centred, turning under a fixed
/// window — the dial on a meter rather than a list of options.
///
/// A plain ListView of left-aligned ListTiles made choosing the 14th of
/// the month feel like picking from a menu of twenty-eight things. There
/// is only one value here and it only goes up or down, so it reads
/// better as one number you turn to.
class _DialPicker extends StatefulWidget {
  const _DialPicker({
    required this.count,
    required this.current,
    required this.label,
    required this.onPick,
  });

  final int count;
  final int current;
  final String Function(int) label;
  final ValueChanged<int> onPick;

  @override
  State<_DialPicker> createState() => _DialPickerState();
}

class _DialPickerState extends State<_DialPicker> {
  static const _extent = 54.0;

  late final FixedExtentScrollController _wheel =
      FixedExtentScrollController(initialItem: widget.current - 1);
  late int _shown = widget.current;

  @override
  void dispose() {
    _wheel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 200,
          child: Stack(
            alignment: Alignment.center,
            children: [
            // The window the numbers turn behind.
            Container(
              height: _extent,
              margin: const EdgeInsets.symmetric(horizontal: 54),
              decoration: ShapeDecoration(
                color: c.sunken2,
                shape: RoundedSuperellipseBorder(
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  side: BorderSide(color: c.fill.withValues(alpha: 0.55)),
                ),
              ),
            ),
            ListWheelScrollView.useDelegate(
              controller: _wheel,
              itemExtent: _extent,
              // Flat, not curled: a meter's digits stay the same size as
              // they come round, and anything else reads as a drum.
              perspective: 0.0001,
              diameterRatio: 100,
              physics: const FixedExtentScrollPhysics(),
              onSelectedItemChanged: (i) {
                HapticFeedback.selectionClick();
                setState(() => _shown = i + 1);
              },
              childDelegate: ListWheelChildBuilderDelegate(
                childCount: widget.count,
                builder: (context, i) {
                  final n = i + 1;
                  final on = n == _shown;
                  return Center(
                    child: AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 160),
                      style: AppText.money.copyWith(
                        fontSize: on ? 21 : 17,
                        color: on ? c.text : c.text5,
                      ),
                      child: Text(widget.label(n)),
                    ),
                  );
                },
              ),
            ),
            // Fades top and bottom, so numbers arrive and leave rather
            // than being cut off by the edge of the sheet.
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        c.panel,
                        c.panel.withValues(alpha: 0),
                        c.panel.withValues(alpha: 0),
                        c.panel,
                      ],
                      stops: const [0, 0.3, 0.7, 1],
                    ),
                  ),
                ),
              ),
            ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 22),
          child: PrimaryButton(
            height: 50,
            label: context.l.t('save'),
            onTap: () => widget.onPick(_shown),
          ),
        ),
      ],
    );
  }
}

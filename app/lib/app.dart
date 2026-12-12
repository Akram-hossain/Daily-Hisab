import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_state.dart';
import 'security/lock.dart';
import 'l10n/strings.dart';
import 'theme/app_theme.dart';
import 'theme/palette.dart';
import 'ui/add_entry_sheet.dart';
import 'ui/debt_screen.dart';
import 'ui/home_screen.dart';
import 'ui/insight_screen.dart';
import 'ui/ledger_screen.dart';
import 'ui/lock_screen.dart';
import 'ui/settings_screen.dart';
import 'ui/widgets/shell.dart';

class DailyHisabApp extends StatelessWidget {
  const DailyHisabApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppSettings.instance;
    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) {
        return MaterialApp(
          title: 'Daily Hisab',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.build(
            Brightness.light,
            settings.accent,
            custom: settings.customAccent,
          ),
          darkTheme: AppTheme.build(
            Brightness.dark,
            settings.accent,
            custom: settings.customAccent,
          ),
          themeMode: settings.themeMode,
          locale: Locale(settings.lang == AppLang.bn ? 'bn' : 'en'),
          supportedLocales: const [Locale('en'), Locale('bn')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          // One place to scale every word in the app, so the setting
          // reaches text drawn inside dialogs and sheets too.
          builder: (context, child) => MediaQuery.withClampedTextScaling(
            minScaleFactor: settings.textScale,
            maxScaleFactor: settings.textScale,
            child: Strings(
              l: L(settings.lang),
              child: child ?? const SizedBox.shrink(),
            ),
          ),
          home: const _Gate(),
        );
      },
    );
  }
}

/// Stands in front of the app while it works out whether a passcode is
/// due. It asks once per launch and then once a week, not on every
/// return to the app: a shop counter is not the place to retype a
/// passcode because you glanced at a message.
class _Gate extends StatefulWidget {
  const _Gate();

  @override
  State<_Gate> createState() => _GateState();
}

class _GateState extends State<_Gate> {
  Future<bool>? _ask;

  @override
  void initState() {
    super.initState();
    _ask = Lock.instance.shouldAsk();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
    future: _ask,
    builder: (context, snap) {
      if (!snap.hasData) return const SizedBox.shrink();
      if (!snap.data!) return const RootShell();
      return LockScreen(
        mode: LockMode.unlock,
        canCancel: false,
        onDone: () => setState(() => _ask = Future.value(false)),
      );
    },
  );
}

class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = TabSwitch(
      go: (i) => setState(() => _index = i),
      child: IndexedStack(
        index: _index,
        children: const [
          HomeScreen(),
          LedgerScreen(),
          DebtScreen(),
          InsightScreen(),
          SettingsScreen(),
        ],
      ),
    );

    return Scaffold(
      body: VillageScaffold(
        child: isWideWindow(context)
            ? _wide(context, pages)
            : _phone(context, pages),
      ),
    );
  }

  /// A window with a side to it: the five places go down the left, the
  /// add button sits at the top of them, and the content keeps to a
  /// column you can read across rather than filling a monitor.
  Widget _wide(BuildContext context, Widget pages) {
    return SafeArea(
      child: Row(
        children: [
          AppNavRail(
            index: _index,
            onSelect: (i) => setState(() => _index = i),
            onAdd: () => AddEntrySheet.show(context),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: kReadableWidth),
                child: pages,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _phone(BuildContext context, Widget pages) {
    return Stack(
      children: [
        SafeArea(
          bottom: false,
          child: Column(
            children: [
              Expanded(child: pages),
              AppTabBar(
                index: _index,
                onSelect: (i) => setState(() => _index = i),
              ),
            ],
          ),
        ),
        // Above the bar rather than inside it, and inside this Stack
        // so the whole circle is in a box that collects taps.
        Positioned(
          left: 0,
          right: 0,
          bottom: AppTabBar.heightOf(context) - 12,
          child: Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                // Two shadows: a dark one that cuts the button out of
                // the bar behind it, and the accent glow over that.
                boxShadow: [
                  BoxShadow(
                    color: context.c.behind.withValues(alpha: 0.55),
                    blurRadius: 14,
                    spreadRadius: 2,
                  ),
                  BoxShadow(
                    color: context.c.fill.withValues(alpha: 0.38),
                    blurRadius: 22,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: AddButton(onTap: () => AddEntrySheet.show(context)),
            ),
          ),
        ),
      ],
    );
  }
}

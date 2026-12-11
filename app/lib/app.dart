import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_state.dart';
import 'l10n/strings.dart';
import 'theme/app_theme.dart';
import 'theme/palette.dart';
import 'ui/add_entry_sheet.dart';
import 'ui/debt_screen.dart';
import 'ui/home_screen.dart';
import 'ui/insight_screen.dart';
import 'ui/ledger_screen.dart';
import 'ui/limits_screen.dart';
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
          theme: AppTheme.build(Brightness.light),
          darkTheme: AppTheme.build(Brightness.dark),
          themeMode: settings.themeMode,
          locale: Locale(settings.lang == AppLang.bn ? 'bn' : 'en'),
          supportedLocales: const [Locale('en'), Locale('bn')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) => Strings(
            l: L(settings.lang),
            child: child ?? const SizedBox.shrink(),
          ),
          home: const RootShell(),
        );
      },
    );
  }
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
    return Scaffold(
      body: VillageScaffold(
        child: Stack(
          children: [
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Expanded(
                    child: IndexedStack(
                      index: _index,
                      children: const [
                        HomeScreen(),
                        LedgerScreen(),
                        DebtScreen(),
                        InsightScreen(),
                        LimitsScreen(),
                      ],
                    ),
                  ),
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
              bottom: AppTabBar.heightOf(context) + 14,
              child: Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: context.c.fill.withValues(alpha: 0.33),
                        blurRadius: 20,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: AddButton(
                    onTap: () => AddEntrySheet.show(context),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_state.dart';
import 'l10n/strings.dart';
import 'theme/app_theme.dart';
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
        child: SafeArea(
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
                onAdd: () => AddEntrySheet.show(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

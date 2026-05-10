import 'package:basra_flutter/game/game.dart';
import 'package:basra_flutter/l10n/l10n.dart';
import 'package:flutter/material.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  Locale _locale = const Locale('en');

  void _setLocale(Locale locale) {
    setState(() {
      _locale = locale;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      locale: _locale,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF28D7C6),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF090D11),
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: false,
          titleTextStyle: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: const Color(0xFFEFFCF8),
            fontWeight: FontWeight.w800,
          ),
        ),
        chipTheme: const ChipThemeData(
          backgroundColor: Color(0xFF142229),
          side: BorderSide(color: Color(0xFF2FE6D0)),
          labelStyle: TextStyle(color: Color(0xFFEFFCF8)),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        useMaterial3: true,
      ),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: BasraGamePage(
        locale: _locale,
        onLocaleChanged: _setLocale,
      ),
    );
  }
}

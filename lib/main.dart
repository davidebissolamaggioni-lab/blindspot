import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'screens/splash_screen.dart';
import 'services/account_service.dart';
import 'services/app_data.dart';
import 'theme/visual_themes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Sul Web, attiva sempre l'accessibilità: gli screen reader funzionano
  // subito, senza dover cercare un pulsante nascosto.
  SemanticsBinding.instance.ensureSemantics();

  final data = await AppData.load();
  final account = AccountService(data);
  runApp(AccessibleAssistantApp(data: data, account: account));
  // L'account parte in background: l'app si apre subito anche senza rete
  // o senza Firebase configurato.
  unawaited(account.init());
}

class AccessibleAssistantApp extends StatefulWidget {
  final AppData data;
  final AccountService account;
  const AccessibleAssistantApp(
      {super.key, required this.data, required this.account});

  @override
  State<AccessibleAssistantApp> createState() => _AccessibleAssistantAppState();
}

class _AccessibleAssistantAppState extends State<AccessibleAssistantApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Se l'utente cambia le impostazioni di accessibilità del sistema
  // (es. "testo in grassetto"), l'app si adegua subito.
  @override
  void didChangeAccessibilityFeatures() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    return ListenableBuilder(
      listenable: data,
      builder: (context, _) {
        final tema = temaPerId(data.themeId);
        final sistema =
            WidgetsBinding.instance.platformDispatcher.accessibilityFeatures;
        return MaterialApp(
          title: 'Blindspot',
          debugShowCheckedModeBanner: false,
          locale: const Locale('it'),
          supportedLocales: const [Locale('it'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: buildTheme(tema,
              grassetto: data.boldText || sistema.boldText,
              spaziatura: data.letterSpacing),
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            // La dimensione scelta nell'app si somma a quella del sistema.
            final scala = mq.textScaler.scale(1.0) * data.textScale;
            return MediaQuery(
              data: mq.copyWith(textScaler: TextScaler.linear(scala)),
              child: child!,
            );
          },
          home: SplashScreen(data: data, account: widget.account),
        );
      },
    );
  }
}

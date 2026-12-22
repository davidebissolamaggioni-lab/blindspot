import 'package:flutter/material.dart';
import '../services/account_service.dart';
import '../services/app_data.dart';
import '../services/profili.dart';
import '../services/voice_service.dart';
import '../theme/visual_themes.dart';
import '../widgets/layout.dart';
import '../widgets/profilo_tile.dart';
import 'home_screen.dart';

/// Guida iniziale (solo al primo avvio): l'utente sceglie come preferisce
/// usare l'app, a tocco o a voce, e l'app si configura di conseguenza.
/// Se è attivo uno screen reader, l'app non parla da sola: legge lui.
class OnboardingScreen extends StatefulWidget {
  final AppData data;
  final AccountService account;
  const OnboardingScreen({super.key, required this.data, required this.account});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late final VoiceService _voice = VoiceService(widget.data);
  bool _occupato = false;
  String? _stato;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _introduzione());
  }

  bool get _conScreenReader => MediaQuery.of(context).accessibleNavigation;

  Future<void> _introduzione() async {
    if (!mounted || _conScreenReader) return;
    await _voice.initTts(); // non chiede ancora il permesso del microfono
    await _voice.speak(
        "Benvenuto in Blindspot. Scegli come preferisci usare l'app. "
        "Uno: uso uno screen reader. Due: vedo poco, voglio il testo grande. "
        "Tre: ho il daltonismo. Quattro: sono sensibile alla luce. "
        "Cinque: impostazioni standard. "
        "Tocca un'opzione, oppure premi il pulsante Rispondi a voce.",
        force: true);
  }

  String? _profiloDaFrase(String f) {
    bool c(List<String> parole) => parole.any(f.contains);
    if (c(['uno', '1', 'screen', 'talkback', 'voiceover', 'nvda'])) {
      return 'screenreader';
    }
    if (c(['due', '2', 'poco', 'ipovedente', 'grande'])) return 'ipovisione';
    if (c(['tre', '3', 'dalton', 'colori'])) return 'daltonismo';
    if (c(['quattro', '4', 'luce', 'abbagli'])) return 'luce';
    if (c(['cinque', '5', 'standard', 'normale'])) return 'standard';
    return null;
  }

  Future<void> _scegli(String id) async {
    if (_occupato) return;
    _occupato = true;
    await _voice.stopSpeaking();
    await widget.data.applicaProfilo(id);
    await widget.data.setOnboardingFatto(true);
    final p = profili.firstWhere((p) => p.id == id);
    if (!mounted) return;
    setState(() => _stato = 'Profilo applicato: ${p.nome}.');
    if (_conScreenReader) {
      await Future.delayed(const Duration(milliseconds: 1500));
    } else {
      await _voice.speak(
          'Fatto. ${p.nome}. Puoi cambiare tutto dalle impostazioni.',
          force: true);
    }
    _vaiAllaHome();
  }

  Future<void> _rispondiAVoce() async {
    if (_occupato) return;
    await _voice.stopSpeaking();
    setState(() => _stato = 'Ti ascolto…');
    final ok = await _voice.init();
    if (!ok) {
      if (!mounted) return;
      setState(() => _stato = _voice.messaggioErrore ??
          "Il riconoscimento vocale non è disponibile. Tocca un'opzione.");
      return;
    }
    final frase = await _voice.listenOnce();
    final id = frase == null ? null : _profiloDaFrase(frase.toLowerCase());
    if (id == null) {
      if (!mounted) return;
      setState(() => _stato = "Non ho capito. Riprova, oppure tocca un'opzione.");
      await _voice.speak(_stato!, force: true);
      return;
    }
    await _scegli(id);
  }

  Future<void> _salta() async {
    if (_occupato) return;
    _occupato = true;
    await _voice.stopSpeaking();
    await widget.data.setOnboardingFatto(true);
    _vaiAllaHome();
  }

  void _vaiAllaHome() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 500),
      pageBuilder: (_, __, ___) =>
          HomeScreen(data: widget.data, account: widget.account),
      transitionsBuilder: (_, anim, __, child) =>
          FadeTransition(opacity: anim, child: child),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final t = temaPerId(widget.data.themeId);
    final testo = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Centrato(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Semantics(
                header: true,
                child: Text('Benvenuto in Blindspot',
                    style: testo.headlineMedium),
              ),
              const SizedBox(height: 8),
              Text(
                  "Scegli come preferisci usare l'app. Potrai cambiare tutto "
                  'dalle impostazioni.',
                  style: testo.bodyMedium),
              const SizedBox(height: 20),
              for (final p in profili)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ProfiloTile(
                      profilo: p, tema: t, onTap: () => _scegli(p.id)),
                ),
              if (_stato != null)
                Semantics(
                  liveRegion: true,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(_stato!, style: testo.bodyLarge),
                  ),
                ),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: _rispondiAVoce,
                icon: const Icon(Icons.mic),
                label: const Text('Rispondi a voce'),
                style: const ButtonStyle(
                    minimumSize: WidgetStatePropertyAll(Size.fromHeight(64))),
              ),
              const SizedBox(height: 8),
              TextButton(
                  onPressed: _salta, child: const Text('Salta per ora')),
            ],
          ),
        ),
      ),
    );
  }
}

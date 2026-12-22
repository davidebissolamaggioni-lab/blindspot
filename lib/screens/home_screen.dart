import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/account_service.dart';
import '../services/app_data.dart';
import '../services/command_service.dart';
import '../services/feedback_service.dart';
import '../services/voice_service.dart';
import '../theme/visual_themes.dart';
import 'account_screen.dart';
import 'flows_screen.dart';
import 'settings_screen.dart';

enum AssistantState { idle, listening, processing, success, error }

class HomeScreen extends StatefulWidget {
  final AppData data;
  final AccountService account;
  const HomeScreen({super.key, required this.data, required this.account});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final VoiceService _voice = VoiceService(widget.data);
  late final FeedbackService _feedback = FeedbackService(widget.data);
  late final CommandService _commands =
      CommandService(widget.data, _voice, account: widget.account);

  late final AnimationController _pulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900));
  late final Animation<double> _scala = Tween<double>(begin: 1.0, end: 1.025)
      .animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut));

  AssistantState _state = AssistantState.idle;
  String _message = 'Tocca il pulsante e pronuncia un comando.';
  String _ultimaRisposta = '';
  bool _voiceReady = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    _voiceReady = await _voice.init();
    if (!mounted) return;
    if (_voiceReady) {
      await _voice.speak(
          "Benvenuto. Tocca il pulsante al centro e di' un comando. "
          "Di' aiuto per sentire l'elenco.");
    } else {
      _set(AssistantState.error,
          'Riconoscimento vocale non disponibile. Controlla il permesso del microfono.');
      await _voice.speak(_message);
    }
  }

  void _set(AssistantState s, String msg) {
    if (!mounted) return;
    setState(() {
      _state = s;
      _message = msg;
    });
    final animazioni = !widget.data.reduceMotion &&
        !MediaQuery.of(context).disableAnimations;
    if (s == AssistantState.listening && animazioni) {
      _pulse.repeat(reverse: true);
    } else {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  // ---------- Logica ----------

  Future<void> _onPressed() async {
    if (_state == AssistantState.processing) return;
    if (_state == AssistantState.listening) {
      await _voice.stopListening();
      return;
    }
    await _voice.stopSpeaking();

    if (!_voiceReady) {
      await _init();
      if (!_voiceReady) return;
    }

    await _feedback.listening();
    _set(AssistantState.listening, 'Ti ascolto…');

    final frase = await _voice.listenOnce();

    if (frase == null) {
      await _feedback.error();
      _set(AssistantState.error,
          _voice.messaggioErrore ?? 'Non ho sentito nulla. Riprova.');
      await _voice.speak(_message);
      return;
    }

    _set(AssistantState.processing, 'Elaboro: $frase');
    await _feedback.processing();

    if (frase.toLowerCase().contains('ripeti')) {
      await _present(CommandResult(
          true,
          _ultimaRisposta.isEmpty
              ? 'Non ho ancora detto nulla.'
              : _ultimaRisposta));
      return;
    }

    final risultato = await _commands.execute(frase);
    await _present(risultato);

    switch (risultato.route) {
      case AppRoute.settings:
        await _apriImpostazioni();
      case AppRoute.flows:
        await _apriFlussi();
      case AppRoute.account:
        await _apriAccount();
      case null:
        break;
    }
  }

  Future<void> _present(CommandResult r) async {
    if (r.success) {
      await _feedback.success();
      _set(AssistantState.success, r.reply);
    } else {
      await _feedback.error();
      _set(AssistantState.error, r.reply);
    }
    _ultimaRisposta = r.reply;
    await _voice.speak(r.reply);
  }

  Future<void> _apriImpostazioni() async {
    await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => SettingsScreen(
            data: widget.data, voice: _voice, account: widget.account)));
  }

  Future<void> _apriAccount() async {
    await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) =>
            AccountScreen(data: widget.data, account: widget.account)));
  }

  Future<void> _apriFlussi() async {
    final nome = await Navigator.of(context).push<String>(
        MaterialPageRoute(builder: (_) => FlowsScreen(data: widget.data)));
    if (nome == null || !mounted) return;
    _set(AssistantState.processing, 'Eseguo il flusso $nome…');
    await _present(await _commands.runFlow(nome));
  }

  /// Scorciatoie da tastiera (Ctrl su Windows/Linux, Cmd su Mac).
  Map<ShortcutActivator, VoidCallback> _scorciatoie() {
    final m = <ShortcutActivator, VoidCallback>{};
    void aggiungi(LogicalKeyboardKey k, VoidCallback f) {
      m[SingleActivator(k, control: true)] = f;
      m[SingleActivator(k, meta: true)] = f;
    }

    aggiungi(LogicalKeyboardKey.digit1, _onPressed);
    aggiungi(LogicalKeyboardKey.digit2, _apriFlussi);
    aggiungi(LogicalKeyboardKey.digit3, _apriImpostazioni);
    aggiungi(LogicalKeyboardKey.digit4, _apriAccount);
    return m;
  }

  // ---------- Etichette e icone per stato (mai solo il colore) ----------

  String get _etichettaPulsante {
    switch (_state) {
      case AssistantState.listening:
        return 'Sto ascoltando. Tocca per fermare.';
      case AssistantState.processing:
        return 'Sto elaborando il comando.';
      default:
        return 'Parla. Tocca per dare un comando vocale.';
    }
  }

  String get _testoPulsante =>
      _state == AssistantState.listening ? 'TI ASCOLTO' : 'PARLA';

  IconData get _iconaPulsante {
    switch (_state) {
      case AssistantState.listening:
        return Icons.hearing;
      case AssistantState.processing:
        return Icons.hourglass_top;
      default:
        return Icons.mic;
    }
  }

  String get _titoloStato {
    switch (_state) {
      case AssistantState.idle:
        return 'Pronto';
      case AssistantState.listening:
        return 'Ascolto';
      case AssistantState.processing:
        return 'Elaboro';
      case AssistantState.success:
        return 'Fatto';
      case AssistantState.error:
        return 'Errore';
    }
  }

  IconData get _iconaStato {
    switch (_state) {
      case AssistantState.idle:
        return Icons.info_outline;
      case AssistantState.listening:
        return Icons.hearing;
      case AssistantState.processing:
        return Icons.hourglass_top;
      case AssistantState.success:
        return Icons.check_circle;
      case AssistantState.error:
        return Icons.error;
    }
  }

  Color _coloreStato(VisualTheme t) {
    switch (_state) {
      case AssistantState.success:
        return t.successo;
      case AssistantState.error:
        return t.errore;
      default:
        return t.testo;
    }
  }

  // ---------- Componenti grafici ----------

  Widget _titolo(VisualTheme t) {
    return Semantics(
      header: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ExcludeSemantics(
              child: Icon(Icons.record_voice_over, size: 36, color: t.primario)),
          const SizedBox(width: 12),
          Flexible(
            child: Text('Blindspot',
                style: Theme.of(context).textTheme.headlineMedium),
          ),
        ],
      ),
    );
  }

  Widget _pulsantePrincipale(VisualTheme t) {
    final ascolto = _state == AssistantState.listening;
    final sfondo = ascolto ? t.suPrimario : t.primario;
    final primo = ascolto ? t.primario : t.suPrimario;
    final stileTesto = Theme.of(context)
        .textTheme
        .headlineMedium
        ?.copyWith(fontSize: 48, fontWeight: FontWeight.w900, color: primo);

    return Semantics(
      button: true,
      label: _etichettaPulsante,
      excludeSemantics: true,
      onTap: _onPressed,
      child: ScaleTransition(
        scale: _scala,
        child: SizedBox.expand(
          child: ElevatedButton(
            autofocus: true, // Spazio o Invio lo attivano da tastiera
            onPressed: _onPressed,
            style: ButtonStyle(
              backgroundColor: WidgetStatePropertyAll(sfondo),
              foregroundColor: WidgetStatePropertyAll(primo),
              overlayColor:
                  WidgetStatePropertyAll(primo.withValues(alpha: 0.12)),
              elevation: const WidgetStatePropertyAll(0),
              // Anello ben visibile quando il pulsante ha il focus da tastiera
              side: WidgetStateProperty.resolveWith((stati) {
                if (stati.contains(WidgetState.focused)) {
                  return BorderSide(color: t.testo, width: 10);
                }
                return ascolto
                    ? BorderSide(color: t.primario, width: 10)
                    : BorderSide.none;
              }),
              shape: WidgetStatePropertyAll(RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(40))),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_iconaPulsante, size: 120, color: primo),
                    const SizedBox(height: 8),
                    Text(_testoPulsante, style: stileTesto),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _pannelloStato(VisualTheme t, {required double altezzaMax}) {
    final colore = _coloreStato(t);
    final tema = Theme.of(context).textTheme;

    return Semantics(
      liveRegion: true,
      container: true,
      label: '$_titoloStato. $_message',
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: altezzaMax),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: t.superficie,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: colore, width: 3),
          ),
          child: SingleChildScrollView(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(_iconaStato, color: colore, size: 40),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_titoloStato.toUpperCase(),
                          style: tema.bodySmall?.copyWith(
                              color: colore, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 4),
                      Text(_message, style: tema.bodyLarge),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _pulsanteMenu(
      VisualTheme t, String testo, IconData icona, VoidCallback onTap) {
    return SizedBox(
      height: 84,
      child: OutlinedButton(
        onPressed: onTap,
        style: ButtonStyle(
          backgroundColor: WidgetStatePropertyAll(t.superficie),
          foregroundColor: WidgetStatePropertyAll(t.testo),
          side: WidgetStateProperty.resolveWith((stati) =>
              stati.contains(WidgetState.focused)
                  ? BorderSide(color: t.primario, width: 7)
                  : BorderSide(color: t.bordo, width: 3)),
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28))),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icona, size: 34, color: t.testo),
              const SizedBox(width: 10),
              Text(testo,
                  style: Theme.of(context)
                      .textTheme
                      .labelLarge
                      ?.copyWith(fontSize: 24)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navigazione(VisualTheme t) {
    return Row(
      children: [
        Expanded(
            child: _pulsanteMenu(t, 'Flussi', Icons.playlist_play, _apriFlussi)),
        const SizedBox(width: 14),
        Expanded(
            child: _pulsanteMenu(
                t, 'Impostazioni', Icons.settings, _apriImpostazioni)),
      ],
    );
  }

  // ---------- Tre disposizioni: verticale, compatta, orizzontale ----------

  Widget _verticale(VisualTheme t, double altezza) {
    return Column(
      children: [
        _titolo(t),
        const SizedBox(height: 16),
        Expanded(child: _pulsantePrincipale(t)),
        const SizedBox(height: 16),
        _pannelloStato(t, altezzaMax: altezza * 0.28),
        const SizedBox(height: 16),
        _navigazione(t),
      ],
    );
  }

  /// Schermi bassi (telefoni piccoli, testo molto grande): si scorre.
  Widget _compatta(VisualTheme t) {
    return SingleChildScrollView(
      child: Column(
        children: [
          _titolo(t),
          const SizedBox(height: 12),
          SizedBox(height: 230, child: _pulsantePrincipale(t)),
          const SizedBox(height: 12),
          _pannelloStato(t, altezzaMax: 260),
          const SizedBox(height: 12),
          _navigazione(t),
        ],
      ),
    );
  }

  /// Tablet, PC, telefoni in orizzontale: pulsante a sinistra, resto a destra.
  Widget _orizzontale(VisualTheme t) {
    return Row(
      children: [
        Expanded(flex: 5, child: _pulsantePrincipale(t)),
        const SizedBox(width: 24),
        Expanded(
          flex: 4,
          child: Column(
            children: [
              _titolo(t),
              const SizedBox(height: 12),
              Flexible(
                  child: _pannelloStato(t, altezzaMax: double.infinity)),
              const SizedBox(height: 12),
              _navigazione(t),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = temaPerId(widget.data.themeId);

    return Scaffold(
      body: CallbackShortcuts(
        bindings: _scorciatoie(),
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          // Scorri a destra: flussi. Scorri a sinistra: impostazioni.
          // (Con TalkBack/VoiceOver attivi usa i pulsanti in basso.)
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (v > 400) {
              _apriFlussi();
            } else if (v < -400) {
              _apriImpostazioni();
            }
          },
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, box) {
                final orizzontale =
                    box.maxWidth >= 640 && box.maxWidth > box.maxHeight * 1.2;
                final compatta = !orizzontale && box.maxHeight < 600;
                final Widget corpo = orizzontale
                    ? _orizzontale(t)
                    : compatta
                        ? _compatta(t)
                        : _verticale(t, box.maxHeight);
                return Center(
                  child: ConstrainedBox(
                    constraints:
                        BoxConstraints(maxWidth: orizzontale ? 1100 : 640),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                      child: corpo,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

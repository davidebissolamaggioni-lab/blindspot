import 'package:flutter/material.dart';
import '../services/account_service.dart';
import '../services/app_data.dart';
import '../theme/visual_themes.dart';
import '../widgets/layout.dart';

class AccountScreen extends StatefulWidget {
  final AppData data;
  final AccountService account;
  const AccountScreen({super.key, required this.data, required this.account});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _mostra = false;
  bool _lavoro = false;
  String? _messaggio;
  bool _messaggioErrore = false;

  AccountService get a => widget.account;
  AppData get data => widget.data;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  // ---------- Azioni ----------

  void _msg(String testo, {bool errore = false}) {
    setState(() {
      _messaggio = testo;
      _messaggioErrore = errore;
    });
  }

  Future<void> _esegui(Future<String?> Function() op, {String? ok}) async {
    if (_lavoro) return;
    setState(() {
      _lavoro = true;
      _messaggio = null;
    });
    final err = await op();
    if (!mounted) return;
    setState(() {
      _lavoro = false;
      _messaggioErrore = err != null;
      _messaggio = err ?? ok;
    });
    if (err == null) _password.clear();
  }

  bool _campiValidi({required bool registrazione}) {
    final e = _email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e)) {
      _msg('Inserisci un indirizzo email valido.', errore: true);
      return false;
    }
    if (registrazione && _password.text.length < 10) {
      _msg('La password deve avere almeno 10 caratteri.', errore: true);
      return false;
    }
    if (!registrazione && _password.text.isEmpty) {
      _msg('Inserisci la password.', errore: true);
      return false;
    }
    return true;
  }

  Future<bool> _conferma(String titolo, String testo, String si) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(titolo),
        content: Text(testo),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Annulla')),
          TextButton(
              onPressed: () => Navigator.pop(c, true), child: Text(si)),
        ],
      ),
    );
    return r == true;
  }

  Future<String?> _chiediPassword() {
    final ctrl = TextEditingController(); // si libera da solo a fine vita
    return showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Conferma con la password'),
        content: TextField(
          controller: ctrl,
          obscureText: true,
          autofocus: true,
          decoration: const InputDecoration(
              labelText: 'Password', border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Annulla')),
          TextButton(
              onPressed: () => Navigator.pop(c, ctrl.text),
              child: const Text('Conferma')),
        ],
      ),
    );
  }

  Future<void> _eliminaAccount() async {
    final ok = await _conferma(
        "Eliminare l'account?",
        "Verranno eliminati l'account e tutti i dati salvati nel cloud. "
            "I dati su questo dispositivo restano. L'azione non si può annullare.",
        'Elimina');
    if (!ok || !mounted) return;
    String? password;
    if (a.metodoId == 'password') {
      password = await _chiediPassword();
      if (password == null) return;
    }
    await _esegui(() => a.eliminaAccount(password: password),
        ok: 'Account eliminato.');
  }

  Future<void> _eliminaLocali() async {
    final ok = await _conferma(
        'Eliminare i dati da questo dispositivo?',
        'Rubrica, flussi e impostazioni salvati qui verranno cancellati. '
            "Se sei connesso, nel cloud restano e si possono sincronizzare di nuovo.",
        'Elimina');
    if (!ok) return;
    await data.cancellaDatiLocali();
    if (mounted) _msg('Dati eliminati da questo dispositivo.');
  }

  String _ora(DateTime d) {
    String due(int n) => n.toString().padLeft(2, '0');
    return '${due(d.hour)}:${due(d.minute)} del ${due(d.day)}/${due(d.month)}/${d.year}';
  }

  // ---------- Componenti ----------

  Widget _pulsante(String testo, IconData icona, VoidCallback? onTap,
      {bool pieno = true}) {
    final stile = ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size.fromHeight(64)));
    return pieno
        ? ElevatedButton.icon(
            onPressed: _lavoro ? null : onTap,
            icon: Icon(icona),
            label: Text(testo),
            style: stile)
        : OutlinedButton.icon(
            onPressed: _lavoro ? null : onTap,
            icon: Icon(icona),
            label: Text(testo),
            style: stile);
  }

  Widget _banner(VisualTheme t) {
    final colore = _messaggioErrore ? t.errore : t.successo;
    return Semantics(
      liveRegion: true,
      container: true,
      label: '${_messaggioErrore ? 'Errore' : 'Fatto'}. $_messaggio',
      excludeSemantics: true,
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: t.superficie,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: colore, width: 3),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(_messaggioErrore ? Icons.error : Icons.check_circle,
                color: colore, size: 36),
            const SizedBox(width: 12),
            Expanded(
                child: Text(_messaggio!,
                    style: Theme.of(context).textTheme.bodyLarge)),
          ],
        ),
      ),
    );
  }

  List<Widget> _sezioneAccesso(VisualTheme t) {
    final tema = Theme.of(context).textTheme;
    return [
      Sezione(tema: t, titolo: 'Accedi o crea un account', figli: [
        Text(
            'È facoltativo. Con un account ritrovi rubrica, flussi e '
            'impostazioni su tutti i tuoi dispositivi.',
            style: tema.bodyMedium),
        const SizedBox(height: 16),
        _pulsante('Continua con Google', Icons.login,
            () => _esegui(a.accediGoogle, ok: 'Accesso eseguito.')),
        const SizedBox(height: 12),
        _pulsante('Continua con Meta (Facebook)', Icons.login,
            () => _esegui(a.accediMeta, ok: 'Accesso eseguito.')),
        const SizedBox(height: 20),
        Text('Oppure con email e password', style: tema.bodyLarge),
        const SizedBox(height: 12),
        AutofillGroup(
          child: Column(
            children: [
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                autocorrect: false,
                enableSuggestions: false,
                style: tema.bodyLarge,
                decoration: const InputDecoration(
                    labelText: 'Email', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _password,
                obscureText: !_mostra,
                autofillHints: const [AutofillHints.password],
                autocorrect: false,
                enableSuggestions: false,
                style: tema.bodyLarge,
                decoration: InputDecoration(
                  labelText: 'Password (almeno 10 caratteri)',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    tooltip: _mostra ? 'Nascondi password' : 'Mostra password',
                    icon: Icon(
                        _mostra ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setState(() => _mostra = !_mostra),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _pulsante('Accedi', Icons.login, () {
          if (!_campiValidi(registrazione: false)) return;
          _esegui(() => a.accediEmail(_email.text.trim(), _password.text),
              ok: 'Accesso eseguito.');
        }),
        const SizedBox(height: 12),
        _pulsante('Crea account', Icons.person_add, () {
          if (!_campiValidi(registrazione: true)) return;
          _esegui(() => a.registraEmail(_email.text.trim(), _password.text),
              ok: "Account creato. Ti ho inviato un'email per confermare l'indirizzo.");
        }, pieno: false),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _lavoro
              ? null
              : () {
                  final e = _email.text.trim();
                  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e)) {
                    _msg("Scrivi prima la tua email, poi tocca questo pulsante.",
                        errore: true);
                    return;
                  }
                  _esegui(() => a.reimpostaPassword(e),
                      ok: "Se esiste un account con questo indirizzo, riceverai un'email per reimpostare la password.");
                },
          child: const Text('Ho dimenticato la password'),
        ),
      ]),
    ];
  }

  List<Widget> _sezioniConnesso(VisualTheme t) {
    final tema = Theme.of(context).textTheme;
    final statoSync = a.occupato
        ? 'Sincronizzazione in corso…'
        : a.ultimoErroreSync ??
            (a.ultimaSync != null
                ? 'Ultima sincronizzazione: ${_ora(a.ultimaSync!)}.'
                : 'Non ancora sincronizzato.');
    return [
      Sezione(tema: t, titolo: 'Account connesso', figli: [
        Text('Connesso come ${a.etichettaUtente}.', style: tema.bodyLarge),
        const SizedBox(height: 4),
        Text('Accesso con: ${a.metodo}.', style: tema.bodyMedium),
        if (a.richiedeVerifica) ...[
          const SizedBox(height: 12),
          Text("L'indirizzo email non è ancora confermato.",
              style: tema.bodyMedium),
          const SizedBox(height: 8),
          _pulsante("Invia di nuovo l'email di conferma", Icons.mail,
              () => _esegui(a.inviaVerifica, ok: 'Email inviata.'),
              pieno: false),
        ],
      ]),
      Sezione(tema: t, titolo: 'Sincronizzazione', figli: [
        Semantics(liveRegion: true, child: Text(statoSync, style: tema.bodyMedium)),
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Sincronizza anche la rubrica'),
          subtitle: const Text(
              'I numeri dei tuoi contatti verranno salvati nel cloud. '
              'Lasciala disattivata se preferisci che restino solo qui.'),
          value: data.syncContatti,
          onChanged: data.setSyncContatti,
        ),
        const SizedBox(height: 8),
        _pulsante('Sincronizza ora', Icons.sync,
            () => _esegui(a.sincronizzaOra, ok: 'Sincronizzazione completata.')),
      ]),
      Sezione(tema: t, titolo: 'Disconnetti', figli: [
        Text(
            'I tuoi dati restano su questo dispositivo e puoi continuare a '
            'usare Blindspot. Potrai riconnetterti quando vuoi.',
            style: tema.bodyMedium),
        const SizedBox(height: 12),
        _pulsante('Disconnetti', Icons.logout,
            () => _esegui(a.esci, ok: 'Disconnesso.'),
            pieno: false),
      ]),
      Sezione(tema: t, titolo: 'Eliminazione', figli: [
        Text(
            "Elimina per sempre l'account e i dati salvati nel cloud. "
            'Serve confermare la tua identità.',
            style: tema.bodyMedium),
        const SizedBox(height: 12),
        _pulsante("Elimina account e dati nel cloud", Icons.delete_forever,
            _eliminaAccount,
            pieno: false),
      ]),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Account')),
      body: Centrato(
        child: ListenableBuilder(
          listenable: Listenable.merge([a, data]),
          builder: (context, _) {
            final t = temaPerId(data.themeId);
            final tema = Theme.of(context).textTheme;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_messaggio != null) _banner(t),
                Sezione(tema: t, titolo: 'Su questo dispositivo', figli: [
                  Text(
                      data.archivioCifrato
                          ? 'Rubrica, flussi e impostazioni sono salvati su questo '
                              "dispositivo e protetti dall'archivio sicuro del sistema."
                          : "Rubrica, flussi e impostazioni sono salvati su questo dispositivo. "
                              "Attenzione: l'archivio sicuro del sistema non è disponibile qui, "
                              'quindi i dati non sono cifrati.',
                      style: tema.bodyMedium),
                  const SizedBox(height: 12),
                  _pulsante('Elimina i dati da questo dispositivo',
                      Icons.delete_outline, _eliminaLocali,
                      pieno: false),
                ]),
                if (!a.disponibile)
                  Sezione(tema: t, titolo: 'Account', figli: [
                    Text(
                        "L'accesso con un account non è attivo in questa versione "
                        "dell'app. Puoi usare Blindspot normalmente: i dati restano "
                        'su questo dispositivo.',
                        style: tema.bodyMedium),
                  ])
                else if (!a.connesso)
                  ..._sezioneAccesso(t)
                else
                  ..._sezioniConnesso(t),
              ],
            );
          },
        ),
      ),
    );
  }
}

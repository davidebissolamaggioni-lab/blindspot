import 'package:flutter/material.dart';
import '../services/account_service.dart';
import '../services/app_data.dart';
import '../services/profili.dart';
import '../services/voice_service.dart';
import '../theme/visual_themes.dart';
import '../widgets/layout.dart';
import '../widgets/profilo_tile.dart';
import 'account_screen.dart';

class SettingsScreen extends StatefulWidget {
  final AppData data;
  final VoiceService voice;
  final AccountService account;
  const SettingsScreen(
      {super.key,
      required this.data,
      required this.voice,
      required this.account});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  AppData get data => widget.data;

  // Si caricano una sola volta, non a ogni spostamento di un cursore.
  late final Future<List<Map<String, String>>> _voci =
      widget.voice.italianVoices();

  Widget _sezione(String titolo, List<Widget> figli) {
    final t = temaPerId(data.themeId);
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: t.superficie,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: t.bordo, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(titolo,
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(fontSize: 28)),
          ),
          const SizedBox(height: 12),
          ...figli,
        ],
      ),
    );
  }

  Widget _slider({
    required String etichetta,
    required double valore,
    required double min,
    required double max,
    required int divisioni,
    required String Function(double) formato,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$etichetta: ${formato(valore)}',
            style: Theme.of(context).textTheme.bodyLarge),
        Slider(
          value: valore.clamp(min, max).toDouble(),
          min: min,
          max: max,
          divisions: divisioni,
          semanticFormatterCallback: (v) => '$etichetta ${formato(v)}',
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _sezioneAccount() {
    return ListenableBuilder(
      listenable: widget.account,
      builder: (context, _) {
        final a = widget.account;
        final stato = !a.disponibile
            ? 'Non attivo: i dati restano su questo dispositivo.'
            : a.connesso
                ? 'Connesso come ${a.etichettaUtente}.'
                : 'Non connesso: i dati restano su questo dispositivo.';
        return _sezione('Account', [
          Text(stato, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => AccountScreen(data: data, account: a))),
            icon: const Icon(Icons.manage_accounts),
            label: Text(a.connesso ? 'Gestisci account' : 'Accedi o crea account'),
            style: const ButtonStyle(
                minimumSize: WidgetStatePropertyAll(Size.fromHeight(64))),
          ),
        ]);
      },
    );
  }

  Widget _selettoreVoce() {
    final tema = Theme.of(context).textTheme;
    return FutureBuilder<List<Map<String, String>>>(
      future: _voci,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return Text('Cerco le voci disponibili…', style: tema.bodyMedium);
        }
        final voci = snap.data ?? const <Map<String, String>>[];
        if (voci.isEmpty) {
          return Text(
              'Nessuna voce italiana selezionabile: uso quella predefinita del dispositivo.',
              style: tema.bodyMedium);
        }
        final mappa = {for (final v in voci) v['name']!: v['locale']!};
        final attuale = mappa.containsKey(data.voiceName) ? data.voiceName : null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Voce', style: tema.bodyLarge),
            DropdownButton<String>(
              isExpanded: true,
              value: attuale,
              hint: const Text('Predefinita'),
              items: [
                for (final e in mappa.entries)
                  DropdownMenuItem(
                    value: e.key,
                    child: Text('${e.key} (${e.value})',
                        overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (nome) async {
                if (nome == null) return;
                await data.setVoice(nome, mappa[nome]!);
                await widget.voice
                    .speak('Ciao, questa è la mia voce.', force: true);
              },
            ),
          ],
        );
      },
    );
  }

  Widget _tileTema(VisualTheme t) {
    final selezionato = data.themeId == t.id;
    return Semantics(
      button: true,
      selected: selezionato,
      label:
          '${t.nome}. ${t.descrizione}${selezionato ? ' Selezionato.' : ''}',
      excludeSemantics: true,
      onTap: () => data.setThemeId(t.id),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => data.setThemeId(t.id),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: t.sfondo,
            borderRadius: BorderRadius.circular(24),
            // Il tema scelto si riconosce da bordo spesso, spunta e scritta,
            // non solo dal colore.
            border: Border.all(color: t.bordo, width: selezionato ? 6 : 2),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: t.primario,
                  shape: BoxShape.circle,
                  border: Border.all(color: t.testo, width: 3),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.nome,
                        style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: t.testo)),
                    const SizedBox(height: 4),
                    Text(t.descrizione,
                        style: TextStyle(fontSize: 18, color: t.testo)),
                    if (selezionato)
                      Text('SELEZIONATO',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: t.testo)),
                  ],
                ),
              ),
              if (selezionato)
                Icon(Icons.check_circle, color: t.testo, size: 36),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Impostazioni')),
      body: Centrato(child: ListenableBuilder(
        listenable: data,
        builder: (context, _) {
          final contatti = data.contatti.entries.toList();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _sezioneAccount(),
              _sezione('Voce', [
                _selettoreVoce(),
                const SizedBox(height: 8),
                _slider(
                  etichetta: 'Velocità',
                  valore: data.speechRate,
                  min: 0.3,
                  max: 0.9,
                  divisioni: 6,
                  formato: (v) => '${(v * 100).round()} per cento',
                  onChanged: data.setSpeechRate,
                ),
                _slider(
                  etichetta: 'Tono',
                  valore: data.pitch,
                  min: 0.5,
                  max: 1.5,
                  divisioni: 10,
                  formato: (v) => '${(v * 100).round()} per cento',
                  onChanged: data.setPitch,
                ),
                _slider(
                  etichetta: 'Volume',
                  valore: data.volume,
                  min: 0.3,
                  max: 1.0,
                  divisioni: 7,
                  formato: (v) => '${(v * 100).round()} per cento',
                  onChanged: data.setVolume,
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton(
                    onPressed: () => widget.voice.speak(
                        "Questa è la voce dell'assistente con le impostazioni scelte.",
                        force: true),
                    child: const Text('Prova la voce'),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text("Voce dell'app"),
                  subtitle: const Text(
                      'Disattivala se usi già TalkBack, VoiceOver o NVDA.'),
                  value: data.voiceFeedback,
                  onChanged: data.setVoiceFeedback,
                ),
              ]),
              _sezione('Profili rapidi', [
                Text(
                    'Un profilo cambia insieme voce, colori e dimensione del '
                    'testo. Poi puoi regolare ogni cosa a mano.',
                    style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 12),
                for (final p in profili)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ProfiloTile(
                      profilo: p,
                      tema: temaPerId(data.themeId),
                      onTap: () {
                        data.applicaProfilo(p.id);
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: Text('Profilo applicato: ${p.nome}.')));
                      },
                    ),
                  ),
              ]),
              _sezione('Aspetto', [
                Text(
                    'Scegli il tema che ti affatica meno. Cambia subito, anche in questa pagina.',
                    style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 12),
                for (final t in temiVisivi) _tileTema(t),
                const SizedBox(height: 4),
                _slider(
                  etichetta: 'Dimensione del testo',
                  valore: data.textScale,
                  min: 1.0,
                  max: 2.0,
                  divisioni: 4,
                  formato: (v) => '${(v * 100).round()} per cento',
                  onChanged: data.setTextScale,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Testo extra grassetto'),
                  value: data.boldText,
                  onChanged: data.setBoldText,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Più spazio tra le lettere'),
                  value: data.letterSpacing,
                  onChanged: data.setLetterSpacing,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Riduci le animazioni'),
                  value: data.reduceMotion,
                  onChanged: data.setReduceMotion,
                ),
              ]),
              _sezione('Feedback', [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Vibrazioni'),
                  value: data.haptics,
                  onChanged: data.setHaptics,
                ),
              ]),
              _sezione('Messaggi', [
                TextFormField(
                  initialValue: data.prefisso,
                  keyboardType: TextInputType.number,
                  style: Theme.of(context).textTheme.bodyLarge,
                  decoration: const InputDecoration(
                    labelText: 'Prefisso internazionale (senza +)',
                    helperText: "39 per l'Italia. Serve per WhatsApp.",
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) =>
                      data.setPrefisso(v.replaceAll(RegExp(r'\D'), '')),
                ),
              ]),
              _sezione('Rubrica', [
                if (contatti.isEmpty)
                  Text(
                      "Nessun contatto. Di': salva contatto Marco 333 1234567.",
                      style: Theme.of(context).textTheme.bodyMedium),
                for (final c in contatti)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(c.key),
                    subtitle: Text(c.value),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete),
                      tooltip: 'Elimina ${c.key}',
                      onPressed: () => data.eliminaContatto(c.key),
                    ),
                  ),
              ]),
            ],
          );
        },
      )),
    );
  }
}

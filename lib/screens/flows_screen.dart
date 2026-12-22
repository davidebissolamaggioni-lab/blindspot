import 'package:flutter/material.dart';
import '../services/app_data.dart';
import '../theme/visual_themes.dart';
import '../widgets/layout.dart';

/// Elenco dei flussi rapidi. "Esegui" chiude la schermata e restituisce
/// il nome del flusso alla Home, che lo esegue.
class FlowsScreen extends StatelessWidget {
  final AppData data;
  const FlowsScreen({super.key, required this.data});

  Future<void> _nuovoFlusso(BuildContext context) async {
    final nome = TextEditingController();
    final passi = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nuovo flusso'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nome,
                decoration: const InputDecoration(
                    labelText: 'Nome', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: passi,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(
                  labelText: 'Comandi, uno per riga',
                  hintText: 'che ore sono\nche giorno è',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annulla')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Salva')),
        ],
      ),
    );
    if (ok == true && nome.text.trim().isNotEmpty) {
      final lista = passi.text
          .split('\n')
          .map((s) => s.trim().toLowerCase())
          .where((s) => s.isNotEmpty)
          .toList();
      if (lista.isNotEmpty) await data.salvaFlusso(nome.text, lista);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Flussi rapidi')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _nuovoFlusso(context),
        icon: const Icon(Icons.add),
        label: const Text('Nuovo flusso'),
      ),
      body: Centrato(child: ListenableBuilder(
        listenable: data,
        builder: (context, _) {
          final t = temaPerId(data.themeId);
          final flussi = data.flussi.entries.toList();
          if (flussi.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                  "Nessun flusso. Torna indietro e di': crea flusso buongiorno. "
                  "Poi dettami i comandi uno alla volta e di' fine.",
                  style: Theme.of(context).textTheme.bodyLarge),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
            children: [
              for (final f in flussi)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: t.superficie,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: t.bordo, width: 2),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(f.key, style: Theme.of(context).textTheme.bodyLarge),
                      const SizedBox(height: 4),
                      Text(f.value.join(', '),
                          style: Theme.of(context).textTheme.bodyMedium),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => Navigator.pop(context, f.key),
                              icon: const Icon(Icons.play_arrow),
                              label: Text('Esegui ${f.key}'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          IconButton(
                            icon: const Icon(Icons.delete),
                            tooltip: 'Elimina ${f.key}',
                            onPressed: () => data.eliminaFlusso(f.key),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      )),
    );
  }
}

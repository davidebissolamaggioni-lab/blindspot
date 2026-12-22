import 'package:flutter/material.dart';
import '../services/profili.dart';
import '../theme/visual_themes.dart';

/// Pulsante grande che rappresenta un profilo. Ha un anello ben visibile
/// quando si naviga con la tastiera.
class ProfiloTile extends StatelessWidget {
  final Profilo profilo;
  final VisualTheme tema;
  final VoidCallback onTap;
  const ProfiloTile(
      {super.key,
      required this.profilo,
      required this.tema,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final testo = Theme.of(context).textTheme;
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: onTap,
        style: ButtonStyle(
          alignment: Alignment.centerLeft,
          padding: const WidgetStatePropertyAll(EdgeInsets.all(16)),
          backgroundColor: WidgetStatePropertyAll(tema.superficie),
          foregroundColor: WidgetStatePropertyAll(tema.testo),
          side: WidgetStateProperty.resolveWith((stati) =>
              stati.contains(WidgetState.focused)
                  ? BorderSide(color: tema.primario, width: 7)
                  : BorderSide(color: tema.bordo, width: 3)),
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28))),
        ),
        child: Row(
          children: [
            Icon(profilo.icona, size: 40, color: tema.primario),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(profilo.nome,
                      textAlign: TextAlign.left, style: testo.labelLarge),
                  const SizedBox(height: 4),
                  Text(profilo.descrizione,
                      textAlign: TextAlign.left, style: testo.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

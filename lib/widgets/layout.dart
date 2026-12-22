import 'package:flutter/material.dart';
import '../theme/visual_themes.dart';

/// Centra il contenuto e ne limita la larghezza: su tablet, PC e schermi
/// molto larghi il testo resta leggibile e non si estende per metri.
class Centrato extends StatelessWidget {
  final Widget child;
  final double larghezzaMax;
  const Centrato({super.key, required this.child, this.larghezzaMax = 720});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: larghezzaMax),
        child: child,
      ),
    );
  }
}

/// Riquadro con titolo, usato nelle schermate di impostazioni e account.
class Sezione extends StatelessWidget {
  final VisualTheme tema;
  final String titolo;
  final List<Widget> figli;
  const Sezione(
      {super.key,
      required this.tema,
      required this.titolo,
      required this.figli});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tema.superficie,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: tema.bordo, width: 2),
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
}

import 'package:flutter/material.dart';

/// Un profilo rapido cambia insieme voce, colori e dimensione del testo.
class Profilo {
  final String id;
  final String nome;
  final String descrizione;
  final IconData icona;
  const Profilo(this.id, this.nome, this.descrizione, this.icona);
}

const List<Profilo> profili = [
  Profilo(
      'screenreader',
      'Uso uno screen reader',
      "TalkBack, VoiceOver o NVDA leggono lo schermo. La voce dell'app si "
          'disattiva per non parlare in doppio.',
      Icons.hearing),
  Profilo('ipovisione', 'Vedo poco',
      'Testo grande e grassetto, giallo su nero.', Icons.zoom_in),
  Profilo('daltonismo', 'Ho il daltonismo',
      'Colori blu e arancione, senza rosso e verde.', Icons.palette),
  Profilo('luce', 'Sono sensibile alla luce',
      'Colori morbidi e meno animazioni.', Icons.wb_twilight),
  Profilo('standard', 'Impostazioni standard',
      'Giallo su nero, testo normale, voce attiva.', Icons.restart_alt),
];

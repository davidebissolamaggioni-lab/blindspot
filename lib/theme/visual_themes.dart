import 'package:flutter/material.dart';

/// Un tema visivo completo: ogni colore è scelto per avere alto contrasto.
class VisualTheme {
  final String id;
  final String nome;
  final String descrizione;
  final Brightness brightness;
  final Color sfondo;
  final Color testo;
  final Color primario; // colore del pulsante principale
  final Color suPrimario; // testo/icone sopra il pulsante
  final Color superficie; // riquadri e schede
  final Color bordo;
  final Color successo;
  final Color errore;

  const VisualTheme({
    required this.id,
    required this.nome,
    required this.descrizione,
    required this.brightness,
    required this.sfondo,
    required this.testo,
    required this.primario,
    required this.suPrimario,
    required this.superficie,
    required this.bordo,
    required this.successo,
    required this.errore,
  });
}

const List<VisualTheme> temiVisivi = [
  VisualTheme(
    id: 'giallo_nero',
    nome: 'Giallo su nero',
    descrizione: 'Contrasto altissimo, sfondo scuro. Il tema di partenza.',
    brightness: Brightness.dark,
    sfondo: Color(0xFF000000),
    testo: Color(0xFFFFFFFF),
    primario: Color(0xFFFFE600),
    suPrimario: Color(0xFF000000),
    superficie: Color(0xFF1A1A1A),
    bordo: Color(0xFFFFFFFF),
    successo: Color(0xFF69F0AE),
    errore: Color(0xFFFF8A80),
  ),
  VisualTheme(
    id: 'bianco_nero',
    nome: 'Bianco su nero',
    descrizione: 'Massimo contrasto, solo bianco e nero.',
    brightness: Brightness.dark,
    sfondo: Color(0xFF000000),
    testo: Color(0xFFFFFFFF),
    primario: Color(0xFFFFFFFF),
    suPrimario: Color(0xFF000000),
    superficie: Color(0xFF1A1A1A),
    bordo: Color(0xFFFFFFFF),
    successo: Color(0xFF69F0AE),
    errore: Color(0xFFFF8A80),
  ),
  VisualTheme(
    id: 'nero_bianco',
    nome: 'Nero su bianco',
    descrizione: 'Sfondo chiaro, testo nero. Per chi preferisce la luce.',
    brightness: Brightness.light,
    sfondo: Color(0xFFFFFFFF),
    testo: Color(0xFF000000),
    primario: Color(0xFF000000),
    suPrimario: Color(0xFFFFFFFF),
    superficie: Color(0xFFEFEFEF),
    bordo: Color(0xFF000000),
    successo: Color(0xFF005F30),
    errore: Color(0xFFB00020),
  ),
  VisualTheme(
    id: 'nero_giallo',
    nome: 'Nero su giallo',
    descrizione: 'Sfondo giallo molto luminoso, testo nero.',
    brightness: Brightness.light,
    sfondo: Color(0xFFFFE600),
    testo: Color(0xFF000000),
    primario: Color(0xFF000000),
    suPrimario: Color(0xFFFFE600),
    superficie: Color(0xFFFFF59D),
    bordo: Color(0xFF000000),
    successo: Color(0xFF004D25),
    errore: Color(0xFF8B0000),
  ),
  VisualTheme(
    id: 'daltonismo',
    nome: 'Daltonismo: blu e arancione',
    descrizione:
        'Evita rosso e verde. Usa giallo, blu e arancione, distinguibili anche con il daltonismo.',
    brightness: Brightness.dark,
    sfondo: Color(0xFF000000),
    testo: Color(0xFFFFFFFF),
    primario: Color(0xFFF0E442),
    suPrimario: Color(0xFF000000),
    superficie: Color(0xFF111827),
    bordo: Color(0xFF56B4E9),
    successo: Color(0xFF56B4E9),
    errore: Color(0xFFE36414),
  ),
  VisualTheme(
    id: 'comfort',
    nome: 'Comfort: meno abbagliamento',
    descrizione:
        'Grigio scuro e testo color avorio, più morbido per chi è sensibile alla luce.',
    brightness: Brightness.dark,
    sfondo: Color(0xFF15171A),
    testo: Color(0xFFE8E6E1),
    primario: Color(0xFFF2C879),
    suPrimario: Color(0xFF15171A),
    superficie: Color(0xFF22262B),
    bordo: Color(0xFFB8BDC6),
    successo: Color(0xFF8FD6A5),
    errore: Color(0xFFF2A0A0),
  ),
];

VisualTheme temaPerId(String id) =>
    temiVisivi.firstWhere((t) => t.id == id, orElse: () => temiVisivi.first);

/// Carattere incluso nell'app (Atkinson Hyperlegible Next, licenza OFL):
/// progettato per la massima leggibilità e identico su ogni dispositivo.
const String kFontApp = 'AtkinsonHyperlegible';

ThemeData buildTheme(VisualTheme t,
    {required bool grassetto, required bool spaziatura}) {
  final peso = grassetto ? FontWeight.w800 : FontWeight.w600;
  final ls = spaziatura ? 1.2 : 0.0;

  TextStyle s(double size, [FontWeight? w]) => TextStyle(
        fontFamily: kFontApp,
        fontSize: size,
        fontWeight: w ?? peso,
        letterSpacing: ls,
        color: t.testo,
        height: 1.3,
      );

  return ThemeData(
    useMaterial3: true,
    fontFamily: kFontApp,
    brightness: t.brightness,
    scaffoldBackgroundColor: t.sfondo,
    colorScheme: ColorScheme(
      brightness: t.brightness,
      primary: t.primario,
      onPrimary: t.suPrimario,
      secondary: t.primario,
      onSecondary: t.suPrimario,
      error: t.errore,
      onError: t.sfondo,
      surface: t.sfondo,
      onSurface: t.testo,
      outline: t.bordo,
    ),
    textTheme: TextTheme(
      headlineMedium: s(34, FontWeight.w800),
      titleLarge: s(26),
      titleMedium: s(22),
      bodyLarge: s(24),
      bodyMedium: s(20),
      bodySmall: s(18),
      labelLarge: s(22, FontWeight.w800),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: t.sfondo,
      foregroundColor: t.testo,
      titleTextStyle: s(28, FontWeight.w800),
      iconTheme: IconThemeData(color: t.testo, size: 32),
    ),
    iconTheme: IconThemeData(color: t.testo, size: 28),
    dividerColor: t.bordo,
  );
}

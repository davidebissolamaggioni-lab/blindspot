import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../services/account_service.dart';
import '../services/app_data.dart';
import '../theme/visual_themes.dart';
import 'home_screen.dart';
import 'onboarding_screen.dart';

/// Schermata di avvio animata: il logo compare con un'onda sonora che
/// si espande, poi si passa alla Home con una dissolvenza.
/// - Si può saltare toccando lo schermo.
/// - Se l'utente ha scelto "Riduci le animazioni" (o il sistema le ha
///   disattivate) il logo appare fermo per meno di un secondo.
/// - Lo screen reader annuncia solo "Blindspot, avvio in corso".
class SplashScreen extends StatefulWidget {
  final AppData data;
  final AccountService account;
  const SplashScreen({super.key, required this.data, required this.account});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2200));

  late final Animation<double> _opacita = CurvedAnimation(
      parent: _c, curve: const Interval(0.0, 0.35, curve: Curves.easeOut));
  late final Animation<double> _scala = Tween<double>(begin: 0.78, end: 1.0)
      .animate(CurvedAnimation(
          parent: _c, curve: const Interval(0.0, 0.45, curve: Curves.easeOutBack)));
  late final Animation<double> _onde = CurvedAnimation(
      parent: _c, curve: const Interval(0.25, 1.0, curve: Curves.easeOut));

  bool _partito = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _avvia());
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _avvia() async {
    if (!mounted) return;
    final ridotto =
        widget.data.reduceMotion || MediaQuery.of(context).disableAnimations;
    if (ridotto) {
      _c.value = 1.0;
      await Future.delayed(const Duration(milliseconds: 800));
    } else {
      await _c.forward();
      await Future.delayed(const Duration(milliseconds: 250));
    }
    _vaiAllaHome();
  }

  void _vaiAllaHome() {
    if (_partito || !mounted) return;
    _partito = true;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 500),
      pageBuilder: (_, __, ___) => widget.data.onboardingFatto
          ? HomeScreen(data: widget.data, account: widget.account)
          : OnboardingScreen(data: widget.data, account: widget.account),
      transitionsBuilder: (_, anim, __, child) =>
          FadeTransition(opacity: anim, child: child),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final t = temaPerId(widget.data.themeId);
    final larghezza = math.min(MediaQuery.of(context).size.width * 0.62, 420.0);

    return Scaffold(
      backgroundColor: t.sfondo,
      body: Semantics(
        label: 'Blindspot. Avvio in corso.',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _vaiAllaHome, // tocca per saltare
          child: ExcludeSemantics(
            child: SizedBox.expand(
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _OndePainter(_onde.value, t.primario),
                    child: Center(
                      child: Opacity(
                        opacity: _opacita.value,
                        child: Transform.scale(
                          scale: _scala.value,
                          // Il logo è bianco: lo coloriamo con il colore del
                          // testo del tema scelto, così è sempre leggibile.
                          child: Image.asset(
                            'assets/images/blindspot_logo.png',
                            width: larghezza,
                            color: t.testo,
                            colorBlendMode: BlendMode.srcIn,
                            filterQuality: FilterQuality.high,
                            // Se l'immagine non si carica, mostra un logo di
                            // ripiego invece di un'icona rotta.
                            errorBuilder: (context, errore, stack) => Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.record_voice_over,
                                    size: larghezza * 0.45, color: t.testo),
                                const SizedBox(height: 16),
                                Text('Blindspot',
                                    style: TextStyle(
                                        fontSize: 48,
                                        fontWeight: FontWeight.w800,
                                        color: t.testo)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tre cerchi che si espandono e svaniscono, come un'onda sonora.
class _OndePainter extends CustomPainter {
  final double progresso;
  final Color colore;
  _OndePainter(this.progresso, this.colore);

  @override
  void paint(Canvas canvas, Size size) {
    final centro = Offset(size.width / 2, size.height / 2 - size.height * 0.03);
    final base = size.shortestSide * 0.22;
    final spazio = size.shortestSide * 0.5;

    for (var i = 0; i < 3; i++) {
      final p = ((progresso - i * 0.18) / 0.64).clamp(0.0, 1.0);
      if (p <= 0.0 || p >= 1.0) continue;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 + (1 - p) * 5
        ..color = colore.withValues(alpha: (1 - p) * 0.55);
      canvas.drawCircle(centro, base + p * spazio, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _OndePainter old) =>
      old.progresso != progresso || old.colore != colore;
}

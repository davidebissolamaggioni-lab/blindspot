import 'package:firebase_core/firebase_core.dart';

/// SEGNAPOSTO.
/// Finché Firebase non è configurato, l'app funziona solo in locale.
/// Il comando `flutterfire configure` SOSTITUISCE questo file con quello vero
/// (stesso nome, stessa classe): non devi modificare nient'altro nel codice.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => throw UnsupportedError(
      'Firebase non è ancora configurato. Vedi SICUREZZA.md.');
}

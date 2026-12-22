import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../firebase_options.dart';
import 'app_data.dart';

/// Account facoltativo: accesso con Google, Meta o email e password, e
/// sincronizzazione dei dati tra dispositivi. Senza account (o se Firebase
/// non è configurato) l'app funziona normalmente in locale.
///
/// Tutti i metodi che possono fallire restituiscono un messaggio di errore
/// in italiano, oppure null se è andato tutto bene.
class AccountService extends ChangeNotifier {
  AccountService(this.data);
  final AppData data;

  bool disponibile = false;
  bool occupato = false;
  DateTime? ultimaSync;
  String? ultimoErroreSync;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _docSub;
  Timer? _debounce;
  bool _applicando = false;
  String? _uidAttivo;

  // ------------------------------------------------------------------
  // Stato
  // ------------------------------------------------------------------

  User? get _utente => disponibile ? FirebaseAuth.instance.currentUser : null;
  bool get connesso => _utente != null;

  String get etichettaUtente =>
      _utente?.email ?? _utente?.displayName ?? 'il tuo account';

  String get metodoId {
    final u = _utente;
    if (u == null || u.providerData.isEmpty) return 'password';
    return u.providerData.first.providerId;
  }

  String get metodo {
    switch (metodoId) {
      case 'google.com':
        return 'Google';
      case 'facebook.com':
        return 'Meta (Facebook)';
      default:
        return 'Email e password';
    }
  }

  bool get richiedeVerifica =>
      _utente != null && metodoId == 'password' && !_utente!.emailVerified;

  DocumentReference<Map<String, dynamic>> _ref(String uid) =>
      FirebaseFirestore.instance.collection('users').doc(uid);

  // ------------------------------------------------------------------
  // Avvio
  // ------------------------------------------------------------------

  Future<void> init() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
            options: DefaultFirebaseOptions.currentPlatform);
      }
      try {
        // I dati veri sono nell'archivio sicuro locale: niente copia in chiaro.
        FirebaseFirestore.instance.settings =
            const Settings(persistenceEnabled: false);
      } catch (_) {}
      disponibile = true;
    } catch (_) {
      disponibile = false;
      notifyListeners();
      return;
    }
    data.addListener(_dopoModificaLocale);
    _authSub = FirebaseAuth.instance
        .authStateChanges()
        .listen(_cambioUtente, onError: (_) {});
    notifyListeners();
  }

  Future<void> _cambioUtente(User? u) async {
    await _docSub?.cancel();
    _docSub = null;
    _debounce?.cancel();
    _uidAttivo = u?.uid;
    notifyListeners();
    if (u != null) await _primaSincronizzazione(u.uid);
  }

  // ------------------------------------------------------------------
  // Sincronizzazione
  // ------------------------------------------------------------------

  Future<void> _primaSincronizzazione(String uid) async {
    occupato = true;
    ultimoErroreSync = null;
    notifyListeners();
    try {
      final snap = await _ref(uid).get();
      if (snap.exists && snap.data() != null) {
        await _applicaRemoto(snap.data()!, unisci: true);
      }
      await _carica();
      _docSub = _ref(uid).snapshots().listen((s) {
        final m = s.data();
        if (!s.exists || m == null) return;
        if (m['scrittoDa'] == data.deviceId) return; // l'ho scritto io
        _applicaRemoto(m, unisci: false);
      }, onError: (_) {});
    } catch (_) {
      ultimoErroreSync = 'Sincronizzazione non riuscita. Riprova più tardi.';
    }
    occupato = false;
    notifyListeners();
  }

  Future<void> _applicaRemoto(Map<String, dynamic> m,
      {required bool unisci}) async {
    _applicando = true;
    try {
      await data.applicaDaCloud(
        impostazioni: m['impostazioni'],
        contatti: m['contatti'],
        flussi: m['flussi'],
        unisci: unisci,
      );
      ultimaSync = DateTime.now();
    } finally {
      _applicando = false;
    }
    notifyListeners();
  }

  void _dopoModificaLocale() {
    if (_applicando || _uidAttivo == null) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 1500), _carica);
  }

  Future<void> _carica() async {
    final uid = _uidAttivo;
    if (uid == null) return;
    try {
      await _ref(uid).set({
        'versione': 1,
        'scrittoDa': data.deviceId,
        'aggiornato': FieldValue.serverTimestamp(),
        'impostazioni': data.impostazioniPerCloud(),
        'contatti': data.syncContatti
            ? [
                for (final e in data.contatti.entries) {'n': e.key, 't': e.value}
              ]
            : <Map<String, String>>[],
        'flussi': [
          for (final e in data.flussi.entries)
            {'nome': e.key, 'passi': e.value}
        ],
      });
      ultimaSync = DateTime.now();
      ultimoErroreSync = null;
    } catch (_) {
      ultimoErroreSync =
          'Non sono riuscito a salvare nel cloud. I dati restano su questo dispositivo.';
    }
    notifyListeners();
  }

  Future<String?> sincronizzaOra() async {
    final uid = _uidAttivo;
    if (uid == null) return 'Non sei connesso.';
    occupato = true;
    notifyListeners();
    try {
      if (_debounce?.isActive ?? false) {
        _debounce!.cancel();
        await _carica();
      }
      final snap = await _ref(uid).get();
      if (snap.exists && snap.data() != null) {
        await _applicaRemoto(snap.data()!, unisci: false);
      }
      ultimoErroreSync = null;
    } catch (_) {
      ultimoErroreSync = 'Sincronizzazione non riuscita. Riprova più tardi.';
    }
    occupato = false;
    notifyListeners();
    return ultimoErroreSync;
  }

  // ------------------------------------------------------------------
  // Accesso
  // ------------------------------------------------------------------

  Future<String?> accediEmail(String email, String password) =>
      _prova(() => FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email, password: password));

  Future<String?> registraEmail(String email, String password) => _prova(() async {
        final cred = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(email: email, password: password);
        try {
          await cred.user?.sendEmailVerification();
        } catch (_) {}
      });

  Future<String?> accediGoogle() => _accediConProvider(GoogleAuthProvider());
  Future<String?> accediMeta() => _accediConProvider(FacebookAuthProvider());

  Future<String?> _accediConProvider(AuthProvider p) => _prova(() async {
        if (kIsWeb) {
          await FirebaseAuth.instance.signInWithPopup(p);
        } else {
          await FirebaseAuth.instance.signInWithProvider(p);
        }
      });

  Future<String?> reimpostaPassword(String email) => _prova(
      () => FirebaseAuth.instance.sendPasswordResetEmail(email: email));

  Future<String?> inviaVerifica() =>
      _prova(() async => await _utente?.sendEmailVerification());

  Future<String?> esci() async {
    try {
      if (_debounce?.isActive ?? false) {
        _debounce!.cancel();
        await _carica(); // salva le ultime modifiche prima di uscire
      }
      await _docSub?.cancel();
      _docSub = null;
      await FirebaseAuth.instance.signOut();
      return null;
    } catch (_) {
      return "Non sono riuscito a disconnettere l'account.";
    }
  }

  /// Elimina i dati nel cloud e l'account. Richiede di confermare l'identità.
  Future<String?> eliminaAccount({String? password}) async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return 'Non sei connesso.';
    try {
      // 1. Conferma dell'identità (richiesta per operazioni delicate)
      final id = metodoId;
      if (id == 'password') {
        if (password == null || password.isEmpty || u.email == null) {
          return 'Serve la password per confermare.';
        }
        await u.reauthenticateWithCredential(
            EmailAuthProvider.credential(email: u.email!, password: password));
      } else {
        final AuthProvider? p = id == 'google.com'
            ? GoogleAuthProvider()
            : id == 'facebook.com'
                ? FacebookAuthProvider()
                : null;
        if (p == null) return 'Metodo di accesso non riconosciuto.';
        if (kIsWeb) {
          await u.reauthenticateWithPopup(p);
        } else {
          await u.reauthenticateWithProvider(p);
        }
      }
      // 2. Dati nel cloud, poi account
      _debounce?.cancel();
      await _docSub?.cancel();
      _docSub = null;
      await _ref(u.uid).delete();
      await u.delete();
      return null;
    } on FirebaseAuthException catch (e) {
      return _messaggio(e);
    } catch (_) {
      return "Non sono riuscito a eliminare l'account. Riprova.";
    }
  }

  // ------------------------------------------------------------------

  Future<String?> _prova(Future<void> Function() op) async {
    try {
      await op();
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return _messaggio(e);
    } catch (_) {
      return 'Questo accesso non è disponibile su questo dispositivo. '
          'Prova con email e password.';
    }
  }

  /// Messaggi volutamente generici: non rivelano se un indirizzo è registrato.
  String _messaggio(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return "L'indirizzo email non è valido.";
      case 'user-disabled':
        return 'Questo account è stato disattivato.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'invalid-login-credentials':
        return 'Email o password non corretti.';
      case 'email-already-in-use':
        return 'Non posso creare l\'account con questi dati. '
            'Prova ad accedere o a reimpostare la password.';
      case 'weak-password':
        return 'La password è troppo debole. Usa almeno 10 caratteri.';
      case 'too-many-requests':
        return 'Troppi tentativi. Aspetta qualche minuto e riprova.';
      case 'network-request-failed':
        return 'Nessuna connessione a Internet.';
      case 'account-exists-with-different-credential':
        return "Esiste già un account con questa email, creato con un altro "
            "metodo di accesso. Accedi con quel metodo.";
      case 'popup-closed-by-user':
      case 'cancelled-popup-request':
      case 'canceled':
      case 'web-context-canceled':
        return 'Accesso annullato.';
      case 'requires-recent-login':
        return 'Per sicurezza, accedi di nuovo e riprova.';
      case 'operation-not-allowed':
        return 'Questo metodo di accesso non è ancora attivo.';
      default:
        return 'Operazione non riuscita. Riprova più tardi.';
    }
  }
}

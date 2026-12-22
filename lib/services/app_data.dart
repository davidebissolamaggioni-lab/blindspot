import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Dati dell'utente salvati sul dispositivo.
/// - Impostazioni: SharedPreferences.
/// - Rubrica e flussi (dati personali): archivio sicuro del sistema
///   (Keychain su Apple, Keystore su Android, DPAPI su Windows...).
/// Tutto ciò che arriva dal cloud viene validato prima di essere usato.
class AppData extends ChangeNotifier {
  AppData._(this._p, this._s);
  final SharedPreferences _p;
  final FlutterSecureStorage _s;

  Map<String, String> _contatti = {};
  Map<String, List<String>> _flussi = {};
  bool _cifrato = true;

  /// False se l'archivio sicuro del sistema non è disponibile.
  bool get archivioCifrato => _cifrato;

  static const int _maxContatti = 500;
  static const int _maxFlussi = 100;
  static final RegExp _reNumero = RegExp(r'^\+?[0-9]{3,20}$');

  static Future<AppData> load() async {
    final d = AppData._(await SharedPreferences.getInstance(),
        FlutterSecureStorage());
    if (!d._p.containsKey('deviceId')) {
      await d._p.setString('deviceId', _casuale());
    }
    await d._caricaDatiSensibili();
    return d;
  }

  static String _casuale() {
    final r = Random.secure();
    return List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0'))
        .join();
  }

  // ---------- Archivio sicuro (con ripiego se non disponibile) ----------

  Future<String?> _leggi(String chiave) async {
    try {
      final v = await _s.read(key: chiave);
      if (v != null) return v;
    } catch (_) {
      _cifrato = false;
    }
    return _p.getString('plain_$chiave');
  }

  Future<void> _scrivi(String chiave, String valore) async {
    try {
      await _s.write(key: chiave, value: valore);
      await _p.remove('plain_$chiave');
      return;
    } catch (_) {
      _cifrato = false;
    }
    await _p.setString('plain_$chiave', valore);
  }

  Future<void> _caricaDatiSensibili() async {
    final c = await _leggi('contatti');
    final f = await _leggi('flussi');
    try {
      if (c != null) _contatti = _validaContatti(jsonDecode(c));
    } catch (_) {}
    try {
      if (f != null) _flussi = _validaFlussi(jsonDecode(f));
    } catch (_) {}

    // Migrazione: le versioni precedenti salvavano in chiaro.
    final vecchioC = _p.getString('contatti');
    final vecchioF = _p.getString('flussi');
    if (vecchioC != null) {
      try {
        if (_contatti.isEmpty) _contatti = _validaContatti(jsonDecode(vecchioC));
      } catch (_) {}
      await _scrivi('contatti', jsonEncode(_contatti));
      await _p.remove('contatti');
    }
    if (vecchioF != null) {
      try {
        if (_flussi.isEmpty) _flussi = _validaFlussi(jsonDecode(vecchioF));
      } catch (_) {}
      await _scrivi('flussi', jsonEncode(_flussi));
      await _p.remove('flussi');
    }
  }

  // ---------- Validazione (dati non fidati) ----------

  static Map<String, String> _validaContatti(dynamic raw) {
    final out = <String, String>{};
    if (raw is Map) {
      for (final e in raw.entries) {
        final n = e.key.toString().trim().toLowerCase();
        final t = e.value.toString().trim();
        if (n.isEmpty || n.length > 60 || !_reNumero.hasMatch(t)) continue;
        out[n] = t;
        if (out.length >= _maxContatti) break;
      }
    }
    return out;
  }

  static Map<String, List<String>> _validaFlussi(dynamic raw) {
    final out = <String, List<String>>{};
    if (raw is Map) {
      for (final e in raw.entries) {
        final n = e.key.toString().trim().toLowerCase();
        if (n.isEmpty || n.length > 60 || e.value is! List) continue;
        final lista = <String>[];
        for (final p in e.value as List) {
          final s = p.toString().trim().toLowerCase();
          if (s.isEmpty || s.length > 200) continue;
          lista.add(s);
          if (lista.length >= 30) break;
        }
        if (lista.isNotEmpty) out[n] = lista;
        if (out.length >= _maxFlussi) break;
      }
    }
    return out;
  }

  // ---------- Impostazioni ----------
  String get deviceId => _p.getString('deviceId') ?? '';
  double get speechRate => _p.getDouble('speechRate') ?? 0.5;
  bool get haptics => _p.getBool('haptics') ?? true;
  bool get voiceFeedback => _p.getBool('voiceFeedback') ?? true;
  String get prefisso => _p.getString('prefisso') ?? '39';
  bool get syncContatti => _p.getBool('syncContatti') ?? false;

  Future<void> setSpeechRate(double v) => _setD('speechRate', v);
  Future<void> setHaptics(bool v) => _setB('haptics', v);
  Future<void> setVoiceFeedback(bool v) => _setB('voiceFeedback', v);
  Future<void> setPrefisso(String v) => _setS('prefisso', v);
  Future<void> setSyncContatti(bool v) => _setB('syncContatti', v);

  // ---------- Aspetto e voce ----------
  double get textScale => _p.getDouble('textScale') ?? 1.0;
  bool get boldText => _p.getBool('boldText') ?? false;
  bool get letterSpacing => _p.getBool('letterSpacing') ?? false;
  bool get reduceMotion => _p.getBool('reduceMotion') ?? false;
  String get themeId => _p.getString('themeId') ?? 'giallo_nero';
  double get pitch => _p.getDouble('pitch') ?? 1.0;
  double get volume => _p.getDouble('volume') ?? 1.0;
  String get voiceName => _p.getString('voiceName') ?? '';
  String get voiceLocale => _p.getString('voiceLocale') ?? '';

  Future<void> setTextScale(double v) => _setD('textScale', v);
  Future<void> setBoldText(bool v) => _setB('boldText', v);
  Future<void> setLetterSpacing(bool v) => _setB('letterSpacing', v);
  Future<void> setReduceMotion(bool v) => _setB('reduceMotion', v);
  Future<void> setThemeId(String v) => _setS('themeId', v);
  Future<void> setPitch(double v) => _setD('pitch', v);
  Future<void> setVolume(double v) => _setD('volume', v);

  Future<void> setVoice(String name, String locale) async {
    await _p.setString('voiceName', name);
    await _p.setString('voiceLocale', locale);
    notifyListeners();
  }

  Future<void> _setD(String k, double v) async {
    await _p.setDouble(k, v);
    notifyListeners();
  }

  Future<void> _setB(String k, bool v) async {
    await _p.setBool(k, v);
    notifyListeners();
  }

  Future<void> _setS(String k, String v) async {
    await _p.setString(k, v);
    notifyListeners();
  }

  // ---------- Guida iniziale e profili rapidi ----------
  bool get onboardingFatto => _p.getBool('onboardingFatto') ?? false;
  Future<void> setOnboardingFatto(bool v) => _setB('onboardingFatto', v);

  static const Map<String, Map<String, Object>> _profili = {
    'screenreader': {
      'voiceFeedback': false, 'textScale': 1.0, 'boldText': false,
      'letterSpacing': false, 'reduceMotion': false, 'themeId': 'giallo_nero',
    },
    'ipovisione': {
      'voiceFeedback': true, 'textScale': 1.5, 'boldText': true,
      'letterSpacing': false, 'reduceMotion': false, 'themeId': 'giallo_nero',
    },
    'daltonismo': {
      'voiceFeedback': true, 'textScale': 1.0, 'boldText': false,
      'letterSpacing': false, 'reduceMotion': false, 'themeId': 'daltonismo',
    },
    'luce': {
      'voiceFeedback': true, 'textScale': 1.25, 'boldText': false,
      'letterSpacing': false, 'reduceMotion': true, 'themeId': 'comfort',
    },
    'standard': {
      'voiceFeedback': true, 'textScale': 1.0, 'boldText': false,
      'letterSpacing': false, 'reduceMotion': false, 'themeId': 'giallo_nero',
    },
  };

  /// Applica insieme voce, colori e dimensione del testo di un profilo.
  Future<void> applicaProfilo(String id) async {
    final p = _profili[id];
    if (p == null) return;
    for (final e in p.entries) {
      final v = e.value;
      if (v is bool) {
        await _p.setBool(e.key, v);
      } else if (v is double) {
        await _p.setDouble(e.key, v);
      } else if (v is String) {
        await _p.setString(e.key, v);
      }
    }
    notifyListeners();
  }

  // ---------- Rubrica ----------
  Map<String, String> get contatti => Map.of(_contatti);

  Future<void> salvaContatto(String nome, String numero) async {
    var n = nome.toLowerCase().trim();
    if (n.length > 60) n = n.substring(0, 60);
    final t = numero.trim();
    if (n.isEmpty || !_reNumero.hasMatch(t)) return;
    if (!_contatti.containsKey(n) && _contatti.length >= _maxContatti) return;
    _contatti[n] = t;
    await _scrivi('contatti', jsonEncode(_contatti));
    notifyListeners();
  }

  Future<void> eliminaContatto(String chiave) async {
    _contatti.remove(chiave);
    await _scrivi('contatti', jsonEncode(_contatti));
    notifyListeners();
  }

  // ---------- Flussi rapidi ----------
  Map<String, List<String>> get flussi =>
      {for (final e in _flussi.entries) e.key: List.of(e.value)};

  Future<void> salvaFlusso(String nome, List<String> passi) async {
    var n = nome.toLowerCase().trim();
    if (n.length > 60) n = n.substring(0, 60);
    final lista = passi
        .map((s) => s.trim().toLowerCase())
        .where((s) => s.isNotEmpty && s.length <= 200)
        .take(30)
        .toList();
    if (n.isEmpty || lista.isEmpty) return;
    if (!_flussi.containsKey(n) && _flussi.length >= _maxFlussi) return;
    _flussi[n] = lista;
    await _scrivi('flussi', jsonEncode(_flussi));
    notifyListeners();
  }

  Future<void> eliminaFlusso(String chiave) async {
    _flussi.remove(chiave);
    await _scrivi('flussi', jsonEncode(_flussi));
    notifyListeners();
  }

  // ---------- Sincronizzazione con l'account ----------

  Map<String, dynamic> impostazioniPerCloud() => {
        'speechRate': speechRate,
        'pitch': pitch,
        'volume': volume,
        'voiceName': voiceName,
        'voiceLocale': voiceLocale,
        'haptics': haptics,
        'voiceFeedback': voiceFeedback,
        'prefisso': prefisso,
        'textScale': textScale,
        'boldText': boldText,
        'letterSpacing': letterSpacing,
        'reduceMotion': reduceMotion,
        'themeId': themeId,
        'syncContatti': syncContatti,
      };

  /// Applica i dati arrivati dal cloud, controllandoli uno per uno.
  /// [unisci] = true: aggiunge ai dati locali; false: il cloud sostituisce.
  Future<void> applicaDaCloud({
    dynamic impostazioni,
    dynamic contatti,
    dynamic flussi,
    required bool unisci,
  }) async {
    if (impostazioni is Map) {
      double? d(String k, double min, double max) {
        final v = impostazioni[k];
        return v is num ? v.toDouble().clamp(min, max).toDouble() : null;
      }

      String? s(String k, int max, [RegExp? re]) {
        final v = impostazioni[k];
        if (v is! String || v.length > max) return null;
        if (re != null && !re.hasMatch(v)) return null;
        return v;
      }

      for (final x in [
        ('speechRate', d('speechRate', 0.3, 0.9)),
        ('pitch', d('pitch', 0.5, 1.5)),
        ('volume', d('volume', 0.3, 1.0)),
        ('textScale', d('textScale', 1.0, 2.0)),
      ]) {
        if (x.$2 != null) await _p.setDouble(x.$1, x.$2!);
      }
      for (final k in [
        'haptics', 'voiceFeedback', 'boldText', 'letterSpacing',
        'reduceMotion', 'syncContatti'
      ]) {
        final v = impostazioni[k];
        if (v is bool) await _p.setBool(k, v);
      }
      final tid = s('themeId', 40, RegExp(r'^[a-z_]+$'));
      if (tid != null) await _p.setString('themeId', tid);
      final pf = s('prefisso', 4, RegExp(r'^[0-9]{1,4}$'));
      if (pf != null) await _p.setString('prefisso', pf);
      final vn = s('voiceName', 120);
      final vl = s('voiceLocale', 20);
      if (vn != null && vl != null) {
        await _p.setString('voiceName', vn);
        await _p.setString('voiceLocale', vl);
      }
    }

    // La rubrica arriva solo se l'utente ha attivato la sincronizzazione.
    final remotoConRubrica =
        impostazioni is Map && impostazioni['syncContatti'] == true;
    if (syncContatti && remotoConRubrica && contatti is List) {
      final grezzi = <String, String>{};
      for (final e in contatti) {
        if (e is Map) grezzi[e['n'].toString()] = e['t'].toString();
      }
      final v = _validaContatti(grezzi);
      _contatti = unisci ? {..._contatti, ...v} : v;
      await _scrivi('contatti', jsonEncode(_contatti));
    }
    if (flussi is List) {
      final grezzi = <String, dynamic>{};
      for (final e in flussi) {
        if (e is Map) grezzi[e['nome'].toString()] = e['passi'];
      }
      final v = _validaFlussi(grezzi);
      _flussi = unisci ? {..._flussi, ...v} : v;
      await _scrivi('flussi', jsonEncode(_flussi));
    }
    notifyListeners();
  }

  /// Cancella tutto ciò che l'app ha salvato su questo dispositivo.
  Future<void> cancellaDatiLocali() async {
    final id = deviceId;
    await _p.clear();
    await _p.setString('deviceId', id);
    try {
      await _s.deleteAll();
    } catch (_) {}
    _contatti = {};
    _flussi = {};
    notifyListeners();
  }
}

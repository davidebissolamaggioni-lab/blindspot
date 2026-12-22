import 'dart:async';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'app_data.dart';

/// Gestisce riconoscimento vocale (STT) e sintesi vocale (TTS).
class VoiceService {
  final AppData data;
  VoiceService(this.data);

  final SpeechToText _stt = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  void Function(String status)? _onStatus;

  bool get isListening => _stt.isListening;

  /// Ultimo errore del riconoscimento vocale (se c'è stato).
  String? ultimoErrore;

  /// Spiegazione in italiano dell'ultimo errore, se vale la pena mostrarla.
  String? get messaggioErrore {
    switch (ultimoErrore) {
      case 'error_permission':
        return "Il microfono non è autorizzato. Consenti l'accesso al "
            'microfono nelle impostazioni del dispositivo o del browser.';
      case 'error_network':
      case 'error_network_timeout':
        return 'Il riconoscimento vocale ha bisogno di Internet su questo '
            'dispositivo. Controlla la connessione.';
      case 'error_audio':
        return 'Non riesco a usare il microfono. Controlla che non lo stia '
            "usando un'altra app.";
      default:
        return null;
    }
  }

  /// Prepara solo la sintesi vocale (non chiede il permesso del microfono).
  Future<void> initTts() async {
    await _tts.setLanguage('it-IT');
    await _tts.awaitSpeakCompletion(true);
  }

  Future<bool> init() async {
    await initTts();
    try {
      return await _stt.initialize(
        onStatus: (s) => _onStatus?.call(s),
        onError: (e) => ultimoErrore = e.errorMsg,
      );
    } catch (_) {
      return false;
    }
  }

  /// Legge un testo ad alta voce. Se l'utente ha disattivato la voce
  /// dell'app, non parla, a meno che [force] sia true (domande di dialogo).
  Future<void> speak(String text, {bool force = false}) async {
    if (!force && !data.voiceFeedback) return;
    await _tts.setSpeechRate(data.speechRate);
    await _tts.setPitch(data.pitch);
    await _tts.setVolume(data.volume);
    if (data.voiceName.isNotEmpty) {
      try {
        await _tts.setVoice(
            {'name': data.voiceName, 'locale': data.voiceLocale});
      } catch (_) {}
    }
    await _tts.stop();
    await _tts.speak(text);
  }

  /// Elenco delle voci italiane installate sul dispositivo.
  Future<List<Map<String, String>>> italianVoices() async {
    try {
      final raw = await _tts.getVoices;
      if (raw is! List) return [];
      final out = <Map<String, String>>[];
      for (final v in raw) {
        if (v is! Map) continue;
        final name = v['name']?.toString() ?? '';
        final locale = (v['locale']?.toString() ?? '').replaceAll('_', '-');
        if (name.isNotEmpty && locale.toLowerCase().startsWith('it')) {
          out.add({'name': name, 'locale': locale});
        }
      }
      out.sort((a, b) => a['name']!.compareTo(b['name']!));
      return out;
    } catch (_) {
      return [];
    }
  }

  Future<void> stopSpeaking() => _tts.stop();

  Future<void> stopListening() => _stt.stop();

  /// Ascolta una sola frase; null se non è stato sentito nulla.
  Future<String?> listenOnce() async {
    ultimoErrore = null;
    final completer = Completer<String?>();
    var ultimo = '';

    _onStatus = (status) {
      if ((status == 'done' || status == 'notListening') &&
          !completer.isCompleted) {
        completer.complete(ultimo.isEmpty ? null : ultimo);
      }
    };

    await _stt.listen(
      onResult: (r) {
        ultimo = r.recognizedWords;
        if (r.finalResult && !completer.isCompleted) {
          completer.complete(ultimo.isEmpty ? null : ultimo);
        }
      },
      localeId: 'it_IT',
      listenFor: const Duration(seconds: 15),
      pauseFor: const Duration(seconds: 3),
      listenOptions: SpeechListenOptions(
        partialResults: false,
        cancelOnError: true,
      ),
    );

    return completer.future.timeout(
      const Duration(seconds: 20),
      onTimeout: () {
        _stt.stop();
        return ultimo.isEmpty ? null : ultimo;
      },
    );
  }
}

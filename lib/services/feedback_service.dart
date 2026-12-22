import 'package:flutter/services.dart';
import 'app_data.dart';

/// Feedback sonoro e aptico distinto per ogni stato.
/// Le vibrazioni si possono disattivare dalle impostazioni.
class FeedbackService {
  final AppData data;
  FeedbackService(this.data);

  Future<void> listening() async {
    if (data.haptics) await HapticFeedback.mediumImpact();
    await SystemSound.play(SystemSoundType.click);
  }

  Future<void> processing() async {
    if (data.haptics) await HapticFeedback.selectionClick();
  }

  Future<void> success() async {
    if (!data.haptics) return;
    await HapticFeedback.lightImpact();
    await Future.delayed(const Duration(milliseconds: 120));
    await HapticFeedback.lightImpact();
  }

  Future<void> error() async {
    if (!data.haptics) return;
    for (var i = 0; i < 3; i++) {
      await HapticFeedback.heavyImpact();
      await Future.delayed(const Duration(milliseconds: 150));
    }
  }
}

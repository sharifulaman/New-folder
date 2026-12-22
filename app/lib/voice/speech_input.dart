import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// The phone's own speech recognition. Sound is not saved by Takzo.
/// Screens use this small interface, so tests can swap in a fake.
abstract class SpeechInput {
  /// Starts listening. [onText] gets the words so far; [done] is true for the final result.
  /// Returns false when it could not start (no permission, no recogniser).
  Future<bool> start({
    required bool bangla,
    required void Function(String text, bool done) onText,
    required void Function(double level) onLevel,
    required void Function(String message) onError,
  });

  Future<void> stop();
  Future<void> cancel();
}

class DeviceSpeech implements SpeechInput {
  final _stt = SpeechToText();

  @override
  Future<bool> start({
    required bool bangla,
    required void Function(String text, bool done) onText,
    required void Function(double level) onLevel,
    required void Function(String message) onError,
  }) async {
    final ok = await _stt.initialize(onError: (e) => onError(e.errorMsg));
    if (!ok) return false;
    final lang = bangla ? 'bn' : 'en';
    final preferred = bangla ? 'BD' : 'US';
    final locales = await _stt.locales();
    final mine = locales.where((l) => l.localeId.toLowerCase().startsWith(lang)).toList();
    if (mine.isEmpty && bangla) {
      onError('no_bangla');
      return false;
    }
    final id = mine.isEmpty
        ? null
        : mine.firstWhere((l) => l.localeId.toUpperCase().contains(preferred), orElse: () => mine.first).localeId;
    await _stt.listen(
      localeId: id,
      onResult: (r) => onText(r.recognizedWords, r.finalResult),
      onSoundLevelChange: (l) => onLevel(((l + 2) / 12).clamp(0.0, 1.0)),
      listenOptions: SpeechListenOptions(partialResults: true, cancelOnError: true, listenMode: ListenMode.dictation),
    );
    return true;
  }

  @override
  Future<void> stop() => _stt.stop();

  @override
  Future<void> cancel() => _stt.cancel();
}

final speechInputProvider = Provider<SpeechInput>((ref) => DeviceSpeech());

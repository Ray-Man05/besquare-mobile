import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absence/voice/speech_errors.dart';

void main() {
  test('silence and transient errors retry automatically', () {
    for (final code in [
      'error_no_match',
      'error_speech_timeout',
      'error_busy',
      'error_audio_error',
      'error_network',
      'error_network_timeout',
      'error_server',
      'error_server_disconnected',
      'error_too_many_requests',
    ]) {
      expect(
        classifySpeechError(code),
        SpeechErrorAction.retry,
        reason: code,
      );
    }
  });

  test('unsupported locale retries with the system locale', () {
    expect(
      classifySpeechError('error_language_not_supported'),
      SpeechErrorAction.retrySystemLocale,
    );
    expect(
      classifySpeechError('error_language_unavailable'),
      SpeechErrorAction.retrySystemLocale,
    );
  });

  test('permission and unknown errors stop and ask the user', () {
    expect(
      classifySpeechError('error_permission'),
      SpeechErrorAction.stop,
    );
    expect(classifySpeechError('error_client'), SpeechErrorAction.stop);
    expect(classifySpeechError('error_something_new'), SpeechErrorAction.stop);
  });
}

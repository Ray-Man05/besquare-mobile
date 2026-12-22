/// Classification of `speech_to_text` error codes for the voice roll-call sheet.
///
/// Android reports every recognizer error with `permanent: true`, including
/// silence (`error_no_match`, `error_speech_timeout`), so we must classify the
/// code ourselves instead of trusting the flag.
library;

enum SpeechErrorAction {
  /// Silence or transient audio/network hiccup: restart listening quietly.
  retry,

  /// French locale unavailable: retry once with the system locale.
  retrySystemLocale,

  /// Permission or unknown failure: stop and show a message + Retry button.
  stop,
}

SpeechErrorAction classifySpeechError(String code) {
  switch (code) {
    case 'error_no_match':
    case 'error_speech_timeout':
    case 'error_busy':
    case 'error_audio_error':
    case 'error_network':
    case 'error_network_timeout':
    case 'error_server':
    case 'error_server_disconnected':
    case 'error_too_many_requests':
      return SpeechErrorAction.retry;
    case 'error_language_not_supported':
    case 'error_language_unavailable':
      return SpeechErrorAction.retrySystemLocale;
    case 'error_permission':
    case 'error_client':
    default:
      return SpeechErrorAction.stop;
  }
}

// The separately provisioned runtime can still advertise its optional speech
// bundle. Hide only its known identifiers, never unrelated audio or TTS plugins.
const _recognitionIds = {
  'voice-input',
  'ui-voice-input',
  'voice-input-bundle',
  'client-ui-voice-input',
  'speech-to-text',
  'speech-to-text-sensevoice',
  'speech-to-text-deepseek',
  'api-speech-to-text',
  'dsh-voice-scribe',
};

final _enginePrefix = RegExp(r'^@deepseek-ai/dsh-(?:experimental-)?');

bool isRecognitionPlugin(String id) {
  final name = id.startsWith('include:') ? id.substring('include:'.length) : id;
  final module = name.replaceFirst(_enginePrefix, '');
  return _recognitionIds.contains(module.split('/').first);
}

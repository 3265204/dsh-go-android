import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import '../settings/assistant_voice_model.dart';
import '../settings/sensevoice_files.dart';

/// Decode one foreground recording locally, never passing audio to the conversation or a remote host.
Future<String?> transcribeAssistant(Uint8List pcm) async {
  if (pcm.isEmpty || pcm.length.isOdd || pcm.length > 30 * 16000 * 2) return null;
  try {
    final dir = await assistantVoiceDirectory();
    final ready = File('${dir.path}/ready');
    if (!await ready.exists()) return null;
    for (final asset in senseVoiceFiles) {
      if (await File('${dir.path}/${asset.name}').length() != asset.size) return null;
    }
    final text = await Isolate.run(() => decodeSenseVoice(dir.path, pcm));
    return text.isNotEmpty && await ready.exists() ? text : null;
  } catch (_) {
    return null;
  } finally {
    pcm.fillRange(0, pcm.length, 0);
  }
}

/// Match DSH's SenseVoiceSmall INT8 configuration. Release the model as soon as the take ends.
String decodeSenseVoice(String path, Uint8List pcm) {
  final input = ByteData.sublistView(pcm);
  final samples = Float32List(pcm.length ~/ 2);
  for (var i = 0; i < samples.length; i++) {
    samples[i] = input.getInt16(i * 2, Endian.little) / 32768.0;
  }
  sherpa.initBindings();
  final recognizer = sherpa.OfflineRecognizer(
    sherpa.OfflineRecognizerConfig(
      model: sherpa.OfflineModelConfig(
        senseVoice: sherpa.OfflineSenseVoiceModelConfig(
          model: '$path/model.int8.onnx',
          language: 'auto',
          useInverseTextNormalization: true,
        ),
        tokens: '$path/tokens.txt',
        numThreads: 2,
        debug: false,
      ),
    ),
  );
  try {
    final stream = recognizer.createStream();
    try {
      stream.acceptWaveform(samples: samples, sampleRate: 16000);
      recognizer.decode(stream);
      return recognizer.getResult(stream).text.trim();
    } finally {
      stream.free();
    }
  } finally {
    recognizer.free();
  }
}

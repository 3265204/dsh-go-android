// DSH 0.4.0-rc.2, dsh-experimental-speech-to-text-sensevoice/runtime/assets.json.
const _path =
    'csukuangfj/sherpa-onnx-sense-voice-zh-en-ja-ko-yue-2024-07-17/resolve/2365baeacb507f821a0c8120fcee3d484dba7a07';

/// Verify the same pinned files for both of DSH's download sources before enabling dictation.
const senseVoiceFiles = [
  (
    name: 'model.int8.onnx',
    size: 239233841,
    sha256: 'c71f0ce00bec95b07744e116345e33d8cbbe08cef896382cf907bf4b51a2cd51',
    urls: ['https://huggingface.co/$_path/model.int8.onnx', 'https://hf-mirror.com/$_path/model.int8.onnx'],
  ),
  (
    name: 'tokens.txt',
    size: 315894,
    sha256: 'f449eb28dc567533d7fa59be34e2abca8784f771850c78a47fb731a31429a1dc',
    urls: ['https://huggingface.co/$_path/tokens.txt', 'https://hf-mirror.com/$_path/tokens.txt'],
  ),
];

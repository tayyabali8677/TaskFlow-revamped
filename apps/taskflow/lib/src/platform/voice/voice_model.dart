/// The speech model voice input downloads on request (ST-12, P15-T10,
/// decision D-13). Pure Dart: what the files are, how big, what their
/// checksums are and where they come from.
///
/// One model ships in the catalogue: the 20 MB streaming Zipformer for
/// English from the sherpa-onnx project (Apache-2.0), int8 files only, about
/// 44 MB in all. Every file is pinned to one upstream commit and its SHA-256,
/// so a changed or damaged file is refused, never used. The files are read
/// from Hugging Face, and from its public mirror when the first host cannot
/// be reached (the mirror is reachable from China).
library;

final class VoiceModelFile {
  const VoiceModelFile(this.name, this.sha256, this.bytes);

  final String name;

  /// Lower-case hex.
  final String sha256;
  final int bytes;
}

final class VoiceModelSpec {
  const VoiceModelSpec({
    required this.id,
    required this.language,
    required this.files,
    required this.sources,
    required this.encoder,
    required this.decoder,
    required this.joiner,
    required this.tokens,
  });

  /// Stable; also the folder name on the device.
  final String id;

  /// BCP 47 code of the language it understands.
  final String language;
  final List<VoiceModelFile> files;

  /// Base addresses tried in order; a file's address is `<base>/<name>`.
  final List<Uri> sources;

  /// Which file plays which part for the recogniser.
  final String encoder;
  final String decoder;
  final String joiner;
  final String tokens;

  int get totalBytes => files.fold(0, (sum, f) => sum + f.bytes);

  Uri urlOf(Uri base, VoiceModelFile file) =>
      base.replace(path: '${base.path}/${file.name}');
}

const String _commit = 'd42f2d9f7ca24806fb667456a18a9f1b60f70d16';
const String _repo =
    'csukuangfj/sherpa-onnx-streaming-zipformer-en-20M-2023-02-17';

/// The English streaming model. Sizes and checksums were read from the
/// pinned commit and checked by downloading each file (2026-11-16).
final VoiceModelSpec englishStreamingModel = VoiceModelSpec(
  id: 'zipformer-en-20m-int8',
  language: 'en',
  encoder: 'encoder-epoch-99-avg-1.int8.onnx',
  decoder: 'decoder-epoch-99-avg-1.int8.onnx',
  joiner: 'joiner-epoch-99-avg-1.int8.onnx',
  tokens: 'tokens.txt',
  files: const [
    VoiceModelFile(
      'encoder-epoch-99-avg-1.int8.onnx',
      '3810755ce7c3ab26b42a8bcf39d191308fa27fb0f53358823ba46141d03b7eb3',
      42845182,
    ),
    VoiceModelFile(
      'decoder-epoch-99-avg-1.int8.onnx',
      '21e2a2acd961b3ac72f55be2f10f1a285e1b0b0ba010d7c0b6eab141411b163c',
      539499,
    ),
    VoiceModelFile(
      'joiner-epoch-99-avg-1.int8.onnx',
      'e085d73b593cf9b0707f370dbd656d58327d3fe36d80d849202ef81df02cb01e',
      259572,
    ),
    VoiceModelFile(
      'tokens.txt',
      '49e3c2646595fd907228b3c6787069658f67b17377c60aeb8619c4551b2316fb',
      5048,
    ),
  ],
  sources: [
    Uri.parse('https://huggingface.co/$_repo/resolve/$_commit'),
    Uri.parse('https://hf-mirror.com/$_repo/resolve/$_commit'),
  ],
);

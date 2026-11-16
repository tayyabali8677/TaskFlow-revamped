/// The speech model voice input downloads on request (ST-12, P15-T10,
/// decision D-13). Pure Dart: what the files are, how big, what their
/// checksums are and where they come from.
///
/// The catalogue holds one streaming model per language that the sherpa-onnx
/// project (Apache-2.0) has one for: English (the 20 MB Zipformer, int8
/// files only, about 44 MB in all), and since P16-K7 Chinese, Spanish and
/// Arabic. Urdu has none. Every file is pinned to one upstream commit and its SHA-256,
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

  /// The host the consent dialog names (the first source's).
  String get host => sources.first.host;

  /// The fallback host (the mirror), or null.
  String? get mirrorHost => sources.length > 1 ? sources[1].host : null;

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

// ── Other languages (P16-K7) ─────────────────────────────────────────────
//
// Streaming transducer models of the sherpa-onnx project for the app's other
// languages, as listed on Hugging Face on 2026-11-16. Every size and SHA-256
// below was checked by downloading the file from both hosts at the pinned
// commit. Urdu has no streaming model from sherpa-onnx (see
// [voiceLanguagesWithoutModel]).

List<Uri> _hosts(String repo, String commit) => [
      Uri.parse('https://huggingface.co/$repo/resolve/$commit'),
      Uri.parse('https://hf-mirror.com/$repo/resolve/$commit'),
    ];

/// Chinese (Mandarin): the 14M streaming Zipformer, int8, about 25 MB.
final VoiceModelSpec chineseStreamingModel = VoiceModelSpec(
  id: 'zipformer-zh-14m-int8',
  language: 'zh',
  encoder: 'encoder-epoch-99-avg-1.int8.onnx',
  decoder: 'decoder-epoch-99-avg-1.int8.onnx',
  joiner: 'joiner-epoch-99-avg-1.int8.onnx',
  tokens: 'tokens.txt',
  files: const [
    VoiceModelFile(
      'encoder-epoch-99-avg-1.int8.onnx',
      '1c556ea57cec304e55ec4b72e52c1cc098bb01476ed7d90f3de939fe126487b1',
      21621684,
    ),
    VoiceModelFile(
      'decoder-epoch-99-avg-1.int8.onnx',
      '22f123bb8cba9b38974b3df18a3f45e7081f4985ebb2e075d9f21f618c468bbf',
      1888682,
    ),
    VoiceModelFile(
      'joiner-epoch-99-avg-1.int8.onnx',
      'a7cf9d82757bdcf786059454495a9ca95e4bd7347f72473fc08d794475c36169',
      1795562,
    ),
    VoiceModelFile(
      'tokens.txt',
      '8b294db9045d6e5f94647f4c1eec1af4da143a75053c399611444b378ff966ac',
      48697,
    ),
  ],
  sources: _hosts(
    'csukuangfj/sherpa-onnx-streaming-zipformer-zh-14M-2023-02-23',
    '204ad334e2e683fd295359930cc16fc0432a23ac',
  ),
);

/// Spanish: the Kroko streaming Zipformer (published in fp32 only), about
/// 156 MB.
final VoiceModelSpec spanishStreamingModel = VoiceModelSpec(
  id: 'zipformer-es-kroko-2025-08-06',
  language: 'es',
  encoder: 'encoder.onnx',
  decoder: 'decoder.onnx',
  joiner: 'joiner.onnx',
  tokens: 'tokens.txt',
  files: const [
    VoiceModelFile(
      'encoder.onnx',
      '2d9f5ef87d1a5257f8a6687e21501c56f3aa2fcbfcfab9364dcc4ce4e06ae81b',
      154878102,
    ),
    VoiceModelFile(
      'decoder.onnx',
      'd4ce176b94b25f7acc88717bc3f704fcf5d6e131aaac2e0cabab3885541181ee',
      617488,
    ),
    VoiceModelFile(
      'joiner.onnx',
      'dae35df88d676e320fcdb99217328e66dcf722bf11b0f2459e14ddb5b982ded5',
      336817,
    ),
    VoiceModelFile(
      'tokens.txt',
      '1be5e0a58e05d06d327df4c6b7b5e4f8aba01da6981eb016fcaceafc6a56680f',
      6385,
    ),
  ],
  sources: _hosts(
    'csukuangfj/sherpa-onnx-streaming-zipformer-es-kroko-2025-08-06',
    '20cf7a4921613397841d31168796cade5b866585',
  ),
);

/// Arabic: the only streaming model with Arabic is a multilingual one
/// (Arabic, English, Indonesian, Japanese, Russian, Thai, Vietnamese,
/// Chinese), int8 encoder and joiner, about 339 MB.
final VoiceModelSpec arabicStreamingModel = VoiceModelSpec(
  id: 'zipformer-ar-en-id-ja-ru-th-vi-zh-2025-02-10',
  language: 'ar',
  encoder: 'encoder-epoch-75-avg-11-chunk-16-left-128.int8.onnx',
  decoder: 'decoder-epoch-75-avg-11-chunk-16-left-128.onnx',
  joiner: 'joiner-epoch-75-avg-11-chunk-16-left-128.int8.onnx',
  tokens: 'tokens.txt',
  files: const [
    VoiceModelFile(
      'encoder-epoch-75-avg-11-chunk-16-left-128.int8.onnx',
      'f9001ed7a9e46d0294438c1a30cd7c72d1cc4bdd4e7880edbcda36f67081e32e',
      296583597,
    ),
    VoiceModelFile(
      'decoder-epoch-75-avg-11-chunk-16-left-128.onnx',
      '7ebc63f34b21c8efb4a41a5a2eee7fe1448829ce0230ecc5369e67fc14d90d48',
      33837085,
    ),
    VoiceModelFile(
      'joiner-epoch-75-avg-11-chunk-16-left-128.int8.onnx',
      'db88e3172323551abaa99b91b18fb422a27ea4a834fd0db10389f9478816f917',
      8257421,
    ),
    VoiceModelFile(
      'tokens.txt',
      '784f24950f6bcce1b0021035632dd60fd4617ecd8ca0581ab57d7b39d77ba5ab',
      195244,
    ),
  ],
  sources: _hosts(
    'csukuangfj/sherpa-onnx-streaming-zipformer-ar_en_id_ja_ru_th_vi_zh-2025-02-10',
    'c6726c1147387ad2a11148b33973135d92a55e6c',
  ),
);

/// Every model voice input can download, in the app's language order.
final List<VoiceModelSpec> voiceModelCatalogue = [
  englishStreamingModel,
  chineseStreamingModel,
  arabicStreamingModel,
  spanishStreamingModel,
];

/// App languages for which sherpa-onnx publishes no streaming model. Urdu:
/// none from the project (a community model a few weeks old exists on
/// Hugging Face under CC BY 4.0; it was not adopted without a review).
const Set<String> voiceLanguagesWithoutModel = {'ur'};

/// The model of [id], or null.
VoiceModelSpec? voiceModelById(String? id) {
  for (final m in voiceModelCatalogue) {
    if (m.id == id) return m;
  }
  return null;
}

/// The model for a language code (`zh`, `zh-Hans` and `zh_CN` all give the
/// Chinese one), or null when there is none.
VoiceModelSpec? voiceModelForLanguage(String code) {
  final lang = code.split(RegExp('[-_]')).first.toLowerCase();
  for (final m in voiceModelCatalogue) {
    if (m.language == lang) return m;
  }
  return null;
}

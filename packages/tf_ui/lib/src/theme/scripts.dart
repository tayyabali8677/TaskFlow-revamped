/// Script support for the typography (P9-T02, decisions D-01 and D-14).
///
/// Inter and Tinos have no Arabic, Urdu or CJK glyphs. Three rules:
///
/// * **Arabic and Urdu** use Noto Naskh Arabic, bundled in this package
///   (D-14: Naskh for both; Nastaliq stays optional). It is the primary
///   family while the UI is in Arabic or Urdu, and the per-character fallback
///   in every other locale, so an Arabic task title in an English UI still
///   draws.
/// * **CJK** is never bundled (size). The text styles name the system fonts
///   in [TfScripts.cjkFallback], and Flutter falls back to the platform's own
///   when none matches (Microsoft YaHei on Windows, Noto Sans CJK on Android).
/// * **Line height** is locale-specific: Naskh's marks and tall CJK ideographs
///   need more room than the Latin scale of TOKENS section 7 (see
///   [TfScripts.lineHeight]).
library;

import 'dart:ui' show Locale;

/// The writing systems the type scale treats differently.
enum TfScript { latin, arabic, urdu, cjk }

abstract final class TfScripts {
  /// Family name declared in `pubspec.yaml`.
  static const String naskh = 'NotoNaskhArabic';

  /// System families for Chinese, in the order a platform is likely to have
  /// them. Not bundled: a family that is absent is skipped, and Flutter then
  /// uses the platform's own CJK fallback.
  static const List<String> cjkFallback = [
    'Microsoft YaHei', // Windows
    'Noto Sans SC', // Android, Linux
    'Noto Sans CJK SC',
    'Source Han Sans SC',
    'PingFang SC', // Apple, for completeness
  ];

  /// The script a UI in [locale] is mostly drawn in.
  static TfScript of(Locale? locale) => switch (locale?.languageCode) {
        'ar' => TfScript.arabic,
        'ur' => TfScript.urdu,
        'zh' || 'ja' || 'ko' => TfScript.cjk,
        _ => TfScript.latin,
      };

  /// Whether text in [script] is drawn right to left.
  static bool isRtl(TfScript script) =>
      script == TfScript.arabic || script == TfScript.urdu;

  /// The line-height rule of a script: the Latin value of TOKENS section 7 is
  /// multiplied by [TfLineHeight.scale], then raised to [TfLineHeight.floor]
  /// if that is still too tight to hold the script's marks.
  ///
  /// These are starting values chosen from the fonts' vertical metrics and
  /// common practice (Naskh body text is usually set at 1.5 to 1.8; Urdu
  /// Naskh stacks more marks than Arabic; Han text at about 1.5). They are
  /// pinned by tests so a change is deliberate, and still need an on-device
  /// look for clipping (OWNER-CHECKLIST, P9-T02).
  static TfLineHeight lineHeight(TfScript script) => switch (script) {
        TfScript.latin => const TfLineHeight(1, 0),
        TfScript.arabic => const TfLineHeight(1.2, 1.45),
        TfScript.urdu => const TfLineHeight(1.3, 1.6),
        TfScript.cjk => const TfLineHeight(1.1, 1.3),
      };

  /// [latinHeight] adjusted for [script].
  static double adjustHeight(double latinHeight, TfScript script) {
    final rule = lineHeight(script);
    final scaled = latinHeight * rule.scale;
    return scaled < rule.floor ? rule.floor : scaled;
  }
}

/// How a script changes the Latin line height.
final class TfLineHeight {
  const TfLineHeight(this.scale, this.floor);

  final double scale;
  final double floor;
}

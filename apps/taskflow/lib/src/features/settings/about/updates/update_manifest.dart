/// The update check's data (S-96, P15-T09): the `version.json` a release
/// publishes, how it is read, and how a version is compared. Pure Dart.
///
/// The file is small and strict on purpose: anything that does not look like
/// a release (a wrong type, a missing version, an address that is not https,
/// a checksum that is not 64 hex digits) is "bad data", never a guess.
///
/// ```json
/// {
///   "version": "0.2.0",
///   "build": 120,
///   "published": "2026-11-20",
///   "notes": {"en": "What changed", "ur": "..."},
///   "page": "https://github.com/.../releases/tag/v0.2.0",
///   "android": {"url": "https://.../taskflow-arm64-v8a.apk",
///               "sha256": "<64 hex>", "size": 31457280},
///   "windows": {"url": "https://.../TaskFlow.msix", "sha256": "<64 hex>"}
/// }
/// ```
library;

import 'dart:convert';

/// A dotted version and a build number, compared as numbers.
final class AppVersion implements Comparable<AppVersion> {
  const AppVersion(this.parts, this.build);

  /// `1.2.3` and a build number; null when [version] is not dotted numbers.
  static AppVersion? tryParse(String version, int build) {
    final core = version.trim().split('+').first.split('-').first;
    if (core.isEmpty) return null;
    final parts = <int>[];
    for (final p in core.split('.')) {
      final n = int.tryParse(p);
      if (n == null || n < 0) return null;
      parts.add(n);
    }
    if (parts.isEmpty || parts.length > 4) return null;
    return AppVersion(parts, build);
  }

  final List<int> parts;
  final int build;

  String get version => parts.join('.');

  @override
  int compareTo(AppVersion other) {
    final n =
        parts.length > other.parts.length ? parts.length : other.parts.length;
    for (var i = 0; i < n; i++) {
      final a = i < parts.length ? parts[i] : 0;
      final b = i < other.parts.length ? other.parts[i] : 0;
      if (a != b) return a.compareTo(b);
    }
    return build.compareTo(other.build);
  }

  bool isNewerThan(AppVersion other) => compareTo(other) > 0;

  @override
  bool operator ==(Object other) =>
      other is AppVersion && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(version, build);

  @override
  String toString() => '$version+$build';
}

/// One platform's download.
final class UpdateAsset {
  const UpdateAsset({required this.url, required this.sha256, this.size});

  final Uri url;

  /// Lower-case hex, 64 digits.
  final String sha256;

  /// Bytes, when the release says.
  final int? size;
}

/// A release as `version.json` describes it.
final class UpdateManifest {
  const UpdateManifest({
    required this.version,
    required this.notes,
    required this.assets,
    this.published,
    this.page,
  });

  final AppVersion version;

  /// Release notes by language code; `en` is the fallback.
  final Map<String, String> notes;

  /// Downloads by platform key (`android`, `windows`).
  final Map<String, UpdateAsset> assets;
  final String? published;

  /// The release page, for people who prefer to read it there.
  final Uri? page;

  /// The notes in [language], else English, else any; null when none.
  String? notesFor(String language) {
    final exact = notes[language];
    if (exact != null && exact.trim().isNotEmpty) return exact;
    final en = notes['en'];
    if (en != null && en.trim().isNotEmpty) return en;
    for (final v in notes.values) {
      if (v.trim().isNotEmpty) return v;
    }
    return null;
  }

  /// Reads [text]. Throws [FormatException] for anything that is not a
  /// release file.
  static UpdateManifest parse(String text) {
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      throw const FormatException('not JSON');
    }
    if (json is! Map<String, Object?>) {
      throw const FormatException('not an object');
    }
    final v = json['version'];
    final b = json['build'] ?? 0;
    if (v is! String || b is! int) {
      throw const FormatException('version or build missing');
    }
    final version = AppVersion.tryParse(v, b);
    if (version == null) throw const FormatException('bad version');

    final notes = <String, String>{};
    final n = json['notes'];
    if (n is String) {
      notes['en'] = n;
    } else if (n is Map) {
      n.forEach((k, value) {
        if (k is String && value is String) notes[k] = value;
      });
    } else if (n != null) {
      throw const FormatException('bad notes');
    }

    final assets = <String, UpdateAsset>{};
    for (final key in const ['android', 'windows']) {
      final a = json[key];
      if (a == null) continue;
      if (a is! Map) throw FormatException('bad $key');
      final url = _https(a['url']);
      final sha = a['sha256'];
      final size = a['size'];
      if (url == null ||
          sha is! String ||
          !RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(sha) ||
          (size != null && (size is! int || size <= 0))) {
        throw FormatException('bad $key');
      }
      assets[key] = UpdateAsset(
        url: url,
        sha256: sha.toLowerCase(),
        size: size as int?,
      );
    }
    final page = json['page'];
    final published = json['published'];
    return UpdateManifest(
      version: version,
      notes: notes,
      assets: assets,
      page: page == null ? null : _https(page),
      published: published is String ? published : null,
    );
  }

  static Uri? _https(Object? value) {
    if (value is! String) return null;
    final uri = Uri.tryParse(value);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;
    return uri;
  }
}

/// What a check found.
sealed class UpdateResult {
  const UpdateResult();
}

/// The installed version is the newest (or newer than the release).
final class UpdateUpToDate extends UpdateResult {
  const UpdateUpToDate(this.installed);
  final AppVersion installed;
}

/// A newer release exists. [asset] is this platform's download, null when
/// the release has none for it.
final class UpdateAvailable extends UpdateResult {
  const UpdateAvailable(this.manifest, this.asset);
  final UpdateManifest manifest;
  final UpdateAsset? asset;
}

/// The server could not be reached (no connection, a timeout).
final class UpdateOffline extends UpdateResult {
  const UpdateOffline();
}

/// The server answered, but not with a release file.
final class UpdateBadData extends UpdateResult {
  const UpdateBadData();
}

/// The server answered with an error status.
final class UpdateServerError extends UpdateResult {
  const UpdateServerError(this.status);
  final int status;
}

/// The installed version could not be read, so nothing can be compared.
final class UpdateNoInstalledVersion extends UpdateResult {
  const UpdateNoInstalledVersion();
}

/// Compares a fetched [body] with the [installed] version for [platform].
UpdateResult decideUpdate({
  required String body,
  required AppVersion installed,
  required String platform,
}) {
  final UpdateManifest manifest;
  try {
    manifest = UpdateManifest.parse(body);
  } on FormatException {
    return const UpdateBadData();
  }
  if (!manifest.version.isNewerThan(installed)) {
    return UpdateUpToDate(installed);
  }
  return UpdateAvailable(manifest, manifest.assets[platform]);
}

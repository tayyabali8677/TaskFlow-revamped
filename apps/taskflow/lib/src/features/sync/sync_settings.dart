/// What this install remembers about sync: how it is set up and the pairing
/// code. Stored per install in `device_preferences`, which is excluded from
/// backups and never replicates (a pairing code must not travel in a backup
/// or in sync itself).
///
/// Sync is "not set up" until a transport and a pairing code are stored; the
/// whole sync machinery stays asleep until then.
library;

import 'dart:convert';

import 'package:tf_data/tf_data.dart';
import 'package:tf_sync/lan_discovery.dart' show ManualPeer;
import 'package:tf_sync/tf_sync.dart';

/// How this device reaches the others.
enum SyncTransportKind {
  /// A folder that a tool such as Syncthing keeps identical on several PCs.
  folder,

  /// The local network: each device serves its data to paired devices.
  lan,
}

/// The stored set-up.
final class SyncSettings {
  const SyncSettings({
    this.transport,
    this.folderPath,
    this.secretCode,
    this.deviceName = '',
    this.manualPeers = const [],
  });

  static const SyncSettings none = SyncSettings();

  final SyncTransportKind? transport;
  final String? folderPath;

  /// The pairing code text, or null when not set up.
  final String? secretCode;

  /// The name other devices see; empty means "use the default".
  final String deviceName;

  /// `host:port` addresses typed in for networks where discovery is blocked.
  final List<String> manualPeers;

  /// Whether sync should run at all.
  bool get isSetUp {
    if (secretCode == null || transport == null) return false;
    if (PairingSecretParser.tryParse(secretCode!) == null) return false;
    return transport == SyncTransportKind.lan ||
        (folderPath != null && folderPath!.isNotEmpty);
  }

  SyncSettings copyWith({
    SyncTransportKind? transport,
    String? folderPath,
    String? secretCode,
    String? deviceName,
    List<String>? manualPeers,
  }) =>
      SyncSettings(
        transport: transport ?? this.transport,
        folderPath: folderPath ?? this.folderPath,
        secretCode: secretCode ?? this.secretCode,
        deviceName: deviceName ?? this.deviceName,
        manualPeers: manualPeers ?? this.manualPeers,
      );

  /// What decides whether the running sync must be rebuilt. A rename or a new
  /// manual peer also rebuilds it (the name is published, the peer is dialled).
  @override
  bool operator ==(Object other) =>
      other is SyncSettings &&
      other.transport == transport &&
      other.folderPath == folderPath &&
      other.secretCode == secretCode &&
      other.deviceName == deviceName &&
      _sameList(other.manualPeers, manualPeers);

  @override
  int get hashCode => Object.hash(
        transport,
        folderPath,
        secretCode,
        deviceName,
        Object.hashAll(manualPeers),
      );

  static bool _sameList(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// Parsing without throwing, for settings read back from disk.
abstract final class PairingSecretParser {
  static PairingSecret? tryParse(String code) {
    try {
      return PairingSecret.parse(code);
    } on FormatException {
      return null;
    }
  }
}

/// Typed-in `host:port` addresses.
abstract final class ManualPeerAddress {
  /// The canonical `host:port` text of [text]. Throws [FormatException].
  static String parse(String text) {
    final p = ManualPeer.parse(text);
    return '${p.host}:${p.port}';
  }
}

/// One daily comparison of this device's data fingerprint with its peers'.
final class DigestCheck {
  const DigestCheck({
    required this.atMs,
    required this.matched,
    required this.differing,
  });

  final int atMs;

  /// Peers whose last published fingerprint equals ours.
  final int matched;

  /// Peers whose fingerprint differs (or whose publication is older than our
  /// last change; the runbook says how to read this).
  final int differing;

  int get total => matched + differing;

  Map<String, Object?> toJson() =>
      {'at': atMs, 'matched': matched, 'differing': differing};

  static DigestCheck? fromJson(Object? j) {
    if (j is! Map<String, Object?>) return null;
    final at = j['at'];
    final m = j['matched'];
    final d = j['differing'];
    if (at is! int || m is! int || d is! int) return null;
    return DigestCheck(atMs: at, matched: m, differing: d);
  }
}

/// Reads and writes [SyncSettings] and the small sync bookkeeping that is
/// per install.
final class SyncSettingsStore {
  SyncSettingsStore(this._prefs);

  final PreferenceStore _prefs;

  static const String _transport = 'sync.transport';
  static const String _folder = 'sync.folder';
  static const String _secret = 'sync.secret';
  static const String _name = 'sync.name';
  static const String _peers = 'sync.manual_peers';
  static const String _lastOk = 'sync.last_ok_ms';
  static const String _digestLog = 'sync.digest_log';

  /// How many daily checks are kept.
  static const int digestLogLength = 30;

  Future<SyncSettings> load() async {
    final t = await _prefs.get(_transport);
    final peersJson = await _prefs.get(_peers);
    var peers = <String>[];
    if (peersJson != null) {
      try {
        final j = jsonDecode(peersJson);
        if (j is List<Object?>) peers = [for (final p in j) p.toString()];
      } on FormatException {
        peers = [];
      }
    }
    return SyncSettings(
      transport: SyncTransportKind.values.where((k) => k.name == t).firstOrNull,
      folderPath: await _prefs.get(_folder),
      secretCode: await _prefs.get(_secret),
      deviceName: await _prefs.get(_name) ?? '',
      manualPeers: peers,
    );
  }

  Future<void> save(SyncSettings s) async {
    Future<void> put(String key, String? value) =>
        value == null || value.isEmpty
            ? _prefs.remove(key)
            : _prefs.set(key, value);
    await put(_transport, s.transport?.name);
    await put(_folder, s.folderPath);
    await put(_secret, s.secretCode);
    await put(_name, s.deviceName);
    await put(_peers, s.manualPeers.isEmpty ? null : jsonEncode(s.manualPeers));
  }

  /// Forgets the whole set-up (turn off), keeping the device name.
  Future<void> clear() async {
    final name = await _prefs.get(_name);
    await save(SyncSettings(deviceName: name ?? ''));
    await _prefs.remove(_lastOk);
    await _prefs.remove(_digestLog);
  }

  Future<int?> lastOkMs() async =>
      int.tryParse(await _prefs.get(_lastOk) ?? '');

  Future<void> setLastOkMs(int ms) => _prefs.set(_lastOk, '$ms');

  Future<List<DigestCheck>> digestLog() async {
    final raw = await _prefs.get(_digestLog);
    if (raw == null) return const [];
    try {
      final j = jsonDecode(raw);
      if (j is! List<Object?>) return const [];
      return [
        for (final e in j)
          if (DigestCheck.fromJson(e) case final c?) c,
      ];
    } on FormatException {
      return const [];
    }
  }

  Future<void> appendDigestCheck(DigestCheck check) async {
    final all = [...await digestLog(), check];
    final kept = all.length > digestLogLength
        ? all.sublist(all.length - digestLogLength)
        : all;
    await _prefs.set(
        _digestLog, jsonEncode([for (final c in kept) c.toJson()]));
  }
}

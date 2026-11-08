/// A directory used as a mailbox: the transport for Syncthing, OneDrive,
/// Jianguoyun, SMB shares and USB sticks. The engine never knows which tool
/// moves the files.
///
/// Layout, lowercase and ASCII only so it survives case-insensitive and
/// path-length-limited file systems:
///
/// ```
/// <root>/<deviceId>/meta.json
/// <root>/<deviceId>/seg/<seq>-<sha256>.seg
/// ```
///
/// A device writes only under its own folder, so the sync tool never sees a
/// write-write conflict. Every write goes to a temp file in the same directory
/// and is renamed into place, so a reader (or a crash) never observes a half
/// written file from this side. From the other side a sync tool may deliver a
/// file in pieces: a segment is listed only once its bytes hash to its name,
/// and a meta only once it parses and names the folder it sits in.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;

import '../codec/cipher.dart';
import '../codec/segment.dart';
import '../core/peer_meta.dart';
import 'mailbox.dart';

final class FolderMailbox implements Mailbox {
  /// [onBeforeRead] is a test hook called with a path just before this
  /// mailbox opens it, to inject a file vanishing mid-listing.
  ///
  /// [metaCipher] seals `meta.json` (context `<deviceId>/meta`) when given;
  /// segments are sealed by the `SegmentCodec`, not here. A meta that does not
  /// open (wrong key, plaintext from an unpaired copy) is skipped like any
  /// other half-synced file.
  FolderMailbox({
    required this.root,
    required String deviceId,
    SegmentCipher? metaCipher,
    void Function(String path)? onBeforeRead,
  })  : ownDeviceId = deviceId,
        _metaCipher = metaCipher,
        _onBeforeRead = onBeforeRead {
    if (!isSafeDeviceId(deviceId)) {
      throw ArgumentError.value(deviceId, 'deviceId', 'is not a safe id');
    }
  }

  final Directory root;

  @override
  final String ownDeviceId;

  final SegmentCipher? _metaCipher;
  final void Function(String path)? _onBeforeRead;

  static final Random _random = Random.secure();
  static int _counter = 0;

  /// Paths already hashed, keyed by `path|size|modifiedMs`, so a listing does
  /// not re-read segments that have not changed.
  /// Files already hashed and found intact, keyed by path, size and mtime.
  /// Shared by every instance: the LAN server and the hub exchange open a new
  /// mailbox per request, and a per-instance cache would re-read and re-hash
  /// the whole log on every listing.
  static final Set<String> _verified = {};

  /// How many segment files were read and hashed to check them (diagnostics
  /// and tests).
  static int segmentsHashed = 0;

  String get _sep => Platform.pathSeparator;
  String _devDir(String id) => '${root.path}$_sep$id';
  String _segDir(String id) => '${_devDir(id)}${_sep}seg';

  @override
  Future<List<PeerMeta>> listPeers() async {
    final out = <PeerMeta>[];
    for (final id in await _deviceIds()) {
      final meta = await _readMeta(id);
      if (meta != null) out.add(meta);
    }
    out.sort((a, b) => a.deviceId.compareTo(b.deviceId));
    return out;
  }

  @override
  Future<void> putOwnMeta(PeerMeta meta) async {
    if (meta.deviceId != ownDeviceId) {
      throw ArgumentError.value(meta.deviceId, 'meta', 'is not this device');
    }
    final plain = Uint8List.fromList(utf8.encode(meta.toCanonicalJson()));
    await _atomicWrite(
      '${_devDir(ownDeviceId)}${_sep}meta.json',
      _metaCipher?.seal(plain, context: '$ownDeviceId/meta') ?? plain,
    );
  }

  @override
  Future<List<SegmentRef>> listSegments(
    String peerId, {
    int afterSeq = 0,
  }) async {
    if (!isSafeDeviceId(peerId)) return [];
    final out = <SegmentRef>[];
    for (final (ref, file) in await _candidates(peerId)) {
      if (ref.seq <= afterSeq) continue;
      if (await _isIntact(ref, file)) out.add(ref);
    }
    out.sort((a, b) {
      final c = a.seq.compareTo(b.seq);
      return c != 0 ? c : a.sha256.compareTo(b.sha256);
    });
    return out;
  }

  @override
  Future<Uint8List> getSegment(SegmentRef ref) async {
    final file = File('${_segDir(ref.deviceId)}$_sep${ref.fileName}');
    final bytes = await _readVerified(ref, file);
    if (bytes == null) {
      throw MailboxException('No complete segment ${ref.path}');
    }
    return bytes;
  }

  @override
  Future<void> putOwnSegment(SegmentRef ref, Uint8List bytes) async {
    if (ref.deviceId != ownDeviceId) {
      throw ArgumentError.value(ref, 'ref', 'is not this device\'s segment');
    }
    if (_hash(bytes) != ref.sha256) {
      throw ArgumentError.value(ref, 'bytes', 'do not hash to the name');
    }
    final path = '${_segDir(ownDeviceId)}$_sep${ref.fileName}';
    final existing = File(path);
    try {
      // Content addressed: an intact copy is already the answer.
      if (existing.existsSync() &&
          existing.lengthSync() == bytes.length &&
          await _readVerified(ref, existing) != null) {
        return;
      }
    } on FileSystemException {
      // Fall through and rewrite.
    }
    await _atomicWrite(path, bytes);
  }

  @override
  Future<void> deleteOwnSegmentsBefore(int seq) async {
    final dir = Directory(_segDir(ownDeviceId));
    final List<FileSystemEntity> entries;
    try {
      entries = await dir.list(followLinks: false).toList();
    } on FileSystemException {
      return;
    }
    for (final e in entries) {
      if (e is! File) continue;
      final name = _basename(e.path);
      final ref = SegmentRef.tryParseFileName(ownDeviceId, name);
      // Our own abandoned temp files (a crash mid-write) go too.
      final isStaleTmp = ref == null && name.endsWith('.tmp');
      if (isStaleTmp || (ref != null && ref.seq < seq)) {
        try {
          await e.delete();
        } on FileSystemException {
          // Already gone or locked by a sync tool; the next compaction retries.
        }
      }
    }
  }

  // ---------------------------------------------------------------------------

  Future<List<String>> _deviceIds() async {
    final List<FileSystemEntity> entries;
    try {
      entries = await root.list(followLinks: false).toList();
    } on FileSystemException {
      return [];
    }
    return [
      for (final e in entries)
        if (e is Directory && isSafeDeviceId(_basename(e.path)))
          _basename(e.path),
    ];
  }

  Future<PeerMeta?> _readMeta(String id) async {
    final path = '${_devDir(id)}${_sep}meta.json';
    try {
      _onBeforeRead?.call(path);
      var bytes = await File(path).readAsBytes();
      final cipher = _metaCipher;
      if (cipher != null) bytes = cipher.open(bytes, context: '$id/meta');
      final text = utf8.decode(bytes);
      final meta = PeerMeta.fromJson(jsonDecode(text));
      return meta.deviceId == id ? meta : null;
    } on FileSystemException {
      return null;
    } catch (_) {
      // Half-synced or garbage JSON, or a meta of the wrong shape.
      return null;
    }
  }

  Future<List<(SegmentRef, File)>> _candidates(String peerId) async {
    final List<FileSystemEntity> entries;
    try {
      entries =
          await Directory(_segDir(peerId)).list(followLinks: false).toList();
    } on FileSystemException {
      return [];
    }
    final out = <(SegmentRef, File)>[];
    for (final e in entries) {
      if (e is! File) continue;
      final ref = SegmentRef.tryParseFileName(peerId, _basename(e.path));
      if (ref != null) out.add((ref, e));
    }
    return out;
  }

  /// Whether the file is a complete copy of [ref]. Remembers a positive answer
  /// per (path, size, mtime) so a listing re-reads only what changed.
  Future<bool> _isIntact(SegmentRef ref, File file) async {
    try {
      _onBeforeRead?.call(file.path);
      final stat = file.statSync();
      if (stat.type != FileSystemEntityType.file || stat.size == 0) {
        return false;
      }
      final key =
          '${file.path}|${stat.size}|${stat.modified.millisecondsSinceEpoch}';
      if (_verified.contains(key)) return true;
      segmentsHashed++;
      final ok = _hash(await file.readAsBytes()) == ref.sha256;
      if (ok) {
        if (_verified.length > 4096) _verified.clear();
        _verified.add(key);
      }
      return ok;
    } on FileSystemException {
      return false;
    }
  }

  /// The file's bytes when they hash to the name, else null (absent, being
  /// copied, truncated, or damaged). Always re-reads: a get is the moment of
  /// truth, not a cached opinion.
  Future<Uint8List?> _readVerified(SegmentRef ref, File file) async {
    try {
      _onBeforeRead?.call(file.path);
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty || _hash(bytes) != ref.sha256) return null;
      return bytes;
    } on FileSystemException {
      return null;
    }
  }

  Future<void> _atomicWrite(String finalPath, List<int> bytes) async {
    final dir = Directory(finalPath.substring(0, finalPath.lastIndexOf(_sep)));
    await dir.create(recursive: true);
    final tmp = File(
      '$finalPath.${pid}_${_counter++}_${_random.nextInt(1 << 32).toRadixString(16)}.tmp',
    );
    try {
      await tmp.writeAsBytes(bytes, flush: true);
      await tmp.rename(finalPath);
    } on FileSystemException catch (e) {
      try {
        if (tmp.existsSync()) tmp.deleteSync();
      } on FileSystemException {
        // Leave it; compaction sweeps stale temp files.
      }
      throw MailboxException('Could not write $finalPath: ${e.message}');
    }
  }

  static String _hash(List<int> bytes) =>
      crypto.sha256.convert(bytes).toString();

  String _basename(String path) => path.substring(path.lastIndexOf(_sep) + 1);
}

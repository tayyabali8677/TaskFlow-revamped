/// The distraction blocker's rules (P7-T33, S-50). Pure Dart.
///
/// Nothing here enforces anything: enforcement is a platform job behind an
/// interface in the app. This file holds what must be true on every platform
/// and can be proved headless: what a build says it can block
/// ([BlockerCapabilities]), the blocklist and how entries match
/// ([BlockItem], [SiteMatcher], [AppMatcher]), when blocking is on at all, and
/// the rules of strict mode and of an override.
///
/// **Honesty rule.** [BlockerCapabilities] is the only source of "this build
/// can block X". The screen derives every sentence from it, so a build that
/// cannot enforce shows no switch that pretends to.
library;

import 'dart:convert';

/// A system permission an enforcing build would need.
enum BlockerPermission {
  /// Android: usage access, to see which app is in front.
  usageAccess('usageAccess'),

  /// Android: accessibility service, to see windows open at once.
  accessibility('accessibility'),

  /// Android: draw over other apps, to show the block screen.
  drawOverApps('drawOverApps');

  const BlockerPermission(this.key);
  final String key;
}

/// Why a build can or cannot block, as a code the screen maps to words.
enum BlockerReason {
  /// No enforcing implementation is part of this build.
  notInThisBuild,

  /// An enforcing implementation exists and everything it needs is granted.
  ready,

  /// An enforcing implementation exists but a permission is missing.
  needsPermission,
}

/// What this build can enforce. Immutable.
final class BlockerCapabilities {
  const BlockerCapabilities({
    this.appBlocking = false,
    this.websiteBlocking = false,
    this.strictMode = false,
    this.needsPermission = const [],
    this.reason = BlockerReason.notInThisBuild,
  });

  /// A build with no enforcement: what ships until a device run proves one.
  static const BlockerCapabilities unavailable = BlockerCapabilities();

  final bool appBlocking;
  final bool websiteBlocking;

  /// Whether strict mode is offered. Strict mode only locks the blocklist's
  /// edit controls during a session, so it is meaningful only where blocking
  /// itself is.
  final bool strictMode;

  /// Permissions still to be granted before blocking can start.
  final List<BlockerPermission> needsPermission;
  final BlockerReason reason;

  /// Whether anything at all can be blocked.
  bool get canEnforce => appBlocking || websiteBlocking;

  @override
  bool operator ==(Object other) =>
      other is BlockerCapabilities &&
      other.appBlocking == appBlocking &&
      other.websiteBlocking == websiteBlocking &&
      other.strictMode == strictMode &&
      other.reason == reason &&
      other.needsPermission.length == needsPermission.length &&
      [for (final p in needsPermission) p.key].join(',') ==
          [for (final p in other.needsPermission) p.key].join(',');

  @override
  int get hashCode => Object.hash(
        appBlocking,
        websiteBlocking,
        strictMode,
        reason,
        needsPermission.length,
      );
}

enum BlockTarget { app, site }

/// Block this, or let this through even when a block entry matches it.
enum BlockMode { block, allow }

/// One blocklist entry. [pattern] is an app identifier (an Android package, a
/// Windows program name) or a site host pattern, already normalised by
/// [Blocklist.add].
final class BlockItem {
  const BlockItem({
    required this.id,
    required this.kind,
    required this.pattern,
    this.mode = BlockMode.block,
    this.enabled = true,
  });

  final String id;
  final BlockTarget kind;
  final String pattern;
  final BlockMode mode;
  final bool enabled;

  BlockItem copyWith({bool? enabled}) => BlockItem(
        id: id,
        kind: kind,
        pattern: pattern,
        mode: mode,
        enabled: enabled ?? this.enabled,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'kind': kind.name,
        'pattern': pattern,
        'mode': mode.name,
        'enabled': enabled,
      };

  static BlockItem? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final kind = json['kind'];
    final pattern = json['pattern'];
    if (id is! String || pattern is! String || pattern.isEmpty) return null;
    final k = BlockTarget.values.where((v) => v.name == kind);
    if (k.isEmpty) return null;
    final mode = BlockMode.values.where((v) => v.name == json['mode']);
    return BlockItem(
      id: id,
      kind: k.first,
      pattern: pattern,
      mode: mode.isEmpty ? BlockMode.block : mode.first,
      enabled: json['enabled'] != false,
    );
  }
}

/// Why an entry was not added.
enum BlockAddProblem { empty, invalid, duplicate }

/// The result of [Blocklist.add]: the new list, or the problem.
final class BlockAddResult {
  const BlockAddResult.added(this.list) : problem = null;
  const BlockAddResult.refused(this.problem) : list = null;

  final Blocklist? list;
  final BlockAddProblem? problem;
  bool get ok => list != null;
}

/// An immutable list of [BlockItem]s with the operations the screen needs.
/// Reading is tolerant (damaged or unknown entries are dropped), writing
/// validates.
final class Blocklist {
  const Blocklist([this.items = const []]);

  final List<BlockItem> items;

  bool get isEmpty => items.isEmpty;

  Iterable<BlockItem> ofKind(BlockTarget kind) =>
      items.where((i) => i.kind == kind);

  /// Adds [input] as an entry of [kind]. The input is normalised (a site
  /// becomes its host, an app its lower-case identifier) and refused when
  /// empty, unusable, or already present with the same [mode].
  BlockAddResult add(
    String input, {
    required BlockTarget kind,
    required String id,
    BlockMode mode = BlockMode.block,
  }) {
    if (input.trim().isEmpty) {
      return const BlockAddResult.refused(BlockAddProblem.empty);
    }
    final pattern = kind == BlockTarget.site
        ? SiteMatcher.normalizePattern(input)
        : AppMatcher.normalize(input);
    if (pattern == null || pattern.isEmpty) {
      return const BlockAddResult.refused(BlockAddProblem.invalid);
    }
    final exists = items.any(
      (i) => i.kind == kind && i.pattern == pattern && i.mode == mode,
    );
    if (exists) return const BlockAddResult.refused(BlockAddProblem.duplicate);
    return BlockAddResult.added(
      Blocklist([
        ...items,
        BlockItem(id: id, kind: kind, pattern: pattern, mode: mode),
      ]),
    );
  }

  Blocklist remove(String id) => Blocklist([
        for (final i in items)
          if (i.id != id) i
      ]);

  Blocklist toggle(String id, bool enabled) => Blocklist([
        for (final i in items) i.id == id ? i.copyWith(enabled: enabled) : i,
      ]);

  String encode() => jsonEncode([for (final i in items) i.toJson()]);

  static Blocklist decode(String? text) {
    if (text == null || text.trim().isEmpty) return const Blocklist();
    try {
      final data = jsonDecode(text);
      if (data is! List) return const Blocklist();
      return Blocklist([
        for (final e in data)
          if (BlockItem.fromJson(e) case final item?) item,
      ]);
    } on FormatException {
      return const Blocklist();
    }
  }
}

/// Matching of site patterns against hosts.
abstract final class SiteMatcher {
  /// The host named by [input]: a bare host, a `*.host` pattern, or a URL.
  /// Lower-cased, scheme, credentials, port, path, query and a leading `www.`
  /// and `*.` removed, internationalised labels converted to punycode.
  /// Null when nothing usable is left.
  static String? normalizePattern(String input) {
    var s = input.trim().toLowerCase();
    if (s.isEmpty) return null;
    final scheme = s.indexOf('://');
    if (scheme >= 0) s = s.substring(scheme + 3);
    for (final cut in ['/', '?', '#']) {
      final i = s.indexOf(cut);
      if (i >= 0) s = s.substring(0, i);
    }
    final at = s.lastIndexOf('@');
    if (at >= 0) s = s.substring(at + 1);
    final colon = s.lastIndexOf(':');
    if (colon >= 0 && RegExp(r'^\d*$').hasMatch(s.substring(colon + 1))) {
      s = s.substring(0, colon);
    }
    while (s.startsWith('*.') || s.startsWith('.')) {
      s = s.startsWith('*.') ? s.substring(2) : s.substring(1);
    }
    if (s.startsWith('www.')) s = s.substring(4);
    while (s.endsWith('.')) {
      s = s.substring(0, s.length - 1);
    }
    if (s.isEmpty || s.contains(RegExp(r'\s'))) return null;
    final labels = s.split('.');
    if (labels.any((l) => l.isEmpty)) return null;
    final ascii = <String>[];
    for (final label in labels) {
      final converted = _toAsciiLabel(label);
      if (converted == null) return null;
      ascii.add(converted);
    }
    final host = ascii.join('.');
    // A single label has no registrable parent; `localhost` style entries are
    // allowed, anything with characters a host cannot hold is not.
    if (!RegExp(
            r'^[a-z0-9]([a-z0-9-]*[a-z0-9])?(\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)*$')
        .hasMatch(host)) {
      return null;
    }
    return host;
  }

  /// Whether [host] (any form [normalizePattern] accepts) is [pattern] or a
  /// subdomain of it. `m.youtube.com` matches `youtube.com`;
  /// `notyoutube.com` does not.
  static bool matches(String pattern, String host) {
    final p = normalizePattern(pattern);
    final h = normalizePattern(host);
    if (p == null || h == null) return false;
    return h == p || h.endsWith('.$p');
  }

  static String? _toAsciiLabel(String label) {
    if (label.codeUnits.every((c) => c < 0x80)) return label;
    final encoded = punycodeEncode(label);
    return encoded == null ? null : 'xn--$encoded';
  }
}

/// Matching of app identifiers.
abstract final class AppMatcher {
  /// Lower-case, trimmed, a trailing `.exe` removed: `Chrome.exe` and
  /// `chrome` are one program, an Android package keeps its dots.
  static String? normalize(String input) {
    var s = input.trim().toLowerCase();
    if (s.endsWith('.exe')) s = s.substring(0, s.length - 4);
    if (s.isEmpty || s.contains(RegExp(r'[\s/\\]'))) return null;
    return s;
  }

  static bool matches(String pattern, String identifier) {
    final p = normalize(pattern);
    final i = normalize(identifier);
    return p != null && i != null && p == i;
  }
}

/// RFC 3492 punycode encoding of one label (no `xn--` prefix). Null when the
/// label is too long to encode safely.
String? punycodeEncode(String input) {
  const base = 36, tMin = 1, tMax = 26, skew = 38, damp = 700;
  const initialBias = 72, initialN = 128;
  final runes = input.runes.toList();
  final out = StringBuffer();
  for (final r in runes) {
    if (r < 0x80) out.writeCharCode(r);
  }
  final basic = out.length;
  var handled = basic;
  if (basic > 0) out.write('-');

  int adapt(int delta, int points, bool first) {
    delta = first ? delta ~/ damp : delta ~/ 2;
    delta += delta ~/ points;
    var k = 0;
    while (delta > ((base - tMin) * tMax) ~/ 2) {
      delta ~/= base - tMin;
      k += base;
    }
    return k + (((base - tMin + 1) * delta) ~/ (delta + skew));
  }

  String digit(int d) => String.fromCharCode(d < 26 ? d + 97 : d - 26 + 48);

  var n = initialN;
  var delta = 0;
  var bias = initialBias;
  while (handled < runes.length) {
    var m = 0x7fffffff;
    for (final r in runes) {
      if (r >= n && r < m) m = r;
    }
    if (m - n > (0x7fffffff - delta) ~/ (handled + 1)) return null;
    delta += (m - n) * (handled + 1);
    n = m;
    for (final r in runes) {
      if (r < n) delta++;
      if (r == n) {
        var q = delta;
        for (var k = base;; k += base) {
          final t = k <= bias ? tMin : (k >= bias + tMax ? tMax : k - bias);
          if (q < t) break;
          out.write(digit(t + (q - t) % (base - t)));
          q = (q - t) ~/ (base - t);
        }
        out.write(digit(q));
        bias = adapt(delta, handled + 1, handled == basic);
        delta = 0;
        handled++;
      }
    }
    delta++;
    n++;
  }
  return out.toString();
}

/// What the blocker decided about one thing in front of the user.
sealed class BlockDecision {
  const BlockDecision();
}

/// Not blocked, and nothing to say.
final class BlockAllow extends BlockDecision {
  const BlockAllow();
}

/// Blocked by [item].
final class BlockDenied extends BlockDecision {
  const BlockDenied(this.item);
  final BlockItem item;
}

/// Matches the blocklist but an override is open, so it is let through.
final class BlockOverridden extends BlockDecision {
  const BlockOverridden(this.item);
  final BlockItem item;
}

/// The three ways to let a blocked thing through for a while.
enum OverrideChoice {
  fiveMinutes('5m', Duration(minutes: 5)),
  fifteenMinutes('15m', Duration(minutes: 15)),

  /// Let exactly one blocked thing through, then block again.
  unlockOnce('once', null);

  const OverrideChoice(this.key, this.duration);
  final String key;
  final Duration? duration;
}

/// An override that was granted. Immutable; [consume] returns the spent one.
final class BlockerOverride {
  const BlockerOverride({
    required this.choice,
    required this.grantedAt,
    this.consumed = false,
  });

  final OverrideChoice choice;
  final DateTime grantedAt;
  final bool consumed;

  /// When a timed override ends; null for unlock-once.
  DateTime? get endsAt =>
      choice.duration == null ? null : grantedAt.add(choice.duration!);

  /// Whether the override still lets things through at [now].
  bool isOpen(DateTime now) {
    if (consumed) return false;
    final end = endsAt;
    return end == null || now.isBefore(end);
  }

  BlockerOverride consume() => BlockerOverride(
        choice: choice,
        grantedAt: grantedAt,
        consumed: true,
      );
}

/// The rules around a session.
abstract final class BlockerRules {
  /// Whether the blocklist can be changed now. Strict mode locks it while a
  /// session runs, and only then.
  static bool canEditBlocklist({
    required bool strict,
    required bool sessionActive,
  }) =>
      !(strict && sessionActive);

  /// Whether an override can be asked for. There is nothing to override
  /// outside a session, and strict mode takes the way out away.
  static bool canOverride({
    required bool strict,
    required bool sessionActive,
    required bool blockingOn,
  }) =>
      sessionActive && blockingOn && !strict;

  /// Whether blocking is on: the master switch, a running session, and at
  /// least one enabled block entry.
  static bool isBlockingOn({
    required bool enabled,
    required bool sessionActive,
    required Blocklist list,
  }) =>
      enabled &&
      sessionActive &&
      list.items.any((i) => i.enabled && i.mode == BlockMode.block);

  /// What to do about [identifier] of [kind] (a host for a site).
  ///
  /// Allow entries win over block entries. Disabled entries are ignored.
  /// An open [override] turns a block into [BlockOverridden]; the caller
  /// calls [BlockerOverride.consume] after an unlock-once let one through.
  static BlockDecision decide({
    required BlockTarget kind,
    required String identifier,
    required Blocklist list,
    required bool blockingOn,
    BlockerOverride? override,
    required DateTime now,
  }) {
    if (!blockingOn) return const BlockAllow();
    bool hit(BlockItem i) =>
        i.enabled &&
        i.kind == kind &&
        (kind == BlockTarget.site
            ? SiteMatcher.matches(i.pattern, identifier)
            : AppMatcher.matches(i.pattern, identifier));
    final active = list.items.where(hit);
    if (active.any((i) => i.mode == BlockMode.allow)) return const BlockAllow();
    final blocking = active.where((i) => i.mode == BlockMode.block);
    if (blocking.isEmpty) return const BlockAllow();
    final item = blocking.first;
    if (override != null && override.isOpen(now)) return BlockOverridden(item);
    return BlockDenied(item);
  }
}

/// One line of the override log.
final class OverrideLogEntry {
  const OverrideLogEntry({required this.at, required this.choice});

  final DateTime at;
  final OverrideChoice choice;

  Map<String, Object?> toJson() => {
        'at': at.toUtc().toIso8601String(),
        'choice': choice.key,
      };

  static OverrideLogEntry? fromJson(Object? json) {
    if (json is! Map) return null;
    final at = DateTime.tryParse('${json['at']}');
    final choice = OverrideChoice.values.where((c) => c.key == json['choice']);
    if (at == null || choice.isEmpty) return null;
    return OverrideLogEntry(at: at.toLocal(), choice: choice.first);
  }

  /// At most [limit] newest entries, newest first.
  static List<OverrideLogEntry> decode(String? text, {int limit = 50}) {
    if (text == null || text.isEmpty) return const [];
    try {
      final data = jsonDecode(text);
      if (data is! List) return const [];
      final entries = [
        for (final e in data)
          if (fromJson(e) case final x?) x,
      ];
      return entries.take(limit).toList();
    } on FormatException {
      return const [];
    }
  }

  static String encode(List<OverrideLogEntry> entries, {int limit = 50}) =>
      jsonEncode([for (final e in entries.take(limit)) e.toJson()]);
}

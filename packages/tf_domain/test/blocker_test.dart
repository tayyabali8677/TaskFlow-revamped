import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

final _now = DateTime(2026, 11, 9, 10);

Blocklist _list(List<(BlockTarget, String, BlockMode)> entries) {
  var list = const Blocklist();
  var n = 0;
  for (final (kind, pattern, mode) in entries) {
    final r = list.add(pattern, kind: kind, id: 'i${n++}', mode: mode);
    expect(r.ok, isTrue, reason: pattern);
    list = r.list!;
  }
  return list;
}

void main() {
  group('capabilities', () {
    test('the shipped answer enforces nothing and says why', () {
      const c = BlockerCapabilities.unavailable;
      expect(c.appBlocking, isFalse);
      expect(c.websiteBlocking, isFalse);
      expect(c.strictMode, isFalse);
      expect(c.canEnforce, isFalse);
      expect(c.reason, BlockerReason.notInThisBuild);
      expect(c.needsPermission, isEmpty);
    });

    test('equal capabilities compare equal, different ones do not', () {
      expect(
        const BlockerCapabilities(appBlocking: true),
        const BlockerCapabilities(appBlocking: true),
      );
      expect(
        const BlockerCapabilities(appBlocking: true),
        isNot(const BlockerCapabilities(websiteBlocking: true)),
      );
      expect(
        const BlockerCapabilities(
          needsPermission: [BlockerPermission.accessibility],
        ),
        isNot(const BlockerCapabilities()),
      );
    });
  });

  group('SiteMatcher', () {
    test('a subdomain matches its parent, a look-alike does not', () {
      expect(SiteMatcher.matches('youtube.com', 'm.youtube.com'), isTrue);
      expect(SiteMatcher.matches('youtube.com', 'youtube.com'), isTrue);
      expect(SiteMatcher.matches('youtube.com', 'notyoutube.com'), isFalse);
      expect(
          SiteMatcher.matches('youtube.com', 'youtube.com.evil.io'), isFalse);
      expect(SiteMatcher.matches('m.youtube.com', 'youtube.com'), isFalse);
    });

    test('urls, schemes, ports, paths, www and wildcards are reduced to a host',
        () {
      expect(SiteMatcher.normalizePattern('https://www.Reddit.com/r/dart?x=1'),
          'reddit.com');
      expect(SiteMatcher.normalizePattern('*.news.example.org'),
          'news.example.org');
      expect(SiteMatcher.normalizePattern('user:pw@host.io:8080/a'), 'host.io');
      expect(SiteMatcher.normalizePattern('example.com.'), 'example.com');
      expect(SiteMatcher.normalizePattern('  '), isNull);
      expect(SiteMatcher.normalizePattern('a b.com'), isNull);
      expect(SiteMatcher.normalizePattern('a..com'), isNull);
      expect(SiteMatcher.normalizePattern('-bad-.com'), isNull);
    });

    test('internationalised hosts become punycode and match their subdomains',
        () {
      expect(SiteMatcher.normalizePattern('bücher.de'), 'xn--bcher-kva.de');
      expect(SiteMatcher.normalizePattern('münchen.de'), 'xn--mnchen-3ya.de');
      expect(SiteMatcher.normalizePattern('中文.com'), 'xn--fiq228c.com');
      expect(SiteMatcher.matches('bücher.de', 'shop.xn--bcher-kva.de'), isTrue);
      expect(SiteMatcher.matches('xn--bcher-kva.de', 'shop.bücher.de'), isTrue);
    });

    test('punycode matches the RFC 3492 style vectors', () {
      expect(punycodeEncode('bücher'), 'bcher-kva');
      expect(punycodeEncode('例え'), 'r8jz45g');
      expect(punycodeEncode('abc'), 'abc-');
      expect(punycodeEncode('ü'), 'tda');
    });
  });

  group('AppMatcher', () {
    test('exe suffix and case do not matter, other names do', () {
      expect(AppMatcher.matches('Chrome.exe', 'chrome'), isTrue);
      expect(
          AppMatcher.matches(
              'com.google.android.youtube', 'COM.GOOGLE.ANDROID.YOUTUBE'),
          isTrue);
      expect(AppMatcher.matches('chrome', 'chromium'), isFalse);
      expect(AppMatcher.normalize('a b'), isNull);
      expect(AppMatcher.normalize(r'C:\x\y.exe'), isNull);
    });
  });

  group('Blocklist', () {
    test('add normalises, refuses empty, invalid and duplicates', () {
      final empty = const Blocklist().add('  ', kind: BlockTarget.app, id: 'x');
      expect(empty.problem, BlockAddProblem.empty);
      final bad =
          const Blocklist().add('a b.com', kind: BlockTarget.site, id: 'x');
      expect(bad.problem, BlockAddProblem.invalid);
      final first = const Blocklist().add('https://www.YouTube.com/watch',
          kind: BlockTarget.site, id: 'a');
      expect(first.list!.items.single.pattern, 'youtube.com');
      final dup =
          first.list!.add('youtube.com', kind: BlockTarget.site, id: 'b');
      expect(dup.problem, BlockAddProblem.duplicate);
      // The same pattern as an allow entry is a different entry.
      final allow = first.list!.add('youtube.com',
          kind: BlockTarget.site, id: 'c', mode: BlockMode.allow);
      expect(allow.ok, isTrue);
    });

    test('remove and toggle leave the others alone', () {
      final l = _list([
        (BlockTarget.app, 'chrome.exe', BlockMode.block),
        (BlockTarget.site, 'x.com', BlockMode.block),
      ]);
      expect(l.remove('i0').items.map((i) => i.pattern), ['x.com']);
      final off = l.toggle('i1', false);
      expect(off.items[1].enabled, isFalse);
      expect(off.items[0].enabled, isTrue);
      expect(l.ofKind(BlockTarget.app).length, 1);
    });

    test('encode and decode round trip; damage is dropped, never thrown', () {
      final l = _list([
        (BlockTarget.app, 'chrome', BlockMode.block),
        (BlockTarget.site, 'music.youtube.com', BlockMode.allow),
      ]).toggle('i0', false);
      final back = Blocklist.decode(l.encode());
      expect(back.items.map((i) => (i.kind, i.pattern, i.mode, i.enabled)), [
        (BlockTarget.app, 'chrome', BlockMode.block, false),
        (BlockTarget.site, 'music.youtube.com', BlockMode.allow, true),
      ]);
      expect(Blocklist.decode(null).isEmpty, isTrue);
      expect(Blocklist.decode('not json').isEmpty, isTrue);
      expect(Blocklist.decode('{"a":1}').isEmpty, isTrue);
      expect(
        Blocklist.decode('[{"id":"a","kind":"nope","pattern":"x"},'
                '{"id":"b","kind":"app","pattern":"keep"},3]')
            .items
            .map((i) => i.pattern),
        ['keep'],
      );
    });
  });

  group('rules', () {
    test('strict mode locks the list during a session only', () {
      expect(
        BlockerRules.canEditBlocklist(strict: true, sessionActive: true),
        isFalse,
      );
      expect(
        BlockerRules.canEditBlocklist(strict: true, sessionActive: false),
        isTrue,
      );
      expect(
        BlockerRules.canEditBlocklist(strict: false, sessionActive: true),
        isTrue,
      );
    });

    test('an override needs a session, blocking on, and no strict mode', () {
      bool can({bool s = false, bool a = true, bool b = true}) =>
          BlockerRules.canOverride(strict: s, sessionActive: a, blockingOn: b);
      expect(can(), isTrue);
      expect(can(s: true), isFalse);
      expect(can(a: false), isFalse);
      expect(can(b: false), isFalse);
    });

    test('blocking is on only with the switch, a session and a block entry',
        () {
      final blockOnly = _list([(BlockTarget.app, 'a', BlockMode.block)]);
      final allowOnly = _list([(BlockTarget.app, 'a', BlockMode.allow)]);
      final disabled = blockOnly.toggle('i0', false);
      bool on(Blocklist l, {bool e = true, bool s = true}) =>
          BlockerRules.isBlockingOn(enabled: e, sessionActive: s, list: l);
      expect(on(blockOnly), isTrue);
      expect(on(blockOnly, e: false), isFalse);
      expect(on(blockOnly, s: false), isFalse);
      expect(on(allowOnly), isFalse);
      expect(on(disabled), isFalse);
      expect(on(const Blocklist()), isFalse);
    });

    BlockDecision decide(
      Blocklist l,
      BlockTarget k,
      String id, {
      bool on = true,
      BlockerOverride? o,
    }) =>
        BlockerRules.decide(
          kind: k,
          identifier: id,
          list: l,
          blockingOn: on,
          override: o,
          now: _now,
        );

    test('a blocked app is denied, another is not, a disabled entry is ignored',
        () {
      final l = _list([(BlockTarget.app, 'chrome.exe', BlockMode.block)]);
      expect(decide(l, BlockTarget.app, 'Chrome'), isA<BlockDenied>());
      expect(decide(l, BlockTarget.app, 'firefox'), isA<BlockAllow>());
      expect(decide(l.toggle('i0', false), BlockTarget.app, 'chrome'),
          isA<BlockAllow>());
      expect(
          decide(l, BlockTarget.app, 'chrome', on: false), isA<BlockAllow>());
      // A site entry never blocks an app of the same name.
      final site = _list([(BlockTarget.site, 'chrome', BlockMode.block)]);
      expect(decide(site, BlockTarget.app, 'chrome'), isA<BlockAllow>());
    });

    test('an allow entry beats a block entry for the same site', () {
      final l = _list([
        (BlockTarget.site, 'youtube.com', BlockMode.block),
        (BlockTarget.site, 'music.youtube.com', BlockMode.allow),
      ]);
      expect(
          decide(l, BlockTarget.site, 'www.youtube.com'), isA<BlockDenied>());
      expect(
          decide(l, BlockTarget.site, 'music.youtube.com'), isA<BlockAllow>());
      expect(decide(l, BlockTarget.site, 'm.music.youtube.com'),
          isA<BlockAllow>());
    });

    test('a timed override lets things through until it ends', () {
      final l = _list([(BlockTarget.app, 'game', BlockMode.block)]);
      final o = BlockerOverride(
        choice: OverrideChoice.fiveMinutes,
        grantedAt: _now.subtract(const Duration(minutes: 4)),
      );
      expect(decide(l, BlockTarget.app, 'game', o: o), isA<BlockOverridden>());
      final expired = BlockerOverride(
        choice: OverrideChoice.fiveMinutes,
        grantedAt: _now.subtract(const Duration(minutes: 5)),
      );
      expect(
          decide(l, BlockTarget.app, 'game', o: expired), isA<BlockDenied>());
      expect(o.endsAt, _now.add(const Duration(minutes: 1)));
    });

    test('unlock once lets one through and is spent by consume', () {
      final l = _list([(BlockTarget.app, 'game', BlockMode.block)]);
      final o =
          BlockerOverride(choice: OverrideChoice.unlockOnce, grantedAt: _now);
      expect(o.endsAt, isNull);
      expect(decide(l, BlockTarget.app, 'game', o: o), isA<BlockOverridden>());
      final spent = o.consume();
      expect(spent.isOpen(_now), isFalse);
      expect(decide(l, BlockTarget.app, 'game', o: spent), isA<BlockDenied>());
    });

    test('the override log round trips newest first and survives damage', () {
      final entries = [
        OverrideLogEntry(at: _now, choice: OverrideChoice.fifteenMinutes),
        OverrideLogEntry(
            at: _now.subtract(const Duration(days: 1)),
            choice: OverrideChoice.unlockOnce),
      ];
      final back = OverrideLogEntry.decode(OverrideLogEntry.encode(entries));
      expect(back.map((e) => e.choice),
          [OverrideChoice.fifteenMinutes, OverrideChoice.unlockOnce]);
      expect(back.first.at, _now);
      expect(OverrideLogEntry.decode('nope'), isEmpty);
      expect(OverrideLogEntry.decode(null), isEmpty);
      expect(OverrideLogEntry.decode('[{"at":"x","choice":"5m"}]'), isEmpty);
      expect(
        OverrideLogEntry.decode(OverrideLogEntry.encode(entries), limit: 1)
            .length,
        1,
      );
    });
  });
}

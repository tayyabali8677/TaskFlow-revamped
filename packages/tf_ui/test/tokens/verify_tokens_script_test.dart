// P10-T05 and T06: `tool/verify_tokens.py` (run by tool/gate.sh) passes on
// the shipped palettes and TOKENS.md, and fails on a broken fixture.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _script = '../../tool/verify_tokens.py';
const _fixture = '../../tool/fixtures/verify_tokens';

void main() {
  test('every shipped palette passes and TOKENS.md lists every value', () {
    final r = Process.runSync('python3', [_script]);
    expect(r.exitCode, 0, reason: '${r.stdout}\n${r.stderr}');
    expect(r.stdout as String, contains('TOKENS.md lists every value'));
    for (final id in ['grove', 'tidewater', 'classic']) {
      expect(r.stdout as String, contains('== $id light'));
      expect(r.stdout as String, contains('== $id dark'));
    }
  });

  test('the failing fixture fails, naming the pair', () {
    final r = Process.runSync('python3', [_script, '--palettes', _fixture]);
    expect(r.exitCode, 1, reason: '${r.stdout}\n${r.stderr}');
    expect(
      r.stdout as String,
      contains('broken light: text.muted on canvas: #A0B0AA on #F5F9F7'),
    );
  });
}

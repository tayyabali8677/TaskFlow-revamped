import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:tf_ui/tf_ui.dart';

void main() {
  test('every destination has an icon, per TOKENS.md section 18.5', () {
    expect(TfIcons.destination, hasLength(12));
    expect(TfIcons.destination[TfDestination.today], Symbols.today);
    expect(TfIcons.destination[TfDestination.settings], Symbols.settings);
  });

  test('every status has a filled icon, per TOKENS.md section 18.5', () {
    for (final status in TfStatusTone.values) {
      expect(TfIcons.status, contains(status));
    }
  });

  test('every priority has a directional icon, per TOKENS.md section 18.5',
      () {
    for (final priority in TfPriorityLevel.values) {
      expect(TfIcons.priority, contains(priority));
    }
  });

  test('outline default and filled active use the same weight axis (18.2)',
      () {
    expect(TfIcons.defaultWeight, 400);
    expect(TfIcons.activeWeight, 500);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

void main() {
  test('spacing scale matches TOKENS.md section 8', () {
    expect(TfSpacing.s0, 0);
    expect(TfSpacing.s1, 2);
    expect(TfSpacing.s2, 4);
    expect(TfSpacing.s3, 8);
    expect(TfSpacing.s4, 12);
    expect(TfSpacing.s5, 16);
    expect(TfSpacing.s6, 24);
    expect(TfSpacing.s7, 32);
    expect(TfSpacing.s8, 48);
  });

  test('radius scale matches TOKENS.md section 9', () {
    expect(TfRadius.none, 0);
    expect(TfRadius.sm, 4);
    expect(TfRadius.md, 8);
    expect(TfRadius.lg, 12);
    expect(TfRadius.xl, 16);
  });

  test('sizing scale matches TOKENS.md section 15', () {
    expect(TfSize.xs, 24);
    expect(TfSize.s, 28);
    expect(TfSize.m, 32);
    expect(TfSize.l, 40);
    expect(TfSize.xl, 48);
    expect(TfSize.xxl, 56);
  });

  test('touch target matches TOKENS.md section 14: Android 48, desktop 32',
      () {
    expect(TfTouchTarget.android, 48);
    expect(TfTouchTarget.desktop, 32);
  });

  test('density never shrinks the Android row below the touch target', () {
    expect(TfDensity.androidRow, greaterThanOrEqualTo(TfTouchTarget.android));
    expect(TfDensity.comfortable.desktopRow, 40);
    expect(TfDensity.compact.desktopRow, 32);
  });

  test('elevation levels are none, low, medium, high, per section 10', () {
    expect(TfElevation.none, isEmpty);
    expect(TfElevation.low, hasLength(1));
    expect(TfElevation.medium, hasLength(1));
    expect(TfElevation.high, hasLength(1));
  });
}

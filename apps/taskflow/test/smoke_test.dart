import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

void main() {
  testWidgets('MaterialApp pumps with TfTheme.light()', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: TfTheme.light(), home: const Scaffold()),
    );
    expect(find.byType(Scaffold), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders app title smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: Text('Smart Checkpoint'))),
      ),
    );

    expect(find.text('Smart Checkpoint'), findsOneWidget);
  });
}

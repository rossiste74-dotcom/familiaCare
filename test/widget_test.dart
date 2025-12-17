// Test base per FamiliaCare App

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:familia_app_flu/main.dart';

void main() {
  testWidgets('App carica correttamente', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());

    // Verifica che l'app si carichi
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}

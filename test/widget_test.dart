// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:odoo_pos/main.dart';
import 'package:odoo_pos/features/auth/presentation/screens/login_screen.dart';

void main() {
  testWidgets('OdooPOSApp smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const OdooPOSApp());

    // Verify that our app starts with the login screen
    expect(find.byType(LoginScreen), findsOneWidget);
    
    // Verify the app title is displayed
    expect(find.text('Odoo POS'), findsOneWidget);
  });
}

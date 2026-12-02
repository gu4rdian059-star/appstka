// admin_screen_test.dart
// Widget tests for the Admin Dashboard and navigation to modules.

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:appstka/main.dart'; // Assuming MyApp is defined here.
import 'package:appstka/admin/admin_dashboard_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // Ensure the Flutter test bindings are initialized.
  TestWidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase for the test environment.
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: const String.fromEnvironment('SUPABASE_URL', defaultValue: 'https://lbjpvbwmctzuhkqdidpt.supabase.co'),
      anonKey: const String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: ''),
    );
  });

  group('Admin Dashboard widget tests', () {
    testWidgets('Dashboard loads and displays title', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: AdminDashboardScreen()));
      // Allow any async init to settle.
      await tester.pumpAndSettle();

      // Verify the dashboard screen is present.
      expect(find.byType(AdminDashboardScreen), findsOneWidget);
      // Look for a text containing "Dashboard" (adjust to actual UI text).
      expect(find.textContaining('Dashboard'), findsWidgets);
    });

    testWidgets('Navigate to Data Kereta module via drawer', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: AdminDashboardScreen()));
      await tester.pumpAndSettle();

      // Open the navigation drawer.
      final Finder menuButton = find.byIcon(Icons.menu_rounded);
      expect(menuButton, findsOneWidget);
      await tester.tap(menuButton);
      await tester.pumpAndSettle();

      // Tap on the drawer item labeled "Data Kereta Api".
      final Finder dataKeretaItem = find.text('Data Kereta Api');
      expect(dataKeretaItem, findsOneWidget);
      await tester.tap(dataKeretaItem);
      await tester.pumpAndSettle();

      // Verify that the Data Kereta module screen appears.
      // Adjust the expected text according to the module's UI.
      expect(find.textContaining('Kereta'), findsWidgets);
    });
  });
}

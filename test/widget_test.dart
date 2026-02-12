import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maa_yojana_tracker/main.dart';
import 'package:maa_yojana_tracker/services/data_service.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('App loads and shows packages', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());

    // Verify that the title is present (part of AppBar)
    expect(find.textContaining('MAA-YOJANA'), findsOneWidget);
    expect(find.textContaining('Medical Package Tracker'), findsOneWidget);

    // Verify search bar is present
    expect(find.byType(TextField), findsOneWidget);

    // Verify filter chips are present
    expect(find.text('Category ▼'), findsOneWidget);
  });
}

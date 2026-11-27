import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_auth/shared_auth.dart';
import 'package:shell/app.dart';
import 'package:shell/registry.dart';

void main() {
  testWidgets('App renders home with all plugin cards',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await AuthService.initialize(mockMode: true);

    await tester.pumpWidget(const ProviderScope(child: ShellApp()));
    await tester.pumpAndSettle();

    expect(find.byType(ShellApp), findsOneWidget);
    expect(find.byType(Card), findsNWidgets(pluginRegistry.length));
  });
}
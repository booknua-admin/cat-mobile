import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cat_mobile/main.dart';

void main() {
  testWidgets('App launches and shows onboarding', (WidgetTester tester) async {
    await tester.pumpWidget(const MeowMobileApp());
    
    expect(find.text('MEOW'), findsOneWidget);
    expect(find.text('MOBILE'), findsOneWidget);
    expect(find.text('Sign in to continue'), findsOneWidget);
  });
}
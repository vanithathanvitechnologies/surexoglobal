import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:surexoglobal/main.dart';
import 'package:surexoglobal/screens/auth/register_screen.dart';
import 'package:surexoglobal/screens/onboarding/onboarding_screen.dart';

void main() {
  testWidgets('SurexoGlobal smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const SurexoGlobalApp());
    expect(find.byType(OnboardingScreen), findsOneWidget);
  });

  testWidgets('tapping the welcome image opens registration', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: OnboardingScreen()));

    final welcomeImage = find.byWidgetPredicate(
      (widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName ==
              'assets/images/banner/welcome.jpeg',
    );
    expect(welcomeImage, findsOneWidget);

    await tester.tap(welcomeImage);
    await tester.pumpAndSettle();

    expect(find.byType(RegisterScreen), findsOneWidget);
  });
}

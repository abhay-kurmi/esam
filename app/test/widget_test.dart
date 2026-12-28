import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:esam/core/theme/esam_theme.dart';
import 'package:esam/core/widgets/esam_components.dart';
import 'package:esam/main.dart';

void main() {
  testWidgets('EsamApp boots and renders SplashScreen branding', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: EsamApp()));
    expect(find.text('ESAM'), findsOneWidget);
    expect(find.text('Your AI English Learning Companion'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('EsamPrimaryButton and EsamChatBubble render properly', (WidgetTester tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: EsamTheme.darkTheme(),
        home: Scaffold(
          body: Column(
            children: [
              EsamPrimaryButton(label: 'Start Learning', onPressed: () => tapped = true),
              const EsamChatBubble(
                text: 'I am go to college.',
                isUser: true,
                correction: {
                  'corrected_sentence': 'I am going to college.',
                  'explanation': 'Use am + verb-ing for an action happening now.',
                },
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Start Learning'), findsOneWidget);
    expect(find.text('Better: I am going to college.'), findsOneWidget);
    await tester.tap(find.text('Start Learning'));
    expect(tapped, isTrue);
  });
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/esam_theme.dart';
import '../../core/widgets/esam_components.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  final _slides = const [
    (
      title: 'Speak Naturally with AI',
      desc: 'Practice real-time voice conversations with an encouraging AI tutor tailored to your CEFR level.',
      icon: Icons.mic_rounded,
      color: EsamColors.primary,
    ),
    (
      title: 'Master Grammar in English & Hindi',
      desc: '17 structured grammar topics with clear examples, common mistakes, and bilingual explanations.',
      icon: Icons.menu_book_rounded,
      color: EsamColors.secondary,
    ),
    (
      title: 'Track Measurable Progress',
      desc: 'Advance from A1 to C2 through demonstrated speaking, writing, vocabulary, and listening mastery.',
      icon: Icons.trending_up_rounded,
      color: EsamColors.success,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(EsamSpacing.lg),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(onPressed: () => context.go('/auth'), child: const Text('Skip')),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemCount: _slides.length,
                  itemBuilder: (context, i) {
                    final s = _slides[i];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 112,
                          height: 112,
                          decoration: BoxDecoration(
                            color: s.color.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(s.icon, size: 54, color: s.color),
                        ),
                        const SizedBox(height: 32),
                        Text(s.title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium),
                        const SizedBox(height: 12),
                        Text(s.desc, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
                      ],
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _slides.length,
                  (i) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: _page == i ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _page == i ? EsamColors.primary : Theme.of(context).dividerColor,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              EsamPrimaryButton(
                label: _page == _slides.length - 1 ? 'Get Started' : 'Continue',
                onPressed: () {
                  if (_page < _slides.length - 1) {
                    _controller.nextPage(duration: const Duration(milliseconds: 280), curve: Curves.easeOut);
                  } else {
                    context.go('/auth');
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

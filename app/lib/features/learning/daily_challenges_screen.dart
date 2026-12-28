import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/esam_theme.dart';
import '../../core/widgets/esam_components.dart';

class DailyChallengesScreen extends ConsumerWidget {
  const DailyChallengesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final challenges = const [
      ('5-Minute Speaking Warmup', 'Complete one conversation turn with ESAM', 30),
      ('Grammar Mastery', 'Finish 1 grammar topic quiz', 25),
      ('Vocabulary Sprint', 'Review 5 flashcards using spaced repetition', 20),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Daily Challenges')),
      body: ListView.separated(
        padding: const EdgeInsets.all(EsamSpacing.md),
        itemCount: challenges.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final c = challenges[i];
          return EsamLearningCard(
            title: c.$1,
            subtitle: '${c.$2} • +${c.$3} XP',
            icon: Icons.bolt,
            accent: EsamColors.warning,
            trailing: ElevatedButton(
              onPressed: () async {
                try {
                  await ref.read(apiClientProvider).post('/progress/complete', data: {'minutes_spent': 5, 'xp_earned': c.$3});
                  ref.invalidate(userMeProvider);
                  if (context.mounted) showEsamToast(context, 'Challenge completed! +${c.$3} XP');
                } catch (e) {
                  if (context.mounted) showEsamToast(context, e.toString(), isError: true);
                }
              },
              child: const Text('Claim'),
            ),
            onTap: () {},
          );
        },
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/esam_theme.dart';
import '../../core/widgets/esam_components.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(userMeProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('ESAM'),
        actions: [
          IconButton(icon: const Icon(Icons.notifications_outlined), onPressed: () => context.push('/notifications')),
          IconButton(icon: const Icon(Icons.person_outline), onPressed: () => context.push('/profile')),
        ],
      ),
      body: userAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(16),
          child: Column(children: [EsamSkeleton(height: 120), SizedBox(height: 12), EsamSkeleton(height: 90)]),
        ),
        error: (e, _) => EsamErrorState(message: e.toString(), onRetry: () => ref.invalidate(userMeProvider)),
        data: (user) {
          final name = user?['full_name'] ?? 'Learner';
          final level = user?['cefr_level'] ?? 'A1';
          final xp = user?['xp_points'] ?? 0;
          final streak = user?['current_streak'] ?? 0;
          final role = user?['role'] ?? 'learner';

          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(userMeProvider),
            child: ListView(
              padding: const EdgeInsets.all(EsamSpacing.md),
              children: [
                Text('Hello, $name', style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text('CEFR $level • $xp XP • $streak day streak', style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(EsamSpacing.md),
                  decoration: BoxDecoration(
                    color: EsamColors.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(EsamRadius.lg),
                    border: Border.all(color: EsamColors.primary.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      const EsamProgressRing(value: 0.65, centerText: '10m'),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Live AI English Tutor', style: Theme.of(context).textTheme.titleLarge),
                            const SizedBox(height: 4),
                            const Text('Practice natural speaking with real-time feedback.'),
                            const SizedBox(height: 10),
                            ElevatedButton.icon(
                              onPressed: () => context.push('/speak-live'),
                              icon: const Icon(Icons.mic),
                              label: const Text('Start Speaking'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text('Learning Modules', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                EsamLearningCard(
                  title: 'Text AI Tutor',
                  subtitle: 'Chat with instant grammar correction & Hindi/English tips',
                  icon: Icons.chat_bubble_outline,
                  onTap: () => context.push('/chat'),
                ),
                const SizedBox(height: 10),
                EsamLearningCard(
                  title: 'Grammar Curriculum',
                  subtitle: '17 essential topics with bilingual explanations & quizzes',
                  icon: Icons.menu_book_outlined,
                  accent: EsamColors.secondary,
                  onTap: () => context.push('/grammar'),
                ),
                const SizedBox(height: 10),
                EsamLearningCard(
                  title: 'Writing Laboratory',
                  subtitle: 'Emails, essays, stories & AI clarity feedback',
                  icon: Icons.edit_note,
                  accent: EsamColors.success,
                  onTap: () => context.push('/writing'),
                ),
                const SizedBox(height: 10),
                EsamLearningCard(
                  title: 'Vocabulary & Flashcards',
                  subtitle: 'Word of the day, Hindi meanings & SM-2 spaced repetition',
                  icon: Icons.style_outlined,
                  accent: EsamColors.warning,
                  onTap: () => context.push('/vocabulary'),
                ),
                const SizedBox(height: 10),
                EsamLearningCard(
                  title: 'Pronunciation, Listening & Reading',
                  subtitle: 'Interactive speaking clarity, audio & reading practice',
                  icon: Icons.headphones_outlined,
                  onTap: () => context.push('/pronunciation'),
                ),
                const SizedBox(height: 10),
                EsamLearningCard(
                  title: 'CEFR Learning Path & Challenges',
                  subtitle: 'A1–C2 roadmap, daily challenges & analytics',
                  icon: Icons.route_outlined,
                  accent: EsamColors.secondary,
                  onTap: () => context.push('/learning-path'),
                ),
                if (role == 'admin') ...[
                  const SizedBox(height: 10),
                  EsamLearningCard(
                    title: 'Admin Dashboard',
                    subtitle: 'Manage users, content, and system health',
                    icon: Icons.admin_panel_settings_outlined,
                    accent: EsamColors.error,
                    onTap: () => context.push('/admin'),
                  ),
                ],
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: (idx) {
          if (idx == 1) context.push('/speak-live');
          if (idx == 2) context.push('/learning-path');
          if (idx == 3) context.push('/analytics');
          if (idx == 4) context.push('/settings');
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.mic_none), label: 'Speak'),
          NavigationDestination(icon: Icon(Icons.school_outlined), label: 'Path'),
          NavigationDestination(icon: Icon(Icons.insights_outlined), label: 'Progress'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'Settings'),
        ],
      ),
    );
  }
}

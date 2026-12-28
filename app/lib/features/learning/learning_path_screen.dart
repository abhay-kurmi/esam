import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/esam_theme.dart';
import '../../core/widgets/esam_components.dart';

class LearningPathScreen extends ConsumerStatefulWidget {
  const LearningPathScreen({super.key});

  @override
  ConsumerState<LearningPathScreen> createState() => _LearningPathScreenState();
}

class _LearningPathScreenState extends ConsumerState<LearningPathScreen> {
  List<dynamic> _levels = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await ref.read(apiClientProvider).get('/levels');
      if (mounted) setState(() => _levels = List<dynamic>.from(data));
    } catch (e) {
      if (mounted) showEsamToast(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentLevel = ref.watch(userMeProvider).valueOrNull?['cefr_level'] ?? 'A1';
    return Scaffold(
      appBar: AppBar(
        title: const Text('CEFR Learning Path'),
        actions: [
          TextButton(onPressed: () => context.push('/challenges'), child: const Text('Challenges')),
        ],
      ),
      body: _loading
          ? const Padding(padding: EdgeInsets.all(16), child: EsamSkeleton(height: 100))
          : ListView.separated(
              padding: const EdgeInsets.all(EsamSpacing.md),
              itemCount: _levels.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final lvl = _levels[i];
                return EsamLevelCard(
                  code: lvl['code'],
                  title: lvl['title'],
                  description: '${lvl['description']} (Pass >= ${lvl['required_score']}%)',
                  isCurrent: lvl['code'] == currentLevel,
                  onTap: () => context.push('/grammar'),
                );
              },
            ),
    );
  }
}

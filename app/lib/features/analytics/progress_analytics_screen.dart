import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/esam_theme.dart';
import '../../core/widgets/esam_components.dart';

class ProgressAnalyticsScreen extends ConsumerStatefulWidget {
  const ProgressAnalyticsScreen({super.key});

  @override
  ConsumerState<ProgressAnalyticsScreen> createState() => _ProgressAnalyticsScreenState();
}

class _ProgressAnalyticsScreenState extends ConsumerState<ProgressAnalyticsScreen> {
  Map<String, dynamic>? _summary;
  Map<String, dynamic>? _skills;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final api = ref.read(apiClientProvider);
      final s = await api.get('/progress/summary');
      final sk = await api.get('/progress/skills');
      if (mounted) {
        setState(() {
          _summary = Map<String, dynamic>.from(s);
          _skills = Map<String, dynamic>.from(sk['skills'] ?? {});
        });
      }
    } catch (e) {
      if (mounted) showEsamToast(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Progress Analytics'),
        actions: [
          TextButton(onPressed: () => context.push('/history'), child: const Text('History')),
        ],
      ),
      body: _loading
          ? const Padding(padding: EdgeInsets.all(16), child: EsamSkeleton(height: 160))
          : ListView(
              padding: const EdgeInsets.all(EsamSpacing.md),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _stat('CEFR', '${_summary?['cefr_level'] ?? 'A1'}'),
                        _stat('XP', '${_summary?['xp_points'] ?? 0}'),
                        _stat('Streak', '${_summary?['current_streak'] ?? 0}d'),
                        _stat('Words', '${_summary?['saved_words'] ?? 0}'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text('Skill Breakdown', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 10),
                ...(_skills ?? {}).entries.map(
                      (e) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(e.key.toUpperCase()),
                                Text('${e.value}%'),
                              ],
                            ),
                            const SizedBox(height: 4),
                            EsamProgressBar(value: (e.value as num).toDouble() / 100.0),
                          ],
                        ),
                      ),
                    ),
              ],
            ),
    );
  }

  Widget _stat(String label, String val) => Column(
        children: [
          Text(val, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: EsamColors.primary)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 12, color: EsamColors.textSecondary)),
        ],
      );
}

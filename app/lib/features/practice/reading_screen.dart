import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/esam_theme.dart';
import '../../core/widgets/esam_components.dart';

class ReadingScreen extends ConsumerStatefulWidget {
  const ReadingScreen({super.key});

  @override
  ConsumerState<ReadingScreen> createState() => _ReadingScreenState();
}

class _ReadingScreenState extends ConsumerState<ReadingScreen> {
  int? _selected;

  Future<void> _submit() async {
    final score = _selected == 0 ? 100 : 0;
    try {
      await ref.read(apiClientProvider).post('/assessments', data: {
        'level_code': 'B1',
        'skill_type': 'reading',
        'score': score,
      });
      if (mounted) showEsamToast(context, score == 100 ? 'Excellent comprehension!' : 'Try reading the passage carefully.');
    } catch (e) {
      if (mounted) showEsamToast(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reading Practice')),
      body: ListView(
        padding: const EdgeInsets.all(EsamSpacing.md),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('The Power of Consistent Habits (B1)', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 10),
                  const Text(
                    'Learning a new language rarely happens overnight. Research shows that 15 minutes of daily active speaking and reading builds stronger memory pathways than a single three-hour cram session once a week.',
                    style: TextStyle(height: 1.6, fontSize: 15),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('What does research suggest is most effective?', style: Theme.of(context).textTheme.titleMedium),
          RadioListTile<int>(value: 0, groupValue: _selected, onChanged: (v) => setState(() => _selected = v), title: const Text('Short daily active practice')),
          RadioListTile<int>(value: 1, groupValue: _selected, onChanged: (v) => setState(() => _selected = v), title: const Text('Studying once a month')),
          const SizedBox(height: 16),
          EsamPrimaryButton(label: 'Submit Reading Quiz', onPressed: _selected == null ? null : _submit),
        ],
      ),
    );
  }
}

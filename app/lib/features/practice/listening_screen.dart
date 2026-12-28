import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/esam_theme.dart';
import '../../core/widgets/esam_components.dart';

class ListeningScreen extends ConsumerStatefulWidget {
  const ListeningScreen({super.key});

  @override
  ConsumerState<ListeningScreen> createState() => _ListeningScreenState();
}

class _ListeningScreenState extends ConsumerState<ListeningScreen> {
  bool _showTranscript = false;
  int? _selected;

  Future<void> _submit() async {
    final score = _selected == 1 ? 100 : 0;
    try {
      await ref.read(apiClientProvider).post('/assessments', data: {
        'level_code': 'A2',
        'skill_type': 'listening',
        'score': score,
      });
      if (mounted) showEsamToast(context, score == 100 ? 'Great listening! +100% recorded' : 'Review transcript and try again.');
    } catch (e) {
      if (mounted) showEsamToast(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Listening Practice')),
      body: ListView(
        padding: const EdgeInsets.all(EsamSpacing.md),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Audio Passage: Airport Check-In (A2)', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.play_circle_fill, color: EsamColors.primary, size: 36),
                      const SizedBox(width: 12),
                      Expanded(child: EsamProgressBar(value: _showTranscript ? 1.0 : 0.35)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => setState(() => _showTranscript = !_showTranscript),
                    child: Text(_showTranscript ? 'Hide Transcript' : 'Show Transcript'),
                  ),
                  if (_showTranscript)
                    const Text(
                      '"Good morning! May I see your passport and boarding pass? Your flight departs from Gate 14B at 10:30 AM."',
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Comprehension Question: Which gate does the flight depart from?', style: Theme.of(context).textTheme.titleMedium),
          RadioListTile<int>(value: 0, groupValue: _selected, onChanged: (v) => setState(() => _selected = v), title: const Text('Gate 4A')),
          RadioListTile<int>(value: 1, groupValue: _selected, onChanged: (v) => setState(() => _selected = v), title: const Text('Gate 14B')),
          RadioListTile<int>(value: 2, groupValue: _selected, onChanged: (v) => setState(() => _selected = v), title: const Text('Gate 22C')),
          const SizedBox(height: 16),
          EsamPrimaryButton(label: 'Check Answer', onPressed: _selected == null ? null : _submit),
        ],
      ),
    );
  }
}

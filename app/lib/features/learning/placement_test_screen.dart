import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/esam_theme.dart';
import '../../core/widgets/esam_components.dart';

class PlacementTestScreen extends ConsumerStatefulWidget {
  const PlacementTestScreen({super.key});

  @override
  ConsumerState<PlacementTestScreen> createState() => _PlacementTestScreenState();
}

class _PlacementTestScreenState extends ConsumerState<PlacementTestScreen> {
  final Map<String, int> _answers = {};
  bool _submitting = false;

  final _questions = const [
    (id: 'q1', q: '1. She ___ to work every morning.', opts: ['go', 'goes', 'going']),
    (id: 'q2', q: '2. We have lived here ___ 2021.', opts: ['for', 'from', 'since']),
    (id: 'q3', q: '3. If it rains tomorrow, we ___ stay indoors.', opts: ['will', 'would', 'are']),
    (id: 'q4', q: '4. By the time he arrived, the meeting ___.', opts: ['started', 'has started', 'had started']),
    (id: 'q5', q: '5. Hardly ___ the announcement been made when the market reacted.', opts: ['has', 'had', 'was']),
    (id: 'q6', q: '6. Choose the most natural formal expression:', opts: ['I would appreciate your prompt response.', 'Give me answer fast.', 'Do reply me soonest.']),
  ];

  Future<void> _submit() async {
    if (_answers.length < _questions.length) {
      showEsamToast(context, 'Please answer all ${_questions.length} questions.', isError: true);
      return;
    }
    setState(() => _submitting = true);
    try {
      final res = await ref.read(apiClientProvider).post(
        '/placement-test',
        data: {
          'answers': _answers.entries.map((e) => {'question_id': e.key, 'selected_option': e.value}).toList(),
        },
      );
      ref.invalidate(userMeProvider);
      if (!mounted) return;
      showEsamToast(context, 'Placed at CEFR ${res['assigned_level']} (${res['score']}%)');
      context.go('/dashboard');
    } catch (e) {
      if (mounted) showEsamToast(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('CEFR Placement Test')),
      body: ListView(
        padding: const EdgeInsets.all(EsamSpacing.md),
        children: [
          Text('Let us find your starting CEFR level (A1–C2).', style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 16),
          ..._questions.map((item) => Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.q, style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      ...List.generate(
                        item.opts.length,
                        (idx) => RadioListTile<int>(
                          dense: true,
                          value: idx,
                          groupValue: _answers[item.id],
                          onChanged: (v) => setState(() => _answers[item.id] = v!),
                          title: Text(item.opts[idx]),
                        ),
                      ),
                    ],
                  ),
                ),
              )),
          const SizedBox(height: 12),
          EsamPrimaryButton(label: 'Submit Placement Test', loading: _submitting, onPressed: _submit),
        ],
      ),
    );
  }
}

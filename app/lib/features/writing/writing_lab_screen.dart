import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/esam_theme.dart';
import '../../core/widgets/esam_components.dart';

class WritingLabScreen extends ConsumerStatefulWidget {
  const WritingLabScreen({super.key});

  @override
  ConsumerState<WritingLabScreen> createState() => _WritingLabScreenState();
}

class _WritingLabScreenState extends ConsumerState<WritingLabScreen> {
  String _activity = 'email_writing';
  final _textCtrl = TextEditingController();
  bool _analyzing = false;
  Map<String, dynamic>? _result;

  final _activities = const [
    ('sentence_writing', 'Sentence Writing'),
    ('paragraph_writing', 'Paragraph Writing'),
    ('daily_journaling', 'Daily Journaling'),
    ('email_writing', 'Email Writing'),
    ('formal_letters', 'Formal Letters'),
    ('essays', 'Essays'),
    ('professional_communication', 'Professional Communication'),
    ('story_writing', 'Story Writing'),
    ('academic_writing', 'Academic Writing'),
  ];

  Future<void> _analyze() async {
    if (_textCtrl.text.trim().length < 10) {
      showEsamToast(context, 'Please enter at least 10 characters.', isError: true);
      return;
    }
    setState(() => _analyzing = true);
    try {
      final res = await ref.read(apiClientProvider).post('/writing/analyze', data: {
        'activity_type': _activity,
        'text': _textCtrl.text.trim(),
        'explanation_language': ref.read(explanationLangProvider),
      });
      if (mounted) setState(() => _result = Map<String, dynamic>.from(res));
    } catch (e) {
      if (mounted) showEsamToast(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _analyzing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Writing Laboratory')),
      body: ListView(
        padding: const EdgeInsets.all(EsamSpacing.md),
        children: [
          DropdownButtonFormField<String>(
            value: _activity,
            decoration: const InputDecoration(labelText: 'Writing Activity'),
            items: _activities.map((a) => DropdownMenuItem(value: a.$1, child: Text(a.$2))).toList(),
            onChanged: (v) => setState(() => _activity = v!),
          ),
          const SizedBox(height: 12),
          EsamTextField(
            controller: _textCtrl,
            label: 'Write your text here',
            hint: 'ESAM will check grammar, spelling, clarity, tone & coherence...',
            maxLines: 6,
          ),
          const SizedBox(height: 14),
          EsamPrimaryButton(label: 'Analyze Writing with AI', loading: _analyzing, onPressed: _analyze, icon: Icons.auto_fix_high),
          if (_result != null) ...[
            const SizedBox(height: 20),
            Text('Score: ${_result!['score']}/100', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Corrected Version (Meaning Preserved):', style: TextStyle(fontWeight: FontWeight.w700, color: EsamColors.success)),
                    const SizedBox(height: 6),
                    Text(_result!['corrected_text'] ?? ''),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

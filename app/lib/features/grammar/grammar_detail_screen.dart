import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/esam_theme.dart';
import '../../core/widgets/esam_components.dart';

class GrammarDetailScreen extends ConsumerStatefulWidget {
  final String topicId;
  const GrammarDetailScreen({super.key, required this.topicId});

  @override
  ConsumerState<GrammarDetailScreen> createState() => _GrammarDetailScreenState();
}

class _GrammarDetailScreenState extends ConsumerState<GrammarDetailScreen> {
  Map<String, dynamic>? _topic;
  bool _loading = true;
  bool _showHindi = false;
  final _doubtCtrl = TextEditingController();
  Map<String, dynamic>? _aiCheckResult;

  @override
  void initState() {
    super.initState();
    _showHindi = ref.read(explanationLangProvider) == 'hi';
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await ref.read(apiClientProvider).get('/grammar/topics/${widget.topicId}');
      if (mounted) setState(() => _topic = Map<String, dynamic>.from(data));
    } catch (e) {
      if (mounted) showEsamToast(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _completeQuiz() async {
    try {
      final res = await ref.read(apiClientProvider).post(
        '/grammar/practice',
        data: {'topic_id': widget.topicId, 'answers': [0]},
      );
      if (mounted) showEsamToast(context, 'Quiz completed! Score: ${res['score']}%');
    } catch (e) {
      if (mounted) showEsamToast(context, e.toString(), isError: true);
    }
  }

  Future<void> _askAiCheck() async {
    if (_doubtCtrl.text.trim().isEmpty) return;
    try {
      final res = await ref.read(apiClientProvider).post('/grammar/check', data: {
        'text': _doubtCtrl.text.trim(),
        'explanation_language': _showHindi ? 'hi' : 'en',
      });
      if (mounted) setState(() => _aiCheckResult = Map<String, dynamic>.from(res));
    } catch (e) {
      if (mounted) showEsamToast(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_topic?['title'] ?? 'Grammar Lesson'),
        actions: [
          TextButton(
            onPressed: () => setState(() => _showHindi = !_showHindi),
            child: Text(_showHindi ? 'EN' : 'हिन्दी'),
          ),
        ],
      ),
      body: _loading
          ? const Padding(padding: EdgeInsets.all(16), child: EsamSkeleton(height: 180))
          : ListView(
              padding: const EdgeInsets.all(EsamSpacing.md),
              children: [
                Text(_topic?['title'] ?? '', style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 10),
                Text(
                  _showHindi
                      ? (_topic?['hindi_explanation'] ?? '')
                      : (_topic?['content']?['summary'] ?? ''),
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 18),
                Text('Examples', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                ...((_topic?['content']?['examples'] as List?) ?? []).map(
                  (e) => Card(child: Padding(padding: const EdgeInsets.all(12), child: Text(e.toString()))),
                ),
                const SizedBox(height: 18),
                EsamPrimaryButton(label: 'Complete Practice Quiz (+25 XP)', onPressed: _completeQuiz),
                const SizedBox(height: 22),
                Text('AI Grammar Checker & Doubt Solver', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                EsamTextField(controller: _doubtCtrl, label: 'Test a sentence (e.g. I am go to college.)'),
                const SizedBox(height: 10),
                EsamSecondaryButton(label: 'Check with AI', onPressed: _askAiCheck, icon: Icons.auto_awesome),
                if (_aiCheckResult != null) ...[
                  const SizedBox(height: 12),
                  EsamChatBubble(
                    text: 'Corrected: ${_aiCheckResult!['corrected_sentence'] ?? ''}\n${_aiCheckResult!['explanation'] ?? ''}',
                    isUser: false,
                  ),
                ],
              ],
            ),
    );
  }
}

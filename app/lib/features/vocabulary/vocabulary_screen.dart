import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/esam_theme.dart';
import '../../core/widgets/esam_components.dart';

class VocabularyScreen extends ConsumerStatefulWidget {
  const VocabularyScreen({super.key});

  @override
  ConsumerState<VocabularyScreen> createState() => _VocabularyScreenState();
}

class _VocabularyScreenState extends ConsumerState<VocabularyScreen> {
  List<dynamic> _words = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await ref.read(apiClientProvider).get('/vocabulary');
      if (mounted) setState(() => _words = List<dynamic>.from(data));
    } catch (e) {
      if (mounted) showEsamToast(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleSave(Map<String, dynamic> w) async {
    final api = ref.read(apiClientProvider);
    final isSaved = w['is_saved'] == true;
    try {
      if (isSaved) {
        await api.delete('/vocabulary/${w['id']}');
      } else {
        await api.post('/vocabulary/save', data: {'word_id': w['id']});
      }
      _load();
    } catch (e) {
      if (mounted) showEsamToast(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vocabulary Builder'),
        actions: [
          TextButton.icon(
            onPressed: () => context.push('/flashcards'),
            icon: const Icon(Icons.style),
            label: const Text('Flashcards'),
          ),
        ],
      ),
      body: _loading
          ? const Padding(padding: EdgeInsets.all(16), child: EsamSkeleton(height: 110))
          : ListView.separated(
              padding: const EdgeInsets.all(EsamSpacing.md),
              itemCount: _words.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final w = Map<String, dynamic>.from(_words[i]);
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text('${w['word']} (${w['cefr_level']})', style: Theme.of(context).textTheme.titleLarge),
                            ),
                            IconButton(
                              icon: Icon(w['is_saved'] == true ? Icons.bookmark : Icons.bookmark_border, color: EsamColors.primary),
                              onPressed: () => _toggleSave(w),
                            ),
                          ],
                        ),
                        Text('${w['part_of_speech']} • ${w['meaning_en']}'),
                        const SizedBox(height: 4),
                        Text('हिन्दी: ${w['meaning_hi']}', style: const TextStyle(color: EsamColors.secondary)),
                        const SizedBox(height: 6),
                        Text('Example: "${w['example_sentence']}"', style: Theme.of(context).textTheme.bodyMedium),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

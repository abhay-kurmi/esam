import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/esam_theme.dart';
import '../../core/widgets/esam_components.dart';

class FlashcardsScreen extends ConsumerStatefulWidget {
  const FlashcardsScreen({super.key});

  @override
  ConsumerState<FlashcardsScreen> createState() => _FlashcardsScreenState();
}

class _FlashcardsScreenState extends ConsumerState<FlashcardsScreen> {
  List<dynamic> _words = [];
  int _index = 0;
  bool _flipped = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await ref.read(apiClientProvider).get('/vocabulary');
      if (mounted) setState(() => _words = List<dynamic>.from(data));
    } catch (e) {
      if (mounted) showEsamToast(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _rate(int quality) async {
    if (_words.isEmpty) return;
    final word = _words[_index];
    try {
      final res = await ref.read(apiClientProvider).post('/vocabulary/${word['id']}/review', data: {'quality': quality});
      if (mounted) {
        showEsamToast(context, 'Next review in ${res['interval_days']} day(s)');
        setState(() {
          _flipped = false;
          _index = (_index + 1) % _words.length;
        });
      }
    } catch (e) {
      if (mounted) showEsamToast(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Spaced Repetition Flashcards')),
      body: _loading
          ? const Padding(padding: EdgeInsets.all(16), child: EsamSkeleton(height: 220))
          : _words.isEmpty
              ? const Center(child: Text('No flashcards available.'))
              : Padding(
                  padding: const EdgeInsets.all(EsamSpacing.lg),
                  child: Column(
                    children: [
                      Text('Card ${_index + 1} of ${_words.length}', style: Theme.of(context).textTheme.bodyMedium),
                      const SizedBox(height: 16),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _flipped = !_flipped),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(EsamSpacing.lg),
                            decoration: BoxDecoration(
                              color: Theme.of(context).cardColor,
                              borderRadius: BorderRadius.circular(EsamRadius.xl),
                              border: Border.all(color: EsamColors.primary.withValues(alpha: 0.5)),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(_words[_index]['word'], style: Theme.of(context).textTheme.displayLarge),
                                const SizedBox(height: 12),
                                if (_flipped) ...[
                                  Text(_words[_index]['meaning_en'], textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
                                  const SizedBox(height: 8),
                                  Text(_words[_index]['meaning_hi'], style: const TextStyle(color: EsamColors.secondary, fontSize: 16)),
                                  const SizedBox(height: 12),
                                  Text('"${_words[_index]['example_sentence']}"', textAlign: TextAlign.center),
                                ] else
                                  const Text('Tap card to reveal meaning & Hindi translation', style: TextStyle(color: EsamColors.textSecondary)),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(child: EsamSecondaryButton(label: 'Hard (1)', onPressed: () => _rate(1))),
                          const SizedBox(width: 10),
                          Expanded(child: EsamSecondaryButton(label: 'Good (3)', onPressed: () => _rate(3))),
                          const SizedBox(width: 10),
                          Expanded(child: EsamPrimaryButton(label: 'Easy (5)', onPressed: () => _rate(5))),
                        ],
                      ),
                    ],
                  ),
                ),
    );
  }
}

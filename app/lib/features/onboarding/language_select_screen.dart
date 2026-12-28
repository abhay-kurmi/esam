import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/esam_theme.dart';
import '../../core/widgets/esam_components.dart';

class LanguageSelectScreen extends ConsumerStatefulWidget {
  const LanguageSelectScreen({super.key});

  @override
  ConsumerState<LanguageSelectScreen> createState() => _LanguageSelectScreenState();
}

class _LanguageSelectScreenState extends ConsumerState<LanguageSelectScreen> {
  String _selected = 'en';
  bool _saving = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(tokenStorageProvider).setExplanationLanguage(_selected);
      ref.read(explanationLangProvider.notifier).state = _selected;
      await ref.read(apiClientProvider).patch('/users/me', data: {'explanation_language': _selected});
      if (!mounted) return;
      context.go('/placement-test');
    } catch (e) {
      if (mounted) showEsamToast(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Explanation Language')),
      body: Padding(
        padding: const EdgeInsets.all(EsamSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Choose how ESAM explains grammar & mistakes', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text('You can switch between English and Hindi anytime in Settings.', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 24),
            RadioListTile<String>(
              value: 'en',
              groupValue: _selected,
              onChanged: (v) => setState(() => _selected = v!),
              title: const Text('English (Simple & Clear)'),
              subtitle: const Text('Best for immersive English learning'),
            ),
            RadioListTile<String>(
              value: 'hi',
              groupValue: _selected,
              onChanged: (v) => setState(() => _selected = v!),
              title: const Text('Hindi + English (हिन्दी व्याख्या)'),
              subtitle: const Text('Grammar rules & meanings explained in Hindi'),
            ),
            const Spacer(),
            EsamPrimaryButton(label: 'Continue to Placement Test', loading: _saving, onPressed: _save),
          ],
        ),
      ),
    );
  }
}

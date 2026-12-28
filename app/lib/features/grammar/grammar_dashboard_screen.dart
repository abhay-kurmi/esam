import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/esam_theme.dart';
import '../../core/widgets/esam_components.dart';

class GrammarDashboardScreen extends ConsumerStatefulWidget {
  const GrammarDashboardScreen({super.key});

  @override
  ConsumerState<GrammarDashboardScreen> createState() => _GrammarDashboardScreenState();
}

class _GrammarDashboardScreenState extends ConsumerState<GrammarDashboardScreen> {
  List<dynamic> _topics = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ref.read(apiClientProvider).get('/grammar/topics');
      if (mounted) setState(() => _topics = List<dynamic>.from(data));
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(explanationLangProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Grammar Curriculum (17 Topics)')),
      body: _loading
          ? const Padding(padding: EdgeInsets.all(16), child: EsamSkeleton(height: 90))
          : _error != null
              ? EsamErrorState(message: _error!, onRetry: _load)
              : ListView.separated(
                  padding: const EdgeInsets.all(EsamSpacing.md),
                  itemCount: _topics.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final t = _topics[i];
                    final subtitle = lang == 'hi' ? (t['hindi_explanation'] ?? t['summary']) : t['summary'];
                    return EsamLearningCard(
                      title: '${t['order_index']}. ${t['title']}',
                      subtitle: subtitle.toString(),
                      icon: Icons.menu_book,
                      accent: EsamColors.secondary,
                      onTap: () => context.push('/grammar/${t['id']}'),
                    );
                  },
                ),
    );
  }
}

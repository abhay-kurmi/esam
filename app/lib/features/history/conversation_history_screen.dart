import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/esam_theme.dart';
import '../../core/widgets/esam_components.dart';

class ConversationHistoryScreen extends ConsumerStatefulWidget {
  const ConversationHistoryScreen({super.key});

  @override
  ConsumerState<ConversationHistoryScreen> createState() => _ConversationHistoryScreenState();
}

class _ConversationHistoryScreenState extends ConsumerState<ConversationHistoryScreen> {
  List<dynamic> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await ref.read(apiClientProvider).get('/conversations');
      if (mounted) setState(() => _items = List<dynamic>.from(data));
    } catch (e) {
      if (mounted) showEsamToast(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Conversation History')),
      body: _loading
          ? const Padding(padding: EdgeInsets.all(16), child: EsamSkeleton(height: 90))
          : _items.isEmpty
              ? const Center(child: Text('No conversations yet. Start speaking or chatting!'))
              : ListView.separated(
                  padding: const EdgeInsets.all(EsamSpacing.md),
                  itemCount: _items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final c = _items[i];
                    return EsamLearningCard(
                      title: c['mode'].toString().replaceAll('_', ' ').toUpperCase(),
                      subtitle: '${c['is_voice'] == true ? 'Voice' : 'Text'} • ${c['duration_seconds']}s • ${c['status']}',
                      icon: c['is_voice'] == true ? Icons.mic : Icons.chat_bubble_outline,
                      onTap: () {},
                    );
                  },
                ),
    );
  }
}

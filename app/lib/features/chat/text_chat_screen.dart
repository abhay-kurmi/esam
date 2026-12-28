import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/esam_theme.dart';
import '../../core/widgets/esam_components.dart';

class TextChatScreen extends ConsumerStatefulWidget {
  const TextChatScreen({super.key});

  @override
  ConsumerState<TextChatScreen> createState() => _TextChatScreenState();
}

class _TextChatScreenState extends ConsumerState<TextChatScreen> {
  String? _conversationId;
  bool _sending = false;
  final _ctrl = TextEditingController();
  final List<Map<String, dynamic>> _messages = [];

  @override
  void initState() {
    super.initState();
    _initConversation();
  }

  Future<void> _initConversation() async {
    try {
      final res = await ref.read(apiClientProvider).post('/conversations', data: {
        'mode': 'free_conversation',
        'feedback_mode': 'balanced',
        'is_voice': false,
      });
      if (mounted) {
        setState(() {
          _conversationId = res['id'];
          _messages.add({'sender': 'ai', 'content': res['welcome_message']});
        });
      }
    } catch (e) {
      if (mounted) showEsamToast(context, e.toString(), isError: true);
    }
  }

  Future<void> _send() async {
    if (_conversationId == null || _ctrl.text.trim().isEmpty || _sending) return;
    final text = _ctrl.text.trim();
    _ctrl.clear();
    setState(() {
      _messages.add({'sender': 'user', 'content': text});
      _sending = true;
    });
    try {
      final res = await ref.read(apiClientProvider).post(
        '/conversations/$_conversationId/messages',
        data: {'content': text},
      );
      if (mounted) {
        setState(() {
          _messages.add({
            'sender': 'ai',
            'content': res['reply'],
            'correction': res['correction'],
          });
        });
      }
    } catch (e) {
      if (mounted) showEsamToast(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI Text Tutor')),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(EsamSpacing.md),
              itemCount: _messages.length,
              itemBuilder: (context, i) {
                final m = _messages[i];
                return EsamChatBubble(
                  text: m['content'] ?? '',
                  isUser: m['sender'] == 'user',
                  correction: m['correction'] is Map ? Map<String, dynamic>.from(m['correction']) : null,
                );
              },
            ),
          ),
          if (_sending) const LinearProgressIndicator(minHeight: 2),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: EsamTextField(controller: _ctrl, label: 'Write in English...'),
                ),
                const SizedBox(width: 8),
                IconButton.filled(onPressed: _sending ? null : _send, icon: const Icon(Icons.send)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

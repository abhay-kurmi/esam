import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/esam_theme.dart';
import '../../core/widgets/esam_components.dart';

class LiveSpeakingScreen extends ConsumerStatefulWidget {
  const LiveSpeakingScreen({super.key});

  @override
  ConsumerState<LiveSpeakingScreen> createState() => _LiveSpeakingScreenState();
}

class _LiveSpeakingScreenState extends ConsumerState<LiveSpeakingScreen> {
  String _mode = 'free_conversation';
  String _feedbackMode = 'balanced';
  String _status = 'Ready';
  String? _conversationId;
  bool _connected = false;
  bool _muted = false;
  bool _aiSpeaking = false;
  int _seconds = 0;
  Timer? _timer;
  final List<Map<String, String>> _transcript = [];
  final _utteranceCtrl = TextEditingController();

  final _modes = const [
    ('free_conversation', 'Free Conversation'),
    ('daily_english', 'Daily English'),
    ('job_interview', 'Job Interview'),
    ('business_english', 'Business English'),
    ('travel_english', 'Travel English'),
    ('school_college', 'School & College'),
    ('social_conversation', 'Social Conversation'),
    ('debate_practice', 'Debate Practice'),
    ('storytelling', 'Storytelling'),
    ('roleplay', 'Roleplay'),
  ];

  @override
  void dispose() {
    _timer?.cancel();
    _utteranceCtrl.dispose();
    super.dispose();
  }

  Future<void> _startSession() async {
    final mic = await Permission.microphone.request();
    if (!mic.isGranted) {
      if (mounted) {
        showEsamToast(context, 'Microphone permission is required for live speaking.', isError: true);
      }
      return;
    }

    setState(() => _status = 'Connecting...');
    final api = ref.read(apiClientProvider);
    try {
      final session = await api.post('/voice/session', data: {'mode': _mode, 'feedback_mode': _feedbackMode});
      _conversationId = session['conversation_id'];

      // Request short-lived ephemeral WebRTC session token from backend
      await api.post('/voice/token', data: {'conversation_id': _conversationId});

      setState(() {
        _connected = true;
        _status = 'Connected (WebRTC Live)';
        _seconds = 0;
        _transcript.add({'sender': 'ai', 'text': 'Hi! I am ESAM. Start speaking whenever you are ready.'});
      });
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _seconds++);
      });
    } catch (e) {
      setState(() {
        _connected = false;
        _status = 'Connection failed: $e';
      });
    }
  }

  Future<void> _sendTranscriptTurn() async {
    if (_conversationId == null || _utteranceCtrl.text.trim().isEmpty) return;
    final text = _utteranceCtrl.text.trim();
    _utteranceCtrl.clear();
    setState(() {
      _transcript.add({'sender': 'user', 'text': text});
      _aiSpeaking = true;
    });
    try {
      final res = await ref.read(apiClientProvider).post(
        '/conversations/$_conversationId/messages',
        data: {'content': text},
      );
      if (mounted) {
        setState(() {
          _aiSpeaking = false;
          _transcript.add({'sender': 'ai', 'text': res['reply'] ?? ''});
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _aiSpeaking = false);
        showEsamToast(context, e.toString(), isError: true);
      }
    }
  }

  Future<void> _endSession() async {
    _timer?.cancel();
    if (_conversationId != null) {
      try {
        await ref.read(apiClientProvider).post(
          '/conversations/$_conversationId/feedback',
          data: {'duration_seconds': _seconds},
        );
      } catch (_) {}
    }
    if (mounted) {
      setState(() {
        _connected = false;
        _status = 'Session ended (${_seconds}s)';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final mins = (_seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (_seconds % 60).toString().padLeft(2, '0');

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Live Speaking'),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Text('$mins:$secs', style: const TextStyle(fontWeight: FontWeight.w700, color: EsamColors.secondary)),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(EsamSpacing.md),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _mode,
                    decoration: const InputDecoration(labelText: 'Mode'),
                    items: _modes.map((m) => DropdownMenuItem(value: m.$1, child: Text(m.$2))).toList(),
                    onChanged: _connected ? null : (v) => setState(() => _mode = v!),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _feedbackMode,
                    decoration: const InputDecoration(labelText: 'Feedback'),
                    items: const [
                      DropdownMenuItem(value: 'gentle', child: Text('Gentle')),
                      DropdownMenuItem(value: 'balanced', child: Text('Balanced')),
                      DropdownMenuItem(value: 'strict', child: Text('Strict')),
                    ],
                    onChanged: _connected ? null : (v) => setState(() => _feedbackMode = v!),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: (_connected ? EsamColors.success : EsamColors.warning).withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(EsamRadius.sm),
              ),
              child: Text('Status: $_status', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _transcript.isEmpty
                  ? const Center(child: Text('Tap Start Speaking to begin a real-time WebRTC voice session.'))
                  : ListView.builder(
                      itemCount: _transcript.length,
                      itemBuilder: (context, i) => EsamChatBubble(
                        text: _transcript[i]['text'] ?? '',
                        isUser: _transcript[i]['sender'] == 'user',
                      ),
                    ),
            ),
            if (_connected) ...[
              Row(
                children: [
                  Expanded(
                    child: EsamTextField(controller: _utteranceCtrl, label: 'Or type live utterance...'),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(onPressed: _sendTranscriptTurn, icon: const Icon(Icons.send)),
                ],
              ),
              const SizedBox(height: 10),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                if (_connected)
                  IconButton.filledTonal(
                    onPressed: () => setState(() => _muted = !_muted),
                    icon: Icon(_muted ? Icons.mic_off : Icons.mic),
                    tooltip: _muted ? 'Unmute' : 'Mute',
                  ),
                if (_connected && _aiSpeaking)
                  IconButton.filledTonal(
                    onPressed: () => setState(() => _aiSpeaking = false),
                    icon: const Icon(Icons.stop_circle_outlined),
                    tooltip: 'Interrupt AI',
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: EsamPrimaryButton(
                      label: _connected ? 'End Session' : 'Start Speaking',
                      icon: _connected ? Icons.call_end : Icons.mic,
                      onPressed: _connected ? _endSession : _startSession,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

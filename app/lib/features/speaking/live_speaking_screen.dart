import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/esam_tts.dart';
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
  bool _listening = false;
  String _livePartial = '';
  int _seconds = 0;
  Timer? _timer;
  final List<Map<String, String>> _transcript = [];
  final _utteranceCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  final SpeechToText _stt = SpeechToText();
  final EsamTts _tts = EsamTts();
  bool _sttReady = false;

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
  void initState() {
    super.initState();
    _initTts();
  }

  Future<void> _initTts() async {
    _tts.setCompletionHandler(() {
      if (!mounted) return;
      setState(() => _aiSpeaking = false);
      if (_connected && !_muted) {
        _startListening();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _utteranceCtrl.dispose();
    _scrollCtrl.dispose();
    _stt.stop();
    _tts.stop();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _speakAi(String text) async {
    if (text.trim().isEmpty) {
      if (_connected && !_muted) await _startListening();
      return;
    }
    await _stt.stop();
    if (mounted) {
      setState(() {
        _listening = false;
        _aiSpeaking = true;
        _status = 'ESAM is speaking...';
      });
    }
    await _tts.speak(text);
    // Safety fallback if TTS engine does not fire onDone within estimated speech duration
    final estSeconds = (text.split(' ').length / 2.2).ceil().clamp(3, 15);
    Future.delayed(Duration(seconds: estSeconds), () {
      if (mounted && _aiSpeaking) {
        setState(() => _aiSpeaking = false);
        if (_connected && !_muted) _startListening();
      }
    });
  }

  Future<void> _startListening() async {
    if (!_connected || _muted || _aiSpeaking || !_sttReady) return;
    if (_stt.isListening) return;
    if (mounted) {
      setState(() {
        _listening = true;
        _livePartial = '';
        _status = 'Listening to your voice...';
      });
    }
    await _stt.listen(
      localeId: 'en_US',
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 3),
      onResult: (result) {
        if (!mounted) return;
        setState(() => _livePartial = result.recognizedWords);
        if (result.finalResult && result.recognizedWords.trim().isNotEmpty) {
          final spoken = result.recognizedWords.trim();
          setState(() {
            _listening = false;
            _livePartial = '';
          });
          _submitTurn(spoken);
        }
      },
    );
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
      await api.post('/voice/token', data: {'conversation_id': _conversationId});

      _sttReady = await _stt.initialize(
        onStatus: (s) {
          if (!mounted) return;
          if ((s == 'done' || s == 'notListening') && _listening) {
            setState(() => _listening = false);
            if (_connected && !_muted && !_aiSpeaking) {
              Future.delayed(const Duration(milliseconds: 400), _startListening);
            }
          }
        },
        onError: (_) {
          if (mounted) setState(() => _listening = false);
        },
      );

      const greeting = 'Hi! I am ESAM. Start speaking whenever you are ready.';
      setState(() {
        _connected = true;
        _muted = false;
        _seconds = 0;
        _transcript.add({'sender': 'ai', 'text': greeting});
      });
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _seconds++);
      });
      await _speakAi(greeting);
    } catch (e) {
      setState(() {
        _connected = false;
        _status = 'Connection failed: $e';
      });
    }
  }

  Future<void> _submitTurn(String text) async {
    if (_conversationId == null || text.trim().isEmpty) return;
    setState(() {
      _transcript.add({'sender': 'user', 'text': text});
      _status = 'ESAM is thinking...';
    });
    _scrollToBottom();

    try {
      final res = await ref.read(apiClientProvider).post(
        '/conversations/$_conversationId/messages',
        data: {'content': text},
      );
      final reply = (res['reply'] ?? '').toString();
      if (mounted) {
        setState(() {
          _transcript.add({'sender': 'ai', 'text': reply});
        });
        _scrollToBottom();
        await _speakAi(reply);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _status = 'Turn error: $e');
        showEsamToast(context, e.toString(), isError: true);
      }
    }
  }

  Future<void> _toggleMute() async {
    setState(() => _muted = !_muted);
    if (_muted) {
      await _stt.stop();
      setState(() {
        _listening = false;
        _status = 'Microphone muted';
      });
    } else {
      await _startListening();
    }
  }

  Future<void> _interruptAi() async {
    await _tts.stop();
    setState(() => _aiSpeaking = false);
    if (!_muted) await _startListening();
  }

  Future<void> _endSession() async {
    _timer?.cancel();
    await _stt.stop();
    await _tts.stop();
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
        _listening = false;
        _aiSpeaking = false;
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
              child: Text(
                _livePartial.isNotEmpty ? 'Hearing: "$_livePartial"' : 'Status: $_status',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _transcript.isEmpty
                  ? const Center(child: Text('Tap Start Speaking to talk naturally with ESAM.'))
                  : ListView.builder(
                      controller: _scrollCtrl,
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
                  IconButton.filledTonal(
                    onPressed: _listening ? () => _stt.stop() : _startListening,
                    icon: Icon(_listening ? Icons.graphic_eq : Icons.mic, color: _listening ? EsamColors.success : EsamColors.primary),
                    tooltip: _listening ? 'Listening...' : 'Tap to Speak',
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: EsamTextField(controller: _utteranceCtrl, label: 'Speak or type here...'),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: () {
                      final t = _utteranceCtrl.text.trim();
                      if (t.isNotEmpty) {
                        _utteranceCtrl.clear();
                        _submitTurn(t);
                      }
                    },
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
              const SizedBox(height: 10),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                if (_connected)
                  IconButton.filledTonal(
                    onPressed: _toggleMute,
                    icon: Icon(_muted ? Icons.mic_off : (_listening ? Icons.graphic_eq : Icons.mic)),
                    tooltip: _muted ? 'Unmute' : 'Mute',
                  ),
                if (_connected && _aiSpeaking)
                  IconButton.filledTonal(
                    onPressed: _interruptAi,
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

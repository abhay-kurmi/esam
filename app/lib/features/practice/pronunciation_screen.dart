import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/esam_tts.dart';
import '../../core/theme/esam_theme.dart';
import '../../core/widgets/esam_components.dart';

class PronunciationScreen extends ConsumerStatefulWidget {
  const PronunciationScreen({super.key});

  @override
  ConsumerState<PronunciationScreen> createState() => _PronunciationScreenState();
}

class _PronunciationScreenState extends ConsumerState<PronunciationScreen> {
  final _targetCtrl = TextEditingController(text: 'She remained resilient despite the setbacks.');
  final _spokenCtrl = TextEditingController();
  final SpeechToText _stt = SpeechToText();
  final EsamTts _tts = EsamTts();
  bool _recording = false;
  Map<String, dynamic>? _result;

  @override
  void dispose() {
    _stt.stop();
    _tts.stop();
    _targetCtrl.dispose();
    _spokenCtrl.dispose();
    super.dispose();
  }

  Future<void> _listenExample() async {
    await _tts.speak(_targetCtrl.text.trim());
  }

  Future<void> _toggleMic() async {
    if (!_recording) {
      final mic = await Permission.microphone.request();
      if (!mic.isGranted) {
        if (mounted) showEsamToast(context, 'Microphone permission denied.', isError: true);
        return;
      }
      final ready = await _stt.initialize();
      if (!ready) {
        if (mounted) showEsamToast(context, 'Speech recognition unavailable on this device.', isError: true);
        return;
      }
      setState(() => _recording = true);
      await _stt.listen(
        localeId: 'en_US',
        onResult: (res) {
          if (!mounted) return;
          setState(() => _spokenCtrl.text = res.recognizedWords);
          if (res.finalResult) {
            setState(() => _recording = false);
          }
        },
      );
    } else {
      await _stt.stop();
      setState(() => _recording = false);
    }
  }

  Future<void> _analyze() async {
    try {
      final res = await ref.read(apiClientProvider).post('/pronunciation/analyze', data: {
        'target_text': _targetCtrl.text.trim(),
        'transcript': _spokenCtrl.text.trim(),
      });
      if (mounted) setState(() => _result = Map<String, dynamic>.from(res));
    } catch (e) {
      if (mounted) showEsamToast(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pronunciation Practice'),
        actions: [
          TextButton(onPressed: () => context.push('/listening'), child: const Text('Listening')),
          TextButton(onPressed: () => context.push('/reading'), child: const Text('Reading')),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(EsamSpacing.md),
        children: [
          EsamTextField(controller: _targetCtrl, label: 'Target Word or Sentence', maxLines: 2),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _listenExample,
              icon: const Icon(Icons.volume_up),
              label: const Text('Hear Pronunciation'),
            ),
          ),
          const SizedBox(height: 8),
          EsamTextField(controller: _spokenCtrl, label: 'Spoken Transcript (tap Record below)', maxLines: 2),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: EsamSecondaryButton(
                  label: _recording ? 'Stop Recording' : 'Record Voice',
                  icon: _recording ? Icons.stop : Icons.mic,
                  onPressed: _toggleMic,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: EsamPrimaryButton(label: 'Analyze Clarity', onPressed: _analyze),
              ),
            ],
          ),
          if (_result != null) ...[
            const SizedBox(height: 18),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Provider: ${_result!['provider_name']}', style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 6),
                    Text(_result!['clarity_feedback'] ?? '', style: Theme.of(context).textTheme.bodyLarge),
                    const SizedBox(height: 6),
                    Text(_result!['stress_feedback'] ?? '', style: Theme.of(context).textTheme.bodyMedium),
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

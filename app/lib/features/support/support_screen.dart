import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/esam_theme.dart';
import '../../core/widgets/esam_components.dart';

class SupportScreen extends ConsumerStatefulWidget {
  const SupportScreen({super.key});

  @override
  ConsumerState<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends ConsumerState<SupportScreen> {
  String _category = 'feedback';
  final _subjectCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  bool _sending = false;

  Future<void> _submit() async {
    if (_subjectCtrl.text.trim().length < 3 || _descCtrl.text.trim().length < 10) {
      showEsamToast(context, 'Please enter a valid subject and description.', isError: true);
      return;
    }
    setState(() => _sending = true);
    try {
      await ref.read(apiClientProvider).post('/support/report', data: {
        'category': _category,
        'subject': _subjectCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
      });
      _subjectCtrl.clear();
      _descCtrl.clear();
      if (mounted) showEsamToast(context, 'Support ticket submitted!');
    } catch (e) {
      if (mounted) showEsamToast(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help & Support')),
      body: ListView(
        padding: const EdgeInsets.all(EsamSpacing.md),
        children: [
          DropdownButtonFormField<String>(
            value: _category,
            decoration: const InputDecoration(labelText: 'Category'),
            items: const [
              DropdownMenuItem(value: 'feedback', child: Text('Feedback')),
              DropdownMenuItem(value: 'bug', child: Text('Bug Report')),
              DropdownMenuItem(value: 'abuse', child: Text('Abuse Report')),
              DropdownMenuItem(value: 'billing', child: Text('Billing')),
            ],
            onChanged: (v) => setState(() => _category = v!),
          ),
          const SizedBox(height: 12),
          EsamTextField(controller: _subjectCtrl, label: 'Subject'),
          const SizedBox(height: 12),
          EsamTextField(controller: _descCtrl, label: 'Description', maxLines: 4),
          const SizedBox(height: 16),
          EsamPrimaryButton(label: 'Submit Ticket', loading: _sending, onPressed: _submit),
        ],
      ),
    );
  }
}

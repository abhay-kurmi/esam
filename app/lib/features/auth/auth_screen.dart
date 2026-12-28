import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/esam_theme.dart';
import '../../core/widgets/esam_components.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  bool _isLogin = true;
  bool _loading = false;
  bool _privacyAccepted = true;
  bool _voiceAccepted = true;

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  Future<void> _submit() async {
    setState(() => _loading = true);
    final api = ref.read(apiClientProvider);
    final storage = ref.read(tokenStorageProvider);
    try {
      final res = _isLogin
          ? await api.post('/auth/login', data: {
              'email': _emailCtrl.text.trim(),
              'password': _passwordCtrl.text,
            })
          : await api.post('/auth/register', data: {
              'email': _emailCtrl.text.trim(),
              'password': _passwordCtrl.text,
              'full_name': _nameCtrl.text.trim(),
              'explanation_language': ref.read(explanationLangProvider),
              'privacy_accepted': _privacyAccepted,
              'voice_processing_accepted': _voiceAccepted,
            });

      await storage.saveTokens(res['access_token'], res['refresh_token']);
      ref.invalidate(userMeProvider);
      if (!mounted) return;
      context.go(_isLogin ? '/dashboard' : '/language-select');
    } catch (e) {
      if (mounted) showEsamToast(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isLogin ? 'Sign In to ESAM' : 'Create ESAM Account'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Server Settings',
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(EsamSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _isLogin ? 'Welcome back, learner.' : 'Start your English fluency journey.',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 24),
            if (!_isLogin) ...[
              EsamTextField(
                controller: _nameCtrl,
                label: 'Full Name',
                prefixIcon: const Icon(Icons.person_outline),
              ),
              const SizedBox(height: 14),
            ],
            EsamTextField(
              controller: _emailCtrl,
              label: 'Email',
              keyboardType: TextInputType.emailAddress,
              prefixIcon: const Icon(Icons.email_outlined),
            ),
            const SizedBox(height: 14),
            EsamPasswordField(controller: _passwordCtrl),
            if (!_isLogin) ...[
              const SizedBox(height: 14),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _privacyAccepted,
                onChanged: (v) => setState(() => _privacyAccepted = v ?? false),
                title: const Text('I accept the ESAM Privacy Policy (Required)', style: TextStyle(fontSize: 13)),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _voiceAccepted,
                onChanged: (v) => setState(() => _voiceAccepted = v ?? false),
                title: const Text('Allow AI voice processing for speaking practice', style: TextStyle(fontSize: 13)),
              ),
            ],
            const SizedBox(height: 20),
            EsamPrimaryButton(
              label: _isLogin ? 'Sign In' : 'Create Account',
              loading: _loading,
              onPressed: _submit,
            ),
            const SizedBox(height: 14),
            Center(
              child: TextButton(
                onPressed: () => setState(() => _isLogin = !_isLogin),
                child: Text(_isLogin ? "Don't have an account? Register" : 'Already have an account? Sign In'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

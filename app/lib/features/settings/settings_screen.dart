import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/esam_theme.dart';
import '../../core/widgets/esam_components.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _urlCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUrl();
  }

  Future<void> _loadUrl() async {
    _urlCtrl.text = await ref.read(tokenStorageProvider).getApiBaseUrl();
  }

  Future<void> _logout() async {
    final storage = ref.read(tokenStorageProvider);
    final refresh = await storage.getRefreshToken();
    if (refresh != null) {
      try {
        await ref.read(apiClientProvider).post('/auth/logout', data: {'refresh_token': refresh});
      } catch (_) {}
    }
    await storage.clearTokens();
    if (mounted) context.go('/auth');
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final lang = ref.watch(explanationLangProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(EsamSpacing.md),
        children: [
          SwitchListTile(
            title: const Text('Dark Theme'),
            subtitle: const Text('ESAM default dark aesthetic'),
            value: themeMode == ThemeMode.dark,
            onChanged: (v) async {
              final mode = v ? ThemeMode.dark : ThemeMode.light;
              ref.read(themeModeProvider.notifier).state = mode;
              await ref.read(tokenStorageProvider).setThemeMode(v ? 'dark' : 'light');
            },
          ),
          ListTile(
            title: const Text('Explanation Language'),
            subtitle: Text(lang == 'hi' ? 'Hindi + English (हिन्दी)' : 'English'),
            trailing: DropdownButton<String>(
              value: lang,
              items: const [
                DropdownMenuItem(value: 'en', child: Text('English')),
                DropdownMenuItem(value: 'hi', child: Text('हिन्दी')),
              ],
              onChanged: (v) async {
                if (v == null) return;
                ref.read(explanationLangProvider.notifier).state = v;
                await ref.read(tokenStorageProvider).setExplanationLanguage(v);
              },
            ),
          ),
          const Divider(height: 28),
          EsamTextField(controller: _urlCtrl, label: 'Backend API Base URL'),
          const SizedBox(height: 10),
          EsamSecondaryButton(
            label: 'Save Server URL',
            onPressed: () async {
              await ref.read(tokenStorageProvider).setApiBaseUrl(_urlCtrl.text);
              if (context.mounted) showEsamToast(context, 'Server URL updated');
            },
          ),
          const SizedBox(height: 24),
          EsamPrimaryButton(label: 'Sign Out', onPressed: _logout, icon: Icons.logout),
        ],
      ),
    );
  }
}

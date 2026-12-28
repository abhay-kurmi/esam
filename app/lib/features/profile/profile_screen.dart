import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/esam_theme.dart';
import '../../core/widgets/esam_components.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _nameCtrl = TextEditingController();
  bool _saving = false;

  Future<void> _updateName() async {
    if (_nameCtrl.text.trim().length < 2) return;
    setState(() => _saving = true);
    try {
      await ref.read(apiClientProvider).patch('/users/me', data: {'full_name': _nameCtrl.text.trim()});
      ref.invalidate(userMeProvider);
      if (mounted) showEsamToast(context, 'Profile updated');
    } catch (e) {
      if (mounted) showEsamToast(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(userMeProvider).valueOrNull;
    if (_nameCtrl.text.isEmpty && user?['full_name'] != null) {
      _nameCtrl.text = user!['full_name'];
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(EsamSpacing.md),
        children: [
          Center(
            child: CircleAvatar(
              radius: 40,
              backgroundColor: EsamColors.primary,
              child: Text(
                (user?['cefr_level'] ?? 'A1').toString(),
                style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Center(child: Text(user?['email'] ?? '', style: Theme.of(context).textTheme.bodyMedium)),
          const SizedBox(height: 20),
          EsamTextField(controller: _nameCtrl, label: 'Full Name'),
          const SizedBox(height: 12),
          EsamPrimaryButton(label: 'Save Profile', loading: _saving, onPressed: _updateName),
          const SizedBox(height: 16),
          EsamSecondaryButton(label: 'Subscription & Pro', onPressed: () => context.push('/subscription'), icon: Icons.workspace_premium),
          const SizedBox(height: 10),
          EsamSecondaryButton(label: 'Help & Support', onPressed: () => context.push('/support'), icon: Icons.help_outline),
        ],
      ),
    );
  }
}

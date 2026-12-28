import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/esam_theme.dart';
import '../../core/widgets/esam_components.dart';

class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({super.key});

  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen> {
  Map<String, dynamic>? _overview;
  List<dynamic> _users = [];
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
      final api = ref.read(apiClientProvider);
      final ov = await api.get('/admin/overview');
      final us = await api.get('/admin/users');
      if (mounted) {
        setState(() {
          _overview = Map<String, dynamic>.from(ov);
          _users = List<dynamic>.from(us);
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ESAM Admin Dashboard')),
      body: _loading
          ? const Padding(padding: EdgeInsets.all(16), child: EsamSkeleton(height: 150))
          : _error != null
              ? EsamErrorState(message: _error!, onRetry: _load)
              : ListView(
                  padding: const EdgeInsets.all(EsamSpacing.md),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('System Health: ${_overview?['system_health']}', style: const TextStyle(color: EsamColors.success, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 8),
                            Text('Total Users: ${_overview?['total_users']}'),
                            Text('Total Conversations: ${_overview?['total_conversations']}'),
                            Text('Pro Subscriptions: ${_overview?['pro_subscriptions']}'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text('Registered Users', style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 8),
                    ..._users.map(
                      (u) => ListTile(
                        title: Text(u['full_name'] ?? u['email']),
                        subtitle: Text('${u['email']} • ${u['role']} • ${u['cefr_level']}'),
                        trailing: Icon(u['is_active'] == true ? Icons.check_circle : Icons.block, color: u['is_active'] == true ? EsamColors.success : EsamColors.error),
                      ),
                    ),
                  ],
                ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/esam_theme.dart';
import '../../core/widgets/esam_components.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  List<dynamic> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await ref.read(apiClientProvider).get('/notifications');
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
      appBar: AppBar(title: const Text('Notifications')),
      body: _loading
          ? const Padding(padding: EdgeInsets.all(16), child: EsamSkeleton(height: 80))
          : _items.isEmpty
              ? const Center(child: Text('No notifications.'))
              : ListView.separated(
                  padding: const EdgeInsets.all(EsamSpacing.md),
                  itemCount: _items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final n = _items[i];
                    return ListTile(
                      tileColor: Theme.of(context).cardColor,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(EsamRadius.md)),
                      leading: Icon(
                        n['is_read'] == true ? Icons.notifications_none : Icons.notifications_active,
                        color: n['is_read'] == true ? EsamColors.textSecondary : EsamColors.primary,
                      ),
                      title: Text(n['title']),
                      subtitle: Text(n['body']),
                      onTap: () async {
                        await ref.read(apiClientProvider).post('/notifications/${n['id']}/read');
                        _load();
                      },
                    );
                  },
                ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/esam_theme.dart';
import '../../core/widgets/esam_components.dart';

class SubscriptionScreen extends ConsumerStatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  ConsumerState<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends ConsumerState<SubscriptionScreen> {
  Map<String, dynamic>? _sub;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await ref.read(apiClientProvider).get('/subscription');
      if (mounted) setState(() => _sub = Map<String, dynamic>.from(data));
    } catch (e) {
      if (mounted) showEsamToast(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _activate(String planId) async {
    try {
      await ref.read(apiClientProvider).post('/subscription/verify', data: {
        'plan': planId,
        'purchase_token': 'play_store_token_${DateTime.now().millisecondsSinceEpoch}',
      });
      ref.invalidate(userMeProvider);
      _load();
      if (mounted) showEsamToast(context, 'Plan updated to $planId');
    } catch (e) {
      if (mounted) showEsamToast(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Subscription & Premium')),
      body: _loading
          ? const Padding(padding: EdgeInsets.all(16), child: EsamSkeleton(height: 150))
          : ListView(
              padding: const EdgeInsets.all(EsamSpacing.md),
              children: [
                Text('Current Tier: ${(_sub?['tier'] ?? 'free').toString().toUpperCase()}', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 14),
                ...((_sub?['plans'] as List?) ?? []).map(
                  (p) => Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p['name'], style: Theme.of(context).textTheme.titleLarge),
                          const SizedBox(height: 6),
                          ...((p['features'] as List?) ?? []).map((f) => Text('• $f')),
                          const SizedBox(height: 12),
                          EsamPrimaryButton(
                            label: p['id'] == _sub?['tier'] ? 'Active Plan' : 'Select ${p['name']}',
                            onPressed: p['id'] == _sub?['tier'] ? null : () => _activate(p['id']),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

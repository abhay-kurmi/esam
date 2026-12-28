import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/esam_theme.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    final storage = ref.read(tokenStorageProvider);
    final savedTheme = await storage.getThemeMode();
    ref.read(themeModeProvider.notifier).state = savedTheme == 'light' ? ThemeMode.light : ThemeMode.dark;
    ref.read(explanationLangProvider.notifier).state = await storage.getExplanationLanguage();

    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    final token = await storage.getAccessToken();
    if (token != null && token.isNotEmpty) {
      context.go('/dashboard');
    } else {
      context.go('/onboarding');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.asset('assets/branding/esam_logo.png', width: 96, height: 96),
            ),
            const SizedBox(height: 20),
            Text('ESAM', style: Theme.of(context).textTheme.displayLarge),
            const SizedBox(height: 6),
            Text('Your AI English Learning Companion', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 28),
            const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 2.5, color: EsamColors.primary)),
          ],
        ),
      ),
    );
  }
}

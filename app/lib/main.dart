import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/providers/app_providers.dart';
import 'core/router/app_router.dart';
import 'core/theme/esam_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: EsamApp()));
}

class EsamApp extends ConsumerWidget {
  const EsamApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp.router(
      title: 'ESAM',
      debugShowCheckedModeBanner: false,
      theme: EsamTheme.lightTheme(),
      darkTheme: EsamTheme.darkTheme(),
      themeMode: themeMode,
      routerConfig: esamRouter,
    );
  }
}

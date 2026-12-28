import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/api_client.dart';
import '../storage/token_storage.dart';

final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());

final apiClientProvider = Provider<EsamApiClient>((ref) {
  return EsamApiClient(ref.watch(tokenStorageProvider));
});

final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.dark);

final explanationLangProvider = StateProvider<String>((ref) => 'en');

final userMeProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  final storage = ref.watch(tokenStorageProvider);
  final token = await storage.getAccessToken();
  if (token == null || token.isEmpty) return null;
  final api = ref.watch(apiClientProvider);
  try {
    final data = await api.get('/users/me');
    return Map<String, dynamic>.from(data);
  } catch (_) {
    return null;
  }
});

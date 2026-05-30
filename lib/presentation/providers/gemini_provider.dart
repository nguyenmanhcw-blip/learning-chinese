import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/gemini_service.dart';
import '../../core/services/api_key_service.dart';

final geminiServiceProvider = Provider<GeminiService>((ref) {
  final apiKeyService = ref.watch(apiKeyServiceProvider);
  return GeminiService(apiKeyService: apiKeyService);
});

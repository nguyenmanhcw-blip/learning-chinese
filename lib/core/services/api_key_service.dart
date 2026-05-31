import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiKeyService {
  // Gemini Keys
  static const String _key1 = 'api_key_1';
  static const String _key2 = 'api_key_2';
  static const String _key3 = 'api_key_3';
  static const String _defaultKey = '';
  static const String _isGeminiEnabledKey = 'is_gemini_enabled';

  // Groq Keys
  static const String _groqKeyStr = 'groq_api_key';
  static const String _defaultGroqKey = '';
  static const String _isGroqEnabledKey = 'is_groq_enabled';

  // Deepseek Keys
  static const String _deepseekKeyStr = 'deepseek_api_key';
  static const String _defaultDeepseekKey = '';
  static const String _isDeepseekEnabledKey = 'is_deepseek_enabled';

  // Groq Quota Tracking
  static const String _groqRemainingRequestsKey = 'groq_remaining_requests';
  static const String _groqRemainingTokensKey = 'groq_remaining_tokens';

  Future<ApiConfig> getConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      final k1 = prefs.getString(_key1) ?? _defaultKey;
      final k2 = prefs.getString(_key2) ?? '';
      final k3 = prefs.getString(_key3) ?? '';
      final isGeminiEnabled = prefs.getBool(_isGeminiEnabledKey) ?? true;

      final groqKey = prefs.getString(_groqKeyStr) ?? _defaultGroqKey;
      final isGroqEnabled = prefs.getBool(_isGroqEnabledKey) ?? true;

      final deepseekKey = prefs.getString(_deepseekKeyStr) ?? _defaultDeepseekKey;
      final isDeepseekEnabled = prefs.getBool(_isDeepseekEnabledKey) ?? true;

      return ApiConfig(
        geminiKeys: [k1, k2, k3],
        isGeminiEnabled: isGeminiEnabled,
        groqKey: groqKey,
        isGroqEnabled: isGroqEnabled,
        deepseekKey: deepseekKey,
        isDeepseekEnabled: isDeepseekEnabled,
      );
    } catch (e) {
      return ApiConfig(
        geminiKeys: [_defaultKey, '', ''],
        isGeminiEnabled: true,
        groqKey: _defaultGroqKey,
        isGroqEnabled: true,
        deepseekKey: _defaultDeepseekKey,
        isDeepseekEnabled: true,
      );
    }
  }

  Future<void> saveConfig(ApiConfig config) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      if (config.geminiKeys.isNotEmpty) await prefs.setString(_key1, config.geminiKeys[0].trim());
      if (config.geminiKeys.length > 1) await prefs.setString(_key2, config.geminiKeys[1].trim());
      if (config.geminiKeys.length > 2) await prefs.setString(_key3, config.geminiKeys[2].trim());
      await prefs.setBool(_isGeminiEnabledKey, config.isGeminiEnabled);

      await prefs.setString(_groqKeyStr, config.groqKey.trim());
      await prefs.setBool(_isGroqEnabledKey, config.isGroqEnabled);

      await prefs.setString(_deepseekKeyStr, config.deepseekKey.trim());
      await prefs.setBool(_isDeepseekEnabledKey, config.isDeepseekEnabled);
    } catch (e) {
      // Ignore
    }
  }

  Future<void> saveGroqQuota(int remainingRequests, int remainingTokens) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_groqRemainingRequestsKey, remainingRequests);
    await prefs.setInt(_groqRemainingTokensKey, remainingTokens);
  }

  Future<Map<String, int>> getGroqQuota() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'requests': prefs.getInt(_groqRemainingRequestsKey) ?? -1,
      'tokens': prefs.getInt(_groqRemainingTokensKey) ?? -1,
    };
  }
}

class ApiConfig {
  final List<String> geminiKeys;
  final bool isGeminiEnabled;
  
  final String groqKey;
  final bool isGroqEnabled;

  final String deepseekKey;
  final bool isDeepseekEnabled;

  ApiConfig({
    required this.geminiKeys,
    required this.isGeminiEnabled,
    required this.groqKey,
    required this.isGroqEnabled,
    required this.deepseekKey,
    required this.isDeepseekEnabled,
  });
}

final apiKeyServiceProvider = Provider<ApiKeyService>((ref) {
  return ApiKeyService();
});

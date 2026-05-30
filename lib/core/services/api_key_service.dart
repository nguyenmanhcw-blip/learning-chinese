import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiKeyService {
  static const String _key1 = 'api_key_1';
  static const String _key2 = 'api_key_2';
  static const String _key3 = 'api_key_3';
  // Giữ nguyên key cũ làm default để user không bị gián đoạn nếu chưa cài đặt
  static const String _defaultKey = 'AIzaSyBdpcTXm4cSeESYfK6jDbVjTXImRVo5yco';

  Future<List<String>> getKeys() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final k1 = prefs.getString(_key1) ?? _defaultKey;
      final k2 = prefs.getString(_key2) ?? '';
      final k3 = prefs.getString(_key3) ?? '';
      return [k1, k2, k3];
    } catch (e) {
      return [_defaultKey, '', ''];
    }
  }

  Future<void> saveKeys(String k1, String k2, String k3) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key1, k1.trim());
      await prefs.setString(_key2, k2.trim());
      await prefs.setString(_key3, k3.trim());
    } catch (e) {
      // Ignore
    }
  }
}

final apiKeyServiceProvider = Provider<ApiKeyService>((ref) {
  return ApiKeyService();
});

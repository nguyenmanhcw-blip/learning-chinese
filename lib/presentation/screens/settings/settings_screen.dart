import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/api_key_service.dart';
import '../../../core/constants/colors.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final TextEditingController _key1Controller = TextEditingController();
  final TextEditingController _key2Controller = TextEditingController();
  final TextEditingController _key3Controller = TextEditingController();
  final TextEditingController _groqController = TextEditingController();
  final TextEditingController _deepseekController = TextEditingController();

  bool _isGroqEnabled = true;
  bool _isDeepseekEnabled = true;
  bool _isGeminiEnabled = true;

  bool _isLoading = true;
  String _deepseekBalance = '';
  int _groqRequests = -1;
  int _groqTokens = -1;

  @override
  void initState() {
    super.initState();
    _loadKeys();
  }

  Future<void> _loadKeys() async {
    final apiKeyService = ref.read(apiKeyServiceProvider);
    final config = await apiKeyService.getConfig();
    setState(() {
      _key1Controller.text = config.geminiKeys.isNotEmpty ? config.geminiKeys[0] : '';
      _key2Controller.text = config.geminiKeys.length > 1 ? config.geminiKeys[1] : '';
      _key3Controller.text = config.geminiKeys.length > 2 ? config.geminiKeys[2] : '';
      _isGeminiEnabled = config.isGeminiEnabled;

      _groqController.text = config.groqKey;
      _isGroqEnabled = config.isGroqEnabled;

      _deepseekController.text = config.deepseekKey;
      _isDeepseekEnabled = config.isDeepseekEnabled;

      _isLoading = false;
    });

    final groqQuota = await apiKeyService.getGroqQuota();
    if (mounted) {
      setState(() {
        _groqRequests = groqQuota['requests'] ?? -1;
        _groqTokens = groqQuota['tokens'] ?? -1;
      });
    }

    if (config.deepseekKey.trim().isNotEmpty) {
      _fetchDeepseekBalance(config.deepseekKey.trim());
    }
  }

  Future<void> _fetchDeepseekBalance(String key) async {
    try {
      final response = await http.get(
        Uri.parse('https://api.deepseek.com/user/balance'),
        headers: {'Authorization': 'Bearer $key'},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['is_available'] == true && data['balance_infos'] != null && data['balance_infos'].isNotEmpty) {
          final info = data['balance_infos'][0];
          if (mounted) {
            setState(() {
              _deepseekBalance = '${info['total_balance']} ${info['currency']}';
            });
          }
        }
      }
    } catch (e) {
      // ignore
    }
  }

  Future<void> _saveKeys() async {
    final apiKeyService = ref.read(apiKeyServiceProvider);
    await apiKeyService.saveConfig(
      ApiConfig(
        geminiKeys: [
          _key1Controller.text,
          _key2Controller.text,
          _key3Controller.text,
        ],
        isGeminiEnabled: _isGeminiEnabled,
        groqKey: _groqController.text,
        isGroqEnabled: _isGroqEnabled,
        deepseekKey: _deepseekController.text,
        isDeepseekEnabled: _isDeepseekEnabled,
      ),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã lưu cấu hình AI!'),
          backgroundColor: AppColors.primary,
        ),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _key1Controller.dispose();
    _key2Controller.dispose();
    _key3Controller.dispose();
    _groqController.dispose();
    _deepseekController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Cài đặt AI Orchestrator',
          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textPrimary),
        ),
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    "Trạm điều phối Đa mô hình AI",
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "Hệ thống sẽ thử gọi AI theo thứ tự: Groq ➔ Deepseek ➔ Gemini. Nếu một AI bị tắt hoặc bị lỗi giới hạn, hệ thống tự động chuyển sang AI tiếp theo.",
                    style: TextStyle(fontSize: 15, color: AppColors.textSecondary, height: 1.4),
                  ),
                  const SizedBox(height: 32),

                  // Groq Section
                  _buildSectionHeader("1. Groq (Llama 3 / Gemma)", _isGroqEnabled, (val) => setState(() => _isGroqEnabled = val)),
                  if (_isGroqEnabled) ...[
                    const SizedBox(height: 12),
                    _buildKeyTextField(
                      controller: _groqController,
                      label: "Groq API Key",
                      icon: Icons.bolt,
                    ),
                    if (_groqRequests != -1) ...[
                      const SizedBox(height: 8),
                      Text(
                        "Quota còn lại trong phút: $_groqRequests requests / $_groqTokens tokens",
                        style: const TextStyle(fontSize: 13, color: AppColors.secondary, fontStyle: FontStyle.italic),
                      ),
                    ]
                  ],
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 16),

                  // Deepseek Section
                  _buildSectionHeader("2. Deepseek (deepseek-chat)", _isDeepseekEnabled, (val) => setState(() => _isDeepseekEnabled = val)),
                  if (_isDeepseekEnabled) ...[
                    const SizedBox(height: 12),
                    _buildKeyTextField(
                      controller: _deepseekController,
                      label: "Deepseek API Key",
                      icon: Icons.psychology,
                    ),
                    if (_deepseekBalance.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        "Số dư tài khoản: $_deepseekBalance",
                        style: const TextStyle(fontSize: 13, color: AppColors.secondary, fontStyle: FontStyle.italic),
                      ),
                    ]
                  ],
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 16),

                  // Gemini Section
                  _buildSectionHeader("3. Gemini (Fallback)", _isGeminiEnabled, (val) => setState(() => _isGeminiEnabled = val)),
                  if (_isGeminiEnabled) ...[
                    const SizedBox(height: 12),
                    _buildKeyTextField(
                      controller: _key1Controller,
                      label: "Gemini Key 1 (Mặc định)",
                      icon: Icons.vpn_key,
                    ),
                    const SizedBox(height: 16),
                    _buildKeyTextField(
                      controller: _key2Controller,
                      label: "Gemini Key 2 (Dự phòng 1)",
                      icon: Icons.vpn_key_outlined,
                    ),
                    const SizedBox(height: 16),
                    _buildKeyTextField(
                      controller: _key3Controller,
                      label: "Gemini Key 3 (Dự phòng 2)",
                      icon: Icons.vpn_key_outlined,
                    ),
                  ],

                  const SizedBox(height: 40),
                  ElevatedButton(
                    onPressed: _saveKeys,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 2,
                    ),
                    child: const Text(
                      "Lưu thay đổi",
                      style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildSectionHeader(String title, bool isEnabled, ValueChanged<bool> onChanged) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
        ),
        Switch(
          value: isEnabled,
          onChanged: onChanged,
          activeColor: AppColors.primary,
        ),
      ],
    );
  }

  Widget _buildKeyTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
  }) {
    return TextField(
      controller: controller,
      style: const TextStyle(fontSize: 16),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: AppColors.textSecondary),
        prefixIcon: Icon(icon, color: AppColors.primary),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.grey.shade300, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.grey.shade300, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
      ),
    );
  }
}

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
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadKeys();
  }

  Future<void> _loadKeys() async {
    final apiKeyService = ref.read(apiKeyServiceProvider);
    final keys = await apiKeyService.getKeys();
    setState(() {
      _key1Controller.text = keys[0];
      _key2Controller.text = keys.length > 1 ? keys[1] : '';
      _key3Controller.text = keys.length > 2 ? keys[2] : '';
      _isLoading = false;
    });
  }

  Future<void> _saveKeys() async {
    final apiKeyService = ref.read(apiKeyServiceProvider);
    await apiKeyService.saveKeys(
      _key1Controller.text,
      _key2Controller.text,
      _key3Controller.text,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã lưu cấu hình API Key!'),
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Cài đặt',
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
                    "Cấu hình Gemini API Keys",
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "Hệ thống sử dụng chiến thuật Sequential Fallback: Mặc định gọi Key 1. Nếu Key 1 hết hạn ngạch hoặc lỗi, sẽ tự động dùng Key 2, rồi Key 3 để đảm bảo trải nghiệm học không bị gián đoạn.",
                    style: TextStyle(fontSize: 15, color: AppColors.textSecondary, height: 1.4),
                  ),
                  const SizedBox(height: 32),
                  _buildKeyTextField(
                    controller: _key1Controller,
                    label: "API Key 1 (Mặc định)",
                    icon: Icons.vpn_key,
                  ),
                  const SizedBox(height: 20),
                  _buildKeyTextField(
                    controller: _key2Controller,
                    label: "API Key 2 (Dự phòng 1)",
                    icon: Icons.vpn_key_outlined,
                  ),
                  const SizedBox(height: 20),
                  _buildKeyTextField(
                    controller: _key3Controller,
                    label: "API Key 3 (Dự phòng 2)",
                    icon: Icons.vpn_key_outlined,
                  ),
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

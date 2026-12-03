import 'package:flutter/material.dart';
import '../constants/api_endpoints.dart';
import '../constants/app_colors.dart';
import '../storage/secure_storage_service.dart';
import 'app_button.dart';
import 'app_text_field.dart';

class ServerConfigDialog extends StatefulWidget {
  final String initialUrl;
  final SecureStorageService storage;

  const ServerConfigDialog({
    super.key,
    required this.initialUrl,
    required this.storage,
  });

  static Future<String?> show(
    BuildContext context, {
    required SecureStorageService storage,
    required String initialUrl,
  }) {
    return showDialog<String>(
      context: context,
      builder: (_) => ServerConfigDialog(
        initialUrl: initialUrl,
        storage: storage,
      ),
    );
  }

  @override
  State<ServerConfigDialog> createState() => _ServerConfigDialogState();
}

class _ServerConfigDialogState extends State<ServerConfigDialog> {
  late final TextEditingController _urlController;
  String? _urlError;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: widget.initialUrl);
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  String? _validateBaseUrl(String raw) {
    final trimmed = raw.trim().replaceAll(RegExp(r'/+$'), '');
    if (trimmed.isEmpty) {
      return 'Alamat server wajib diisi.';
    }
    final uri = Uri.tryParse(trimmed);
    final isValidScheme = uri?.scheme == 'http' || uri?.scheme == 'https';
    if (uri == null || !isValidScheme || uri.host.isEmpty) {
      return 'Gunakan URL lengkap dengan awalan http:// atau https://.';
    }
    return null;
  }

  Future<void> _handleSave() async {
    final error = _validateBaseUrl(_urlController.text);
    if (error != null) {
      setState(() => _urlError = error);
      return;
    }

    final normalized = _urlController.text.trim().replaceAll(RegExp(r'/+$'), '');
    if (normalized == ApiEndpoints.productionBaseUrl) {
      await widget.storage.clearBaseUrl();
    } else {
      await widget.storage.setBaseUrl(normalized);
    }
    if (mounted) {
      Navigator.of(context).pop(normalized);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      backgroundColor: AppColors.surface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pengaturan Alamat Server',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: AppColors.forest,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Server default mengarah ke ${ApiEndpoints.productionBaseUrl}. Untuk pengujian lokal, masukkan http://10.0.2.2:3000 (emulator) atau IP lokal PC Anda.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _urlController,
                label: 'Base URL Server',
                hint: ApiEndpoints.productionBaseUrl,
                keyboardType: TextInputType.url,
                errorText: _urlError,
                onChanged: (_) {
                  if (_urlError != null) {
                    setState(() => _urlError = null);
                  }
                },
              ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () {
                    _urlController.text = ApiEndpoints.productionBaseUrl;
                    setState(() => _urlError = null);
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(44, 44),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    foregroundColor: AppColors.forest,
                  ),
                  child: const Text(
                    'Reset ke server produksi',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.forest,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: AppButton.ghost(
                      label: 'Batal',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppButton(
                      label: 'Simpan',
                      onPressed: _handleSave,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import 'app_text_field.dart';

class RejectionReasonDialog extends StatefulWidget {
  final String title;
  final String message;

  const RejectionReasonDialog({
    super.key,
    required this.title,
    this.message = 'Sertakan alasan penolakan secara jelas sebagai catatan audit.',
  });

  static Future<String?> show(
    BuildContext context, {
    required String title,
    String? message,
  }) {
    return showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (context) => RejectionReasonDialog(
        title: title,
        message: message ?? 'Sertakan alasan penolakan secara jelas sebagai catatan audit.',
      ),
    );
  }

  @override
  State<RejectionReasonDialog> createState() => _RejectionReasonDialogState();
}

class _RejectionReasonDialogState extends State<RejectionReasonDialog> {
  final TextEditingController _reasonController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      Navigator.of(context).pop(_reasonController.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.message,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _reasonController,
                label: 'Alasan Penolakan',
                hint: 'Contoh: Pos anggaran ini belum dialokasikan untuk kegiatan lapangan.',
                maxLines: 3,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                validator: (val) {
                  if (val == null || val.trim().length < 5) {
                    return 'Alasan wajib diisi minimal 5 karakter.';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.statusRejectedText,
            foregroundColor: AppColors.onPrimary,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          onPressed: _submit,
          child: const Text('Tolak'),
        ),
      ],
    );
  }
}

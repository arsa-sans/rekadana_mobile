import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/error_sanitizer.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/currency_input_field.dart';
import '../member_service.dart';
import '../models/event_model.dart';
import '../models/organization_model.dart';
import '../org_service.dart';

class OrgDialogs {
  static Future<OrganizationModel?> showCreateOrganizationDialog(
    BuildContext context,
    OrgService orgService,
  ) async {
    final nameCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool isSubmitting = false;
    String? dialogError;

    final created = await showModalBottomSheet<OrganizationModel>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) {
          final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + bottomInset),
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Buat Organisasi Baru',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Anda akan menjadi Ketua Kegiatan dan dapat mengundang Bendahara serta panitia lainnya.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (dialogError != null) ...[
                      _buildErrorBox(dialogError!),
                      const SizedBox(height: 12),
                    ],
                    AppTextField(
                      controller: nameCtrl,
                      label: 'Nama Organisasi',
                      hint: 'Contoh: OSIS SMK Merdeka 2',
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.done,
                      maxLength: 80,
                      validator: (v) {
                        if (v == null || v.trim().length < 3) {
                          return 'Nama organisasi minimal 3 karakter.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: AppButton.ghost(
                            label: 'Batal',
                            onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: AppButton(
                            label: 'Buat Organisasi',
                            isLoading: isSubmitting,
                            onPressed: () async {
                              if (!formKey.currentState!.validate()) return;
                              setSheetState(() {
                                isSubmitting = true;
                                dialogError = null;
                              });
                              try {
                                final org = await orgService.createOrganization(
                                  name: nameCtrl.text.trim(),
                                );
                                if (ctx.mounted) Navigator.pop(ctx, org);
                              } catch (e) {
                                setSheetState(() {
                                  isSubmitting = false;
                                  dialogError = ErrorSanitizer.friendlyMessage(e);
                                });
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    nameCtrl.dispose();
    return created;
  }

  static Future<({OrganizationModel organization, bool alreadyMember})?>
      showJoinOrganizationDialog(
    BuildContext context,
    MemberService memberService,
  ) async {
    final codeCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool isSubmitting = false;
    String? dialogError;

    final result = await showModalBottomSheet<
        ({OrganizationModel organization, bool alreadyMember})>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) {
          final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + bottomInset),
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Gabung dengan Kode Undangan',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Masukkan kode undangan yang dibagikan oleh Ketua Kegiatan organisasi.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (dialogError != null) ...[
                      _buildErrorBox(dialogError!),
                      const SizedBox(height: 12),
                    ],
                    AppTextField(
                      controller: codeCtrl,
                      label: 'Kode Undangan',
                      hint: 'Masukkan kode undangan tim',
                      textCapitalization: TextCapitalization.characters,
                      textInputAction: TextInputAction.done,
                      maxLength: 32,
                      validator: (v) {
                        if (v == null || v.trim().length < 4) {
                          return 'Kode undangan minimal 4 karakter.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: AppButton.ghost(
                            label: 'Batal',
                            onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: AppButton(
                            label: 'Gabung',
                            isLoading: isSubmitting,
                            onPressed: () async {
                              if (!formKey.currentState!.validate()) return;
                              setSheetState(() {
                                isSubmitting = true;
                                dialogError = null;
                              });
                              try {
                                final joined = await memberService.joinByInviteCode(
                                  codeCtrl.text.trim(),
                                );
                                if (ctx.mounted) Navigator.pop(ctx, joined);
                              } catch (e) {
                                setSheetState(() {
                                  isSubmitting = false;
                                  dialogError = ErrorSanitizer.friendlyMessage(e);
                                });
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    codeCtrl.dispose();
    return result;
  }

  static Future<EventModel?> showCreateEventDialog(
    BuildContext context,
    OrgService orgService,
    String orgId,
  ) async {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final fundsCtrl = TextEditingController();
    final participantsCtrl = TextEditingController(text: '0');
    final formKey = GlobalKey<FormState>();
    bool isSubmitting = false;
    String? dialogError;

    final created = await showModalBottomSheet<EventModel>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) {
          final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + bottomInset),
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Buat Kegiatan Baru',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (dialogError != null) ...[
                      _buildErrorBox(dialogError!),
                      const SizedBox(height: 12),
                    ],
                    AppTextField(
                      controller: nameCtrl,
                      label: 'Nama Kegiatan',
                      hint: 'Contoh: LDKS 2026',
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      maxLength: 100,
                      validator: (v) {
                        if (v == null || v.trim().length < 3) {
                          return 'Nama kegiatan minimal 3 karakter.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: descCtrl,
                      label: 'Deskripsi Kegiatan (opsional)',
                      hint: 'Ringkasan tujuan kegiatan',
                      textCapitalization: TextCapitalization.sentences,
                      maxLines: 2,
                      maxLength: 400,
                    ),
                    const SizedBox(height: 12),
                    CurrencyInputField(
                      controller: fundsCtrl,
                      label: 'Pagu Dana Tersedia (Rp)',
                      helperText: 'Alokasi pagu dana kas organisasi',
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: participantsCtrl,
                      label: 'Target Peserta',
                      hint: '0',
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      maxLength: 6,
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: AppButton.ghost(
                            label: 'Batal',
                            onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: AppButton(
                            label: 'Simpan Kegiatan',
                            isLoading: isSubmitting,
                            onPressed: () async {
                              if (!formKey.currentState!.validate()) return;
                              setSheetState(() {
                                isSubmitting = true;
                                dialogError = null;
                              });
                              try {
                                final cleanFunds = CurrencyFormatter.cleanToNumeric(
                                  fundsCtrl.text,
                                );
                                final participants =
                                    int.tryParse(participantsCtrl.text.trim()) ?? 0;
                                final ev = await orgService.createEvent(
                                  orgId,
                                  name: nameCtrl.text.trim(),
                                  description: descCtrl.text.trim(),
                                  participantCount: participants,
                                  availableFunds: cleanFunds.isEmpty ? '0' : cleanFunds,
                                );
                                if (ctx.mounted) Navigator.pop(ctx, ev);
                              } catch (e) {
                                setSheetState(() {
                                  isSubmitting = false;
                                  dialogError = ErrorSanitizer.friendlyMessage(e);
                                });
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    nameCtrl.dispose();
    descCtrl.dispose();
    fundsCtrl.dispose();
    participantsCtrl.dispose();
    return created;
  }

  static Widget _buildErrorBox(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.statusRejectedBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.statusRejectedBorder),
      ),
      child: Text(
        message,
        style: const TextStyle(fontSize: 12, color: AppColors.statusRejectedText),
      ),
    );
  }
}

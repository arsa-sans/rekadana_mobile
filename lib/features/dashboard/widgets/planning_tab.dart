import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/scenario_comparison_chart.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../core/widgets/workflow_stepper_card.dart';
import '../../organization/models/budget_version_model.dart';
import '../../organization/models/event_model.dart';
import '../../organization/models/organization_model.dart';
import '../../scenarios/models/scenario_model.dart';

class PlanningTab extends StatelessWidget {
  final OrganizationModel organization;
  final List<EventModel> events;
  final EventModel? activeEvent;
  final List<ScenarioModel> scenarios;
  final List<BudgetVersionModel> budgetVersions;
  final String? currentUserId;
  final bool isLoading;
  final String? errorMessage;
  final Future<void> Function() onRefresh;
  final ValueChanged<EventModel> onSelectEvent;
  final VoidCallback onCreateEvent;
  final VoidCallback onOpenScenarios;
  final VoidCallback onOpenBudgetVersions;
  final void Function(BudgetVersionModel version) onOpenBudgetVersionDetail;

  const PlanningTab({
    super.key,
    required this.organization,
    required this.events,
    required this.activeEvent,
    required this.scenarios,
    required this.budgetVersions,
    required this.currentUserId,
    required this.isLoading,
    required this.errorMessage,
    required this.onRefresh,
    required this.onSelectEvent,
    required this.onCreateEvent,
    required this.onOpenScenarios,
    required this.onOpenBudgetVersions,
    required this.onOpenBudgetVersionDetail,
  });

  BudgetVersionModel? get _reviewableSubmittedVersion {
    for (final version in budgetVersions) {
      if (version.isSubmitted &&
          (currentUserId == null || version.submittedBy != currentUserId)) {
        return version;
      }
    }
    return null;
  }

  BudgetVersionModel? get _latestVersion {
    if (budgetVersions.isEmpty) return null;
    for (final version in budgetVersions) {
      if (version.isApproved) return version;
    }
    return budgetVersions.first;
  }

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        color: AppColors.forest,
        child: isLoading
            ? const SingleChildScrollView(
                physics: AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(16, 12, 16, 32),
                child: PlanningTabSkeleton(includeEventCard: true),
              )
            : errorMessage != null
                ? ErrorStateView(
                    message: errorMessage!,
                    onRetry: onRefresh,
                  )
                : ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                      EmptyStateView(
                        icon: PhosphorIconsDuotone.calendarCheck,
                        title: 'Belum Ada Kegiatan',
                        description: organization.isKetua
                            ? 'Buat kegiatan pertama organisasi untuk mulai membandingkan skenario biaya dan menyusun RAB.'
                            : 'Ketua Kegiatan belum menambahkan kegiatan untuk organisasi ini.',
                        actionLabel:
                            organization.isKetua ? 'Buat Kegiatan Baru' : null,
                        onAction: organization.isKetua ? onCreateEvent : null,
                      ),
                    ],
                  ),
      );
    }

    final selectedEvent = activeEvent ?? events.first;
    final reviewableVersion = _reviewableSubmittedVersion;
    final activeScenarios = scenarios.where((s) => !s.isArchived).toList();
    final availableFunds = double.tryParse(selectedEvent.availableFunds) ?? 0;

    return RefreshIndicator(
      onRefresh: onRefresh,
      color: AppColors.forest,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          _buildEventsSection(selectedEvent),
          const SizedBox(height: 14),
          if (isLoading)
            const PlanningTabSkeleton(includeEventCard: false)
          else if (errorMessage != null &&
              scenarios.isEmpty &&
              budgetVersions.isEmpty)
            ErrorStateView(
              message: errorMessage!,
              onRetry: onRefresh,
            )
          else ...[
            if (errorMessage != null)
              InlineErrorBanner(
                message: errorMessage!,
                onRetry: onRefresh,
              ),
            _buildLifecycleStepper(),
            const SizedBox(height: 14),
            if (organization.isBendahara && reviewableVersion != null) ...[
              _buildBendaharaBudgetBanner(reviewableVersion),
              const SizedBox(height: 14),
            ],
            if (activeScenarios.length >= 2) ...[
              ScenarioComparisonChart(
                scenarios: activeScenarios,
                availableFunds: availableFunds,
              ),
              const SizedBox(height: 14),
            ],
            _buildScenarioLabCard(selectedEvent),
            const SizedBox(height: 14),
            _buildBudgetVersionsCard(selectedEvent),
          ],
        ],
      ),
    );
  }

  Widget _buildLifecycleStepper() {
    final hasScenarios = scenarios.isNotEmpty;
    final hasSubmitted = budgetVersions.any((v) => v.isSubmitted);
    final hasApproved = budgetVersions.any((v) => v.isApproved);
    final hasRejectedOnly =
        !hasApproved && !hasSubmitted && budgetVersions.any((v) => v.isRejected);

    final badgeLabel = hasApproved
        ? 'RAB Aktif'
        : hasSubmitted
            ? 'Menunggu Bendahara'
            : hasRejectedOnly
                ? 'Perlu Revisi'
                : hasScenarios
                    ? 'Simulasi'
                    : 'Tahap Awal';

    return WorkflowStepperCard(
      heading: 'Alur Penyusunan Anggaran',
      badgeText: badgeLabel,
      steps: [
        WorkflowStepItem(
          title: 'Simulasi di Scenario Lab',
          subtitle: hasScenarios
              ? '${scenarios.length} skenario biaya tersusun'
              : 'Susun opsi anggaran dan cek kecukupan pagu',
          isCompleted: hasScenarios,
          isActive: !hasScenarios,
        ),
        WorkflowStepItem(
          title: 'Ajukan ke Versi Anggaran',
          subtitle: (hasSubmitted || hasApproved)
              ? '${budgetVersions.length} versi diajukan Ketua'
              : 'Ajukan skenario terpilih menjadi draf RAB resmi',
          isCompleted: hasSubmitted || hasApproved,
          isActive: hasScenarios && !hasSubmitted && !hasApproved,
        ),
        WorkflowStepItem(
          title: hasRejectedOnly
              ? 'Ditolak Bendahara (Perlu Revisi)'
              : 'Persetujuan Bendahara',
          subtitle: hasApproved
              ? 'Anggaran resmi aktif sebagai batas pengajuan kas'
              : hasRejectedOnly
                  ? 'Perbaiki item di Scenario Lab lalu ajukan ulang'
                  : 'Bendahara meninjau rancangan dan memverifikasi pagu',
          isCompleted: hasApproved,
          isActive: hasSubmitted && !hasApproved,
          isRejected: hasRejectedOnly,
        ),
      ],
    );
  }

  Widget _buildEventsSection(EventModel selectedEvent) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Daftar Kegiatan',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Pilih kegiatan untuk melihat simulasi dan RAB.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (organization.isKetua) ...[
                  const SizedBox(width: 10),
                  AppButton.accent(
                    label: 'Buat',
                    icon: PhosphorIconsBold.plus,
                    size: AppButtonSize.compact,
                    fullWidth: false,
                    onPressed: onCreateEvent,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            ...events.asMap().entries.map((entry) {
              final idx = entry.key;
              final event = entry.value;
              final isSelected = event.id == selectedEvent.id;
              return Column(
                children: [
                  if (idx > 0) const Divider(height: 1),
                  InkWell(
                    onTap: () => onSelectEvent(event),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.mintSoft : null,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          PhosphorIcon(
                            isSelected
                                ? PhosphorIconsFill.radioButton
                                : PhosphorIconsRegular.circle,
                            size: 18,
                            color: isSelected
                                ? AppColors.forest
                                : AppColors.textMuted,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  event.name,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Pagu ${CurrencyFormatter.format(event.availableFunds)} · ${event.participantCount} peserta',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isSelected)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.forest,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'Aktif',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.onPrimary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildBendaharaBudgetBanner(BudgetVersionModel pendingVersion) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.forest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const PhosphorIcon(
                PhosphorIconsDuotone.sealCheck,
                size: 20,
                color: AppColors.growth,
                duotoneSecondaryColor: AppColors.mint,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'RAB v${pendingVersion.versionNumber} Menunggu Keputusan Anda',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Total diajukan ${CurrencyFormatter.format(pendingVersion.snapshotTotal)}. Tinjau kelengkapan item lalu setujui atau tolak dengan catatan audit.',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.mint,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          AppButton.accent(
            label: 'Tinjau & Putuskan v${pendingVersion.versionNumber}',
            icon: PhosphorIconsBold.checkCircle,
            size: AppButtonSize.compact,
            fullWidth: true,
            onPressed: () => onOpenBudgetVersionDetail(pendingVersion),
          ),
        ],
      ),
    );
  }

  Widget _buildScenarioLabCard(EventModel selectedEvent) {
    final activeScenarios = scenarios.where((s) => !s.isArchived).toList();
    final deficitCount = activeScenarios.where((s) => s.isDeficit).length;
    final submittedCount = activeScenarios.where((s) => s.isSubmitted).length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const PhosphorIcon(
                  PhosphorIconsDuotone.slidersHorizontal,
                  size: 20,
                  color: AppColors.forest,
                  duotoneSecondaryColor: AppColors.growth,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Scenario Lab',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        selectedEvent.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              activeScenarios.isEmpty
                  ? 'Belum ada skenario simulasi biaya. Buat beberapa opsi untuk membandingkan total biaya dan kecukupan pagu.'
                  : '${activeScenarios.length} skenario aktif ($submittedCount diajukan ke RAB, $deficitCount defisit).',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            if (activeScenarios.isNotEmpty) ...[
              const SizedBox(height: 12),
              ...activeScenarios.take(2).map((scenario) {
                final isDeficit = scenario.isDeficit;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.cloud,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isDeficit
                          ? AppColors.statusRejectedBorder
                          : AppColors.border,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          scenario.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        CurrencyFormatter.format(scenario.scenarioTotal),
                        style: AppTheme.moneyStyle.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: isDeficit
                              ? AppColors.statusRejectedText
                              : AppColors.forest,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
            const SizedBox(height: 10),
            AppButton(
              label: activeScenarios.isEmpty
                  ? 'Buat Simulasi Skenario'
                  : 'Buka Scenario Lab',
              icon: PhosphorIconsRegular.slidersHorizontal,
              size: AppButtonSize.compact,
              onPressed: onOpenScenarios,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBudgetVersionsCard(EventModel selectedEvent) {
    final latest = _latestVersion;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                PhosphorIcon(
                  PhosphorIconsDuotone.sealCheck,
                  size: 20,
                  color: AppColors.forest,
                  duotoneSecondaryColor: AppColors.growth,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Versi Anggaran Resmi (RAB)',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (latest == null)
              const Text(
                'Belum ada versi anggaran yang diajukan untuk kegiatan ini. Kirim skenario dari Scenario Lab untuk memulai persetujuan.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              )
            else ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.cloud,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Versi v${latest.versionNumber}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Total: ${CurrencyFormatter.format(latest.snapshotTotal)}',
                            style: AppTheme.moneyStyle.copyWith(fontSize: 13),
                          ),
                          if (latest.submittedByName != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              'Pengaju: ${latest.submittedByName}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(status: latest.status),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${budgetVersions.length} versi tercatat di ${selectedEvent.name}.',
                style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
            ],
            const SizedBox(height: 12),
            AppButton.ghost(
              label: 'Lihat Riwayat Versi Anggaran',
              icon: PhosphorIconsRegular.clockCounterClockwise,
              size: AppButtonSize.compact,
              onPressed: onOpenBudgetVersions,
            ),
          ],
        ),
      ),
    );
  }
}

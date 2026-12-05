import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/reka_motion.dart';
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
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            EmptyStateView(
              icon: PhosphorIconsDuotone.calendarCheck,
              title: 'Belum Ada Kegiatan',
              description: organization.isKetua
                  ? 'Buat kegiatan pertama organisasi untuk mulai membandingkan skenario biaya dan menyusun RAB.'
                  : 'Ketua Kegiatan belum menambahkan kegiatan untuk organisasi ini.',
              actionLabel: organization.isKetua ? 'Buat Kegiatan Baru' : null,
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
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          StaggeredEntrance(
            index: 0,
            child: _buildLifecycleStepper(),
          ),
          const SizedBox(height: 16),
          StaggeredEntrance(
            index: 1,
            child: _buildEventsSection(selectedEvent),
          ),
          const SizedBox(height: 16),
          if (isLoading && scenarios.isEmpty && budgetVersions.isEmpty)
            const ListCardSkeleton(itemCount: 2)
          else if (errorMessage != null &&
              scenarios.isEmpty &&
              budgetVersions.isEmpty)
            ErrorStateView(
              message: errorMessage!,
              onRetry: onRefresh,
            )
          else ...[
            if (organization.isBendahara && reviewableVersion != null) ...[
              StaggeredEntrance(
                index: 2,
                child: _buildBendaharaBudgetBanner(reviewableVersion),
              ),
              const SizedBox(height: 16),
            ],
            if (activeScenarios.length >= 2) ...[
              StaggeredEntrance(
                index: 3,
                child: ScenarioComparisonChart(
                  scenarios: activeScenarios,
                  availableFunds: availableFunds,
                ),
              ),
              const SizedBox(height: 16),
            ],
            StaggeredEntrance(
              index: 4,
              child: _buildScenarioLabCard(selectedEvent),
            ),
            const SizedBox(height: 16),
            StaggeredEntrance(
              index: 5,
              child: _buildBudgetVersionsCard(selectedEvent),
            ),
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
      heading: 'Alur Penyusunan Anggaran Kegiatan',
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
              ? '${budgetVersions.length} versi snapshot diajukan Ketua'
              : 'Bekukan skenario terbaik menjadi draf RAB resmi',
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
                  : 'Bendahara meninjau snapshot dan memverifikasi pagu',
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
                          color: AppColors.forest,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Pilih kegiatan aktif untuk meninjau skenario dan RAB-nya.',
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
            ...events.map((event) {
              final isSelected = event.id == selectedEvent.id;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: PressScaleFeedback(
                  child: Material(
                    color: isSelected ? AppColors.mint : AppColors.cloud,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      onTap: () => onSelectEvent(event),
                      borderRadius: BorderRadius.circular(10),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.forest
                                : AppColors.border,
                            width: isSelected ? 1.5 : 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    event.name,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.forest,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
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
                            if (event.description != null &&
                                event.description!.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                event.description!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 12,
                              runSpacing: 4,
                              children: [
                                Text(
                                  'Pagu Dana: ${CurrencyFormatter.format(event.availableFunds)}',
                                  style: AppTheme.moneyStyle.copyWith(
                                    fontSize: 12,
                                    color: AppColors.forest,
                                  ),
                                ),
                                Text(
                                  '${event.participantCount} peserta',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildBendaharaBudgetBanner(BudgetVersionModel pendingVersion) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.forest,
        borderRadius: BorderRadius.circular(12),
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
                  'Versi Anggaran v${pendingVersion.versionNumber} Menunggu Persetujuan',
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
            'Total rancangan ${CurrencyFormatter.format(pendingVersion.snapshotTotal)} diajukan untuk ${pendingVersion.snapshotParticipantCount} peserta.',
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
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: AppColors.mint,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const PhosphorIcon(
                    PhosphorIconsDuotone.slidersHorizontal,
                    size: 20,
                    color: AppColors.forest,
                    duotoneSecondaryColor: AppColors.growth,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Scenario Lab',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.forest,
                        ),
                      ),
                      Text(
                        'Kegiatan: ${selectedEvent.name}',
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
            const SizedBox(height: 12),
            Text(
              activeScenarios.isEmpty
                  ? 'Belum ada skenario simulasi biaya. Buat beberapa opsi untuk membandingkan total biaya dan kecukupan pagu.'
                  : '${activeScenarios.length} skenario aktif tersimpan ($submittedCount sudah diajukan ke RAB, $deficitCount berstatus defisit).',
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.cloud,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isDeficit
                          ? AppColors.statusRejectedBorder
                          : AppColors.border,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              scenario.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.forest,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${scenario.items.length} komponen biaya${scenario.isSubmitted ? '  |  Sudah diajukan' : ''}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            CurrencyFormatter.format(scenario.scenarioTotal),
                            style: AppTheme.moneyStyle.copyWith(
                              fontSize: 13,
                              color: AppColors.forest,
                            ),
                          ),
                          Text(
                            isDeficit ? 'Defisit' : 'Surplus',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: isDeficit
                                  ? AppColors.statusRejectedText
                                  : AppColors.statusApprovedText,
                            ),
                          ),
                        ],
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
                  : 'Buka & Bandingkan di Scenario Lab',
              icon: PhosphorIconsDuotone.slidersHorizontal,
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
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: AppColors.mint,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const PhosphorIcon(
                    PhosphorIconsDuotone.sealCheck,
                    size: 20,
                    color: AppColors.forest,
                    duotoneSecondaryColor: AppColors.growth,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Versi Anggaran Resmi (RAB)',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.forest,
                        ),
                      ),
                      Text(
                        'Snapshot resmi yang diajukan dan diputuskan Bendahara.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (latest == null)
              const Text(
                'Belum ada versi anggaran yang diajukan untuk kegiatan ini. Kirim salah satu skenario dari Scenario Lab untuk memulai persetujuan.',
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
                  borderRadius: BorderRadius.circular(8),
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
                              color: AppColors.forest,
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
                'Total ${budgetVersions.length} versi tercatat di ${selectedEvent.name}.',
                style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
            ],
            const SizedBox(height: 12),
            AppButton.ghost(
              label: 'Lihat Riwayat Versi Anggaran',
              icon: PhosphorIconsDuotone.clockCounterClockwise,
              size: AppButtonSize.compact,
              onPressed: onOpenBudgetVersions,
            ),
          ],
        ),
      ),
    );
  }
}

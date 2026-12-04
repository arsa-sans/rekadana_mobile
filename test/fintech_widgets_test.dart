import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rekadana_mobile/core/constants/app_theme.dart';
import 'package:rekadana_mobile/core/widgets/budget_allocation_chart.dart';
import 'package:rekadana_mobile/core/widgets/budget_hero_card.dart';
import 'package:rekadana_mobile/core/widgets/scenario_comparison_chart.dart';
import 'package:rekadana_mobile/core/widgets/shimmer_skeleton.dart';
import 'package:rekadana_mobile/core/widgets/workflow_stepper_card.dart';
import 'package:rekadana_mobile/features/auth/login_screen.dart';
import 'package:rekadana_mobile/features/auth/register_screen.dart';
import 'package:rekadana_mobile/features/organization/models/report_model.dart';
import 'package:rekadana_mobile/features/scenarios/models/scenario_model.dart';

void main() {
  group('Fintech widgets and 360px responsiveness', () {
    testWidgets('BudgetHeroCard toggles between Bar and Ring views without overflow', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const MediaQuery(
            data: MediaQueryData(
              size: Size(360, 760),
              textScaler: TextScaler.linear(2.0),
            ),
            child: Scaffold(
              body: SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: BudgetHeroCard(
                  hasActiveBudget: true,
                  activeBudgetVersionNumber: 2,
                  availableFunds: 15000000,
                  approvedBudget: 12000000,
                  actualNet: 4000000,
                  openCommitments: 2000000,
                  remainingControl: 6000000,
                  scenariosCount: 2,
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Total Anggaran Resmi'), findsOneWidget);
      expect(find.text('Aktif v2'), findsOneWidget);
      expect(find.text('Ring'), findsOneWidget);

      await tester.tap(find.text('Ring'));
      await tester.pumpAndSettle();

      expect(find.text('Bar'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('BudgetAllocationChart responds to pos row tap at 360px 200% text scale', (tester) async {
      final items = [
        BudgetItemBreakdownModel(
          budgetItemId: 'bi-1',
          name: 'Dekorasi & Panggung Utama',
          category: 'Perlengkapan',
          budgetTotal: '6000000',
          actualNet: '3000000',
          openCommitments: '500000',
          remaining: '2500000',
        ),
        BudgetItemBreakdownModel(
          budgetItemId: 'bi-2',
          name: 'Konsumsi Panitia Lapangan',
          category: 'Konsumsi',
          budgetTotal: '4000000',
          actualNet: '1000000',
          openCommitments: '0',
          remaining: '3000000',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 760),
              textScaler: TextScaler.linear(2.0),
            ),
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: BudgetAllocationChart(items: items),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('Distribusi & Serapan Pos Anggaran'), findsOneWidget);
      expect(find.text('Terserap'), findsOneWidget);

      await tester.tap(find.text('Dekorasi & Panggung Utama'));
      await tester.pumpAndSettle();

      expect(find.text('Porsi RAB'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ScenarioComparisonChart and WorkflowStepperCard render cleanly without overflow', (tester) async {
      const scenarios = [
        ScenarioModel(
          id: 'sc-1',
          name: 'Hemat',
          participantCount: 150,
          availableFunds: 12000000,
          scenarioTotal: 9500000,
          fundGap: 2500000,
          isDeficit: false,
          unfundedItemsCount: 0,
        ),
        ScenarioModel(
          id: 'sc-2',
          name: 'Penuh',
          participantCount: 150,
          availableFunds: 12000000,
          scenarioTotal: 13500000,
          fundGap: -1500000,
          isDeficit: true,
          unfundedItemsCount: 1,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const MediaQuery(
            data: MediaQueryData(
              size: Size(360, 760),
              textScaler: TextScaler.linear(1.5),
            ),
            child: Scaffold(
              body: SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: Column(
                  children: [
                    ScenarioComparisonChart(
                      scenarios: scenarios,
                      availableFunds: 12000000,
                    ),
                    SizedBox(height: 16),
                    WorkflowStepperCard(
                      heading: 'Alur Persetujuan Anggaran',
                      badgeText: 'Menunggu Bendahara',
                      steps: [
                        WorkflowStepItem(
                          title: 'Rancangan Disubmit',
                          subtitle: 'Oleh Ketua Kegiatan',
                          isCompleted: true,
                        ),
                        WorkflowStepItem(
                          title: 'Review Bendahara',
                          subtitle: 'Menunggu persetujuan kas',
                          isActive: true,
                        ),
                        WorkflowStepItem(
                          title: 'Anggaran Aktif',
                          subtitle: 'Siap menerima pengajuan kas',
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

      await tester.pumpAndSettle();
      expect(find.text('Perbandingan Skenario vs Pagu Dana'), findsOneWidget);
      expect(find.text('Alur Persetujuan Anggaran'), findsOneWidget);
      expect(find.text('Menunggu Bendahara'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Skeleton loaders build cleanly during loading state', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  DashboardSkeleton(),
                  SizedBox(height: 12),
                  ListCardSkeleton(itemCount: 2),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.takeException(), isNull);
    });

    testWidgets('LoginScreen navigates to RegisterScreen at 360x640 with 200% text scale', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const MediaQuery(
            data: MediaQueryData(
              size: Size(360, 640),
              textScaler: TextScaler.linear(2.0),
            ),
            child: LoginScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);

      await tester.ensureVisible(find.text('Daftar akun baru'));
      await tester.tap(find.text('Daftar akun baru'));
      await tester.pumpAndSettle();

      expect(find.byType(RegisterScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

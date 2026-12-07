import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:rekadana_mobile/core/constants/api_endpoints.dart';
import 'package:rekadana_mobile/core/constants/app_theme.dart';
import 'package:rekadana_mobile/core/network/api_client.dart';
import 'package:rekadana_mobile/core/widgets/app_button.dart';
import 'package:rekadana_mobile/core/widgets/shimmer_skeleton.dart';
import 'package:rekadana_mobile/core/widgets/state_views.dart';
import 'package:rekadana_mobile/features/approval/bendahara_review_screen.dart';
import 'package:rekadana_mobile/features/auth/auth_service.dart';
import 'package:rekadana_mobile/features/dashboard/main_shell_screen.dart';
import 'package:rekadana_mobile/features/dashboard/widgets/dashboard_tab.dart';
import 'package:rekadana_mobile/features/dashboard/widgets/planning_tab.dart';
import 'package:rekadana_mobile/features/dashboard/widgets/team_tab.dart';
import 'package:rekadana_mobile/features/expenses/expense_create_screen.dart';
import 'package:rekadana_mobile/features/expenses/expense_detail_screen.dart';
import 'package:rekadana_mobile/features/expenses/expense_list_screen.dart';
import 'package:rekadana_mobile/features/expenses/expense_service.dart';
import 'package:rekadana_mobile/features/expenses/models/budget_item_model.dart';
import 'package:rekadana_mobile/features/expenses/models/expense_request_model.dart';
import 'package:rekadana_mobile/features/organization/budget_service.dart';
import 'package:rekadana_mobile/features/organization/events_list_screen.dart';
import 'package:rekadana_mobile/features/organization/member_service.dart';
import 'package:rekadana_mobile/features/organization/models/budget_version_model.dart';
import 'package:rekadana_mobile/features/organization/models/event_model.dart';
import 'package:rekadana_mobile/features/organization/models/member_model.dart';
import 'package:rekadana_mobile/features/organization/models/organization_model.dart';
import 'package:rekadana_mobile/features/organization/models/report_model.dart';
import 'package:rekadana_mobile/features/organization/org_service.dart';
import 'package:rekadana_mobile/features/scenarios/models/scenario_model.dart';
import 'package:rekadana_mobile/features/scenarios/scenario_service.dart';

class _TrackingApiClient extends ApiClient {
  _TrackingApiClient() : super.forTesting();

  final List<({String method, String path, Map<String, dynamic>? query})> calls = [];
  dynamic nextGetResponse;

  @override
  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    calls.add((method: 'GET', path: path, query: queryParameters));
    return nextGetResponse;
  }
}

class _TrackingOrgService extends OrgService {
  int orgCalls = 0;
  int eventCalls = 0;
  final List<String> reportEventIds = [];
  Completer<List<EventModel>>? eventsCompleter;
  Completer<BudgetVsActualReportModel>? reportCompleter;

  List<OrganizationModel> organizations = [];
  List<EventModel> events = [];
  BudgetVsActualReportModel? report;

  @override
  Future<List<OrganizationModel>> getOrganizations() async {
    orgCalls++;
    return organizations;
  }

  @override
  Future<List<EventModel>> getEvents(String orgId) async {
    eventCalls++;
    if (eventsCompleter != null && !eventsCompleter!.isCompleted) {
      return eventsCompleter!.future;
    }
    return events;
  }

  @override
  Future<BudgetVsActualReportModel> getBudgetReport(String eventId) async {
    reportEventIds.add(eventId);
    if (reportCompleter != null && !reportCompleter!.isCompleted) {
      return reportCompleter!.future;
    }
    return report!;
  }
}

class _TrackingBudgetService extends BudgetService {
  int listCalls = 0;
  List<BudgetVersionModel> versions = [];
  Completer<List<BudgetVersionModel>>? versionsCompleter;

  @override
  Future<List<BudgetVersionModel>> listBudgetVersions(String eventId) async {
    listCalls++;
    if (versionsCompleter != null && !versionsCompleter!.isCompleted) {
      return versionsCompleter!.future;
    }
    return versions;
  }
}

class _TrackingScenarioService extends ScenarioService {
  int listCalls = 0;
  List<ScenarioModel> scenarios = [];
  Completer<List<ScenarioModel>>? scenariosCompleter;

  @override
  Future<List<ScenarioModel>> getScenarios(String eventId) async {
    listCalls++;
    if (scenariosCompleter != null && !scenariosCompleter!.isCompleted) {
      return scenariosCompleter!.future;
    }
    return scenarios;
  }
}

class _TrackingExpenseService extends ExpenseService {
  final List<({int page, int limit, String? status})> pageCalls = [];
  int detailCalls = 0;
  int evidenceCalls = 0;
  int budgetItemCalls = 0;

  List<ExpenseRequestModel> expenses = [];
  Completer<ExpenseRequestDetailModel>? detailCompleter;
  Completer<List<EvidenceModel>>? evidenceCompleter;
  Completer<List<BudgetItemModel>>? budgetItemsCompleter;
  Completer<void>? nextPageGate;

  @override
  Future<List<ExpenseRequestModel>> listExpenseRequests(String eventId) async {
    return expenses;
  }

  @override
  Future<PaginatedExpenseRequests> listExpenseRequestsPage(
    String eventId, {
    int page = 1,
    int limit = 10,
    String? status,
  }) async {
    pageCalls.add((page: page, limit: limit, status: status));
    if (nextPageGate != null && !nextPageGate!.isCompleted) {
      await nextPageGate!.future;
    }
    return super.listExpenseRequestsPage(
      eventId,
      page: page,
      limit: limit,
      status: status,
    );
  }

  @override
  Future<ExpenseRequestDetailModel> getExpenseDetail(String requestId) async {
    detailCalls++;
    if (detailCompleter != null && !detailCompleter!.isCompleted) {
      return detailCompleter!.future;
    }
    throw UnimplementedError();
  }

  @override
  Future<List<EvidenceModel>> listEvidence(String expenseRequestId) async {
    evidenceCalls++;
    if (evidenceCompleter != null && !evidenceCompleter!.isCompleted) {
      return evidenceCompleter!.future;
    }
    return const [];
  }

  @override
  Future<List<BudgetItemModel>> getActiveBudgetItems(String eventId) async {
    budgetItemCalls++;
    if (budgetItemsCompleter != null) {
      return budgetItemsCompleter!.future;
    }
    return const [];
  }
}

class _TrackingMemberService extends MemberService {
  int memberCalls = 0;
  int inviteCalls = 0;
  List<OrganizationMemberModel> members = [];
  List<OrganizationInviteModel> invites = [];
  Completer<List<OrganizationMemberModel>>? membersCompleter;

  @override
  Future<List<OrganizationMemberModel>> listMembers(String orgId) async {
    memberCalls++;
    if (membersCompleter != null && !membersCompleter!.isCompleted) {
      return membersCompleter!.future;
    }
    return members;
  }

  @override
  Future<List<OrganizationInviteModel>> listInvites(String orgId) async {
    inviteCalls++;
    return invites;
  }
}

class _FakeAuthService extends AuthService {
  @override
  Future<void> logout() async {}
}

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({
      'auth_user': '{"id":"u-ketua","name":"Budi Santoso","email":"budi@demo.id"}',
    });
  });

  final orgKetua = OrganizationModel(
    id: 'org-1',
    name: 'OSIS SMK Nusantara 1',
    slug: 'osis-smk-nusantara-1',
    role: 'ketua_kegiatan',
  );

  final orgBendahara = OrganizationModel(
    id: 'org-1',
    name: 'OSIS SMK Nusantara 1',
    slug: 'osis-smk-nusantara-1',
    role: 'bendahara',
  );

  final sampleEvent = EventModel(
    id: 'evt-1',
    organizationId: 'org-1',
    name: 'Pagelaran Seni',
    participantCount: 120,
    availableFunds: '10000000',
    status: 'active',
  );

  final activeReport = BudgetVsActualReportModel(
    eventId: 'evt-1',
    eventName: 'Pagelaran Seni',
    availableFunds: '10000000',
    hasActiveBudget: true,
    activeBudgetVersionNumber: 1,
    approvedBudgetTotal: '9000000',
    actualNet: '2000000',
    openCommitments: '1000000',
    remainingControlBudget: '6000000',
    itemsBreakdown: const [],
  );

  List<ExpenseRequestModel> makeExpenses(int count, {String status = 'submitted'}) {
    return List.generate(
      count,
      (i) => ExpenseRequestModel(
        id: 'exp-${status}_$i',
        eventId: 'evt-1',
        requestedBy: 'u-panitia',
        requesterName: 'Andi',
        title: 'Pengeluaran $status #${i + 1}',
        requestedAmount: '150000',
        status: status,
      ),
    );
  }

  group('ExpenseService server-side pagination', () {
    test('sends page, limit, and status query params and parses pagination metadata', () async {
      final api = _TrackingApiClient()
        ..nextGetResponse = {
          'data': [
            {
              'id': 'exp-1',
              'eventId': 'evt-1',
              'title': 'Spanduk Utama',
              'requestedAmount': '250000',
              'status': 'submitted',
            },
          ],
          'pagination': {
            'page': 2,
            'limit': 10,
            'total': 15,
            'totalPages': 2,
            'hasNext': false,
            'hasPrev': true,
          },
        };

      final service = ExpenseService(apiClient: api);
      final result = await service.listExpenseRequestsPage(
        'evt-1',
        page: 2,
        limit: 10,
        status: 'submitted',
      );

      expect(api.calls.single.path, ApiEndpoints.expenseRequests('evt-1'));
      expect(api.calls.single.query, {
        'page': 2,
        'limit': 10,
        'status': 'submitted',
      });
      expect(result.items.length, 1);
      expect(result.page, 2);
      expect(result.limit, 10);
      expect(result.total, 15);
      expect(result.totalPages, 2);
      expect(result.hasNext, isFalse);
      expect(result.hasPrev, isTrue);
    });
  });

  group('Per-page lazy loading in MainShellScreen', () {
    testWidgets('Beranda tab loads only report and page-1 expenses, deferring Rencana and Tim until visited', (tester) async {
      final orgService = _TrackingOrgService()
        ..organizations = [orgKetua]
        ..events = [sampleEvent]
        ..report = activeReport;
      final budgetService = _TrackingBudgetService()
        ..versions = [
          BudgetVersionModel(
            id: 'bv-1',
            eventId: 'evt-1',
            versionNumber: 1,
            status: 'approved',
            snapshotTotal: 9000000,
            snapshotParticipantCount: 120,
            snapshotAvailableFunds: 10000000,
          ),
        ];
      final scenarioService = _TrackingScenarioService()
        ..scenarios = [
          const ScenarioModel(
            id: 'sc-1',
            name: 'Skenario Utama',
            participantCount: 120,
            availableFunds: 10000000,
            scenarioTotal: 9000000,
            fundGap: 1000000,
            isDeficit: false,
            unfundedItemsCount: 0,
          ),
        ];
      final expenseService = _TrackingExpenseService()
        ..expenses = makeExpenses(3, status: 'submitted');
      final memberService = _TrackingMemberService()
        ..members = [
          const OrganizationMemberModel(
            membershipId: 'm-1',
            userId: 'u-ketua',
            name: 'Budi Santoso',
            email: 'budi@demo.id',
            role: 'ketua_kegiatan',
            isActive: true,
          ),
        ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MainShellScreen(
            orgService: orgService,
            budgetService: budgetService,
            scenarioService: scenarioService,
            expenseService: expenseService,
            memberService: memberService,
            authService: _FakeAuthService(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Beranda with active budget only loads report + page 1 of expenses
      expect(orgService.reportEventIds, ['evt-1']);
      expect(expenseService.pageCalls.length, 1);
      expect(expenseService.pageCalls.first.limit, 10);
      expect(scenarioService.listCalls, 0);
      expect(budgetService.listCalls, 0);
      expect(memberService.memberCalls, 0);
      expect(memberService.inviteCalls, 0);

      // No top-right refresh button exists in MainShellScreen AppBar
      expect(find.byTooltip('Muat Ulang'), findsNothing);
      expect(
        find.byWidgetPredicate(
          (w) => w is PhosphorIcon && w.icon == PhosphorIconsRegular.arrowsClockwise,
        ),
        findsNothing,
      );

      // Switching to Pengeluaran reloads data and displays shimmer first
      expenseService.nextPageGate = Completer<void>();
      await tester.tap(find.text('Pengeluaran'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(ListCardSkeleton), findsWidgets);

      expenseService.nextPageGate!.complete();
      expenseService.nextPageGate = null;
      await tester.pumpAndSettle();
      expect(expenseService.pageCalls.length, 2);
      expect(scenarioService.listCalls, 0);
      expect(memberService.memberCalls, 0);

      // Switching to Rencana reloads scenarios/budget versions and displays shimmer first
      scenarioService.scenariosCompleter = Completer<List<ScenarioModel>>();
      await tester.tap(find.text('Rencana'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(PlanningTabSkeleton), findsOneWidget);

      scenarioService.scenariosCompleter!.complete(scenarioService.scenarios);
      scenarioService.scenariosCompleter = null;
      await tester.pumpAndSettle();
      expect(scenarioService.listCalls, 1);
      expect(budgetService.listCalls, 1);
      expect(memberService.memberCalls, 0);

      // Switching to Tim reloads members/invites and displays shimmer first
      memberService.membersCompleter = Completer<List<OrganizationMemberModel>>();
      await tester.tap(find.text('Tim'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(TeamMembersSkeleton), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byType(TeamInvitesSkeleton),
        200,
        scrollable: find
            .descendant(
              of: find.byType(TeamTab),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.byType(TeamInvitesSkeleton), findsOneWidget);

      memberService.membersCompleter!.complete(memberService.members);
      memberService.membersCompleter = null;
      await tester.pumpAndSettle();
      expect(memberService.memberCalls, 1);
      expect(memberService.inviteCalls, 1);

      // Switching back to Beranda reloads report/expenses and displays DashboardSkeleton first
      orgService.reportCompleter = Completer<BudgetVsActualReportModel>();
      await tester.tap(find.text('Beranda'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(DashboardSkeleton), findsOneWidget);

      orgService.reportCompleter!.complete(activeReport);
      orgService.reportCompleter = null;
      await tester.pumpAndSettle();
      expect(orgService.reportEventIds.length, greaterThanOrEqualTo(2));
      expect(expenseService.pageCalls.length, 3);
    });

    testWidgets('Pull-to-refresh on MainShellScreen reloads active tab with shimmer and has no top-right refresh icon', (tester) async {
      final orgService = _TrackingOrgService()
        ..organizations = [orgKetua]
        ..events = [sampleEvent]
        ..report = activeReport;
      final budgetService = _TrackingBudgetService();
      final scenarioService = _TrackingScenarioService();
      final expenseService = _TrackingExpenseService()
        ..expenses = makeExpenses(2, status: 'submitted');
      final memberService = _TrackingMemberService();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MainShellScreen(
            orgService: orgService,
            budgetService: budgetService,
            scenarioService: scenarioService,
            expenseService: expenseService,
            memberService: memberService,
            authService: _FakeAuthService(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('Muat Ulang'), findsNothing);
      final initialOrgCalls = orgService.orgCalls;
      final initialPageCalls = expenseService.pageCalls.length;

      orgService.reportCompleter = Completer<BudgetVsActualReportModel>();
      await tester.drag(
        find
            .descendant(
              of: find.byType(DashboardTab),
              matching: find.byType(Scrollable),
            )
            .first,
        const Offset(0, 320),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(DashboardSkeleton), findsOneWidget);

      orgService.reportCompleter!.complete(activeReport);
      orgService.reportCompleter = null;
      await tester.pumpAndSettle();

      expect(orgService.orgCalls, greaterThan(initialOrgCalls));
      expect(expenseService.pageCalls.length, greaterThan(initialPageCalls));
    });

    testWidgets('Opening directly on Tim tab loads only team data without fetching events or reports', (tester) async {
      final orgService = _TrackingOrgService()
        ..organizations = [orgKetua]
        ..events = [sampleEvent]
        ..report = activeReport;
      final budgetService = _TrackingBudgetService();
      final scenarioService = _TrackingScenarioService();
      final expenseService = _TrackingExpenseService();
      final memberService = _TrackingMemberService()
        ..members = [
          const OrganizationMemberModel(
            membershipId: 'm-1',
            userId: 'u-ketua',
            name: 'Budi Santoso',
            email: 'budi@demo.id',
            role: 'ketua_kegiatan',
            isActive: true,
          ),
        ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MainShellScreen(
            initialTabIndex: 3,
            orgService: orgService,
            budgetService: budgetService,
            scenarioService: scenarioService,
            expenseService: expenseService,
            memberService: memberService,
            authService: _FakeAuthService(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(memberService.memberCalls, 1);
      expect(memberService.inviteCalls, 1);
      expect(orgService.eventCalls, 0);
      expect(orgService.reportEventIds, isEmpty);
      expect(expenseService.pageCalls, isEmpty);
      expect(scenarioService.listCalls, 0);
      expect(budgetService.listCalls, 0);

      // Visiting Rencana later triggers event + planning load on demand
      await tester.tap(find.text('Rencana'));
      await tester.pumpAndSettle();
      expect(orgService.eventCalls, 1);
      expect(scenarioService.listCalls, 1);
      expect(budgetService.listCalls, 1);
      expect(find.byType(PlanningTab), findsOneWidget);
    });
  });

  group('Per-screen pagination, lazy loading, and shimmers', () {
    testWidgets('ExpenseListScreen loads 10 items initially then loads next page with shimmer on demand', (tester) async {
      final expenseService = _TrackingExpenseService()
        ..expenses = makeExpenses(15, status: 'submitted');

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: ExpenseListScreen(
            organization: orgKetua,
            event: sampleEvent,
            service: expenseService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(expenseService.pageCalls.length, 1);
      expect(expenseService.pageCalls.first.page, 1);
      expect(expenseService.pageCalls.first.limit, 10);
      expect(find.text('Menampilkan 10 dari 15 pengajuan'), findsWidgets);
      expect(find.text('Pengeluaran submitted #15'), findsNothing);

      // Gate page 2 to verify load-more shimmer appears while fetching
      expenseService.nextPageGate = Completer<void>();

      final scrollable = find.byType(Scrollable).last;
      await tester.drag(scrollable, const Offset(0, -1400));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(expenseService.pageCalls.length, 2);
      expect(expenseService.pageCalls.last.page, 2);
      expect(find.byType(ListCardSkeleton), findsOneWidget);

      expenseService.nextPageGate!.complete();
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Pengeluaran submitted #15'),
        250,
        scrollable: scrollable,
      );
      expect(find.text('Pengeluaran submitted #15'), findsOneWidget);
    });

    testWidgets('BendaharaReviewScreen loads only the visited tab and uses shimmer during loading', (tester) async {
      final expenseService = _TrackingExpenseService()
        ..nextPageGate = Completer<void>()
        ..expenses = [
          ...makeExpenses(2, status: 'submitted'),
          ...makeExpenses(1, status: 'approved'),
          ...makeExpenses(1, status: 'paid'),
        ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: BendaharaReviewScreen(
            organization: orgBendahara,
            event: sampleEvent,
            service: expenseService,
          ),
        ),
      );

      // While page 1 is in flight, Tab 0 shows BendaharaReviewSkeleton and zero CircularProgressIndicator
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(BendaharaReviewSkeleton), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      expenseService.nextPageGate!.complete();
      expenseService.nextPageGate = null;
      await tester.pumpAndSettle();
      expect(expenseService.pageCalls.map((c) => c.status).toList(), ['submitted']);

      // Tap Siap Bayar -> lazily fetches approved & partially_paid
      await tester.tap(find.text('Siap Bayar'));
      await tester.pumpAndSettle();
      expect(
        expenseService.pageCalls.map((c) => c.status).toList(),
        ['submitted', 'approved', 'partially_paid'],
      );

      // Tap Riwayat -> lazily fetches all history
      await tester.tap(find.text('Riwayat'));
      await tester.pumpAndSettle();
      expect(expenseService.pageCalls.last.status, isNull);

      // Switching back to Menunggu reloads data and shows BendaharaReviewSkeleton first
      expenseService.nextPageGate = Completer<void>();
      await tester.tap(find.text('Menunggu (2)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(BendaharaReviewSkeleton), findsOneWidget);

      expenseService.nextPageGate!.complete();
      expenseService.nextPageGate = null;
      await tester.pumpAndSettle();
      expect(expenseService.pageCalls.last.status, 'submitted');
    });

    testWidgets('EventsListScreen renders initial event window and lazily fetches reports only for visible cards', (tester) async {
      final orgService = _TrackingOrgService()
        ..organizations = [orgKetua]
        ..events = List.generate(
          8,
          (i) => EventModel(
            id: 'evt-${i + 1}',
            organizationId: 'org-1',
            name: 'Kegiatan Sekolah #${i + 1}',
            participantCount: 50 + i,
            availableFunds: '5000000',
            status: 'active',
          ),
        )
        ..report = activeReport;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MediaQuery(
            data: const MediaQueryData(size: Size(360, 720)),
            child: EventsListScreen(
              organization: orgKetua,
              orgService: orgService,
            ),
          ),
        ),
      );

      // Initial loading state shows EventsListSkeleton and zero CircularProgressIndicator
      expect(find.byType(EventsListSkeleton), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      await tester.pumpAndSettle();
      expect(find.text('Kegiatan Sekolah #1'), findsOneWidget);
      expect(find.text('Kegiatan Sekolah #8'), findsNothing);
      // Reports requested only for cards actually built in viewport (< 8 total events)
      expect(orgService.reportEventIds.length, lessThan(8));
      expect(orgService.reportEventIds.length, greaterThan(0));
    });

    testWidgets('ExpenseDetailScreen and ExpenseCreateScreen render shimmers instead of spinners while loading', (tester) async {
      final expenseService = _TrackingExpenseService()
        ..detailCompleter = Completer<ExpenseRequestDetailModel>()
        ..evidenceCompleter = Completer<List<EvidenceModel>>()
        ..budgetItemsCompleter = Completer<List<BudgetItemModel>>();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: ExpenseDetailScreen(
            expense: makeExpenses(1).first,
            organization: orgBendahara,
            service: expenseService,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(ExpenseFinancialSummarySkeleton), findsOneWidget);
      expect(find.byType(PaymentHistorySkeleton), findsOneWidget);
      expect(find.byType(EvidenceListSkeleton), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: ExpenseCreateScreen(
            organization: orgKetua,
            event: sampleEvent,
            service: expenseService,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(DropdownFieldSkeleton), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('ExpenseDetailScreen removes top-right refresh button and shows shimmers on pull-to-refresh', (tester) async {
      final sampleExpense = makeExpenses(1).first;
      final detailModel = ExpenseRequestDetailModel(
        request: sampleExpense,
        payments: const [],
        summary: ExpenseSummaryModel(
          requestedAmount: 150000,
          approvedAmount: 150000,
          totalPaidNet: 0,
          remainingBalance: 150000,
          isFullyPaid: false,
          paymentCount: 0,
        ),
      );
      final expenseService = _TrackingExpenseService()
        ..detailCompleter = Completer<ExpenseRequestDetailModel>()
        ..evidenceCompleter = Completer<List<EvidenceModel>>();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: ExpenseDetailScreen(
            expense: sampleExpense,
            organization: orgBendahara,
            service: expenseService,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byTooltip('Perbarui Data'), findsNothing);
      expect(
        find.byWidgetPredicate(
          (w) => w is PhosphorIcon && w.icon == PhosphorIconsRegular.arrowsClockwise,
        ),
        findsNothing,
      );

      expenseService.detailCompleter!.complete(detailModel);
      expenseService.evidenceCompleter!.complete(const []);
      await tester.pumpAndSettle();

      expect(expenseService.detailCalls, 1);
      expect(expenseService.evidenceCalls, 1);

      // Gate refresh to verify all 3 shimmers render even after initial data exists
      expenseService.detailCompleter = Completer<ExpenseRequestDetailModel>();
      expenseService.evidenceCompleter = Completer<List<EvidenceModel>>();

      await tester.drag(
        find.byType(Scrollable).first,
        const Offset(0, 320),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(ExpenseFinancialSummarySkeleton), findsOneWidget);
      expect(find.byType(PaymentHistorySkeleton), findsOneWidget);
      expect(find.byType(EvidenceListSkeleton), findsOneWidget);

      expenseService.detailCompleter!.complete(detailModel);
      expenseService.evidenceCompleter!.complete(const []);
      await tester.pumpAndSettle();

      expect(expenseService.detailCalls, 2);
      expect(expenseService.evidenceCalls, 2);
    });

    testWidgets('All shimmer skeletons, LoadingView, and AppButton loading states build cleanly at 360px 200% scale', (tester) async {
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 360, child: AuthGateSkeleton()),
                    const SizedBox(height: 12),
                    const ExpensesTabSkeleton(),
                    const SizedBox(height: 12),
                    const PlanningTabSkeleton(),
                    const SizedBox(height: 12),
                    const TeamMembersSkeleton(),
                    const SizedBox(height: 12),
                    const TeamInvitesSkeleton(),
                    const SizedBox(height: 12),
                    const OrgSelectionSkeleton(),
                    const SizedBox(height: 12),
                    const EventsListSkeleton(),
                    const SizedBox(height: 12),
                    const ScenarioListSkeleton(),
                    const SizedBox(height: 12),
                    const BudgetVersionListSkeleton(),
                    const SizedBox(height: 12),
                    const BudgetVersionDetailSkeleton(),
                    const SizedBox(height: 12),
                    const BendaharaReviewSkeleton(),
                    const SizedBox(height: 12),
                    const ExpenseFinancialSummarySkeleton(),
                    const SizedBox(height: 12),
                    const PaymentHistorySkeleton(),
                    const SizedBox(height: 12),
                    const EvidenceListSkeleton(),
                    const SizedBox(height: 12),
                    const EvidencePreviewSkeleton(),
                    const SizedBox(height: 12),
                    const DropdownFieldSkeleton(),
                    const SizedBox(height: 12),
                    const LoadingView(message: 'Memuat data...'),
                    const SizedBox(height: 12),
                    AppButton(label: 'Simpan', isLoading: true, onPressed: () {}),
                    const SizedBox(height: 8),
                    AppButton.accent(label: 'Aksen', isLoading: true, onPressed: () {}),
                    const SizedBox(height: 8),
                    AppButton.ghost(label: 'Batal', isLoading: true, onPressed: () {}),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}

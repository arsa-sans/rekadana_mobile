import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rekadana_mobile/core/constants/api_endpoints.dart';
import 'package:rekadana_mobile/core/network/api_client.dart';
import 'package:rekadana_mobile/features/auth/auth_service.dart';
import 'package:rekadana_mobile/features/dashboard/main_shell_screen.dart';
import 'package:rekadana_mobile/features/dashboard/widgets/dashboard_tab.dart';
import 'package:rekadana_mobile/features/dashboard/widgets/planning_tab.dart';
import 'package:rekadana_mobile/features/dashboard/widgets/team_tab.dart';
import 'package:rekadana_mobile/features/expenses/expense_service.dart';
import 'package:rekadana_mobile/features/expenses/models/expense_request_model.dart';
import 'package:rekadana_mobile/features/organization/budget_service.dart';
import 'package:rekadana_mobile/features/organization/member_service.dart';
import 'package:rekadana_mobile/features/organization/models/budget_version_model.dart';
import 'package:rekadana_mobile/features/organization/models/event_model.dart';
import 'package:rekadana_mobile/features/organization/models/member_model.dart';
import 'package:rekadana_mobile/features/organization/models/organization_model.dart';
import 'package:rekadana_mobile/features/organization/models/report_model.dart';
import 'package:rekadana_mobile/features/organization/org_service.dart';
import 'package:rekadana_mobile/features/scenarios/models/scenario_model.dart';
import 'package:rekadana_mobile/features/scenarios/scenario_service.dart';

class _FakeApiClient extends ApiClient {
  _FakeApiClient() : super.forTesting();

  final List<({String method, String path, dynamic data})> calls = [];
  dynamic nextGetResponse;
  dynamic nextPostResponse;
  dynamic nextPatchResponse;
  dynamic nextDeleteResponse;
  List<int> nextExternalBytes = const [];
  String? lastExternalUrl;

  @override
  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    calls.add((method: 'GET', path: path, data: queryParameters));
    return nextGetResponse;
  }

  @override
  Future<dynamic> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) async {
    calls.add((method: 'POST', path: path, data: data));
    return nextPostResponse;
  }

  @override
  Future<dynamic> patch(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) async {
    calls.add((method: 'PATCH', path: path, data: data));
    return nextPatchResponse;
  }

  @override
  Future<dynamic> delete(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    calls.add((method: 'DELETE', path: path, data: queryParameters));
    return nextDeleteResponse;
  }

  @override
  Future<List<int>> getExternalBytes(String fullUrl) async {
    lastExternalUrl = fullUrl;
    return nextExternalBytes;
  }

  @override
  Future<List<int>> getBytes(String path) async {
    throw StateError('getBytes should not be called for presigned S3 evidence downloads');
  }
}

class _FakeOrgService extends OrgService {
  List<OrganizationModel> organizations = [];
  List<EventModel> events = [];
  BudgetVsActualReportModel? report;

  @override
  Future<List<OrganizationModel>> getOrganizations() async => organizations;

  @override
  Future<List<EventModel>> getEvents(String orgId) async => events;

  @override
  Future<BudgetVsActualReportModel> getBudgetReport(String eventId) async {
    return report!;
  }
}

class _FakeBudgetService extends BudgetService {
  List<BudgetVersionModel> versions = [];

  @override
  Future<List<BudgetVersionModel>> listBudgetVersions(String eventId) async =>
      versions;
}

class _FakeScenarioService extends ScenarioService {
  List<ScenarioModel> scenarios = [];

  @override
  Future<List<ScenarioModel>> getScenarios(String eventId) async => scenarios;
}

class _FakeExpenseService extends ExpenseService {
  List<ExpenseRequestModel> expenses = [];

  @override
  Future<List<ExpenseRequestModel>> listExpenseRequests(String eventId) async =>
      expenses;
}

class _FakeMemberService extends MemberService {
  List<OrganizationMemberModel> members = [];
  List<OrganizationInviteModel> invites = [];
  ApiException? membersError;

  @override
  Future<List<OrganizationMemberModel>> listMembers(String orgId) async {
    if (membersError != null) throw membersError!;
    return members;
  }

  @override
  Future<List<OrganizationInviteModel>> listInvites(String orgId) async =>
      invites;
}

class _FakeAuthService extends AuthService {
  @override
  Future<void> logout() async {}
}

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  group('Service API contracts', () {
    test('ExpenseService.downloadEvidenceBytes resolves presigned URL then downloads raw bytes', () async {
      final api = _FakeApiClient()
        ..nextGetResponse = {
          'data': {
            'downloadUrl': 'https://storage.example.test/bucket/nota.png?X-Amz-Signature=sig',
          },
        }
        ..nextExternalBytes = [137, 80, 78, 71];

      final service = ExpenseService(apiClient: api);
      final bytes = await service.downloadEvidenceBytes('ev-123');

      expect(api.calls.single.method, 'GET');
      expect(api.calls.single.path, ApiEndpoints.evidenceDownload('ev-123'));
      expect(
        api.lastExternalUrl,
        'https://storage.example.test/bucket/nota.png?X-Amz-Signature=sig',
      );
      expect(bytes, [137, 80, 78, 71]);
    });

    test('ExpenseService.downloadEvidenceBytes throws when downloadUrl is absent', () async {
      final api = _FakeApiClient()..nextGetResponse = {'data': <String, dynamic>{}};
      final service = ExpenseService(apiClient: api);

      expect(
        () => service.downloadEvidenceBytes('ev-missing'),
        throwsException,
      );
    });

    test('MemberService uppercases invite code on join and calls member/invite endpoints', () async {
      final api = _FakeApiClient()
        ..nextPostResponse = {
          'data': {
            'alreadyMember': false,
            'organization': {
              'id': 'org-1',
              'name': 'OSIS SMK Nusantara 1',
              'slug': 'osis-smk-nusantara-1',
              'role': 'panitia_anggota',
            },
          },
        }
        ..nextPatchResponse = {
          'data': {
            'membershipId': 'mem-2',
            'userId': 'user-2',
            'name': 'Andi Pratama',
            'email': 'andi@demo.rekadana',
            'role': 'bendahara',
            'isActive': true,
          },
        };

      final service = MemberService(apiClient: api);
      final joined = await service.joinByInviteCode(' osis-nusa1 ');

      expect(joined.alreadyMember, isFalse);
      expect(joined.organization.name, 'OSIS SMK Nusantara 1');
      expect(api.calls.first.path, ApiEndpoints.joinOrganization);
      expect(api.calls.first.data, {'code': 'OSIS-NUSA1'});

      final updated = await service.updateMemberRole(
        'org-1',
        'mem-2',
        role: 'bendahara',
      );
      expect(updated.role, 'bendahara');
      expect(updated.roleDisplayTitle, 'Bendahara');
      expect(api.calls.last.method, 'PATCH');
      expect(api.calls.last.path, ApiEndpoints.organizationMember('org-1', 'mem-2'));
    });

    test('ScenarioService sends PATCH/DELETE payloads for scenario editing and archiving', () async {
      final api = _FakeApiClient();
      final service = ScenarioService(apiClient: api);

      await service.updateScenarioItem(
        scenarioId: 'sc-1',
        itemId: 'item-1',
        name: 'Sound System',
        quantity: 2,
        estimatedUnitCost: 1500000,
        isIncluded: false,
      );
      await service.deleteScenarioItem(scenarioId: 'sc-1', itemId: 'item-2');
      await service.archiveScenario('sc-1', isArchived: true);

      expect(api.calls[0].method, 'PATCH');
      expect(api.calls[0].path, ApiEndpoints.scenarioItem('sc-1', 'item-1'));
      expect(api.calls[0].data, {
        'name': 'Sound System',
        'quantity': '2.00',
        'estimatedUnitCost': '1500000.00',
        'isIncluded': false,
      });

      expect(api.calls[1].method, 'DELETE');
      expect(api.calls[1].path, ApiEndpoints.scenarioItem('sc-1', 'item-2'));

      expect(api.calls[2].method, 'PATCH');
      expect(api.calls[2].path, ApiEndpoints.scenarioDetail('sc-1'));
      expect(api.calls[2].data, {'isArchived': true});
    });
  });

  group('DashboardTab role views', () {
    final event = EventModel(
      id: 'evt-1',
      organizationId: 'org-1',
      name: 'Pagelaran Seni Akhir Tahun',
      participantCount: 250,
      availableFunds: '15000000',
      status: 'active',
    );

    final report = BudgetVsActualReportModel(
      eventId: 'evt-1',
      eventName: 'Pagelaran Seni Akhir Tahun',
      availableFunds: '15000000',
      hasActiveBudget: true,
      activeBudgetVersionNumber: 1,
      approvedBudgetTotal: '14000000',
      actualNet: '4500000',
      openCommitments: '2100000',
      remainingControlBudget: '7400000',
      itemsBreakdown: [
        BudgetItemBreakdownModel(
          budgetItemId: 'bi-1',
          name: 'Sewa Panggung & Sound',
          category: 'Perlengkapan',
          budgetTotal: '6000000',
          actualNet: '4500000',
          openCommitments: '0',
          remaining: '1500000',
        ),
      ],
    );

    testWidgets('Bendahara sees review banners for submitted budget and expenses', (tester) async {
      final bendaharaOrg = OrganizationModel(
        id: 'org-1',
        name: 'OSIS SMK Nusantara 1',
        slug: 'osis-smk-nusantara-1',
        role: 'bendahara',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DashboardTab(
              organization: bendaharaOrg,
              events: [event],
              activeEvent: event,
              report: report,
              budgetVersions: [
                BudgetVersionModel(
                  id: 'bv-2',
                  eventId: 'evt-1',
                  versionNumber: 2,
                  status: 'submitted',
                  snapshotTotal: 13500000,
                  snapshotParticipantCount: 250,
                  snapshotAvailableFunds: 15000000,
                  submittedBy: 'user-ketua',
                  submittedByName: 'Budi Santoso',
                ),
              ],
              scenarios: const [],
              expenses: [
                ExpenseRequestModel(
                  id: 'exp-1',
                  eventId: 'evt-1',
                  requestedBy: 'user-panitia',
                  requesterName: 'Andi Pratama',
                  title: 'Konsumsi Latihan Panitia',
                  requestedAmount: '850000',
                  status: 'submitted',
                ),
              ],
              currentUserId: 'user-bendahara',
              isLoadingEventData: false,
              eventDataError: null,
              onRefresh: () async {},
              onPickOrganization: () {},
              onPickEvent: () {},
              onCreateEvent: () {},
              onOpenExpenseCreate: () {},
              onOpenExpensesWithFilter: (_) {},
              onOpenBendaharaReview: ({int initialTabIndex = 0}) {},
              onOpenScenarios: () {},
              onOpenBudgetVersionDetail: (_) {},
              onOpenBudgetVersions: () {},
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('OSIS SMK Nusantara 1'), findsOneWidget);
      expect(find.text('Pagelaran Seni Akhir Tahun'), findsOneWidget);
      expect(find.text('Rancangan Anggaran #2 Menunggu Persetujuan'), findsOneWidget);
      expect(find.text('1 Pengajuan Pengeluaran Menunggu Review'), findsOneWidget);

      final dashScroll = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('Sewa Panggung & Sound'),
        200,
        scrollable: dashScroll,
      );
      expect(find.text('Sewa Panggung & Sound'), findsOneWidget);
    });

    testWidgets('Panitia Anggota does not see Ketua-only Buat Kegiatan CTA when events empty', (tester) async {
      final panitiaOrg = OrganizationModel(
        id: 'org-1',
        name: 'OSIS SMK Nusantara 1',
        slug: 'osis-smk-nusantara-1',
        role: 'panitia_anggota',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DashboardTab(
              organization: panitiaOrg,
              events: const [],
              activeEvent: null,
              report: null,
              budgetVersions: const [],
              scenarios: const [],
              expenses: const [],
              currentUserId: 'user-panitia',
              isLoadingEventData: false,
              eventDataError: null,
              onRefresh: () async {},
              onPickOrganization: () {},
              onPickEvent: () {},
              onCreateEvent: () {},
              onOpenExpenseCreate: () {},
              onOpenExpensesWithFilter: (_) {},
              onOpenBendaharaReview: ({int initialTabIndex = 0}) {},
              onOpenScenarios: () {},
              onOpenBudgetVersionDetail: (_) {},
              onOpenBudgetVersions: () {},
            ),
          ),
        ),
      );

      expect(find.text('Belum Ada Kegiatan Aktif'), findsOneWidget);
      expect(find.text('Buat Kegiatan Pertama'), findsNothing);
    });

    testWidgets('DashboardTab renders cleanly without overflow at 200% text scale', (tester) async {
      final ketuaOrg = OrganizationModel(
        id: 'org-1',
        name: 'OSIS SMK Nusantara 1',
        slug: 'osis-smk-nusantara-1',
        role: 'ketua_kegiatan',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 640),
              textScaler: TextScaler.linear(2.0),
            ),
            child: Scaffold(
              body: DashboardTab(
                organization: ketuaOrg,
                events: [event],
                activeEvent: event,
                report: report,
                budgetVersions: [
                  BudgetVersionModel(
                    id: 'bv-1',
                    eventId: 'evt-1',
                    versionNumber: 1,
                    status: 'approved',
                    snapshotTotal: 14000000,
                    snapshotParticipantCount: 250,
                    snapshotAvailableFunds: 15000000,
                  ),
                ],
                scenarios: const [],
                expenses: [
                  ExpenseRequestModel(
                    id: 'exp-1',
                    eventId: 'evt-1',
                    requestedBy: 'user-panitia',
                    requesterName: 'Andi Pratama',
                    title: 'Sewa Panggung & Sound System Utama',
                    requestedAmount: '4500000',
                    status: 'paid',
                  ),
                ],
                currentUserId: 'user-ketua',
                isLoadingEventData: false,
                eventDataError: null,
                onRefresh: () async {},
                onPickOrganization: () {},
                onPickEvent: () {},
                onCreateEvent: () {},
                onOpenExpenseCreate: () {},
                onOpenExpensesWithFilter: (_) {},
                onOpenBendaharaReview: ({int initialTabIndex = 0}) {},
                onOpenScenarios: () {},
                onOpenBudgetVersionDetail: (_) {},
                onOpenBudgetVersions: () {},
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('OSIS SMK Nusantara 1'), findsOneWidget);
    });
  });

  group('MainShellScreen navigation and states', () {
    testWidgets('renders 0-org onboarding with Join and Create actions when user has no organizations', (tester) async {
      FlutterSecureStorage.setMockInitialValues({
        'auth_user': '{"id":"u-1","name":"Dina","email":"dina@demo.id"}',
      });

      final orgService = _FakeOrgService()..organizations = [];
      final shell = MainShellScreen(
        orgService: orgService,
        budgetService: _FakeBudgetService(),
        scenarioService: _FakeScenarioService(),
        expenseService: _FakeExpenseService(),
        memberService: _FakeMemberService(),
        authService: _FakeAuthService(),
      );

      await tester.pumpWidget(MaterialApp(home: shell));
      await tester.pumpAndSettle();

      expect(find.text('Selamat Datang, Dina'), findsOneWidget);
      expect(find.text('Gabung dengan Kode Undangan'), findsOneWidget);
      expect(find.text('Buat Organisasi Baru'), findsOneWidget);
      expect(find.text('Server API'), findsNothing);
      expect(find.byType(NavigationBar), findsNothing);
    });

    testWidgets('loads active org budget summary and switches across 4 tabs including HTTP 404 Team fallback', (tester) async {
      FlutterSecureStorage.setMockInitialValues({
        'auth_user': '{"id":"u-ketua","name":"Budi Santoso","email":"budi@demo.rekadana"}',
      });

      final orgService = _FakeOrgService()
        ..organizations = [
          OrganizationModel(
            id: 'org-1',
            name: 'OSIS SMK Nusantara 1',
            slug: 'osis-smk-nusantara-1',
            role: 'ketua_kegiatan',
          ),
        ]
        ..events = [
          EventModel(
            id: 'evt-1',
            organizationId: 'org-1',
            name: 'Pagelaran Seni Akhir Tahun',
            participantCount: 250,
            availableFunds: '15000000',
            status: 'active',
          ),
        ]
        ..report = BudgetVsActualReportModel(
          eventId: 'evt-1',
          eventName: 'Pagelaran Seni Akhir Tahun',
          availableFunds: '15000000',
          hasActiveBudget: true,
          activeBudgetVersionNumber: 1,
          approvedBudgetTotal: '14000000',
          actualNet: '4500000',
          openCommitments: '2100000',
          remainingControlBudget: '7400000',
          itemsBreakdown: const [],
        );

      final budgetService = _FakeBudgetService()
        ..versions = [
          BudgetVersionModel(
            id: 'bv-1',
            eventId: 'evt-1',
            versionNumber: 1,
            status: 'approved',
            snapshotTotal: 14000000,
            snapshotParticipantCount: 250,
            snapshotAvailableFunds: 15000000,
          ),
        ];

      final scenarioService = _FakeScenarioService()
        ..scenarios = [
          const ScenarioModel(
            id: 'sc-1',
            name: 'Skenario Utama',
            participantCount: 250,
            availableFunds: 15000000,
            scenarioTotal: 14000000,
            fundGap: 1000000,
            isDeficit: false,
            unfundedItemsCount: 0,
          ),
        ];

      final expenseService = _FakeExpenseService()
        ..expenses = [
          ExpenseRequestModel(
            id: 'exp-1',
            eventId: 'evt-1',
            requesterName: 'Andi Pratama',
            title: 'Sewa Tenda Utama',
            requestedAmount: '2500000',
            status: 'submitted',
          ),
        ];

      final memberService = _FakeMemberService()
        ..membersError = ApiException(message: 'Not found', statusCode: 404);

      await tester.pumpWidget(
        MaterialApp(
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

      // Beranda directly shows organization, active event, and budget shell
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Pengeluaran'), findsOneWidget);
      expect(find.text('Rencana'), findsOneWidget);
      expect(find.text('Tim'), findsOneWidget);
      expect(find.text('OSIS SMK Nusantara 1'), findsWidgets);

      // Switch to Pengeluaran tab
      await tester.tap(find.text('Pengeluaran'));
      await tester.pumpAndSettle();
      expect(find.text('Sewa Tenda Utama'), findsOneWidget);

      // Switch to Rencana tab
      await tester.tap(find.text('Rencana'));
      await tester.pumpAndSettle();
      final planningScroll = find.descendant(
        of: find.byType(PlanningTab),
        matching: find.byType(Scrollable),
      ).first;
      await tester.scrollUntilVisible(
        find.text('Scenario Lab'),
        250,
        scrollable: planningScroll,
      );
      expect(find.text('Scenario Lab'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Versi Anggaran Resmi (RAB)'),
        250,
        scrollable: planningScroll,
      );
      expect(find.text('Versi Anggaran Resmi (RAB)'), findsOneWidget);

      // Switch to Tim tab -> verifies graceful unavailable notice without leaking HTTP 404 / Base URL
      await tester.tap(find.text('Tim'));
      await tester.pumpAndSettle();
      expect(find.text('Manajemen Tim Belum Tersedia'), findsOneWidget);
      expect(find.text('Alamat Server API'), findsNothing);
      expect(find.textContaining('HTTP 404'), findsNothing);
      expect(find.textContaining('Base URL'), findsNothing);
    });

    testWidgets('Tim tab displays member roster and invite codes for Ketua without overflow', (tester) async {
      FlutterSecureStorage.setMockInitialValues({
        'auth_user': '{"id":"u-ketua","name":"Budi Santoso","email":"budi@demo.rekadana"}',
      });

      final orgService = _FakeOrgService()
        ..organizations = [
          OrganizationModel(
            id: 'org-1',
            name: 'OSIS SMK Nusantara 1',
            slug: 'osis-smk-nusantara-1',
            role: 'ketua_kegiatan',
          ),
        ]
        ..events = [];

      final memberService = _FakeMemberService()
        ..members = [
          const OrganizationMemberModel(
            membershipId: 'm-1',
            userId: 'u-ketua',
            name: 'Budi Santoso',
            email: 'budi.santoso@demo.rekadana',
            role: 'ketua_kegiatan',
            isActive: true,
          ),
          const OrganizationMemberModel(
            membershipId: 'm-2',
            userId: 'u-bendahara',
            name: 'Siti Rahayu',
            email: 'siti.rahayu@demo.rekadana',
            role: 'bendahara',
            isActive: true,
          ),
        ]
        ..invites = [
          const OrganizationInviteModel(
            id: 'inv-1',
            organizationId: 'org-1',
            code: 'OSIS-NUSA1',
            role: 'panitia_anggota',
          ),
        ];

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 720),
              textScaler: TextScaler.linear(1.5),
            ),
            child: MainShellScreen(
              initialTabIndex: 3,
              orgService: orgService,
              budgetService: _FakeBudgetService(),
              scenarioService: _FakeScenarioService(),
              expenseService: _FakeExpenseService(),
              memberService: memberService,
              authService: _FakeAuthService(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final teamScroll = find.descendant(
        of: find.byType(TeamTab),
        matching: find.byType(Scrollable),
      ).first;
      await tester.scrollUntilVisible(
        find.text('Anggota Kepanitiaan (2)'),
        200,
        scrollable: teamScroll,
      );
      expect(find.text('Siti Rahayu'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('OSIS-NUSA1'),
        200,
        scrollable: teamScroll,
      );
      expect(find.text('OSIS-NUSA1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

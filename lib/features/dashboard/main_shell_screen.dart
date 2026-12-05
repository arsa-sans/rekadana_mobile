import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/constants/app_colors.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/secure_storage_service.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/architectural_pattern.dart';
import '../../core/widgets/reka_motion.dart';
import '../../core/widgets/server_config_dialog.dart';
import '../../core/widgets/shimmer_skeleton.dart';
import '../../core/widgets/state_views.dart';
import '../approval/bendahara_review_screen.dart';
import '../auth/auth_service.dart';
import '../auth/login_screen.dart';
import '../expenses/expense_create_screen.dart';
import '../expenses/expense_detail_screen.dart';
import '../expenses/expense_service.dart';
import '../expenses/models/expense_request_model.dart';
import '../organization/budget_service.dart';
import '../organization/budget_version_detail_screen.dart';
import '../organization/budget_version_list_screen.dart';
import '../organization/member_service.dart';
import '../organization/models/budget_version_model.dart';
import '../organization/models/event_model.dart';
import '../organization/models/member_model.dart';
import '../organization/models/organization_model.dart';
import '../organization/models/report_model.dart';
import '../organization/org_service.dart';
import '../organization/widgets/org_dialogs.dart';
import '../scenarios/models/scenario_model.dart';
import '../scenarios/scenario_list_screen.dart';
import '../scenarios/scenario_service.dart';
import 'widgets/dashboard_tab.dart';
import 'widgets/expenses_tab.dart';
import 'widgets/planning_tab.dart';
import 'widgets/team_tab.dart';

class MainShellScreen extends StatefulWidget {
  final String? initialOrgId;
  final String? initialEventId;
  final int initialTabIndex;
  final OrgService? orgService;
  final BudgetService? budgetService;
  final ScenarioService? scenarioService;
  final ExpenseService? expenseService;
  final MemberService? memberService;
  final AuthService? authService;
  final SecureStorageService? storageService;

  const MainShellScreen({
    super.key,
    this.initialOrgId,
    this.initialEventId,
    this.initialTabIndex = 0,
    this.orgService,
    this.budgetService,
    this.scenarioService,
    this.expenseService,
    this.memberService,
    this.authService,
    this.storageService,
  });

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  late final OrgService _orgService;
  late final BudgetService _budgetService;
  late final ScenarioService _scenarioService;
  late final ExpenseService _expenseService;
  late final MemberService _memberService;
  late final AuthService _authService;
  late final SecureStorageService _storage;

  late int _currentTabIndex;
  bool _isBootstrapping = true;
  String? _bootstrapError;

  String? _currentUserId;
  String _currentUserName = 'Pengurus';
  String _currentUserEmail = '';
  String _currentBaseUrl = ApiEndpoints.defaultBaseUrl;

  List<OrganizationModel> _organizations = [];
  OrganizationModel? _activeOrg;

  List<EventModel> _events = [];
  EventModel? _activeEvent;

  BudgetVsActualReportModel? _report;
  List<BudgetVersionModel> _budgetVersions = [];
  List<ScenarioModel> _scenarios = [];
  List<ExpenseRequestModel> _expenses = [];
  bool _isLoadingEventData = false;
  String? _eventDataError;
  String _expenseFilter = 'all';

  List<OrganizationMemberModel> _members = [];
  List<OrganizationInviteModel> _invites = [];
  bool _isLoadingTeam = false;
  String? _teamError;
  bool _memberApiUnavailable = false;

  int _orgRequestSeq = 0;
  int _eventRequestSeq = 0;

  @override
  void initState() {
    super.initState();
    _orgService = widget.orgService ?? OrgService();
    _budgetService = widget.budgetService ?? BudgetService();
    _scenarioService = widget.scenarioService ?? ScenarioService();
    _expenseService = widget.expenseService ?? ExpenseService();
    _memberService = widget.memberService ?? MemberService();
    _authService = widget.authService ?? AuthService();
    _storage = widget.storageService ?? SecureStorageService();

    _currentTabIndex = widget.initialTabIndex.clamp(0, 3);
    _bootstrap();
  }

  Future<void> _bootstrap({
    String? preferredOrgId,
    String? preferredEventId,
  }) async {
    setState(() {
      _isBootstrapping = true;
      _bootstrapError = null;
    });

    try {
      final results = await Future.wait([
        _storage.getUser(),
        _storage.getBaseUrl(),
        _storage.getLastOrgId(),
        _storage.getLastEventId(),
        _orgService.getOrganizations(),
      ]);

      if (!mounted) return;

      final user = results[0] as Map<String, dynamic>?;
      final baseUrl = results[1] as String;
      final savedOrgId = results[2] as String?;
      final savedEventId = results[3] as String?;
      final orgs = results[4] as List<OrganizationModel>;

      _currentUserId = user?['id'] as String?;
      _currentUserName =
          (user?['name'] as String?)?.trim().isNotEmpty == true
              ? (user!['name'] as String).trim()
              : 'Pengurus';
      _currentUserEmail = user?['email'] as String? ?? '';
      _currentBaseUrl = baseUrl;
      _organizations = orgs;

      if (orgs.isEmpty) {
        setState(() {
          _activeOrg = null;
          _events = [];
          _activeEvent = null;
          _report = null;
          _budgetVersions = [];
          _scenarios = [];
          _expenses = [];
          _members = [];
          _invites = [];
          _isBootstrapping = false;
        });
        return;
      }

      final targetOrgId =
          preferredOrgId ?? _activeOrg?.id ?? widget.initialOrgId ?? savedOrgId;
      OrganizationModel selectedOrg = orgs.first;
      if (targetOrgId != null) {
        for (final org in orgs) {
          if (org.id == targetOrgId) {
            selectedOrg = org;
            break;
          }
        }
      }

      final targetEventId =
          preferredEventId ?? widget.initialEventId ?? savedEventId;

      setState(() {
        _activeOrg = selectedOrg;
        _isBootstrapping = false;
      });

      await _storage.saveContextIds(orgId: selectedOrg.id);
      await _loadOrgContext(
        selectedOrg,
        preferredEventId: targetEventId,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isBootstrapping = false;
        _bootstrapError = e.toString();
      });
    }
  }

  Future<void> _loadOrgContext(
    OrganizationModel org, {
    String? preferredEventId,
  }) async {
    final seq = ++_orgRequestSeq;
    setState(() {
      _activeOrg = org;
      _isLoadingEventData = true;
      _eventDataError = null;
    });

    await Future.wait([
      _loadEventsForOrg(org, seq: seq, preferredEventId: preferredEventId),
      _loadTeamForOrg(org, seq: seq),
    ]);
  }

  Future<void> _loadEventsForOrg(
    OrganizationModel org, {
    required int seq,
    String? preferredEventId,
  }) async {
    try {
      final events = await _orgService.getEvents(org.id);
      if (!mounted || seq != _orgRequestSeq) return;

      if (events.isEmpty) {
        setState(() {
          _events = [];
          _activeEvent = null;
          _report = null;
          _budgetVersions = [];
          _scenarios = [];
          _expenses = [];
          _isLoadingEventData = false;
          _eventDataError = null;
        });
        return;
      }

      EventModel selectedEvent = events.first;
      final lookupId = preferredEventId ?? _activeEvent?.id;
      if (lookupId != null) {
        for (final event in events) {
          if (event.id == lookupId) {
            selectedEvent = event;
            break;
          }
        }
      }

      setState(() {
        _events = events;
        _activeEvent = selectedEvent;
      });

      await _storage.saveContextIds(orgId: org.id, eventId: selectedEvent.id);
      await _loadEventData(selectedEvent.id);
    } catch (e) {
      if (!mounted || seq != _orgRequestSeq) return;
      setState(() {
        _isLoadingEventData = false;
        _eventDataError = e.toString();
      });
    }
  }

  Future<void> _loadEventData(
    String eventId, {
    bool silent = false,
  }) async {
    final seq = ++_eventRequestSeq;
    if (!silent) {
      setState(() {
        _isLoadingEventData = true;
        _eventDataError = null;
      });
    }

    try {
      final results = await Future.wait([
        _orgService.getBudgetReport(eventId),
        _budgetService.listBudgetVersions(eventId),
        _scenarioService.getScenarios(eventId),
        _expenseService.listExpenseRequests(eventId),
      ]);

      if (!mounted || seq != _eventRequestSeq) return;

      setState(() {
        _report = results[0] as BudgetVsActualReportModel;
        _budgetVersions = results[1] as List<BudgetVersionModel>;
        _scenarios = results[2] as List<ScenarioModel>;
        _expenses = results[3] as List<ExpenseRequestModel>;
        _isLoadingEventData = false;
        _eventDataError = null;
      });
    } catch (e) {
      if (!mounted || seq != _eventRequestSeq) return;
      setState(() {
        _isLoadingEventData = false;
        _eventDataError = e.toString();
      });
    }
  }

  Future<void> _loadTeamForOrg(
    OrganizationModel org, {
    int? seq,
  }) async {
    setState(() {
      _isLoadingTeam = true;
      _teamError = null;
      _memberApiUnavailable = false;
    });

    try {
      final members = await _memberService.listMembers(org.id);
      List<OrganizationInviteModel> invites = const [];
      if (org.isKetua) {
        invites = await _memberService.listInvites(org.id);
      }
      if (!mounted || (seq != null && seq != _orgRequestSeq)) return;

      setState(() {
        _members = members;
        _invites = invites;
        _isLoadingTeam = false;
        _teamError = null;
        _memberApiUnavailable = false;
      });
    } on ApiException catch (e) {
      if (!mounted || (seq != null && seq != _orgRequestSeq)) return;
      if (e.statusCode == 404) {
        setState(() {
          _members = [];
          _invites = [];
          _isLoadingTeam = false;
          _teamError = null;
          _memberApiUnavailable = true;
        });
      } else {
        setState(() {
          _isLoadingTeam = false;
          _teamError = e.message;
        });
      }
    } catch (e) {
      if (!mounted || (seq != null && seq != _orgRequestSeq)) return;
      setState(() {
        _isLoadingTeam = false;
        _teamError = e.toString();
      });
    }
  }

  Future<void> _refreshActiveContext() async {
    final org = _activeOrg;
    if (org == null) {
      await _bootstrap();
      return;
    }

    final orgs = await _orgService.getOrganizations();
    if (!mounted) return;

    if (orgs.isEmpty) {
      await _bootstrap();
      return;
    }

    OrganizationModel refreshedOrg = org;
    for (final candidate in orgs) {
      if (candidate.id == org.id) {
        refreshedOrg = candidate;
        break;
      }
    }

    setState(() {
      _organizations = orgs;
      _activeOrg = refreshedOrg;
    });

    await _loadOrgContext(
      refreshedOrg,
      preferredEventId: _activeEvent?.id,
    );
  }

  Future<void> _switchOrganization(OrganizationModel org) async {
    if (_activeOrg?.id == org.id) return;
    await _storage.saveContextIds(orgId: org.id);
    if (!mounted) return;

    setState(() {
      _activeOrg = org;
      _events = [];
      _activeEvent = null;
      _report = null;
      _budgetVersions = [];
      _scenarios = [];
      _expenses = [];
      _members = [];
      _invites = [];
      _expenseFilter = 'all';
    });

    final savedEventId = await _storage.getLastEventId();
    await _loadOrgContext(org, preferredEventId: savedEventId);
  }

  Future<void> _switchEvent(EventModel event) async {
    if (_activeEvent?.id == event.id) return;
    final org = _activeOrg;
    if (org != null) {
      await _storage.saveContextIds(orgId: org.id, eventId: event.id);
    }
    if (!mounted) return;

    setState(() {
      _activeEvent = event;
      _report = null;
      _budgetVersions = [];
      _scenarios = [];
      _expenses = [];
      _expenseFilter = 'all';
    });

    await _loadEventData(event.id);
  }

  Future<void> _showOrganizationPickerSheet() async {
    if (_organizations.isEmpty) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheetCtx).size.height * 0.72,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 12, 10),
                  child: Column(
                    children: [
                      Container(
                        width: 36,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Pilih Organisasi',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: AppColors.forest,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.of(sheetCtx).pop(),
                            icon: const PhosphorIcon(
                              PhosphorIconsRegular.x,
                              color: AppColors.textSecondary,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    children: [
                      ..._organizations.map((org) {
                        final isSelected = org.id == _activeOrg?.id;
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor:
                                isSelected ? AppColors.forest : AppColors.mint,
                            child: Text(
                              org.name.isNotEmpty
                                  ? org.name.trim()[0].toUpperCase()
                                  : 'R',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? AppColors.onPrimary
                                    : AppColors.forest,
                              ),
                            ),
                          ),
                          title: Text(
                            org.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.forest,
                            ),
                          ),
                          subtitle: Text(
                            '${org.roleDisplayTitle}  |  @${org.slug}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          trailing: isSelected
                              ? const PhosphorIcon(
                                  PhosphorIconsFill.checkCircle,
                                  color: AppColors.forest,
                                  size: 22,
                                )
                              : null,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            Navigator.of(sheetCtx).pop();
                            _switchOrganization(org);
                          },
                        );
                      }),
                      const Divider(height: 16),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: AppButton.ghost(
                                label: 'Gabung Kode',
                                icon: PhosphorIconsDuotone.ticket,
                                size: AppButtonSize.compact,
                                onPressed: () {
                                  Navigator.of(sheetCtx).pop();
                                  _handleJoinOrganization();
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: AppButton(
                                label: 'Buat Org',
                                icon: PhosphorIconsDuotone.plusCircle,
                                size: AppButtonSize.compact,
                                onPressed: () {
                                  Navigator.of(sheetCtx).pop();
                                  _handleCreateOrganization();
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showEventPickerSheet() async {
    if (_events.isEmpty) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheetCtx).size.height * 0.72,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 12, 10),
                  child: Column(
                    children: [
                      Container(
                        width: 36,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Pilih Kegiatan Aktif',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: AppColors.forest,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.of(sheetCtx).pop(),
                            icon: const PhosphorIcon(
                              PhosphorIconsRegular.x,
                              color: AppColors.textSecondary,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    children: [
                      ..._events.map((event) {
                        final isSelected = event.id == _activeEvent?.id;
                        return ListTile(
                          leading: PhosphorIcon(
                            PhosphorIconsDuotone.calendarCheck,
                            size: 22,
                            color: isSelected
                                ? AppColors.forest
                                : AppColors.textSecondary,
                            duotoneSecondaryColor: AppColors.growth,
                          ),
                          title: Text(
                            event.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.forest,
                            ),
                          ),
                          subtitle: Text(
                            'Pagu ${CurrencyFormatter.format(event.availableFunds)}  |  ${event.participantCount} peserta',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          trailing: isSelected
                              ? const PhosphorIcon(
                                  PhosphorIconsFill.checkCircle,
                                  color: AppColors.forest,
                                  size: 22,
                                )
                              : null,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            Navigator.of(sheetCtx).pop();
                            _switchEvent(event);
                          },
                        );
                      }),
                      if (_activeOrg?.isKetua == true) ...[
                        const Divider(height: 16),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                          child: AppButton(
                            label: 'Buat Kegiatan Baru',
                            icon: PhosphorIconsBold.plus,
                            size: AppButtonSize.compact,
                            onPressed: () {
                              Navigator.of(sheetCtx).pop();
                              _handleCreateEvent();
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleCreateOrganization() async {
    final created = await OrgDialogs.showCreateOrganizationDialog(
      context,
      _orgService,
    );
    if (created == null || !mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Organisasi "${created.name}" berhasil dibuat.'),
        backgroundColor: AppColors.forest,
      ),
    );
    await _bootstrap(preferredOrgId: created.id);
  }

  Future<void> _handleJoinOrganization() async {
    final result = await OrgDialogs.showJoinOrganizationDialog(
      context,
      _memberService,
    );
    if (result == null || !mounted) return;

    final org = result.organization;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.alreadyMember
              ? 'Anda sudah tergabung di "${org.name}".'
              : 'Berhasil bergabung ke "${org.name}" sebagai ${org.roleDisplayTitle}.',
        ),
        backgroundColor: AppColors.forest,
      ),
    );
    await _bootstrap(preferredOrgId: org.id);
  }

  Future<void> _handleCreateEvent() async {
    final org = _activeOrg;
    if (org == null) return;
    if (!org.isKetua) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Hanya Ketua Kegiatan yang dapat membuat kegiatan baru.'),
          backgroundColor: AppColors.statusRejectedText,
        ),
      );
      return;
    }

    final created = await OrgDialogs.showCreateEventDialog(
      context,
      _orgService,
      org.id,
    );
    if (created == null || !mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Kegiatan "${created.name}" berhasil dibuat.'),
        backgroundColor: AppColors.forest,
      ),
    );
    await _loadOrgContext(org, preferredEventId: created.id);
  }

  Future<void> _handleOpenServerConfig() async {
    final currentUrl = await _storage.getBaseUrl();
    if (!mounted) return;

    final savedUrl = await ServerConfigDialog.show(
      context,
      storage: _storage,
      initialUrl: currentUrl,
    );

    if (savedUrl != null && mounted) {
      setState(() => _currentBaseUrl = savedUrl);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Alamat server disimpan: $savedUrl'),
          backgroundColor: AppColors.forest,
        ),
      );
      await _bootstrap(
        preferredOrgId: _activeOrg?.id,
        preferredEventId: _activeEvent?.id,
      );
    }
  }

  Future<void> _handleLogout() async {
    await _authService.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      SmoothPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Future<void> _openExpenseCreate() async {
    final org = _activeOrg;
    final event = _activeEvent;
    if (org == null || event == null) return;

    await Navigator.of(context).push<bool>(
      SmoothPageRoute(
        builder: (_) => ExpenseCreateScreen(
          organization: org,
          event: event,
        ),
      ),
    );
    if (mounted) {
      await _loadEventData(event.id, silent: true);
    }
  }

  Future<void> _openExpenseDetail(ExpenseRequestModel expense) async {
    final org = _activeOrg;
    final event = _activeEvent;
    if (org == null || event == null) return;

    await Navigator.of(context).push<bool>(
      SmoothPageRoute(
        builder: (_) => ExpenseDetailScreen(
          expense: expense,
          organization: org,
        ),
      ),
    );
    if (mounted) {
      await _loadEventData(event.id, silent: true);
    }
  }

  Future<void> _openBendaharaReview({int initialTabIndex = 0}) async {
    final org = _activeOrg;
    final event = _activeEvent;
    if (org == null || event == null) return;

    await Navigator.of(context).push<bool>(
      SmoothPageRoute(
        builder: (_) => BendaharaReviewScreen(
          organization: org,
          event: event,
          initialTabIndex: initialTabIndex,
        ),
      ),
    );
    if (mounted) {
      await _loadEventData(event.id, silent: true);
    }
  }

  Future<void> _openScenarios() async {
    final org = _activeOrg;
    final event = _activeEvent;
    if (org == null || event == null) return;

    await Navigator.of(context).push<void>(
      SmoothPageRoute(
        builder: (_) => ScenarioListScreen(
          organization: org,
          event: event,
        ),
      ),
    );
    if (mounted) {
      await _loadEventData(event.id, silent: true);
    }
  }

  Future<void> _openBudgetVersions() async {
    final org = _activeOrg;
    final event = _activeEvent;
    if (org == null || event == null) return;

    await Navigator.of(context).push<void>(
      SmoothPageRoute(
        builder: (_) => BudgetVersionListScreen(
          organization: org,
          event: event,
        ),
      ),
    );
    if (mounted) {
      await _loadEventData(event.id, silent: true);
    }
  }

  Future<void> _openBudgetVersionDetail(BudgetVersionModel version) async {
    final org = _activeOrg;
    final event = _activeEvent;
    if (org == null || event == null) return;

    await Navigator.of(context).push<void>(
      SmoothPageRoute(
        builder: (_) => BudgetVersionDetailScreen(
          organization: org,
          event: event,
          versionId: version.id,
        ),
      ),
    );
    if (mounted) {
      await _loadEventData(event.id, silent: true);
    }
  }

  String get _appBarTitle {
    if (_organizations.isEmpty) return 'RekaDana';
    switch (_currentTabIndex) {
      case 0:
        return 'Beranda Anggaran';
      case 1:
        return 'Pengeluaran & Nota';
      case 2:
        return 'Rencana & Simulasi';
      case 3:
        return 'Tim & Pengaturan';
      default:
        return 'RekaDana';
    }
  }

  bool get _hasActiveBudget {
    if (_report != null) return _report!.hasActiveBudget;
    return _budgetVersions.any((v) => v.isApproved);
  }

  int get _pendingExpenseActionCount {
    if (_activeOrg?.isBendahara != true) return 0;
    return _expenses.where((e) => e.isPending || e.isApproved).length;
  }

  int get _pendingBudgetReviewCount {
    if (_activeOrg?.isBendahara != true) return 0;
    return _budgetVersions
        .where((v) =>
            v.isSubmitted &&
            (_currentUserId == null || v.submittedBy != _currentUserId))
        .length;
  }

  @override
  Widget build(BuildContext context) {
    final org = _activeOrg;

    return Scaffold(
      backgroundColor: AppColors.cloud,
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.mint,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Image.asset(
                'assets/logo.png',
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const PhosphorIcon(
                  PhosphorIconsDuotone.wallet,
                  size: 20,
                  color: AppColors.forest,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _appBarTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.forest,
                    ),
                  ),
                  if (org != null)
                    Text(
                      '${org.name} · ${org.roleDisplayTitle}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (!_isBootstrapping && _organizations.isNotEmpty)
            IconButton(
              tooltip: 'Muat Ulang Data',
              icon: const PhosphorIcon(
                PhosphorIconsRegular.arrowsClockwise,
                color: AppColors.forest,
                size: 21,
              ),
              onPressed: () {
                HapticFeedback.selectionClick();
                _refreshActiveContext();
              },
            ),
          if (_organizations.isEmpty && !_isBootstrapping)
            IconButton(
              tooltip: 'Keluar',
              icon: const PhosphorIcon(
                PhosphorIconsRegular.signOut,
                color: AppColors.textSecondary,
                size: 21,
              ),
              onPressed: _handleLogout,
            ),
        ],
      ),
      body: _buildBody(org),
      bottomNavigationBar: org == null
          ? null
          : Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: const Border(top: BorderSide(color: AppColors.border)),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.forest.withValues(alpha: 0.05),
                    blurRadius: 12,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: NavigationBar(
                selectedIndex: _currentTabIndex,
                backgroundColor: AppColors.surface,
                indicatorColor: AppColors.mint,
                height: 68,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                onDestinationSelected: (index) {
                  if (_currentTabIndex != index) {
                    HapticFeedback.selectionClick();
                    setState(() => _currentTabIndex = index);
                  }
                },
                destinations: [
                  const NavigationDestination(
                    icon: PhosphorIcon(PhosphorIconsRegular.wallet, size: 22),
                    selectedIcon: PhosphorIcon(
                      PhosphorIconsFill.wallet,
                      color: AppColors.forest,
                      size: 22,
                    ),
                    label: 'Beranda',
                  ),
                  NavigationDestination(
                    icon: _buildCountBadge(
                      icon: PhosphorIconsRegular.receipt,
                      count: _pendingExpenseActionCount,
                    ),
                    selectedIcon: _buildCountBadge(
                      icon: PhosphorIconsFill.receipt,
                      count: _pendingExpenseActionCount,
                      selected: true,
                    ),
                    label: 'Pengeluaran',
                  ),
                  NavigationDestination(
                    icon: _buildCountBadge(
                      icon: PhosphorIconsRegular.slidersHorizontal,
                      count: _pendingBudgetReviewCount,
                    ),
                    selectedIcon: _buildCountBadge(
                      icon: PhosphorIconsFill.slidersHorizontal,
                      count: _pendingBudgetReviewCount,
                      selected: true,
                    ),
                    label: 'Rencana',
                  ),
                  const NavigationDestination(
                    icon: PhosphorIcon(PhosphorIconsRegular.usersThree, size: 22),
                    selectedIcon: PhosphorIcon(
                      PhosphorIconsFill.usersThree,
                      color: AppColors.forest,
                      size: 22,
                    ),
                    label: 'Tim',
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildCountBadge({
    required Object icon,
    required int count,
    bool selected = false,
  }) {
    final iconWidget = PhosphorIcon(
      icon,
      size: 22,
      color: selected ? AppColors.forest : AppColors.textSecondary,
    );
    if (count <= 0) return iconWidget;

    return Badge(
      label: Text(count.toString()),
      backgroundColor: AppColors.forest,
      textColor: AppColors.onPrimary,
      child: iconWidget,
    );
  }

  Widget _buildBody(OrganizationModel? org) {
    if (_isBootstrapping) {
      return const SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: DashboardSkeleton(),
        ),
      );
    }

    if (_bootstrapError != null && org == null) {
      return ErrorStateView(
        message: _bootstrapError!,
        onRetry: _bootstrap,
      );
    }

    if (org == null) {
      return _buildNoOrganizationOnboarding();
    }

    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final stack = IndexedStack(
      index: _currentTabIndex,
      children: [
        DashboardTab(
          organization: org,
          events: _events,
          activeEvent: _activeEvent,
          report: _report,
          budgetVersions: _budgetVersions,
          scenarios: _scenarios,
          expenses: _expenses,
          currentUserId: _currentUserId,
          isLoadingEventData: _isLoadingEventData,
          eventDataError: _eventDataError,
          onRefresh: _refreshActiveContext,
          onPickOrganization: _showOrganizationPickerSheet,
          onPickEvent: _showEventPickerSheet,
          onCreateEvent: _handleCreateEvent,
          onOpenExpenseCreate: _openExpenseCreate,
          onOpenExpenseDetail: _openExpenseDetail,
          onOpenExpensesWithFilter: (filter) {
            setState(() {
              _expenseFilter = filter;
              _currentTabIndex = 1;
            });
          },
          onOpenBendaharaReview: ({int initialTabIndex = 0}) {
            _openBendaharaReview(initialTabIndex: initialTabIndex);
          },
          onOpenScenarios: _openScenarios,
          onOpenBudgetVersionDetail: _openBudgetVersionDetail,
          onOpenBudgetVersions: _openBudgetVersions,
        ),
        ExpensesTab(
          organization: org,
          events: _events,
          activeEvent: _activeEvent,
          expenses: _expenses,
          hasActiveBudget: _hasActiveBudget,
          selectedFilter: _expenseFilter,
          isLoading: _isLoadingEventData,
          errorMessage: _eventDataError,
          onFilterChanged: (filter) {
            setState(() => _expenseFilter = filter);
          },
          onRefresh: _refreshActiveContext,
          onPickEvent: _showEventPickerSheet,
          onCreateEvent: _handleCreateEvent,
          onOpenExpenseCreate: _openExpenseCreate,
          onOpenExpenseDetail: _openExpenseDetail,
          onOpenBendaharaReview: ({int initialTabIndex = 0}) {
            _openBendaharaReview(initialTabIndex: initialTabIndex);
          },
          onOpenBudgetPlanning: () {
            setState(() => _currentTabIndex = 2);
          },
        ),
        PlanningTab(
          organization: org,
          events: _events,
          activeEvent: _activeEvent,
          scenarios: _scenarios,
          budgetVersions: _budgetVersions,
          currentUserId: _currentUserId,
          isLoading: _isLoadingEventData,
          errorMessage: _eventDataError,
          onRefresh: _refreshActiveContext,
          onSelectEvent: _switchEvent,
          onCreateEvent: _handleCreateEvent,
          onOpenScenarios: _openScenarios,
          onOpenBudgetVersions: _openBudgetVersions,
          onOpenBudgetVersionDetail: _openBudgetVersionDetail,
        ),
        TeamTab(
          organization: org,
          organizationsCount: _organizations.length,
          currentUserId: _currentUserId,
          currentUserName: _currentUserName,
          currentUserEmail: _currentUserEmail,
          currentBaseUrl: _currentBaseUrl,
          members: _members,
          invites: _invites,
          memberService: _memberService,
          isLoading: _isLoadingTeam,
          errorMessage: _teamError,
          memberApiUnavailable: _memberApiUnavailable,
          onRefresh: () => _loadTeamForOrg(org),
          onPickOrganization: _showOrganizationPickerSheet,
          onCreateOrganization: _handleCreateOrganization,
          onJoinOrganization: _handleJoinOrganization,
          onOpenServerConfig: _handleOpenServerConfig,
          onLogout: _handleLogout,
        ),
      ],
    );

    if (reduceMotion) return stack;

    return TweenAnimationBuilder<double>(
      key: ValueKey(_currentTabIndex),
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) {
        return Opacity(
          opacity: 0.72 + (0.28 * t),
          child: Transform.translate(
            offset: Offset(0, (1 - t) * 8),
            child: child,
          ),
        );
      },
      child: stack,
    );
  }

  Widget _buildNoOrganizationOnboarding() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: StaggeredEntrance(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ForestDiagonalBackground(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.growth,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const PhosphorIcon(
                            PhosphorIconsBold.buildings,
                            size: 22,
                            color: AppColors.forest,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Selamat Datang, $_currentUserName',
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: AppColors.onPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Akun Anda belum terhubung ke organisasi kepanitiaan mana pun. Buat organisasi baru atau masukkan kode undangan dari Ketua Kegiatan.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.mint,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppButton.accent(
                          label: 'Gabung dengan Kode Undangan',
                          icon: PhosphorIconsDuotone.ticket,
                          onPressed: _handleJoinOrganization,
                        ),
                        const SizedBox(height: 12),
                        AppButton(
                          label: 'Buat Organisasi Baru',
                          icon: PhosphorIconsDuotone.plusCircle,
                          onPressed: _handleCreateOrganization,
                        ),
                        const SizedBox(height: 16),
                        const Divider(height: 1),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: TextButton.icon(
                                onPressed: _handleOpenServerConfig,
                                icon: const PhosphorIcon(
                                  PhosphorIconsDuotone.hardDrives,
                                  size: 18,
                                  color: AppColors.forest,
                                ),
                                label: const Text('Server API'),
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.forest,
                                  minimumSize: const Size(44, 44),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextButton.icon(
                                onPressed: _refreshActiveContext,
                                icon: const PhosphorIcon(
                                  PhosphorIconsRegular.arrowsClockwise,
                                  size: 18,
                                  color: AppColors.forest,
                                ),
                                label: const Text('Muat Ulang'),
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.forest,
                                  minimumSize: const Size(44, 44),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

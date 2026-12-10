import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/secure_storage_service.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/error_sanitizer.dart';
import '../../core/widgets/app_button.dart';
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

  List<OrganizationModel> _organizations = [];
  OrganizationModel? _activeOrg;

  List<EventModel> _events = [];
  EventModel? _activeEvent;
  String? _preferredEventId;
  String? _eventsLoadedOrgId;
  bool _isLoadingEvents = false;
  String? _eventsError;

  BudgetVsActualReportModel? _report;
  String? _loadedReportEventId;
  bool _isLoadingReport = false;
  String? _reportError;

  List<BudgetVersionModel> _budgetVersions = [];
  List<ScenarioModel> _scenarios = [];
  String? _loadedPlanningEventId;
  String? _loadedBudgetVersionsEventId;
  bool _isLoadingPlanning = false;
  String? _planningError;

  List<ExpenseRequestModel> _expenses = [];
  String? _loadedExpensesEventId;
  bool _isLoadingExpenses = false;
  bool _isLoadingMoreExpenses = false;
  String? _expensesError;
  int _expensesPage = 0;
  bool _expensesHasNext = false;
  int _expensesTotal = 0;
  String _expenseFilter = 'all';

  List<OrganizationMemberModel> _members = [];
  List<OrganizationInviteModel> _invites = [];
  String? _loadedTeamOrgId;
  bool _isLoadingTeam = false;
  String? _teamError;
  bool _memberApiUnavailable = false;

  int _orgRequestSeq = 0;
  int _eventsRequestSeq = 0;
  int _reportRequestSeq = 0;
  int _expensesRequestSeq = 0;
  int _planningRequestSeq = 0;
  int _teamRequestSeq = 0;

  static const int _expensePageSize = 10;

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
        _storage.getLastOrgId(),
        _storage.getLastEventId(),
        _orgService.getOrganizations(),
      ]);

      if (!mounted) return;

      final user = results[0] as Map<String, dynamic>?;
      final savedOrgId = results[1] as String?;
      final savedEventId = results[2] as String?;
      final orgs = results[3] as List<OrganizationModel>;

      _currentUserId = user?['id'] as String?;
      _currentUserName =
          (user?['name'] as String?)?.trim().isNotEmpty == true
              ? (user!['name'] as String).trim()
              : 'Pengurus';
      _currentUserEmail = user?['email'] as String? ?? '';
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
        _preferredEventId = targetEventId;
        _isBootstrapping = false;
        _markTabLoading(_currentTabIndex);
      });

      await _storage.saveContextIds(orgId: selectedOrg.id);
      await _ensureTabData(selectedOrg, _currentTabIndex, forceRefresh: true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isBootstrapping = false;
        _bootstrapError = ErrorSanitizer.friendlyMessage(e);
      });
    }
  }

  void _markTabLoading(int tabIndex) {
    if (tabIndex == 3) {
      _isLoadingTeam = true;
      _teamError = null;
      _memberApiUnavailable = false;
      return;
    }
    _isLoadingEvents = true;
    _eventsError = null;
    if (tabIndex == 0) {
      _isLoadingReport = true;
      _reportError = null;
      _isLoadingExpenses = true;
      _expensesError = null;
    } else if (tabIndex == 1) {
      _isLoadingExpenses = true;
      _expensesError = null;
    } else if (tabIndex == 2) {
      _isLoadingPlanning = true;
      _planningError = null;
    }
  }

  void _clearTabLoading(int tabIndex) {
    if (tabIndex == 3) {
      _isLoadingTeam = false;
      return;
    }
    _isLoadingEvents = false;
    if (tabIndex == 0) {
      _isLoadingReport = false;
      _isLoadingExpenses = false;
    } else if (tabIndex == 1) {
      _isLoadingExpenses = false;
    } else if (tabIndex == 2) {
      _isLoadingPlanning = false;
    }
  }

  Future<void> _switchToTab(int index, {String? expenseFilter}) async {
    final activeOrg = _activeOrg;
    setState(() {
      if (expenseFilter != null) {
        _expenseFilter = expenseFilter;
      }
      _currentTabIndex = index;
      if (activeOrg != null) {
        _markTabLoading(index);
      }
    });
    if (activeOrg != null) {
      await _ensureTabData(activeOrg, index, forceRefresh: true);
    }
  }

  Future<void> _reloadCurrentTabAfterNavigation(OrganizationModel org) async {
    setState(() => _markTabLoading(_currentTabIndex));
    await _ensureTabData(org, _currentTabIndex, forceRefresh: true);
  }

  /// Memuat hanya data yang dibutuhkan tab aktif agar aplikasi tetap ringan.
  Future<void> _ensureTabData(
    OrganizationModel org,
    int tabIndex, {
    bool forceRefresh = false,
    bool silent = false,
  }) async {
    final orgSeq = _orgRequestSeq;
    if (tabIndex == 3) {
      if (forceRefresh || _loadedTeamOrgId != org.id) {
        await _loadTeamForOrg(org, seq: orgSeq, silent: silent);
      }
      return;
    }

    if (forceRefresh || _eventsLoadedOrgId != org.id) {
      await _loadEventsForOrg(
        org,
        seq: orgSeq,
        preferredEventId: _preferredEventId,
      );
      if (!mounted || orgSeq != _orgRequestSeq || _activeOrg?.id != org.id) {
        return;
      }
    }

    final event = _activeEvent;
    if (event == null) return;

    await _loadDataForActiveEventTab(
      org: org,
      event: event,
      tabIndex: tabIndex,
      forceRefresh: forceRefresh,
      silent: silent,
    );
  }

  Future<void> _loadEventsForOrg(
    OrganizationModel org, {
    required int seq,
    String? preferredEventId,
  }) async {
    final eventsSeq = ++_eventsRequestSeq;
    setState(() {
      _isLoadingEvents = true;
      _eventsError = null;
    });

    try {
      final events = await _orgService.getEvents(org.id);
      if (!mounted || seq != _orgRequestSeq || eventsSeq != _eventsRequestSeq) {
        return;
      }

      if (events.isEmpty) {
        setState(() {
          _events = [];
          _eventsLoadedOrgId = org.id;
          _activeEvent = null;
          _report = null;
          _budgetVersions = [];
          _scenarios = [];
          _expenses = [];
          _loadedReportEventId = null;
          _loadedExpensesEventId = null;
          _loadedPlanningEventId = null;
          _loadedBudgetVersionsEventId = null;
          _expensesPage = 0;
          _expensesHasNext = false;
          _expensesTotal = 0;
          _isLoadingEvents = false;
          _isLoadingReport = false;
          _isLoadingExpenses = false;
          _isLoadingPlanning = false;
          _eventsError = null;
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
        _eventsLoadedOrgId = org.id;
        _activeEvent = selectedEvent;
        _isLoadingEvents = false;
        _eventsError = null;
      });

      await _storage.saveContextIds(orgId: org.id, eventId: selectedEvent.id);
    } catch (e) {
      if (!mounted || seq != _orgRequestSeq || eventsSeq != _eventsRequestSeq) {
        return;
      }
      setState(() {
        _isLoadingEvents = false;
        _isLoadingReport = false;
        _isLoadingExpenses = false;
        _isLoadingPlanning = false;
        _eventsError = ErrorSanitizer.friendlyMessage(e);
      });
    }
  }

  Future<void> _loadDataForActiveEventTab({
    required OrganizationModel org,
    required EventModel event,
    required int tabIndex,
    bool forceRefresh = false,
    bool silent = false,
  }) async {
    if (tabIndex == 0) {
      final futures = <Future<void>>[];
      if (forceRefresh || _loadedReportEventId != event.id) {
        futures.add(_loadReportForEvent(event.id, silent: silent));
      }
      if (forceRefresh || _loadedExpensesEventId != event.id) {
        futures.add(_loadExpensesFirstPage(event.id, silent: silent));
      }
      await Future.wait(futures);

      if (!mounted || _activeEvent?.id != event.id) return;
      final hasActive = _report?.hasActiveBudget ?? false;
      if (!hasActive) {
        if (forceRefresh || _loadedPlanningEventId != event.id) {
          await _loadPlanningForEvent(event.id, silent: true);
        }
      } else if (org.isBendahara) {
        if (forceRefresh ||
            (_loadedPlanningEventId != event.id &&
                _loadedBudgetVersionsEventId != event.id)) {
          await _loadBudgetVersionsOnlyForEvent(event.id);
        }
      }
      return;
    }

    if (tabIndex == 1) {
      final futures = <Future<void>>[];
      if (forceRefresh || _loadedExpensesEventId != event.id) {
        futures.add(_loadExpensesFirstPage(event.id, silent: silent));
      }
      if (forceRefresh ||
          (_loadedReportEventId != event.id &&
              _loadedPlanningEventId != event.id &&
              _loadedBudgetVersionsEventId != event.id)) {
        futures.add(_loadReportForEvent(event.id, silent: true));
      }
      await Future.wait(futures);
      return;
    }

    if (tabIndex == 2) {
      if (forceRefresh || _loadedPlanningEventId != event.id) {
        await _loadPlanningForEvent(event.id, silent: silent);
      }
    }
  }

  Future<void> _loadReportForEvent(
    String eventId, {
    bool silent = false,
  }) async {
    final seq = ++_reportRequestSeq;
    if (!silent) {
      setState(() {
        _isLoadingReport = true;
        _reportError = null;
      });
    }

    try {
      final report = await _orgService.getBudgetReport(eventId);
      if (!mounted || seq != _reportRequestSeq) return;
      setState(() {
        _report = report;
        _loadedReportEventId = eventId;
        _isLoadingReport = false;
        _reportError = null;
      });
    } catch (e) {
      if (!mounted || seq != _reportRequestSeq) return;
      setState(() {
        _isLoadingReport = false;
        _reportError = ErrorSanitizer.friendlyMessage(e);
      });
    }
  }

  Future<void> _loadExpensesFirstPage(
    String eventId, {
    bool silent = false,
  }) async {
    final seq = ++_expensesRequestSeq;
    if (!silent) {
      setState(() {
        _isLoadingExpenses = true;
        _expensesError = null;
      });
    }

    try {
      final pageResult = await _expenseService.listExpenseRequestsPage(
        eventId,
        page: 1,
        limit: _expensePageSize,
      );
      if (!mounted || seq != _expensesRequestSeq) return;
      setState(() {
        _expenses = pageResult.items;
        _expensesPage = pageResult.page;
        _expensesHasNext = pageResult.hasNext;
        _expensesTotal = pageResult.total;
        _loadedExpensesEventId = eventId;
        _isLoadingExpenses = false;
        _isLoadingMoreExpenses = false;
        _expensesError = null;
      });
    } catch (e) {
      if (!mounted || seq != _expensesRequestSeq) return;
      setState(() {
        _isLoadingExpenses = false;
        _expensesError = ErrorSanitizer.friendlyMessage(e);
      });
    }
  }

  Future<void> _loadMoreExpenses() async {
    final event = _activeEvent;
    if (event == null ||
        _isLoadingExpenses ||
        _isLoadingMoreExpenses ||
        !_expensesHasNext) {
      return;
    }

    final seq = _expensesRequestSeq;
    final nextPage = _expensesPage + 1;
    setState(() => _isLoadingMoreExpenses = true);

    try {
      final pageResult = await _expenseService.listExpenseRequestsPage(
        event.id,
        page: nextPage,
        limit: _expensePageSize,
      );
      if (!mounted || seq != _expensesRequestSeq || _activeEvent?.id != event.id) {
        return;
      }
      final existingIds = _expenses.map((e) => e.id).toSet();
      final merged = [
        ..._expenses,
        ...pageResult.items.where((item) => !existingIds.contains(item.id)),
      ];
      setState(() {
        _expenses = merged;
        _expensesPage = pageResult.page;
        _expensesHasNext = pageResult.hasNext;
        _expensesTotal = pageResult.total;
        _isLoadingMoreExpenses = false;
      });
    } catch (e) {
      if (!mounted || seq != _expensesRequestSeq) return;
      setState(() => _isLoadingMoreExpenses = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ErrorSanitizer.friendlyMessage(e)),
          backgroundColor: AppColors.statusRejectedText,
        ),
      );
    }
  }

  Future<void> _loadPlanningForEvent(
    String eventId, {
    bool silent = false,
  }) async {
    final seq = ++_planningRequestSeq;
    if (!silent) {
      setState(() {
        _isLoadingPlanning = true;
        _planningError = null;
      });
    }

    try {
      final results = await Future.wait([
        _scenarioService.getScenarios(eventId),
        _budgetService.listBudgetVersions(eventId),
      ]);
      if (!mounted || seq != _planningRequestSeq) return;
      setState(() {
        _scenarios = results[0] as List<ScenarioModel>;
        _budgetVersions = results[1] as List<BudgetVersionModel>;
        _loadedPlanningEventId = eventId;
        _loadedBudgetVersionsEventId = eventId;
        _isLoadingPlanning = false;
        _planningError = null;
      });
    } catch (e) {
      if (!mounted || seq != _planningRequestSeq) return;
      setState(() {
        _isLoadingPlanning = false;
        _planningError = ErrorSanitizer.friendlyMessage(e);
      });
    }
  }

  Future<void> _loadBudgetVersionsOnlyForEvent(String eventId) async {
    final seq = ++_planningRequestSeq;
    try {
      final versions = await _budgetService.listBudgetVersions(eventId);
      if (!mounted || seq != _planningRequestSeq) return;
      setState(() {
        _budgetVersions = versions;
        _loadedBudgetVersionsEventId = eventId;
      });
    } catch (_) {
      // Abaikan diam-diam saat pra-muat banner Bendahara di Beranda.
    }
  }

  Future<void> _loadTeamForOrg(
    OrganizationModel org, {
    int? seq,
    bool silent = false,
  }) async {
    final teamSeq = ++_teamRequestSeq;
    if (!silent) {
      setState(() {
        _isLoadingTeam = true;
        _teamError = null;
        _memberApiUnavailable = false;
      });
    }

    try {
      final members = await _memberService.listMembers(org.id);
      List<OrganizationInviteModel> invites = const [];
      if (org.isKetua) {
        invites = await _memberService.listInvites(org.id);
      }
      if (!mounted ||
          teamSeq != _teamRequestSeq ||
          (seq != null && seq != _orgRequestSeq)) {
        return;
      }

      setState(() {
        _members = members;
        _invites = invites;
        _loadedTeamOrgId = org.id;
        _isLoadingTeam = false;
        _teamError = null;
        _memberApiUnavailable = false;
      });
    } on ApiException catch (e) {
      if (!mounted ||
          teamSeq != _teamRequestSeq ||
          (seq != null && seq != _orgRequestSeq)) {
        return;
      }
      if (e.statusCode == 404) {
        setState(() {
          _members = [];
          _invites = [];
          _loadedTeamOrgId = org.id;
          _isLoadingTeam = false;
          _teamError = null;
          _memberApiUnavailable = true;
        });
      } else {
        setState(() {
          _isLoadingTeam = false;
          _teamError = ErrorSanitizer.friendlyMessage(e);
        });
      }
    } catch (e) {
      if (!mounted ||
          teamSeq != _teamRequestSeq ||
          (seq != null && seq != _orgRequestSeq)) {
        return;
      }
      setState(() {
        _isLoadingTeam = false;
        _teamError = ErrorSanitizer.friendlyMessage(e);
      });
    }
  }

  Future<void> _refreshActiveContext() async {
    final org = _activeOrg;
    if (org == null) {
      await _bootstrap();
      return;
    }

    setState(() => _markTabLoading(_currentTabIndex));

    try {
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
        _preferredEventId = _activeEvent?.id ?? _preferredEventId;
      });

      await _ensureTabData(refreshedOrg, _currentTabIndex, forceRefresh: true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _clearTabLoading(_currentTabIndex));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ErrorSanitizer.friendlyMessage(e)),
          backgroundColor: AppColors.statusRejectedText,
        ),
      );
    }
  }

  Future<void> _switchOrganization(OrganizationModel org) async {
    if (_activeOrg?.id == org.id) return;
    await _storage.saveContextIds(orgId: org.id);
    final savedEventId = await _storage.getLastEventId();
    if (!mounted) return;

    _orgRequestSeq++;
    _eventsRequestSeq++;
    _reportRequestSeq++;
    _expensesRequestSeq++;
    _planningRequestSeq++;
    _teamRequestSeq++;

    setState(() {
      _activeOrg = org;
      _preferredEventId = savedEventId;
      _events = [];
      _eventsLoadedOrgId = null;
      _eventsError = null;
      _activeEvent = null;
      _report = null;
      _loadedReportEventId = null;
      _reportError = null;
      _budgetVersions = [];
      _scenarios = [];
      _loadedPlanningEventId = null;
      _loadedBudgetVersionsEventId = null;
      _planningError = null;
      _expenses = [];
      _loadedExpensesEventId = null;
      _expensesError = null;
      _expensesPage = 0;
      _expensesHasNext = false;
      _expensesTotal = 0;
      _members = [];
      _invites = [];
      _loadedTeamOrgId = null;
      _teamError = null;
      _memberApiUnavailable = false;
      _expenseFilter = 'all';
      _markTabLoading(_currentTabIndex);
    });

    await _ensureTabData(org, _currentTabIndex, forceRefresh: true);
  }

  Future<void> _switchEvent(EventModel event) async {
    if (_activeEvent?.id == event.id) return;
    final org = _activeOrg;
    if (org != null) {
      await _storage.saveContextIds(orgId: org.id, eventId: event.id);
    }
    if (!mounted || org == null) return;

    _reportRequestSeq++;
    _expensesRequestSeq++;
    _planningRequestSeq++;

    setState(() {
      _activeEvent = event;
      _preferredEventId = event.id;
      _report = null;
      _loadedReportEventId = null;
      _reportError = null;
      _budgetVersions = [];
      _scenarios = [];
      _loadedPlanningEventId = null;
      _loadedBudgetVersionsEventId = null;
      _planningError = null;
      _expenses = [];
      _loadedExpensesEventId = null;
      _expensesError = null;
      _expensesPage = 0;
      _expensesHasNext = false;
      _expensesTotal = 0;
      _expenseFilter = 'all';
      _markTabLoading(_currentTabIndex);
    });

    await _ensureTabData(org, _currentTabIndex, forceRefresh: true);
  }

  Future<void> _showOrganizationPickerSheet() async {
    if (_organizations.isEmpty) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetCtx) {
        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetCtx).size.height * 0.72,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Text(
                  'Pilih Organisasi',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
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
                            color: AppColors.textPrimary,
                          ),
                        ),
                        subtitle: Text(org.roleDisplayTitle),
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
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: AppButton.ghost(
                              label: 'Gabung Kode',
                              icon: PhosphorIconsRegular.ticket,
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
                              label: 'Buat Organisasi',
                              icon: PhosphorIconsBold.plus,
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
        );
      },
    );
  }

  Future<void> _showEventPickerSheet() async {
    if (_events.isEmpty) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetCtx) {
        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetCtx).size.height * 0.72,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Text(
                  'Pilih Kegiatan',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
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
                            color: AppColors.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          'Pagu ${CurrencyFormatter.format(event.availableFunds)} · ${event.participantCount} peserta',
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
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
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
    _eventsLoadedOrgId = null;
    _preferredEventId = created.id;
    _loadedReportEventId = null;
    _loadedExpensesEventId = null;
    _loadedPlanningEventId = null;
    _loadedBudgetVersionsEventId = null;
    await _reloadCurrentTabAfterNavigation(org);
  }

  Future<void> _handleLogout() async {
    await _authService.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Future<void> _openExpenseCreate() async {
    final org = _activeOrg;
    final event = _activeEvent;
    if (org == null || event == null) return;

    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ExpenseCreateScreen(
          organization: org,
          event: event,
        ),
      ),
    );
    if (mounted) {
      _loadedReportEventId = null;
      _loadedExpensesEventId = null;
      await _reloadCurrentTabAfterNavigation(org);
    }
  }

  Future<void> _openExpenseDetail(ExpenseRequestModel expense) async {
    final org = _activeOrg;
    final event = _activeEvent;
    if (org == null || event == null) return;

    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ExpenseDetailScreen(
          expense: expense,
          organization: org,
        ),
      ),
    );
    if (mounted) {
      _loadedReportEventId = null;
      _loadedExpensesEventId = null;
      await _reloadCurrentTabAfterNavigation(org);
    }
  }

  Future<void> _openBendaharaReview({int initialTabIndex = 0}) async {
    final org = _activeOrg;
    final event = _activeEvent;
    if (org == null || event == null) return;

    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => BendaharaReviewScreen(
          organization: org,
          event: event,
          initialTabIndex: initialTabIndex,
        ),
      ),
    );
    if (mounted) {
      _loadedReportEventId = null;
      _loadedExpensesEventId = null;
      await _reloadCurrentTabAfterNavigation(org);
    }
  }

  Future<void> _openScenarios() async {
    final org = _activeOrg;
    final event = _activeEvent;
    if (org == null || event == null) return;

    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ScenarioListScreen(
          organization: org,
          event: event,
        ),
      ),
    );
    if (mounted) {
      _loadedPlanningEventId = null;
      _loadedBudgetVersionsEventId = null;
      _loadedReportEventId = null;
      await _reloadCurrentTabAfterNavigation(org);
    }
  }

  Future<void> _openBudgetVersions() async {
    final org = _activeOrg;
    final event = _activeEvent;
    if (org == null || event == null) return;

    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => BudgetVersionListScreen(
          organization: org,
          event: event,
        ),
      ),
    );
    if (mounted) {
      _loadedPlanningEventId = null;
      _loadedBudgetVersionsEventId = null;
      _loadedReportEventId = null;
      await _reloadCurrentTabAfterNavigation(org);
    }
  }

  Future<void> _openBudgetVersionDetail(BudgetVersionModel version) async {
    final org = _activeOrg;
    final event = _activeEvent;
    if (org == null || event == null) return;

    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => BudgetVersionDetailScreen(
          organization: org,
          event: event,
          versionId: version.id,
        ),
      ),
    );
    if (mounted) {
      _loadedPlanningEventId = null;
      _loadedBudgetVersionsEventId = null;
      _loadedReportEventId = null;
      await _reloadCurrentTabAfterNavigation(org);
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
    final showExpenseFab = !_isBootstrapping &&
        org != null &&
        _currentTabIndex == 1 &&
        _activeEvent != null &&
        _hasActiveBudget;

    return Scaffold(
      backgroundColor: AppColors.cloud,
      appBar: AppBar(
        titleSpacing: 16,
        title: org == null
            ? const Text('RekaDana')
            : InkWell(
                onTap: _showOrganizationPickerSheet,
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    org.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const PhosphorIcon(
                                  PhosphorIconsBold.caretDown,
                                  size: 14,
                                  color: AppColors.textSecondary,
                                ),
                              ],
                            ),
                            Text(
                              org.roleDisplayTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        actions: [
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
      floatingActionButton: showExpenseFab
          ? FloatingActionButton.extended(
              onPressed: _openExpenseCreate,
              icon: const PhosphorIcon(PhosphorIconsBold.plus, size: 18),
              label: const Text('Ajukan Biaya'),
            )
          : null,
      bottomNavigationBar: org == null
          ? null
          : DecoratedBox(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: NavigationBar(
                selectedIndex: _currentTabIndex,
                onDestinationSelected: (index) {
                  if (_currentTabIndex != index) {
                    HapticFeedback.selectionClick();
                    _switchToTab(index);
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

    final isDashboardLoading =
        _isLoadingEvents || (_activeEvent != null && _isLoadingReport);
    final dashboardError = _eventsError ?? _reportError;
    final isExpensesTabLoading =
        _isLoadingEvents || (_activeEvent != null && _isLoadingExpenses);
    final expensesTabError = _eventsError ?? _expensesError;
    final isPlanningTabLoading =
        _isLoadingEvents || (_activeEvent != null && _isLoadingPlanning);
    final planningTabError = _eventsError ?? _planningError;

    return IndexedStack(
      index: _currentTabIndex,
      children: [
        TickerMode(
          enabled: _currentTabIndex == 0,
          child: DashboardTab(
            organization: org,
            events: _events,
            activeEvent: _activeEvent,
            report: _report,
            budgetVersions: _budgetVersions,
            scenarios: _scenarios,
            expenses: _expenses,
            currentUserId: _currentUserId,
            isLoadingEventData: isDashboardLoading,
            isLoadingExpenses: _isLoadingExpenses,
            expensesHasMore: _expensesHasNext,
            totalExpensesCount: _expensesTotal,
            eventDataError: dashboardError,
            onRefresh: _refreshActiveContext,
            onPickOrganization: _showOrganizationPickerSheet,
            onPickEvent: _showEventPickerSheet,
            onCreateEvent: _handleCreateEvent,
            onOpenExpenseCreate: _openExpenseCreate,
            onOpenExpenseDetail: _openExpenseDetail,
            onOpenExpensesWithFilter: (filter) {
              _switchToTab(1, expenseFilter: filter);
            },
            onOpenBendaharaReview: ({int initialTabIndex = 0}) {
              _openBendaharaReview(initialTabIndex: initialTabIndex);
            },
            onOpenScenarios: _openScenarios,
            onOpenBudgetVersionDetail: _openBudgetVersionDetail,
            onOpenBudgetVersions: _openBudgetVersions,
          ),
        ),
        TickerMode(
          enabled: _currentTabIndex == 1,
          child: ExpensesTab(
            organization: org,
            events: _events,
            activeEvent: _activeEvent,
            expenses: _expenses,
            hasActiveBudget: _hasActiveBudget,
            selectedFilter: _expenseFilter,
            isLoading: isExpensesTabLoading,
            isLoadingMore: _isLoadingMoreExpenses,
            hasMore: _expensesHasNext,
            totalCount: _expensesTotal,
            errorMessage: expensesTabError,
            onFilterChanged: (filter) {
              setState(() => _expenseFilter = filter);
            },
            onRefresh: _refreshActiveContext,
            onLoadMore: _loadMoreExpenses,
            onPickEvent: _showEventPickerSheet,
            onCreateEvent: _handleCreateEvent,
            onOpenExpenseCreate: _openExpenseCreate,
            onOpenExpenseDetail: _openExpenseDetail,
            onOpenBendaharaReview: ({int initialTabIndex = 0}) {
              _openBendaharaReview(initialTabIndex: initialTabIndex);
            },
            onOpenBudgetPlanning: () {
              _switchToTab(2);
            },
          ),
        ),
        TickerMode(
          enabled: _currentTabIndex == 2,
          child: PlanningTab(
            organization: org,
            events: _events,
            activeEvent: _activeEvent,
            scenarios: _scenarios,
            budgetVersions: _budgetVersions,
            currentUserId: _currentUserId,
            isLoading: isPlanningTabLoading,
            errorMessage: planningTabError,
            onRefresh: _refreshActiveContext,
            onSelectEvent: _switchEvent,
            onCreateEvent: _handleCreateEvent,
            onOpenScenarios: _openScenarios,
            onOpenBudgetVersions: _openBudgetVersions,
            onOpenBudgetVersionDetail: _openBudgetVersionDetail,
          ),
        ),
        TickerMode(
          enabled: _currentTabIndex == 3,
          child: TeamTab(
            organization: org,
            organizationsCount: _organizations.length,
            currentUserId: _currentUserId,
            currentUserName: _currentUserName,
            currentUserEmail: _currentUserEmail,
            members: _members,
            invites: _invites,
            memberService: _memberService,
            isLoading: _isLoadingTeam,
            errorMessage: _teamError,
            memberApiUnavailable: _memberApiUnavailable,
            onRefresh: _refreshActiveContext,
            onPickOrganization: _showOrganizationPickerSheet,
            onCreateOrganization: _handleCreateOrganization,
            onJoinOrganization: _handleJoinOrganization,
            onLogout: _handleLogout,
          ),
        ),
      ],
    );
  }

  Widget _buildNoOrganizationOnboarding() {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _refreshActiveContext,
        color: AppColors.forest,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight > 48
                      ? constraints.maxHeight - 48
                      : 0,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 60,
                            height: 60,
                            decoration: const BoxDecoration(
                              color: AppColors.mint,
                              shape: BoxShape.circle,
                            ),
                            child: const PhosphorIcon(
                              PhosphorIconsDuotone.buildings,
                              size: 28,
                              color: AppColors.forest,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Selamat Datang, $_currentUserName',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Anda belum tergabung ke organisasi kepanitiaan mana pun. Masuk dengan kode undangan dari Ketua Kegiatan atau buat organisasi baru.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 28),
                        AppButton.accent(
                          label: 'Gabung dengan Kode Undangan',
                          icon: PhosphorIconsRegular.ticket,
                          onPressed: _handleJoinOrganization,
                        ),
                        const SizedBox(height: 12),
                        AppButton(
                          label: 'Buat Organisasi Baru',
                          icon: PhosphorIconsBold.plus,
                          onPressed: _handleCreateOrganization,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Tarik layar ke bawah untuk memuat ulang status organisasi.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

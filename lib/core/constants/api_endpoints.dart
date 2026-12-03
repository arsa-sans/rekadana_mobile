class ApiEndpoints {
  static const String productionBaseUrl = 'https://reka-dana.vercel.app';

  // Server produksi dipakai sebagai default; bisa diganti lewat pengaturan login saat dev lokal.
  static String get defaultBaseUrl => productionBaseUrl;

  // Endpoint Autentikasi
  static const String register = '/api/v1/auth/register';
  static const String login = '/api/v1/auth/login';
  static const String logout = '/api/v1/auth/logout';
  static const String me = '/api/v1/me';

  // Endpoint Organisasi, Anggota & Kegiatan
  static const String organizations = '/api/v1/organizations';
  static const String joinOrganization = '/api/v1/organizations/join';
  static String organizationMembers(String orgId) => '/api/v1/organizations/$orgId/members';
  static String organizationMember(String orgId, String memberId) =>
      '/api/v1/organizations/$orgId/members/$memberId';
  static String organizationInvites(String orgId) => '/api/v1/organizations/$orgId/invites';
  static String organizationInvite(String orgId, String inviteId) =>
      '/api/v1/organizations/$orgId/invites/$inviteId';
  static String events(String orgId) => '/api/v1/organizations/$orgId/events';
  static String eventDetail(String eventId) => '/api/v1/events/$eventId';

  // Endpoint Anggaran
  static String budgets(String eventId) => '/api/v1/events/$eventId/budgets';
  static String budgetVersion(String versionId) => '/api/v1/budget-versions/$versionId';
  static String approveBudget(String versionId) => '/api/v1/budget-versions/$versionId/approve';
  static String rejectBudget(String versionId) => '/api/v1/budget-versions/$versionId/reject';

  // Endpoint Permintaan Pengeluaran
  static String expenseRequests(String eventId) => '/api/v1/events/$eventId/expense-requests';
  static String expenseRequestDetail(String requestId) => '/api/v1/expense-requests/$requestId';
  static String approveExpense(String requestId) => '/api/v1/expense-requests/$requestId/approve';
  static String rejectExpense(String requestId) => '/api/v1/expense-requests/$requestId/reject';
  static String postPayment(String requestId) => '/api/v1/expense-requests/$requestId/payments';
  static String reversePayment(String paymentId) => '/api/v1/payments/$paymentId/reverse';

  // Endpoint Bukti Transaksi
  static const String evidence = '/api/v1/evidence';
  static String evidenceDownload(String evidenceId) => '/api/v1/evidence/$evidenceId/download';
  static String evidenceByRequest(String requestId) =>
      '/api/v1/expense-requests/$requestId/evidence';

  // Endpoint Laporan Realisasi
  static String reportBudgetVsActual(String eventId) => '/api/v1/events/$eventId/reports/budget-vs-actual';

  // Endpoint Scenario Lab
  static String budgetScenarios(String eventId) => '/api/v1/events/$eventId/budget-scenarios';
  static String scenarioDetail(String scenarioId) => '/api/v1/budget-scenarios/$scenarioId';
  static String scenarioItems(String scenarioId) => '/api/v1/budget-scenarios/$scenarioId/items';
  static String scenarioItem(String scenarioId, String itemId) =>
      '/api/v1/budget-scenarios/$scenarioId/items/$itemId';
  static String submitScenario(String scenarioId) => '/api/v1/budget-scenarios/$scenarioId/submit';
}

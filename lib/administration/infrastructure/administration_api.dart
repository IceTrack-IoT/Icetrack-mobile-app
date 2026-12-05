import '../../shared/infrastructure/api_client.dart';

/// Counts of the whole platform (`GET /admin/summary`).
class PlatformSummaryResource {
  const PlatformSummaryResource({
    required this.owners,
    required this.technicians,
    required this.suspendedAccounts,
    required this.sites,
    required this.equipment,
    required this.equipmentOnline,
    required this.activeAlerts,
    required this.criticalAlerts,
    required this.openServiceRequests,
  });

  factory PlatformSummaryResource.fromJson(Map<String, dynamic> json) {
    int read(String key) => (json[key] as num?)?.toInt() ?? 0;
    return PlatformSummaryResource(
      owners: read('owners'),
      technicians: read('technicians'),
      suspendedAccounts: read('suspended_accounts'),
      sites: read('sites'),
      equipment: read('equipment'),
      equipmentOnline: read('equipment_online'),
      activeAlerts: read('active_alerts'),
      criticalAlerts: read('critical_alerts'),
      openServiceRequests: read('open_service_requests'),
    );
  }

  final int owners;
  final int technicians;
  final int suspendedAccounts;
  final int sites;
  final int equipment;
  final int equipmentOnline;
  final int activeAlerts;
  final int criticalAlerts;
  final int openServiceRequests;
}

/// An account of the platform (`GET /admin/accounts`).
class AdministeredAccountResource {
  const AdministeredAccountResource({
    required this.id,
    required this.username,
    required this.role,
    required this.disabled,
    this.fullName,
    this.email,
  });

  factory AdministeredAccountResource.fromJson(Map<String, dynamic> json) => AdministeredAccountResource(
        id: (json['id'] as num).toInt(),
        username: json['username'] as String? ?? '',
        role: json['role'] as String? ?? '',
        disabled: json['disabled'] as bool? ?? false,
        fullName: json['full_name'] as String?,
        email: json['email'] as String?,
      );

  final int id;
  final String username;

  /// OWNER_ROLE, TECHNICIAN_ROLE or ADMIN_ROLE.
  final String role;
  final bool disabled;
  final String? fullName;
  final String? email;

  bool get canBeSuspended => role != 'ADMIN_ROLE';

  AdministeredAccountResource withDisabled(bool value) => AdministeredAccountResource(
      id: id, username: username, role: role, disabled: value, fullName: fullName, email: email);
}

/// REST calls of the platform administrator (`/admin/**`), which only an ADMIN_ROLE session reaches.
class AdministrationApi {
  AdministrationApi([ApiClient? client]) : _client = client ?? ApiClient.instance;

  final ApiClient _client;

  Future<PlatformSummaryResource> summary() async =>
      PlatformSummaryResource.fromJson(await _client.get('/admin/summary') as Map<String, dynamic>);

  /// First page of the accounts, by username, narrowed by a text in the username, name or email.
  Future<List<AdministeredAccountResource>> accounts({String search = '', int size = 50}) async {
    final json = await _client.get('/admin/accounts', query: {
      'page': '0',
      'size': '$size',
      if (search.trim().isNotEmpty) 'search': search.trim(),
    }) as Map<String, dynamic>;
    return (json['content'] as List<dynamic>)
        .map((e) => AdministeredAccountResource.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Suspends an account or lifts its suspension; answers whether it is now suspended.
  Future<bool> changeStatus(int accountId, {required bool disabled}) async {
    final json = await _client.put('/admin/accounts/$accountId/status', body: {'disabled': disabled});
    return (json as Map<String, dynamic>)['disabled'] as bool? ?? disabled;
  }

  /// Sends a general notice to every technician; answers whether the push service accepted it.
  Future<bool> broadcast({required String title, required String body}) async {
    final json = await _client.post('/admin/technician-broadcasts', body: {'title': title, 'body': body});
    return (json as Map<String, dynamic>)['accepted'] as bool? ?? false;
  }
}

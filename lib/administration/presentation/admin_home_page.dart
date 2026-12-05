import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/i18n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../iam/application/auth_service.dart';
import '../../iam/presentation/sign_in_page.dart';
import '../../shared/presentation/error_text.dart';
import '../infrastructure/administration_api.dart';

/// Home of the platform administrator on the phone: the counts of the platform, the accounts it may
/// suspend or reactivate, and the general notice for every technician.
class AdminHomePage extends StatefulWidget {
  const AdminHomePage({super.key});

  @override
  State<AdminHomePage> createState() => _AdminHomePageState();
}

class _AdminHomePageState extends State<AdminHomePage> {
  int _index = 0;

  Future<void> _signOut() async {
    final navigator = Navigator.of(context, rootNavigator: true);
    await AuthService.instance.signOut();
    navigator.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const SignInPage()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('adminTitle')),
        actions: [
          IconButton(tooltip: tr('signOut'), onPressed: _signOut, icon: const Icon(Icons.logout)),
        ],
      ),
      body: IndexedStack(index: _index, children: const [_SummaryTab(), _AccountsTab(), _BroadcastTab()]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
              icon: const Icon(Icons.dashboard_outlined), selectedIcon: const Icon(Icons.dashboard), label: tr('adminTabSummary')),
          NavigationDestination(
              icon: const Icon(Icons.people_outline), selectedIcon: const Icon(Icons.people), label: tr('adminTabAccounts')),
          NavigationDestination(
              icon: const Icon(Icons.campaign_outlined), selectedIcon: const Icon(Icons.campaign), label: tr('adminTabNotices')),
        ],
      ),
    );
  }
}

class _SummaryTab extends StatefulWidget {
  const _SummaryTab();

  @override
  State<_SummaryTab> createState() => _SummaryTabState();
}

class _SummaryTabState extends State<_SummaryTab> {
  final _api = AdministrationApi();
  late Future<PlatformSummaryResource> _summary = _api.summary();

  Future<void> _reload() async {
    setState(() => _summary = _api.summary());
    try {
      await _summary;
    } catch (_) {
      // The FutureBuilder shows the error.
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _reload,
      child: FutureBuilder<PlatformSummaryResource>(
        future: _summary,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ListView(padding: const EdgeInsets.all(24), children: [
              FormMessage(text: errorText(snapshot.error!), isError: true),
            ]);
          }
          final s = snapshot.data!;
          return ListView(padding: const EdgeInsets.fromLTRB(24, 16, 24, 24), children: [
            AppCard(
              child: Column(children: [
                KeyValueRow(icon: Icons.storefront_outlined, label: tr('adminOwners'), value: '${s.owners}'),
                const SizedBox(height: 12),
                KeyValueRow(icon: Icons.engineering_outlined, label: tr('adminTechnicians'), value: '${s.technicians}'),
                const SizedBox(height: 12),
                KeyValueRow(icon: Icons.block_outlined, label: tr('adminSuspended'), value: '${s.suspendedAccounts}'),
              ]),
            ),
            const SizedBox(height: 14),
            AppCard(
              child: Column(children: [
                KeyValueRow(icon: Icons.location_city_outlined, label: tr('adminSites'), value: '${s.sites}'),
                const SizedBox(height: 12),
                KeyValueRow(
                  icon: Icons.kitchen_outlined,
                  label: tr('adminEquipment'),
                  value: '${s.equipment} · ${tr('adminReporting').replaceFirst('{n}', '${s.equipmentOnline}')}',
                ),
                const SizedBox(height: 12),
                KeyValueRow(
                  icon: Icons.warning_amber_outlined,
                  label: tr('adminActiveAlerts'),
                  value: '${s.activeAlerts} · ${tr('adminCritical').replaceFirst('{n}', '${s.criticalAlerts}')}',
                ),
                const SizedBox(height: 12),
                KeyValueRow(icon: Icons.assignment_outlined, label: tr('adminOpenOrders'), value: '${s.openServiceRequests}'),
              ]),
            ),
          ]);
        },
      ),
    );
  }
}

class _AccountsTab extends StatefulWidget {
  const _AccountsTab();

  @override
  State<_AccountsTab> createState() => _AccountsTabState();
}

class _AccountsTabState extends State<_AccountsTab> {
  final _api = AdministrationApi();
  final _search = TextEditingController();
  Timer? _debounce;
  List<AdministeredAccountResource>? _accounts;
  Object? _error;
  int? _busyId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final query = _search.text;
    try {
      final accounts = await _api.accounts(search: query);
      if (!mounted || query != _search.text) return;
      setState(() {
        _accounts = accounts;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _onSearch(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _load);
  }

  Future<void> _toggle(AdministeredAccountResource account) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busyId = account.id);
    try {
      final disabled = await _api.changeStatus(account.id, disabled: !account.disabled);
      if (!mounted) return;
      setState(() => _accounts = [
            for (final a in _accounts ?? const <AdministeredAccountResource>[])
              a.id == account.id ? a.withDisabled(disabled) : a,
          ]);
      messenger.showSnackBar(SnackBar(content: Text(tr(disabled ? 'adminAccountSuspended' : 'adminAccountReactivated'))));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(errorText(e))));
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  String _roleLabel(String role) => switch (role) {
        'OWNER_ROLE' => tr('adminRoleOwner'),
        'TECHNICIAN_ROLE' => tr('adminRoleTechnician'),
        _ => tr('adminRoleAdmin'),
      };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final accounts = _accounts;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.fromLTRB(24, 16, 24, 24), children: [
        TextField(
          controller: _search,
          onChanged: _onSearch,
          decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: tr('adminSearchAccounts')),
        ),
        const SizedBox(height: 16),
        if (_error != null && accounts == null)
          FormMessage(text: errorText(_error!), isError: true)
        else if (accounts == null)
          const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
        else if (accounts.isEmpty)
          Text(tr('adminNoAccounts'), style: text.bodySmall)
        else
          for (final account in accounts) ...[
            AppCard(
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(account.fullName ?? account.username, style: text.titleSmall),
                    Text('${account.username} · ${_roleLabel(account.role)}', style: text.bodySmall),
                    const SizedBox(height: 6),
                    StatusBadge(
                      label: account.disabled ? tr('adminStatusSuspended') : tr('adminStatusActive'),
                      color: account.disabled ? AppColors.danger : AppColors.success,
                    ),
                  ]),
                ),
                if (account.canBeSuspended)
                  OutlinedButton(
                    onPressed: _busyId == account.id ? null : () => _toggle(account),
                    child: Text(account.disabled ? tr('adminReactivate') : tr('adminSuspend')),
                  ),
              ]),
            ),
            const SizedBox(height: 10),
          ],
      ]),
    );
  }
}

class _BroadcastTab extends StatefulWidget {
  const _BroadcastTab();

  @override
  State<_BroadcastTab> createState() => _BroadcastTabState();
}

class _BroadcastTabState extends State<_BroadcastTab> {
  static const int _titleMax = 65;
  static const int _bodyMax = 240;

  final _api = AdministrationApi();
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _body = TextEditingController();
  bool _sending = false;
  String? _message;
  bool _messageIsError = false;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _sending = true;
      _message = null;
    });
    try {
      final accepted = await _api.broadcast(title: _title.text.trim(), body: _body.text.trim());
      if (!mounted) return;
      setState(() {
        _message = tr(accepted ? 'adminNoticeSent' : 'adminNoticeNotAccepted');
        _messageIsError = !accepted;
      });
      if (accepted) {
        _title.clear();
        _body.clear();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _message = errorText(e);
          _messageIsError = true;
        });
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  String? _required(String? value, int max) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return tr('adminNoticeRequired');
    if (text.length > max) return tr('adminNoticeTooLong').replaceFirst('{n}', '$max');
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Form(
      key: _formKey,
      child: ListView(padding: const EdgeInsets.fromLTRB(24, 16, 24, 24), children: [
        Text(tr('adminNoticeIntro'), style: text.bodyMedium?.copyWith(color: AppColors.textMuted)),
        const SizedBox(height: 16),
        FieldLabel(tr('adminNoticeTitle')),
        TextFormField(
          controller: _title,
          maxLength: _titleMax,
          enabled: !_sending,
          validator: (v) => _required(v, _titleMax),
        ),
        const SizedBox(height: 8),
        FieldLabel(tr('adminNoticeBody')),
        TextFormField(
          controller: _body,
          maxLength: _bodyMax,
          maxLines: 4,
          enabled: !_sending,
          validator: (v) => _required(v, _bodyMax),
        ),
        if (_message != null) ...[
          const SizedBox(height: 8),
          FormMessage(text: _message!, isError: _messageIsError),
        ],
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _sending ? null : _send,
          icon: const Icon(Icons.campaign_outlined),
          label: Text(tr('adminNoticeSend')),
        ),
      ]),
    );
  }
}

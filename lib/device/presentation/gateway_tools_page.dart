import 'package:flutter/material.dart';

import '../../core/i18n/app_strings.dart';
import '../../core/i18n/date_format.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../iam/presentation/sign_in_page.dart';
import '../../shared/presentation/error_text.dart';
import '../application/gateway_service.dart';
import '../domain/model/gateway_state.dart';

/// Device tools of a unit: its current state, maintenance mode, buzzer and signal test. Commands
/// travel through the platform to the site's gateway, so they work from any network.
class GatewayToolsPage extends StatefulWidget {
  const GatewayToolsPage({
    super.key,
    required this.equipmentId,
    required this.equipmentName,
  });

  final int equipmentId;
  final String equipmentName;

  @override
  State<GatewayToolsPage> createState() => _GatewayToolsPageState();
}

class _GatewayToolsPageState extends State<GatewayToolsPage> {
  final _service = GatewayService.instance;
  bool _busy = false;
  bool _loading = true;
  GatewayState? _state;
  String? _message;
  bool _messageIsError = false;

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  Future<void> _loadState() async {
    setState(() => _loading = true);
    try {
      final state = await _service.currentState(widget.equipmentId);
      if (!mounted) return;
      setState(() {
        // A silenced buzzer is only known from this session's commands
        _state = GatewayState(
          alarmActive: state.alarmActive,
          buzzerMuted: state.alarmActive && (_state?.buzzerMuted ?? false),
          maintenanceActive: state.maintenanceActive,
          maintenanceExpiresAt: _state?.maintenanceExpiresAt,
        );
      });
    } catch (e) {
      if (mounted) _show(errorText(e), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _show(String message, {bool isError = false}) {
    setState(() {
      _message = message;
      _messageIsError = isError;
    });
  }

  Future<void> _run(Future<CommandOutcome> Function() command, String successKey) async {
    setState(() {
      _busy = true;
      _message = tr('commandSending');
      _messageIsError = false;
    });
    try {
      final outcome = await command();
      if (!mounted) return;
      switch (outcome.kind) {
        case CommandOutcomeKind.applied:
          if (outcome.state != null) setState(() => _state = outcome.state);
          _show(tr(successKey));
        case CommandOutcomeKind.rejected:
          _show(outcome.detail ?? tr('commandRejected'), isError: true);
        case CommandOutcomeKind.expired:
          _show(tr('commandExpired'), isError: true);
        case CommandOutcomeKind.waiting:
          _show(tr('commandWaiting'));
      }
    } catch (e) {
      if (mounted) _show(errorText(e), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Watch(builder: (context) {
      final text = Theme.of(context).textTheme;
      final state = _state;
      final maintenanceOn = state?.maintenanceActive ?? false;
      final buzzerMuted = state?.buzzerMuted ?? false;
      final disabled = _busy || _loading || AppState.instance.isOffline;
      return Scaffold(
        appBar: AppBar(title: Text(tr('gatewayTools'))),
        body: RefreshIndicator(
          onRefresh: _loadState,
          child: ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 24), children: [
            Text(widget.equipmentName, style: text.titleMedium),
            const SizedBox(height: 4),
            Text(tr('gatewayIntro'), style: text.bodyMedium?.copyWith(color: AppColors.textMuted)),
            const SizedBox(height: 16),
            SectionTitle(tr('gatewayDeviceState')),
            const SizedBox(height: 10),
            AppCard(
              child: state == null
                  ? Text(_loading ? tr('gatewayLoading') : tr('gatewayStateUnknown'), style: text.bodySmall)
                  : Column(children: [
                      KeyValueRow(
                        icon: Icons.build_outlined,
                        label: tr('maintenanceMode'),
                        value: state.maintenanceActive
                            ? '${tr('active')}${state.maintenanceExpiresAt == null ? '' : ' · ${tr('until')} ${formatTime(state.maintenanceExpiresAt)}'}'
                            : tr('inactive'),
                      ),
                      const SizedBox(height: 12),
                      KeyValueRow(
                        icon: Icons.volume_off_outlined,
                        label: tr('buzzer'),
                        value: state.buzzerMuted ? tr('buzzerMuted') : tr('buzzerNormal'),
                      ),
                      const SizedBox(height: 12),
                      KeyValueRow(
                        icon: Icons.warning_amber_outlined,
                        label: tr('localAlarm'),
                        value: state.alarmActive ? tr('active') : tr('inactive'),
                      ),
                    ]),
            ),
            if (_message != null) ...[
              const SizedBox(height: 16),
              FormMessage(text: _message!, isError: _messageIsError),
            ],
            const SizedBox(height: 16),
            SectionTitle(tr('gatewayActions')),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: disabled
                  ? null
                  : () => _run(
                        () => _service.setMaintenance(widget.equipmentId, active: !maintenanceOn),
                        maintenanceOn ? 'maintenanceEnded' : 'maintenanceStarted',
                      ),
              icon: Icon(maintenanceOn ? Icons.stop_circle_outlined : Icons.build_circle_outlined),
              label: Text(maintenanceOn ? tr('endMaintenance') : tr('startMaintenance')),
            ),
            const SizedBox(height: 8),
            Text(tr('maintenanceHint'), style: text.bodySmall),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: disabled
                  ? null
                  : () => _run(
                        () => _service.setBuzzerMuted(widget.equipmentId, muted: !buzzerMuted),
                        buzzerMuted ? 'buzzerRestored' : 'buzzerSilenced',
                      ),
              icon: Icon(buzzerMuted ? Icons.volume_up_outlined : Icons.volume_off_outlined),
              label: Text(buzzerMuted ? tr('restoreBuzzer') : tr('muteBuzzer')),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: disabled ? null : () => _run(() => _service.requestSignalTest(widget.equipmentId), 'signalTestSent'),
              icon: const Icon(Icons.lightbulb_outline),
              label: Text(tr('signalTest')),
            ),
            if (_busy || _loading) ...[
              const SizedBox(height: 16),
              const Center(child: CircularProgressIndicator()),
            ],
          ]),
        ),
      );
    });
  }
}

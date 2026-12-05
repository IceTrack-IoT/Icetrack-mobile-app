import '../../assets/infrastructure/assets_api.dart';
import '../../monitoring/infrastructure/monitoring_api.dart';
import '../../shared/infrastructure/uuid.dart';
import '../domain/model/gateway_state.dart';
import '../infrastructure/device_commands_api.dart';
import '../infrastructure/resources/remote_command_resource.dart';

/// Application service for the technician's actions on the device of a unit: maintenance mode,
/// buzzer and signal test. Commands travel through the platform, so they work
/// from any network; the site's gateway applies them within seconds.
class GatewayService {
  GatewayService._();

  static final GatewayService instance = GatewayService._();

  final DeviceCommandsApi _commands = DeviceCommandsApi();
  final AssetsApi _assets = AssetsApi();
  final MonitoringApi _monitoring = MonitoringApi();

  /// How often the phone asks where a command stands.
  static const Duration pollInterval = Duration(seconds: 2);

  /// How long the phone waits for the gateway before telling the technician it is still on its way.
  static const Duration waitLimit = Duration(seconds: 30);

  /// Maintenance and excursion as the platform sees them now.
  Future<GatewayState> currentState(int equipmentId) async {
    final (equipment, alerts) = await (_assets.getEquipment(equipmentId), _monitoring.openAlerts(equipmentId)).wait;
    return GatewayState(
      alarmActive: alerts.any((alert) => alert.type == 'TEMPERATURE_EXCURSION'),
      buzzerMuted: false,
      maintenanceActive: equipment.status == 'MAINTENANCE',
    );
  }

  Future<CommandOutcome> setMaintenance(int equipmentId, {required bool active}) =>
      _run(equipmentId, 'MAINTENANCE', active);

  Future<CommandOutcome> setBuzzerMuted(int equipmentId, {required bool muted}) =>
      _run(equipmentId, 'BUZZER_MUTE', muted);

  Future<CommandOutcome> requestSignalTest(int equipmentId) => _run(equipmentId, 'SIGNAL_TEST', null);

  Future<CommandOutcome> _run(int equipmentId, String type, bool? active) async {
    var command = await _commands.issue(equipmentId: equipmentId, type: type, active: active);
    final deadline = DateTime.now().add(waitLimit);
    while (command.status == 'PENDING' || command.status == 'DELIVERED') {
      if (DateTime.now().isAfter(deadline)) return const CommandOutcome(CommandOutcomeKind.waiting);
      await Future<void>.delayed(pollInterval);
      command = await _commands.get(command.id);
    }
    return switch (command.status) {
      'APPLIED' => CommandOutcome(CommandOutcomeKind.applied, state: _toState(command.resultingState)),
      'REJECTED' => CommandOutcome(CommandOutcomeKind.rejected, detail: command.detail),
      _ => const CommandOutcome(CommandOutcomeKind.expired),
    };
  }

  GatewayState? _toState(DeviceSignalStateResource? r) => r == null
      ? null
      : GatewayState(
          alarmActive: r.alarmActive,
          buzzerMuted: r.buzzerMuted,
          maintenanceActive: r.maintenanceActive,
          maintenanceExpiresAt: parseInstant(r.maintenanceExpiresAt),
        );
}

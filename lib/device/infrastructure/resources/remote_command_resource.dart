/// What the board shows after the gateway applied a remote command (`resulting_state`).
class DeviceSignalStateResource {
  const DeviceSignalStateResource({
    required this.alarmActive,
    required this.buzzerMuted,
    required this.maintenanceActive,
    this.maintenanceExpiresAt,
  });

  factory DeviceSignalStateResource.fromJson(Map<String, dynamic> json) => DeviceSignalStateResource(
        alarmActive: json['alarm_active'] as bool? ?? false,
        buzzerMuted: json['buzzer_muted'] as bool? ?? false,
        maintenanceActive: json['maintenance_active'] as bool? ?? false,
        maintenanceExpiresAt: json['maintenance_expires_at'] as String?,
      );

  final bool alarmActive;
  final bool buzzerMuted;
  final bool maintenanceActive;
  final String? maintenanceExpiresAt;
}

/// A command given to the board of a unit through the platform (`/device-commands`).
class RemoteCommandResource {
  const RemoteCommandResource({
    required this.id,
    required this.type,
    required this.status,
    this.active,
    this.detail,
    this.resultingState,
  });

  factory RemoteCommandResource.fromJson(Map<String, dynamic> json) => RemoteCommandResource(
        id: (json['id'] as num).toInt(),
        type: json['type'] as String? ?? '',
        status: json['status'] as String? ?? 'PENDING',
        active: json['active'] as bool?,
        detail: json['detail'] as String?,
        resultingState: json['resulting_state'] is Map<String, dynamic>
            ? DeviceSignalStateResource.fromJson(json['resulting_state'] as Map<String, dynamic>)
            : null,
      );

  final int id;

  /// MAINTENANCE, BUZZER_MUTE or SIGNAL_TEST.
  final String type;

  /// PENDING, DELIVERED, APPLIED, REJECTED or EXPIRED.
  final String status;
  final bool? active;

  /// Why the gateway refused it.
  final String? detail;
  final DeviceSignalStateResource? resultingState;
}

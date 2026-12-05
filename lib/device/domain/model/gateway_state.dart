/// State of the device as the platform knows it: what the board shows from its next reading on.
class GatewayState {
  const GatewayState({
    required this.alarmActive,
    required this.buzzerMuted,
    required this.maintenanceActive,
    this.maintenanceExpiresAt,
  });

  final bool alarmActive;

  /// Only known after a buzzer command; false otherwise.
  final bool buzzerMuted;
  final bool maintenanceActive;
  final DateTime? maintenanceExpiresAt;
}

/// How a command given through the platform ended.
enum CommandOutcomeKind {
  /// The gateway applied it; the board shows it after its next reading (about 10 s).
  applied,

  /// The gateway refused it, for example a buzzer muted while no excursion is open.
  rejected,

  /// The gateway did not collect it in time: it or its internet link is down.
  expired,

  /// Still travelling when the phone stopped waiting; the gateway may still apply it.
  waiting,
}

class CommandOutcome {
  const CommandOutcome(this.kind, {this.state, this.detail});

  final CommandOutcomeKind kind;

  /// What the board shows after an applied command.
  final GatewayState? state;
  final String? detail;
}

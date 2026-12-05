import 'package:flutter_test/flutter_test.dart';
import 'package:icetrack_mobile/device/infrastructure/resources/remote_command_resource.dart';

void main() {
  test('reads an applied command with the state the board shows', () {
    final command = RemoteCommandResource.fromJson({
      'id': 42,
      'type': 'MAINTENANCE',
      'active': true,
      'status': 'APPLIED',
      'detail': null,
      'resulting_state': {
        'alarm_active': false,
        'buzzer_muted': false,
        'maintenance_active': true,
        'maintenance_expires_at': '2026-12-04T18:30:04Z',
      },
    });

    expect(command.id, 42);
    expect(command.status, 'APPLIED');
    expect(command.resultingState?.maintenanceActive, isTrue);
    expect(command.resultingState?.maintenanceExpiresAt, '2026-12-04T18:30:04Z');
  });

  test('reads a pending command without a state and a rejected one with its reason', () {
    final pending = RemoteCommandResource.fromJson({'id': 1, 'type': 'SIGNAL_TEST', 'status': 'PENDING'});
    final rejected = RemoteCommandResource.fromJson({
      'id': 2,
      'type': 'BUZZER_MUTE',
      'active': true,
      'status': 'REJECTED',
      'detail': 'No excursion is open, so there is no buzzer to silence',
    });

    expect(pending.resultingState, isNull);
    expect(pending.active, isNull);
    expect(rejected.detail, contains('No excursion'));
  });
}

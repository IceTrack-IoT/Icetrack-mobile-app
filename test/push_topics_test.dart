import 'package:flutter_test/flutter_test.dart';
import 'package:icetrack_mobile/notifications/infrastructure/push_messaging.dart';

void main() {
  test('sanitizeTopic replaces characters FCM does not allow', () {
    expect(sanitizeTopic('Fleet A/Unit 1'), 'fleet_a_unit_1');
    expect(sanitizeTopic('role_TECHNICIAN_ROLE'), 'role_technician_role');
  });

  test('PushMessage.fromData reads the threshold change request id when present', () {
    final withId = PushMessage.fromData(
        {'notification_id': '12', 'type': 'THRESHOLD_CHANGE_REQUEST', 'equipment_id': '10', 'threshold_change_request_id': '15'});
    expect(withId.notificationId, 12);
    expect(withId.equipmentId, 10);
    expect(withId.thresholdChangeRequestId, 15);
    expect(PushMessage.fromData({'notification_id': '12', 'type': 'THRESHOLD_CHANGE_REQUEST'}).thresholdChangeRequestId,
        isNull);
  });

  test('pushTopicsFor builds user and role topics', () {
    expect(pushTopicsFor(userId: 7, role: 'TECHNICIAN_ROLE'), ['user_7', 'role_technician_role']);
  });
}

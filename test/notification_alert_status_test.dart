import 'package:flutter_test/flutter_test.dart';
import 'package:icetrack_mobile/notifications/domain/model/app_notification.dart';
import 'package:icetrack_mobile/notifications/infrastructure/assemblers/notification_assembler.dart';
import 'package:icetrack_mobile/notifications/infrastructure/resources/notification_resources.dart';

Map<String, dynamic> _json(Object? status) => {
      'id': 12,
      'type': 'DEVICE_OFFLINE',
      'severity': 'WARNING',
      'message': 'Cold Room #01 is offline',
      'message_key': 'alert.device_offline.raised',
      'message_params': <String, Object?>{},
      'is_read': false,
      'created_at': '2026-12-04T22:35:00Z',
      'source_alert_id': 301,
      'source_alert_status': status,
    };

void main() {
  test('reads the status of the alert a notice was raised for', () {
    final notice = NotificationAssembler.toEntity(NotificationResource.fromJson(_json('ACKNOWLEDGED')));

    expect(notice.sourceAlertStatus, SourceAlertStatus.acknowledged);
    expect(notice.markedRead().sourceAlertStatus, SourceAlertStatus.acknowledged);
  });

  test('reads a missing or unknown status as unknown', () {
    expect(NotificationAssembler.toEntity(NotificationResource.fromJson(_json(null))).sourceAlertStatus, isNull);
    expect(NotificationAssembler.toEntity(NotificationResource.fromJson(_json('ARCHIVED'))).sourceAlertStatus, isNull);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:icetrack_mobile/core/state/app_state.dart';
import 'package:icetrack_mobile/notifications/domain/model/app_notification.dart';
import 'package:icetrack_mobile/notifications/presentation/notification_text.dart';

AppNotification alert(Map<String, Object?> params) => AppNotification(
      id: 1,
      type: NotificationType.temperatureExcursion,
      severity: NotificationSeverity.critical,
      messageKey: 'alert.temperature_excursion.raised',
      params: params,
      fallbackMessage: 'English text',
      isRead: false,
      createdAt: DateTime.utc(2026, 12, 4),
      equipmentId: 10,
    );

void main() {
  tearDown(() => AppState.instance.languageCode = 'es');

  test('a critical alert names the unit and its site, so the technician knows where to go', () {
    AppState.instance.languageCode = 'en';
    final params = {
      'equipment_name': 'Cold Room #01',
      'site_name': 'Main Store',
      'temperature': 9.4,
      'limit': 'MAX',
      'threshold': 8.0,
    };
    expect(notificationText(alert(params)).$1, 'Critical alert · Cold Room #01 (Main Store)');
    expect(notificationText(alert({...params, 'site_name': null})).$1, 'Critical alert · Cold Room #01');
  });
}

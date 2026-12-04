import 'package:flutter_test/flutter_test.dart';
import 'package:icetrack_mobile/core/state/app_state.dart';
import 'package:icetrack_mobile/notifications/domain/model/app_notification.dart';
import 'package:icetrack_mobile/notifications/infrastructure/assemblers/notification_assembler.dart';
import 'package:icetrack_mobile/notifications/presentation/notification_text.dart';
import 'package:icetrack_mobile/shared/infrastructure/api_exception.dart';
import 'package:icetrack_mobile/shared/presentation/error_text.dart';

AppNotification notice(String key, Map<String, Object?> params) => AppNotification(
      id: 1,
      type: NotificationType.thresholdChangeRequest,
      severity: NotificationSeverity.info,
      messageKey: key,
      params: params,
      fallbackMessage: 'English text',
      isRead: false,
      createdAt: DateTime.utc(2026, 12, 4),
      equipmentId: 10,
    );

void main() {
  const params = {
    'threshold_change_request_id': 15,
    'equipment_name': 'Cold Room #01',
    'min_celsius': 2.0,
    'max_celsius': 6.0,
  };

  tearDown(() => AppState.instance.languageCode = 'es');

  test('maps the THRESHOLD_CHANGE_REQUEST type and reads the proposal id', () {
    expect(NotificationAssembler.typeFromApi('THRESHOLD_CHANGE_REQUEST'), NotificationType.thresholdChangeRequest);
    expect(notice('threshold_change.approved', params).thresholdChangeRequestId, 15);
    expect(notice('threshold_change.approved', const {'threshold_change_request_id': '16'}).thresholdChangeRequestId, 16);
    expect(notice('threshold_change.approved', const {}).thresholdChangeRequestId, isNull);
  });

  test('shows an approval in Spanish and English', () {
    AppState.instance.languageCode = 'es';
    expect(notificationText(notice('threshold_change.approved', params)),
        ('Cambio de umbral aprobado · Cold Room #01', 'Nuevo rango: 2.0 °C – 6.0 °C'));
    AppState.instance.languageCode = 'en';
    expect(notificationText(notice('threshold_change.approved', params)),
        ('Threshold change approved · Cold Room #01', 'New range: 2.0 °C – 6.0 °C'));
  });

  test('shows a rejection with its reason, and without it when it is unknown', () {
    AppState.instance.languageCode = 'es';
    expect(notificationText(notice('threshold_change.rejected', {...params, 'reason': 'Stock needs 8 °C'})),
        ('Cambio de umbral rechazado · Cold Room #01', 'Rango propuesto: 2.0 °C – 6.0 °C · Motivo: Stock needs 8 °C'));
    expect(notificationText(notice('threshold_change.rejected', params)).$2, 'Rango propuesto: 2.0 °C – 6.0 °C');
  });

  test('shows a superseded proposal', () {
    AppState.instance.languageCode = 'en';
    expect(
      notificationText(notice('threshold_change.superseded', params)),
      (
        'Threshold proposal superseded · Cold Room #01',
        'The owner changed the threshold directly. Range you proposed: 2.0 °C – 6.0 °C',
      ),
    );
  });

  test('copes with values left out of message_params', () {
    AppState.instance.languageCode = 'en';
    expect(notificationText(notice('threshold_change.approved', const {})),
        ('Threshold change approved · Equipment', 'New range: —'));
  });

  test('explains the proposal errors by code, never by message', () {
    AppState.instance.languageCode = 'en';
    ApiException error(int status, String code) =>
        ApiException(statusCode: status, code: code, message: 'Backend English message');
    expect(thresholdChangeErrorText(error(409, 'THRESHOLD_CHANGE_REQUEST_CONFLICT')),
        'This unit already has a threshold change proposal under review.');
    expect(thresholdChangeErrorText(error(409, 'DUPLICATE_RESOURCE_CONFLICT')),
        'This unit already has a threshold change proposal under review.');
    expect(thresholdChangeErrorText(error(404, 'EQUIPMENT_NOT_FOUND')),
        'You can only propose a threshold change with an accepted or in-progress order for this unit.');
    expect(thresholdChangeErrorText(error(409, 'INVALID_STATUS_TRANSITION')), 'This proposal was already resolved.');
    expect(thresholdChangeErrorText(error(404, 'THRESHOLD_CHANGE_REQUEST_NOT_FOUND')),
        'This proposal does not exist or is not yours.');
    expect(thresholdChangeErrorText(error(400, 'VALIDATION_ERROR')), isNot(contains('Backend')));
  });
}

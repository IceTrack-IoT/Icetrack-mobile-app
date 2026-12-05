enum NotificationType {
  temperatureExcursion,
  deviceOffline,
  sensorFailure,
  serviceRequestUpdate,
  maintenanceWindow,
  thresholdChangeRequest,
  other,
}

enum NotificationSeverity { critical, warning, info }

/// Last known status of the alert a notice was raised for. While it is [open] the owner has not taken
/// charge of it yet; once they acknowledge, resolve or dismiss it the notice is read.
enum SourceAlertStatus { open, acknowledged, resolved, dismissed }

/// Notice addressed to the technician (Notifications bounded context).
/// The backend stores a template key and its values, so the app can show it in the user's language.
///
/// Lifecycle: unread, then read, then archived (swiped away), which also reads it. A notice of an alert
/// follows that alert through [sourceAlertStatus]; the technician may archive it whatever the status,
/// since only the owner acknowledges alerts.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.severity,
    required this.messageKey,
    required this.params,
    required this.fallbackMessage,
    required this.isRead,
    required this.createdAt,
    this.equipmentId,
    this.serviceRequestId,
    this.sourceAlertId,
    this.sourceAlertStatus,
  });

  final int id;
  final NotificationType type;
  final NotificationSeverity severity;
  final String messageKey;
  final Map<String, Object?> params;
  final String fallbackMessage;
  final bool isRead;
  final DateTime createdAt;
  final int? equipmentId;
  final int? serviceRequestId;
  final int? sourceAlertId;

  /// Null for a notice raised for no alert, or stored before the status was recorded.
  final SourceAlertStatus? sourceAlertStatus;

  /// The threshold change proposal a `THRESHOLD_CHANGE_REQUEST` notice is about, when known.
  int? get thresholdChangeRequestId {
    final value = params['threshold_change_request_id'];
    return value is num ? value.toInt() : int.tryParse('${value ?? ''}');
  }

  bool get isAlert =>
      type == NotificationType.temperatureExcursion ||
      type == NotificationType.deviceOffline ||
      type == NotificationType.sensorFailure;

  AppNotification markedRead() => AppNotification(
        id: id,
        type: type,
        severity: severity,
        messageKey: messageKey,
        params: params,
        fallbackMessage: fallbackMessage,
        isRead: true,
        createdAt: createdAt,
        equipmentId: equipmentId,
        serviceRequestId: serviceRequestId,
        sourceAlertId: sourceAlertId,
        sourceAlertStatus: sourceAlertStatus,
      );
}

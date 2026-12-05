import '../../core/i18n/app_strings.dart';
import '../../core/widgets/widgets.dart';
import '../domain/model/app_notification.dart';

/// Title and body of a notice in the app language, built from the template
/// (`message_key` + `message_params`). Unknown keys fall back to the backend text (English).
(String, String) notificationText(AppNotification n) {
  final p = n.params;
  String param(String key) => '${p[key] ?? ''}';
  final equipment = param('equipment_name');
  final order = 'OS-${p['service_request_id'] ?? n.serviceRequestId ?? ''}';
  // A value unknown when the notice was raised is left out of `message_params`.
  final unit = equipment.isEmpty ? tr('equipment') : equipment;
  // Alerts name the site too, so a technician in the field knows where to go (US-32).
  final site = param('site_name');
  final alertUnit = site.isEmpty ? equipment : '${equipment.isEmpty ? unit : equipment} ($site)';
  final min = p['min_celsius'];
  final max = p['max_celsius'];
  final range = min is num && max is num ? '${formatTemp(min.toDouble())} – ${formatTemp(max.toDouble())}' : tr('ntfThresholdUnknownRange');

  String fill(String key, Map<String, String> values) {
    var text = tr(key);
    values.forEach((name, value) => text = text.replaceAll('{$name}', value));
    return text;
  }

  switch (n.messageKey) {
    case 'alert.temperature_excursion.raised':
      final temperature = double.tryParse(param('temperature'));
      final threshold = double.tryParse(param('threshold'));
      return (
        fill('ntfExcursionTitle', {'equipment': alertUnit}),
        fill(param('limit') == 'MIN' ? 'ntfExcursionBodyMin' : 'ntfExcursionBodyMax',
            {'temperature': formatTemp(temperature), 'threshold': formatTemp(threshold)}),
      );
    case 'alert.device_offline.raised':
      return (
        fill('ntfOfflineTitle', {'equipment': alertUnit}),
        fill('ntfOfflineBody', {'minutes': param('silent_minutes')}),
      );
    case 'alert.sensor_failure.raised':
      return (fill('ntfSensorTitle', {'equipment': alertUnit}), tr('ntfSensorBody'));
    case 'service_request.assigned':
      return (fill('ntfAssignedTitle', {'order': order}), equipment);
    case 'service_request.unassigned':
      return (fill('ntfUnassignedTitle', {'order': order}), fill('ntfUnassignedBody', {'equipment': equipment}));
    case 'service_request.rejected':
      return (
        fill('ntfRejectedTitle', {'order': order}),
        fill('ntfReasonBody', {'equipment': equipment, 'reason': param('reason')}),
      );
    case 'service_request.canceled':
      return (
        fill('ntfCanceledTitle', {'order': order}),
        fill('ntfReasonBody', {'equipment': equipment, 'reason': param('reason')}),
      );
    case 'maintenance_window.opened':
      return (
        tr('ntfWindowOpenedTitle'),
        fill(param('origin') == 'BUTTON' ? 'ntfWindowOpenedButton' : 'ntfWindowOpenedApp', {'equipment': equipment}),
      );
    case 'maintenance_window.closed':
      return (tr('ntfWindowClosedTitle'), equipment);
    case 'threshold_change.approved':
      return (fill('ntfThresholdApprovedTitle', {'equipment': unit}), fill('ntfThresholdApprovedBody', {'range': range}));
    case 'threshold_change.rejected':
      final reason = param('reason');
      return (
        fill('ntfThresholdRejectedTitle', {'equipment': unit}),
        reason.isEmpty
            ? fill('ntfThresholdRejectedBody', {'range': range})
            : fill('ntfThresholdRejectedReasonBody', {'range': range, 'reason': reason}),
      );
    case 'threshold_change.superseded':
      return (fill('ntfThresholdSupersededTitle', {'equipment': unit}), fill('ntfThresholdSupersededBody', {'range': range}));
  }
  return (tr('ntfGenericTitle'), n.fallbackMessage);
}

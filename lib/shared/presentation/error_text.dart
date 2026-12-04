import '../../core/i18n/app_strings.dart';
import '../infrastructure/api_exception.dart';

/// True when valid credentials were refused because the account belongs to the other application.
/// The MOBILE channel only admits TECHNICIAN_ROLE, so for this app it means the account is an owner.
bool isChannelMismatch(Object error) => error is ApiException && error.code == 'ROLE_CHANNEL_MISMATCH';

/// Turns a backend error into a message for the technician.
/// Branches on `code` (never on `message`), as the backend error contract asks.
String errorText(Object error) {
  if (error is! ApiException) return tr('errorUnexpected');
  if (error.isNetwork) return tr('errorNetwork');
  switch (error.code) {
    case 'BAD_CREDENTIALS':
    case 'INVALID_TOKEN':
      return tr('errorBadCredentials');
    case 'ROLE_CHANNEL_MISMATCH':
      return tr('errorChannel');
    case 'TOO_MANY_REQUESTS':
      return tr('errorTooMany');
    case 'USER_CONFLICT':
      return tr('errorUserConflict');
    case 'PROFILE_CONFLICT':
    case 'TECHNICIAN_CONFLICT':
      return tr('errorProfileConflict');
    case 'THRESHOLD_CHANGE_REQUEST_CONFLICT':
      return tr('errorThresholdChangePending');
    case 'LEGAL_DOCUMENTS_VERSION_CONFLICT':
      return tr('errorLegalDocumentsOutdated');
    case 'THRESHOLD_CHANGE_REQUEST_NOT_FOUND':
      return tr('errorThresholdChangeNotFound');
    case 'VALIDATION_ERROR':
      return error.details ?? error.message ?? tr('errorUnexpected');
  }
  if (error.statusCode >= 500) {
    return '${tr('errorServer')}${error.details != null ? ' (${error.details})' : ''}';
  }
  return error.message ?? tr('errorUnexpected');
}

/// Turns an error of a threshold change proposal into a message for the technician.
/// Inside this flow a `DUPLICATE_RESOURCE_CONFLICT` also means another proposal is pending, a
/// `404 EQUIPMENT_NOT_FOUND` that the technician no longer has an ACCEPTED or IN_PROGRESS order
/// of the unit, and `INVALID_STATUS_TRANSITION` or `CONCURRENT_MODIFICATION_CONFLICT` that the
/// proposal was already resolved. Backend messages are only in English, so they are never shown here.
String thresholdChangeErrorText(Object error) {
  if (error is ApiException) {
    switch (error.code) {
      case 'THRESHOLD_CHANGE_REQUEST_CONFLICT':
      case 'DUPLICATE_RESOURCE_CONFLICT':
        return tr('errorThresholdChangePending');
      case 'EQUIPMENT_NOT_FOUND':
        return tr('errorThresholdChangeNoOrder');
      case 'THRESHOLD_CHANGE_REQUEST_NOT_FOUND':
        return tr('errorThresholdChangeNotFound');
      case 'INVALID_STATUS_TRANSITION':
      case 'CONCURRENT_MODIFICATION_CONFLICT':
        return tr('errorThresholdChangeResolved');
      case 'VALIDATION_ERROR':
        return tr('errorThresholdChangeInvalid');
    }
  }
  return errorText(error);
}

/// Lifecycle of a threshold change proposal. Every status but [pending] is final.
/// [unknown] stands for a status this version of the app does not know yet.
enum ThresholdChangeStatus { pending, approved, rejected, canceled, superseded, unknown }

/// A technician's proposal to change the temperature range of a unit (Assets bounded context).
/// Proposing changes nothing on the unit: only the owner's approval applies the proposed range.
/// The proposal outlives the service request it was made from, so the technician can still read
/// and cancel it after the order ended.
class ThresholdChangeRequest {
  const ThresholdChangeRequest({
    required this.id,
    required this.equipmentId,
    required this.technicianId,
    required this.serviceRequestId,
    required this.previousMinCelsius,
    required this.previousMaxCelsius,
    required this.minCelsius,
    required this.maxCelsius,
    required this.reason,
    required this.status,
    this.equipmentName,
    this.technicianName,
    this.requestedAt,
    this.resolvedAt,
    this.rejectionReason,
  });

  final int id;
  final int equipmentId;
  final String? equipmentName;
  final int technicianId;
  final String? technicianName;
  final int serviceRequestId;

  /// Range in force when the proposal was made.
  final double previousMinCelsius;
  final double previousMaxCelsius;

  /// Proposed range.
  final double minCelsius;
  final double maxCelsius;
  final String reason;
  final ThresholdChangeStatus status;
  final DateTime? requestedAt;

  /// When the proposal left PENDING; null while it is pending.
  final DateTime? resolvedAt;

  /// Why the owner rejected it; null in any other status.
  final String? rejectionReason;

  bool get isPending => status == ThresholdChangeStatus.pending;
}

/// What is wrong with a threshold proposal before it is sent.
enum ThresholdProposalIssue {
  minRequired,
  maxRequired,
  minOutOfRange,
  maxOutOfRange,
  minNotBelowMax,
  sameAsCurrent,
  reasonTooShort,
  reasonTooLong,
}

/// Rules a proposal must follow. They only guide the technician; the backend stays authoritative.
class ThresholdProposalRules {
  ThresholdProposalRules._();

  static const double lowestCelsius = 0;
  static const double highestCelsius = 30;
  static const int reasonMinLength = 10;
  static const int reasonMaxLength = 500;

  /// Reads a temperature typed by the technician, accepting a comma as the decimal separator.
  /// Returns null for an empty or unreadable value.
  static double? parseCelsius(String text) {
    final normalized = text.trim().replaceAll(',', '.');
    if (normalized.isEmpty) return null;
    final value = double.tryParse(normalized);
    return value == null || value.isNaN || value.isInfinite ? null : value;
  }

  /// Checks a proposal against the range in force. The reason counts without the spaces at its
  /// start and end, as the backend does.
  static Set<ThresholdProposalIssue> validate({
    required double? minCelsius,
    required double? maxCelsius,
    required String reason,
    required double currentMinCelsius,
    required double currentMaxCelsius,
  }) {
    final issues = <ThresholdProposalIssue>{};
    bool outOfRange(double value) => value < lowestCelsius || value > highestCelsius;
    if (minCelsius == null) {
      issues.add(ThresholdProposalIssue.minRequired);
    } else if (outOfRange(minCelsius)) {
      issues.add(ThresholdProposalIssue.minOutOfRange);
    }
    if (maxCelsius == null) {
      issues.add(ThresholdProposalIssue.maxRequired);
    } else if (outOfRange(maxCelsius)) {
      issues.add(ThresholdProposalIssue.maxOutOfRange);
    }
    if (minCelsius != null && maxCelsius != null) {
      if (minCelsius >= maxCelsius) {
        issues.add(ThresholdProposalIssue.minNotBelowMax);
      } else if (minCelsius == currentMinCelsius && maxCelsius == currentMaxCelsius) {
        issues.add(ThresholdProposalIssue.sameAsCurrent);
      }
    }
    final length = reason.trim().length;
    if (length < reasonMinLength) {
      issues.add(ThresholdProposalIssue.reasonTooShort);
    } else if (length > reasonMaxLength) {
      issues.add(ThresholdProposalIssue.reasonTooLong);
    }
    return issues;
  }
}

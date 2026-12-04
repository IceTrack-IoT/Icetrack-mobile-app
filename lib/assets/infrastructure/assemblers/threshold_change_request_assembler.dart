import '../../../shared/infrastructure/uuid.dart';
import '../../domain/model/threshold_change_request.dart';
import '../resources/threshold_change_request_resource.dart';

class ThresholdChangeRequestAssembler {
  ThresholdChangeRequestAssembler._();

  static ThresholdChangeRequest toEntity(ThresholdChangeRequestResource r) => ThresholdChangeRequest(
        id: r.id,
        equipmentId: r.equipmentId,
        equipmentName: r.equipmentName,
        technicianId: r.technicianId,
        technicianName: r.technicianName,
        serviceRequestId: r.serviceRequestId,
        previousMinCelsius: r.previousMinCelsius,
        previousMaxCelsius: r.previousMaxCelsius,
        minCelsius: r.minCelsius,
        maxCelsius: r.maxCelsius,
        reason: r.reason,
        status: statusFromApi(r.status),
        requestedAt: parseInstant(r.requestedAt),
        resolvedAt: parseInstant(r.resolvedAt),
        rejectionReason: r.rejectionReason,
      );

  static ThresholdChangeStatus statusFromApi(String? value) => switch (value) {
        'PENDING' => ThresholdChangeStatus.pending,
        'APPROVED' => ThresholdChangeStatus.approved,
        'REJECTED' => ThresholdChangeStatus.rejected,
        'CANCELED' => ThresholdChangeStatus.canceled,
        'SUPERSEDED' => ThresholdChangeStatus.superseded,
        _ => ThresholdChangeStatus.unknown,
      };

  /// The proposal body; the reason is sent without the spaces at its start and end.
  static ProposeThresholdChangeResource toProposeResource({
    required double minCelsius,
    required double maxCelsius,
    required String reason,
  }) =>
      ProposeThresholdChangeResource(minCelsius: minCelsius, maxCelsius: maxCelsius, reason: reason.trim());
}

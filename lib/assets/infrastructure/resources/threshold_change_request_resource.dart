/// `ThresholdChangeRequestResource`: `min_celsius` and `max_celsius` are the proposed range,
/// `previous_*` the range in force when it was proposed.
class ThresholdChangeRequestResource {
  const ThresholdChangeRequestResource({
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

  factory ThresholdChangeRequestResource.fromJson(Map<String, dynamic> json) => ThresholdChangeRequestResource(
        id: (json['id'] as num).toInt(),
        equipmentId: (json['equipment_id'] as num?)?.toInt() ?? 0,
        equipmentName: json['equipment_name'] as String?,
        technicianId: (json['technician_id'] as num?)?.toInt() ?? 0,
        technicianName: json['technician_name'] as String?,
        serviceRequestId: (json['service_request_id'] as num?)?.toInt() ?? 0,
        previousMinCelsius: (json['previous_min_celsius'] as num?)?.toDouble() ?? 0,
        previousMaxCelsius: (json['previous_max_celsius'] as num?)?.toDouble() ?? 0,
        minCelsius: (json['min_celsius'] as num?)?.toDouble() ?? 0,
        maxCelsius: (json['max_celsius'] as num?)?.toDouble() ?? 0,
        reason: json['reason'] as String? ?? '',
        status: json['status'] as String? ?? '',
        requestedAt: json['requested_at'] as String?,
        resolvedAt: json['resolved_at'] as String?,
        rejectionReason: json['rejection_reason'] as String?,
      );

  final int id;
  final int equipmentId;
  final String? equipmentName;
  final int technicianId;
  final String? technicianName;
  final int serviceRequestId;
  final double previousMinCelsius;
  final double previousMaxCelsius;
  final double minCelsius;
  final double maxCelsius;
  final String reason;
  final String status;
  final String? requestedAt;
  final String? resolvedAt;
  final String? rejectionReason;
}

/// `PagedThresholdChangeRequestResource`, newest first.
class ThresholdChangeRequestPageResource {
  const ThresholdChangeRequestPageResource({
    required this.content,
    required this.page,
    required this.totalPages,
    required this.totalElements,
  });

  factory ThresholdChangeRequestPageResource.fromJson(Map<String, dynamic> json) => ThresholdChangeRequestPageResource(
        content: (json['content'] as List<dynamic>? ?? const [])
            .map((e) => ThresholdChangeRequestResource.fromJson(e as Map<String, dynamic>))
            .toList(),
        page: (json['page'] as num?)?.toInt() ?? 0,
        totalPages: (json['total_pages'] as num?)?.toInt() ?? 0,
        totalElements: (json['total_elements'] as num?)?.toInt() ?? 0,
      );

  final List<ThresholdChangeRequestResource> content;
  final int page;
  final int totalPages;
  final int totalElements;
}

/// Body of `POST /assets/equipments/{equipmentId}/threshold-change-requests`.
class ProposeThresholdChangeResource {
  const ProposeThresholdChangeResource({required this.minCelsius, required this.maxCelsius, required this.reason});

  final double minCelsius;
  final double maxCelsius;
  final String reason;

  Map<String, dynamic> toJson() => {'min_celsius': minCelsius, 'max_celsius': maxCelsius, 'reason': reason};
}

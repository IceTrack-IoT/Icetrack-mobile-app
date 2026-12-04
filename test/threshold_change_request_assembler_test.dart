import 'package:flutter_test/flutter_test.dart';
import 'package:icetrack_mobile/assets/domain/model/threshold_change_request.dart';
import 'package:icetrack_mobile/assets/infrastructure/assemblers/threshold_change_request_assembler.dart';
import 'package:icetrack_mobile/assets/infrastructure/resources/threshold_change_request_resource.dart';

void main() {
  final pendingJson = <String, dynamic>{
    'id': 15,
    'equipment_id': 10,
    'equipment_name': 'Cold Room #01',
    'technician_id': 7,
    'technician_name': 'Ana Torres',
    'service_request_id': 42,
    'previous_min_celsius': 2.0,
    'previous_max_celsius': 8.0,
    'min_celsius': 2.0,
    'max_celsius': 6,
    'reason': 'The manufacturer recommends a maximum of 6 degrees',
    'status': 'PENDING',
    'requested_at': '2026-12-04T15:00:00Z',
    'resolved_at': null,
    'rejection_reason': null,
  };

  test('maps a pending proposal, keeping the previous and the proposed range apart', () {
    final request = ThresholdChangeRequestAssembler.toEntity(ThresholdChangeRequestResource.fromJson(pendingJson));

    expect(request.id, 15);
    expect(request.equipmentId, 10);
    expect(request.equipmentName, 'Cold Room #01');
    expect(request.technicianName, 'Ana Torres');
    expect(request.serviceRequestId, 42);
    expect(request.previousMinCelsius, 2.0);
    expect(request.previousMaxCelsius, 8.0);
    expect(request.minCelsius, 2.0);
    expect(request.maxCelsius, 6.0);
    expect(request.status, ThresholdChangeStatus.pending);
    expect(request.isPending, isTrue);
    expect(request.requestedAt, DateTime.utc(2026, 12, 4, 15));
    expect(request.resolvedAt, isNull);
    expect(request.rejectionReason, isNull);
  });

  test('maps a rejected proposal with its reason and unknown names', () {
    final request = ThresholdChangeRequestAssembler.toEntity(ThresholdChangeRequestResource.fromJson({
      ...pendingJson,
      'equipment_name': null,
      'technician_name': null,
      'status': 'REJECTED',
      'resolved_at': '2026-12-04T16:30:00Z',
      'rejection_reason': 'The stock needs the current range',
    }));

    expect(request.status, ThresholdChangeStatus.rejected);
    expect(request.isPending, isFalse);
    expect(request.equipmentName, isNull);
    expect(request.technicianName, isNull);
    expect(request.resolvedAt, DateTime.utc(2026, 12, 4, 16, 30));
    expect(request.rejectionReason, 'The stock needs the current range');
  });

  test('maps every documented status and keeps an undocumented one as unknown', () {
    expect(ThresholdChangeRequestAssembler.statusFromApi('PENDING'), ThresholdChangeStatus.pending);
    expect(ThresholdChangeRequestAssembler.statusFromApi('APPROVED'), ThresholdChangeStatus.approved);
    expect(ThresholdChangeRequestAssembler.statusFromApi('REJECTED'), ThresholdChangeStatus.rejected);
    expect(ThresholdChangeRequestAssembler.statusFromApi('CANCELED'), ThresholdChangeStatus.canceled);
    expect(ThresholdChangeRequestAssembler.statusFromApi('SUPERSEDED'), ThresholdChangeStatus.superseded);
    expect(ThresholdChangeRequestAssembler.statusFromApi('ARCHIVED'), ThresholdChangeStatus.unknown);
    expect(ThresholdChangeRequestAssembler.statusFromApi(null), ThresholdChangeStatus.unknown);
  });

  test('reads a page of proposals', () {
    final page = ThresholdChangeRequestPageResource.fromJson({
      'content': [pendingJson],
      'page': 0,
      'size': 20,
      'total_elements': 1,
      'total_pages': 1,
    });

    expect(page.content.single.id, 15);
    expect(page.page, 0);
    expect(page.totalPages, 1);
    expect(page.totalElements, 1);
  });

  test('builds the proposal body in snake_case with the reason trimmed', () {
    final body = ThresholdChangeRequestAssembler.toProposeResource(
      minCelsius: 2,
      maxCelsius: 6.5,
      reason: '   The manufacturer recommends 6.5 degrees  ',
    ).toJson();

    expect(body, {'min_celsius': 2.0, 'max_celsius': 6.5, 'reason': 'The manufacturer recommends 6.5 degrees'});
  });
}

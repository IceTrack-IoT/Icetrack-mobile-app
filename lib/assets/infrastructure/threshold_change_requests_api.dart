import '../../shared/infrastructure/api_client.dart';
import 'resources/threshold_change_request_resource.dart';

/// REST calls of the threshold change proposals made by the technician. The backend only
/// returns the technician's own proposals, even after their service request ended.
class ThresholdChangeRequestsApi {
  ThresholdChangeRequestsApi([ApiClient? client]) : _client = client ?? ApiClient.instance;

  final ApiClient _client;

  /// `POST /assets/equipments/{equipmentId}/threshold-change-requests`. Only with an ACCEPTED or
  /// IN_PROGRESS order of the unit; otherwise `404 EQUIPMENT_NOT_FOUND`.
  Future<ThresholdChangeRequestResource> propose(int equipmentId, ProposeThresholdChangeResource body) async =>
      ThresholdChangeRequestResource.fromJson(await _client.post(
        '/assets/equipments/$equipmentId/threshold-change-requests',
        body: body.toJson(),
      ) as Map<String, dynamic>);

  /// `GET /assets/threshold-change-requests?status&equipment_id&page&size`, newest first.
  Future<ThresholdChangeRequestPageResource> list({
    List<String> statuses = const [],
    int? equipmentId,
    int page = 0,
    int size = 20,
  }) async =>
      ThresholdChangeRequestPageResource.fromJson(await _client.get('/assets/threshold-change-requests', query: {
        'page': '$page',
        'size': '$size',
        if (statuses.isNotEmpty) 'status': statuses.join(','),
        if (equipmentId != null) 'equipment_id': '$equipmentId',
      }) as Map<String, dynamic>);

  /// `GET /assets/threshold-change-requests/{requestId}`
  Future<ThresholdChangeRequestResource> getById(int requestId) async => ThresholdChangeRequestResource.fromJson(
      await _client.get('/assets/threshold-change-requests/$requestId') as Map<String, dynamic>);

  /// `PUT /assets/threshold-change-requests/{requestId}/cancel`, without a body.
  Future<ThresholdChangeRequestResource> cancel(int requestId) async => ThresholdChangeRequestResource.fromJson(
      await _client.put('/assets/threshold-change-requests/$requestId/cancel') as Map<String, dynamic>);
}

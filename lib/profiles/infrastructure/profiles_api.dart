import '../../shared/infrastructure/api_client.dart';
import 'resources/owner_directory_resource.dart';
import 'resources/technician_profile_resource.dart';
import 'resources/update_technician_resource.dart';

/// REST calls of the Profiles bounded context used by the technician app.
class ProfilesApi {
  ProfilesApi([ApiClient? client]) : _client = client ?? ApiClient.instance;

  final ApiClient _client;

  Future<TechnicianProfileResource> getTechnicianByUserId(int userId) async {
    final json = await _client.get('/profiles/technicians/user/$userId');
    return TechnicianProfileResource.fromJson(json as Map<String, dynamic>);
  }

  /// Only the caller's own profile can be updated (otherwise 403).
  Future<TechnicianProfileResource> updateTechnician(int technicianId, UpdateTechnicianResource resource) async {
    final json = await _client.put('/profiles/technicians/$technicianId', body: resource.toJson());
    return TechnicianProfileResource.fromJson(json as Map<String, dynamic>);
  }

  /// `GET /profiles/owners/directory`: the owners the technician worked with first, then, only
  /// with a [search] of 2 or more characters, the other owners by name. 429 past 60 reads a minute.
  Future<OwnerDirectoryPageResource> searchOwners({
    String? search,
    bool workedWith = false,
    int page = 0,
    int size = 20,
  }) async =>
      OwnerDirectoryPageResource.fromJson(await _client.get('/profiles/owners/directory', query: {
        'page': '$page',
        'size': '$size',
        if (search != null && search.isNotEmpty) 'search': search,
        if (workedWith) 'worked_with': 'true',
      }) as Map<String, dynamic>);
}

import '../../shared/infrastructure/api_client.dart';
import 'resources/remote_command_resource.dart';

/// REST calls that give commands to the board of a unit through the platform. The site's
/// gateway collects them within seconds, so the phone needs no access to the site network.
class DeviceCommandsApi {
  DeviceCommandsApi([ApiClient? client]) : _client = client ?? ApiClient.instance;

  final ApiClient _client;

  /// Gives a command; `active` is required by MAINTENANCE and BUZZER_MUTE, never sent for SIGNAL_TEST.
  Future<RemoteCommandResource> issue({required int equipmentId, required String type, bool? active}) async {
    final json = await _client.post('/device-commands', body: {
      'equipment_id': equipmentId,
      'type': type,
      if (active != null) 'active': active,
    });
    return RemoteCommandResource.fromJson(json as Map<String, dynamic>);
  }

  /// Where a command stands.
  Future<RemoteCommandResource> get(int commandId) async =>
      RemoteCommandResource.fromJson(await _client.get('/device-commands/$commandId') as Map<String, dynamic>);
}

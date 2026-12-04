import 'package:flutter_test/flutter_test.dart';
import 'package:icetrack_mobile/profiles/infrastructure/assemblers/owner_directory_assembler.dart';
import 'package:icetrack_mobile/profiles/infrastructure/resources/owner_directory_resource.dart';

void main() {
  final workedWithJson = <String, dynamic>{
    'owner_id': 21,
    'full_name': 'Rosa Peña',
    'worked_with': true,
    'email': 'rosa@example.com',
    'phone': '+51 987654321',
    'sites': [
      {'site_id': 31, 'name': 'Bodega Central', 'address': 'Av. Arequipa 100, Lima', 'latitude': -12.1, 'longitude': -77},
      {'site_id': 32, 'name': 'Minimarket Sur', 'address': 'Jr. Cusco 5, Surco', 'latitude': null, 'longitude': null},
    ],
    'service_requests_count': 3,
    'last_service_request_at': '2026-12-01T10:00:00Z',
    'has_active_service_request': true,
  };

  test('maps an owner the technician worked with, with contact, sites and orders', () {
    final owner = OwnerDirectoryAssembler.toEntity(OwnerDirectoryEntryResource.fromJson(workedWithJson));

    expect(owner.ownerId, 21);
    expect(owner.fullName, 'Rosa Peña');
    expect(owner.workedWith, isTrue);
    expect(owner.email, 'rosa@example.com');
    expect(owner.phone, '+51 987654321');
    expect(owner.sites.map((s) => s.name), ['Bodega Central', 'Minimarket Sur']);
    expect(owner.sites.first.hasLocation, isTrue);
    expect(owner.sites.first.longitude, -77.0);
    expect(owner.sites.last.hasLocation, isFalse);
    expect(owner.serviceRequestsCount, 3);
    expect(owner.lastServiceRequestAt, DateTime.utc(2026, 12, 1, 10));
    expect(owner.hasActiveServiceRequest, isTrue);
  });

  test('maps any other owner by name only, whatever the backend leaves out', () {
    final owner = OwnerDirectoryAssembler.toEntity(OwnerDirectoryEntryResource.fromJson({
      'owner_id': 23,
      'full_name': 'Marta Díaz',
      'worked_with': false,
      'email': null,
      'phone': '  ',
    }));

    expect(owner.workedWith, isFalse);
    expect(owner.email, isNull);
    expect(owner.phone, isNull);
    expect(owner.sites, isEmpty);
    expect(owner.serviceRequestsCount, 0);
    expect(owner.lastServiceRequestAt, isNull);
    expect(owner.hasActiveServiceRequest, isFalse);
  });

  test('reads a page of the directory', () {
    final page = OwnerDirectoryAssembler.toPage(OwnerDirectoryPageResource.fromJson({
      'content': [workedWithJson],
      'page': 0,
      'size': 20,
      'total_elements': 5,
      'total_pages': 1,
    }));

    expect(page.entries.single.ownerId, 21);
    expect(page.totalElements, 5);
    expect(page.totalPages, 1);
  });
}

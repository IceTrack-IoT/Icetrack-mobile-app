import '../../domain/model/owner_directory_entry.dart';
import '../resources/owner_directory_resource.dart';

/// Maps the owner directory resources to domain objects. A value left out by the backend never
/// breaks the mapping: an owner without contact is shown by name only.
class OwnerDirectoryAssembler {
  OwnerDirectoryAssembler._();

  static OwnerDirectoryEntry toEntity(OwnerDirectoryEntryResource resource) => OwnerDirectoryEntry(
        ownerId: resource.ownerId,
        fullName: resource.fullName,
        workedWith: resource.workedWith,
        email: _blankToNull(resource.email),
        phone: _blankToNull(resource.phone),
        sites: resource.sites
            .map((s) => WorkedSite(
                  siteId: s.siteId,
                  name: s.name,
                  address: s.address,
                  latitude: s.latitude,
                  longitude: s.longitude,
                ))
            .toList(),
        serviceRequestsCount: resource.serviceRequestsCount,
        lastServiceRequestAt:
            resource.lastServiceRequestAt == null ? null : DateTime.tryParse(resource.lastServiceRequestAt!),
        hasActiveServiceRequest: resource.hasActiveServiceRequest,
      );

  static OwnerDirectoryPage toPage(OwnerDirectoryPageResource resource) => OwnerDirectoryPage(
        entries: resource.content.map(toEntity).toList(),
        page: resource.page,
        totalPages: resource.totalPages,
        totalElements: resource.totalElements,
      );

  static String? _blankToNull(String? value) => value == null || value.trim().isEmpty ? null : value;
}

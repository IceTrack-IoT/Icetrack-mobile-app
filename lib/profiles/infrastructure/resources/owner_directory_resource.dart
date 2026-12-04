/// `WorkedSiteResource`: a site of the owner where the technician worked.
class WorkedSiteResource {
  const WorkedSiteResource({
    required this.siteId,
    required this.name,
    required this.address,
    this.latitude,
    this.longitude,
  });

  factory WorkedSiteResource.fromJson(Map<String, dynamic> json) => WorkedSiteResource(
        siteId: (json['site_id'] as num?)?.toInt() ?? 0,
        name: json['name'] as String? ?? '',
        address: json['address'] as String? ?? '',
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
      );

  final int siteId;
  final String name;
  final String address;
  final double? latitude;
  final double? longitude;
}

/// `OwnerDirectoryEntryResource`: `email`, `phone` and `sites` only for an owner the technician
/// worked with; `null` and empty otherwise.
class OwnerDirectoryEntryResource {
  const OwnerDirectoryEntryResource({
    required this.ownerId,
    required this.fullName,
    required this.workedWith,
    required this.sites,
    required this.serviceRequestsCount,
    required this.hasActiveServiceRequest,
    this.email,
    this.phone,
    this.lastServiceRequestAt,
  });

  factory OwnerDirectoryEntryResource.fromJson(Map<String, dynamic> json) => OwnerDirectoryEntryResource(
        ownerId: (json['owner_id'] as num?)?.toInt() ?? 0,
        fullName: json['full_name'] as String? ?? '',
        workedWith: json['worked_with'] as bool? ?? false,
        email: json['email'] as String?,
        phone: json['phone'] as String?,
        sites: (json['sites'] as List<dynamic>? ?? const [])
            .map((e) => WorkedSiteResource.fromJson(e as Map<String, dynamic>))
            .toList(),
        serviceRequestsCount: (json['service_requests_count'] as num?)?.toInt() ?? 0,
        lastServiceRequestAt: json['last_service_request_at'] as String?,
        hasActiveServiceRequest: json['has_active_service_request'] as bool? ?? false,
      );

  final int ownerId;
  final String fullName;
  final bool workedWith;
  final String? email;
  final String? phone;
  final List<WorkedSiteResource> sites;
  final int serviceRequestsCount;
  final String? lastServiceRequestAt;
  final bool hasActiveServiceRequest;
}

/// `PagedOwnerDirectoryResource`: the owners the technician worked with first, then the others.
class OwnerDirectoryPageResource {
  const OwnerDirectoryPageResource({
    required this.content,
    required this.page,
    required this.totalPages,
    required this.totalElements,
  });

  factory OwnerDirectoryPageResource.fromJson(Map<String, dynamic> json) => OwnerDirectoryPageResource(
        content: (json['content'] as List<dynamic>? ?? const [])
            .map((e) => OwnerDirectoryEntryResource.fromJson(e as Map<String, dynamic>))
            .toList(),
        page: (json['page'] as num?)?.toInt() ?? 0,
        totalPages: (json['total_pages'] as num?)?.toInt() ?? 0,
        totalElements: (json['total_elements'] as num?)?.toInt() ?? 0,
      );

  final List<OwnerDirectoryEntryResource> content;
  final int page;
  final int totalPages;
  final int totalElements;
}

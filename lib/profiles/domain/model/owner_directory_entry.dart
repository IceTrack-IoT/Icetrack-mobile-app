/// A site of an owner where the technician worked, with what it needs to get there again.
class WorkedSite {
  const WorkedSite({
    required this.siteId,
    required this.name,
    required this.address,
    this.latitude,
    this.longitude,
  });

  final int siteId;
  final String name;
  final String address;
  final double? latitude;
  final double? longitude;

  bool get hasLocation => latitude != null && longitude != null;
}

/// An owner of the directory the technician searches (US-59).
///
/// Of an owner the technician worked with (a request still assigned to it, or one it completed) it
/// carries the contact, the sites where it worked and its requests for the owner, even after they
/// are over. Of any other owner it carries the name only. The owner's address and RUC never reach
/// the app.
class OwnerDirectoryEntry {
  const OwnerDirectoryEntry({
    required this.ownerId,
    required this.fullName,
    required this.workedWith,
    this.email,
    this.phone,
    this.sites = const [],
    this.serviceRequestsCount = 0,
    this.lastServiceRequestAt,
    this.hasActiveServiceRequest = false,
  });

  final int ownerId;
  final String fullName;
  final bool workedWith;
  final String? email;
  final String? phone;
  final List<WorkedSite> sites;
  final int serviceRequestsCount;
  final DateTime? lastServiceRequestAt;
  final bool hasActiveServiceRequest;
}

/// One page of the owner directory.
class OwnerDirectoryPage {
  const OwnerDirectoryPage({
    required this.entries,
    required this.page,
    required this.totalPages,
    required this.totalElements,
  });

  final List<OwnerDirectoryEntry> entries;
  final int page;
  final int totalPages;
  final int totalElements;
}

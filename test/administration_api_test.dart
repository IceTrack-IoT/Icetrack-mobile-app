import 'package:flutter_test/flutter_test.dart';
import 'package:icetrack_mobile/administration/infrastructure/administration_api.dart';
import 'package:icetrack_mobile/iam/domain/model/authenticated_user.dart';

void main() {
  test('reads an account and never offers to suspend the administrator', () {
    final owner = AdministeredAccountResource.fromJson({
      'id': 12,
      'username': 'rosa',
      'role': 'OWNER_ROLE',
      'full_name': 'Rosa Peña',
      'email': 'rosa@example.com',
      'disabled': false,
    });
    final admin = AdministeredAccountResource.fromJson(
        {'id': 1, 'username': 'operator', 'role': 'ADMIN_ROLE', 'full_name': null, 'email': null, 'disabled': false});

    expect(owner.fullName, 'Rosa Peña');
    expect(owner.canBeSuspended, isTrue);
    expect(owner.withDisabled(true).disabled, isTrue);
    expect(admin.canBeSuspended, isFalse);
  });

  test('reads the platform counts, missing ones as zero', () {
    final summary = PlatformSummaryResource.fromJson({'owners': 3, 'technicians': 2, 'active_alerts': 1});

    expect(summary.owners, 3);
    expect(summary.activeAlerts, 1);
    expect(summary.sites, 0);
  });

  test('tells the administrator apart from a technician', () {
    const admin = AuthenticatedUser(id: 1, username: 'operator', role: 'ADMIN_ROLE', provider: 'LOCAL');

    expect(admin.isAdmin, isTrue);
    expect(admin.isTechnician, isFalse);
  });
}

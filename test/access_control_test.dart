import 'package:flutter_test/flutter_test.dart';

import 'package:english_master_ai/models/access_control.dart';

void main() {
  const policy = AccessControlPolicy();

  test('only verified Google identity for the configured email is Owner', () {
    expect(
      policy.resolveRole(
        googleVerifiedEmail: 'HAJIZADELEGEND@GMAIL.COM',
        googleIdentityVerified: true,
        storedRole: AppRole.user,
      ),
      AppRole.owner,
    );
    expect(
      policy.resolveRole(
        googleVerifiedEmail: 'hajizadelegend@gmail.com',
        googleIdentityVerified: false,
        storedRole: AppRole.user,
      ),
      AppRole.user,
    );
    expect(
      policy.resolveRole(
        googleVerifiedEmail: 'someone-else@example.com',
        googleIdentityVerified: true,
        storedRole: AppRole.owner,
      ),
      AppRole.user,
    );
  });

  test('admins have limited permissions and cannot manage admins or premium', () {
    expect(policy.can(AppRole.admin, AppPermission.moderateCommunity), isTrue);
    expect(policy.can(AppRole.admin, AppPermission.viewUserStats), isTrue);
    expect(policy.can(AppRole.admin, AppPermission.manageAdmins), isFalse);
    expect(policy.can(AppRole.admin, AppPermission.managePremium), isFalse);
    expect(policy.can(AppRole.admin, AppPermission.viewSecurityLogs), isFalse);
  });

  test('only Owner can modify primary Owner account', () {
    expect(policy.canModifyPrimaryOwner(AppRole.owner), isTrue);
    expect(policy.canModifyPrimaryOwner(AppRole.admin), isFalse);
    expect(policy.canModifyPrimaryOwner(AppRole.user), isFalse);
  });
}

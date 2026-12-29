/// Role and permission policy for the app's server-side authorization layer.
///
/// This is a policy model only. Production authorization must enforce the
/// same rules on a trusted backend after verifying the Google ID token; never
/// trust a client-provided email or role.
enum AppRole { owner, admin, user }

enum AppPermission {
  viewUserStats,
  moderateCommunity,
  managePremium,
  banUsers,
  manageAdmins,
  viewSecurityLogs,
  changeOwner,
}

class AccessControlPolicy {
  const AccessControlPolicy({
    this.ownerEmail = 'hajizadelegend@gmail.com',
  });

  final String ownerEmail;

  /// Owner status requires a verified Google identity, not an email string
  /// supplied by a form or stored in an untrusted client profile.
  bool isVerifiedOwner({
    required String? googleVerifiedEmail,
    required bool googleIdentityVerified,
  }) {
    if (!googleIdentityVerified || googleVerifiedEmail == null) return false;
    return googleVerifiedEmail.trim().toLowerCase() ==
        ownerEmail.trim().toLowerCase();
  }

  AppRole resolveRole({
    required String? googleVerifiedEmail,
    required bool googleIdentityVerified,
    required AppRole storedRole,
  }) {
    if (isVerifiedOwner(
      googleVerifiedEmail: googleVerifiedEmail,
      googleIdentityVerified: googleIdentityVerified,
    )) {
      return AppRole.owner;
    }
    // A stored owner role must never grant owner privileges to another
    // identity, even if the client database record was altered.
    return storedRole == AppRole.owner ? AppRole.user : storedRole;
  }

  bool can(AppRole role, AppPermission permission) {
    if (role == AppRole.owner) return true;
    if (role == AppRole.admin) {
      return permission == AppPermission.viewUserStats ||
          permission == AppPermission.moderateCommunity;
    }
    return false;
  }

  /// No non-owner role may remove, ban, or demote the primary owner.
  bool canModifyPrimaryOwner(AppRole actorRole) =>
      actorRole == AppRole.owner;
}

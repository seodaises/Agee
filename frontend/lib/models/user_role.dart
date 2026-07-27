/// The three RBAC roles in Âgée.
///
/// `admin` exists in the access-control model but is not a launch-time choice
/// on the mobile client — admins are provisioned server-side. The role picker
/// at launch only offers [patient] and [caretaker].
enum UserRole {
  patient,
  caretaker,
  admin;

  String get wireName => name; // serialised value sent to the backend

  String get label => switch (this) {
        UserRole.patient => 'Patient',
        UserRole.caretaker => 'Caretaker',
        UserRole.admin => 'Admin',
      };

  static UserRole fromWire(String value) => UserRole.values.firstWhere(
        (r) => r.wireName == value,
        orElse: () => UserRole.patient,
      );
}

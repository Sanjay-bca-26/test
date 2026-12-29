enum SharePermission {
  viewer('viewer', 'Viewer', 'Can view items and progress'),
  editor('editor', 'Editor', 'Can add, edit, pack, and remove items');

  const SharePermission(this.databaseValue, this.label, this.description);

  final String databaseValue;
  final String label;
  final String description;

  static SharePermission fromDatabase(String value) {
    return SharePermission.values.firstWhere(
      (permission) => permission.databaseValue == value,
      orElse: () => throw FormatException('Unknown share permission "$value".'),
    );
  }
}

class ChecklistShare {
  const ChecklistShare({
    required this.id,
    required this.tripId,
    required this.sharedWithEmail,
    required this.permission,
    this.sharedWithUserId,
  });

  factory ChecklistShare.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final tripId = json['trip_id'];
    final email = json['shared_with_email'];
    final permission = json['permission'];
    final sharedWithUserId = json['shared_with_user_id'];
    if (id is! String ||
        tripId is! String ||
        email is! String ||
        permission is! String ||
        (sharedWithUserId != null && sharedWithUserId is! String)) {
      throw const FormatException('Saved checklist share data is invalid.');
    }

    return ChecklistShare(
      id: id,
      tripId: tripId,
      sharedWithEmail: email,
      permission: SharePermission.fromDatabase(permission),
      sharedWithUserId: sharedWithUserId as String?,
    );
  }

  final String id;
  final String tripId;
  final String sharedWithEmail;
  final SharePermission permission;
  final String? sharedWithUserId;

  ChecklistShare copyWith({SharePermission? permission}) {
    return ChecklistShare(
      id: id,
      tripId: tripId,
      sharedWithEmail: sharedWithEmail,
      permission: permission ?? this.permission,
      sharedWithUserId: sharedWithUserId,
    );
  }
}

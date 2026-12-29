import '../models/checklist_share.dart';

abstract interface class ChecklistShareService {
  bool get isAvailable;
  String? get unavailableReason;
  Future<List<ChecklistShare>> loadShares(String tripId);
  Future<void> shareChecklist({
    required String tripId,
    required String email,
    required SharePermission permission,
  });
  Future<void> updatePermission({
    required String shareId,
    required SharePermission permission,
  });
  Future<void> removeShare(String shareId);
}

class LocalChecklistShareService implements ChecklistShareService {
  const LocalChecklistShareService();

  static const _unavailableMessage =
      'Sharing is unavailable in local-only mode. Your checklists stay on this device.';

  @override
  bool get isAvailable => false;

  @override
  String? get unavailableReason => _unavailableMessage;

  @override
  Future<List<ChecklistShare>> loadShares(String tripId) async => [];

  @override
  Future<void> shareChecklist({
    required String tripId,
    required String email,
    required SharePermission permission,
  }) => Future.error(StateError(_unavailableMessage));

  @override
  Future<void> updatePermission({
    required String shareId,
    required SharePermission permission,
  }) => Future.error(StateError(_unavailableMessage));

  @override
  Future<void> removeShare(String shareId) =>
      Future.error(StateError(_unavailableMessage));
}

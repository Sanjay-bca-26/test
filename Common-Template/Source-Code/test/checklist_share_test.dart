import 'package:flutter_test/flutter_test.dart';
import 'package:packwise/models/checklist_share.dart';

void main() {
  test('parses viewer and editor checklist shares', () {
    final viewer = ChecklistShare.fromJson({
      'id': 'share-1',
      'trip_id': 'trip-1',
      'shared_with_email': 'viewer@example.com',
      'permission': 'viewer',
      'shared_with_user_id': null,
    });
    final editor = ChecklistShare.fromJson({
      'id': 'share-2',
      'trip_id': 'trip-1',
      'shared_with_email': 'editor@example.com',
      'permission': 'editor',
      'shared_with_user_id': 'user-2',
    });

    expect(viewer.permission, SharePermission.viewer);
    expect(viewer.sharedWithEmail, 'viewer@example.com');
    expect(viewer.sharedWithUserId, isNull);
    expect(editor.permission, SharePermission.editor);
    expect(editor.sharedWithUserId, 'user-2');
  });

  test('rejects unknown permission values', () {
    expect(
      () => SharePermission.fromDatabase('owner'),
      throwsFormatException,
    );
  });
}

import 'package:flutter/foundation.dart';

import 'package:venue_guest_service/data/repositories/venue_repository.dart';
import 'package:venue_guest_service/domain/models/guest_note.dart';

class NoteSectionController extends ChangeNotifier {
  final List<GuestNote> items;
  final void Function(List<GuestNote> updated) onCommitToParent;

  bool isCreating = false;
  String? editingItemId;

  NoteSectionController({
    required List<GuestNote> initialItems,
    required this.onCommitToParent,
  }) : items = List<GuestNote>.from(initialItems);

  void startCreate() {
    editingItemId = null;
    isCreating = true;
    notifyListeners();
  }

  void cancelCreate() {
    isCreating = false;
    notifyListeners();
  }

  void commitCreate({String? targetService, required String content}) {
    final String trimmed = content.trim();
    if (trimmed.isEmpty) return;

    items.insert(
      0,
      GuestNote(
        id: 'draft_${DateTime.now().microsecondsSinceEpoch}',
        targetService: targetService,
        content: trimmed,
        createdAt: VenueRepository.formatCurrentDateTimeYmdHm(),
      ),
    );
    isCreating = false;
    onCommitToParent(items);
    notifyListeners();
  }

  void startEdit(String id) {
    isCreating = false;
    editingItemId = id;
    notifyListeners();
  }

  void cancelEdit() {
    editingItemId = null;
    notifyListeners();
  }

  void commitEdit(String id, {String? targetService, required String content}) {
    final String trimmed = content.trim();
    if (trimmed.isEmpty) return;

    final int idx = items.indexWhere((e) => e.id == id);
    if (idx != -1) {
      items[idx] = items[idx].copyWith(
        targetService: targetService,
        content: trimmed,
      );
      onCommitToParent(items);
    }
    editingItemId = null;
    notifyListeners();
  }

  void deleteItem(String id) {
    items.removeWhere((e) => e.id == id);
    if (editingItemId == id) editingItemId = null;
    onCommitToParent(items);
    notifyListeners();
  }
}
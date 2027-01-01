import 'package:flutter/foundation.dart';

import 'package:skillbox/data/repositories/library_repository.dart';
import 'package:skillbox/domain/models/item_models.dart';

/// Manages Instagram-style collections, tag filtering, and pinned views.
class CollectionsViewModel extends ChangeNotifier {
  CollectionsViewModel({required this._library}) {
    _library.addListener(_onLibraryChanged);
  }

  final LibraryRepository _library;

  List<CollectionModel> get collections => _library.collections;
  List<String> get tags => _library.allTags;
  List<VaultItem> get pinnedItems =>
      _library.items.where((e) => e.isPinned).toList();

  List<VaultItem> itemsInCollection(String collectionId) =>
      _library.items.where((i) => i.collectionIds.contains(collectionId)).toList();

  List<VaultItem> itemsWithTag(String tag) =>
      _library.items.where((i) => i.tags.contains(tag)).toList();

  int countForTag(String tag) =>
      _library.items.where((i) => i.tags.contains(tag)).length;

  Future<CollectionModel> createCollection({
    required String name,
    String description = '',
    int gradientIndex = 0,
    String iconName = 'folder',
  }) =>
      _library.createCollection(
        name: name,
        description: description,
        gradientIndex: gradientIndex,
        iconName: iconName,
      );

  Future<void> updateCollection(CollectionModel collection) =>
      _library.updateCollection(collection);

  Future<void> deleteCollection(String id) => _library.deleteCollection(id);

  void _onLibraryChanged() => notifyListeners();

  @override
  void dispose() {
    _library.removeListener(_onLibraryChanged);
    super.dispose();
  }
}

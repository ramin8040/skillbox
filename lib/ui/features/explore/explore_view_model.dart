import 'package:flutter/foundation.dart';

import 'package:skillbox/data/repositories/library_repository.dart';
import 'package:skillbox/domain/models/item_models.dart';

/// Filter categories shown as horizontal chips above the Explore masonry grid.
enum ExploreFilter {
  all,
  prompt,
  skill,
  pinned;

  String get labelFa => switch (this) {
        ExploreFilter.all => 'همه',
        ExploreFilter.prompt => 'پرامپت‌ها',
        ExploreFilter.skill => 'اسکیل‌ها',
        ExploreFilter.pinned => 'پین‌شده',
      };
}

/// Manages search, filtering, and sorting state for the Explore discovery grid.
class ExploreViewModel extends ChangeNotifier {
  ExploreViewModel({required this._library}) {
    _library.addListener(_onLibraryChanged);
  }

  final LibraryRepository _library;

  String _searchQuery = '';
  ExploreFilter _filter = ExploreFilter.all;
  String? _selectedPlatform;
  String? _selectedTag;
  ExploreSortMode _sortMode = ExploreSortMode.newest;

  String get searchQuery => _searchQuery;
  ExploreFilter get filter => _filter;
  String? get selectedPlatform => _selectedPlatform;
  String? get selectedTag => _selectedTag;
  ExploreSortMode get sortMode => _sortMode;

  List<String> get availablePlatforms => _library.allPlatforms;
  List<String> get availableTags => _library.allTags;

  List<VaultItem> get filteredItems {
    final q = _searchQuery.trim().toLowerCase();
    final list = _library.items.where((item) {
      if (_filter == ExploreFilter.prompt && item.type != ItemType.prompt) {
        return false;
      }
      if (_filter == ExploreFilter.skill && item.type != ItemType.skill) {
        return false;
      }
      if (_filter == ExploreFilter.pinned && !item.isPinned) {
        return false;
      }
      if (_selectedPlatform != null && !item.platforms.contains(_selectedPlatform)) {
        return false;
      }
      if (_selectedTag != null && !item.tags.contains(_selectedTag)) {
        return false;
      }
      if (q.isNotEmpty) {
        final inTitle = item.title.toLowerCase().contains(q);
        final inDesc = item.description.toLowerCase().contains(q);
        final inBody = item.body.toLowerCase().contains(q);
        final inTags = item.tags.any((t) => t.toLowerCase().contains(q));
        final inPlatforms = item.platforms.any((p) => p.toLowerCase().contains(q));
        final inAttachments =
            item.attachments.any((a) => a.relativePath.toLowerCase().contains(q));
        if (!(inTitle || inDesc || inBody || inTags || inPlatforms || inAttachments)) {
          return false;
        }
      }
      return true;
    }).toList();

    switch (_sortMode) {
      case ExploreSortMode.newest:
        list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      case ExploreSortMode.titleAsc:
        list.sort((a, b) => a.title.compareTo(b.title));
      case ExploreSortMode.pinnedFirst:
        list.sort((a, b) {
          if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
          return b.updatedAt.compareTo(a.updatedAt);
        });
    }

    return list;
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void setFilter(ExploreFilter filter) {
    if (_filter == filter) return;
    _filter = filter;
    notifyListeners();
  }

  void togglePlatform(String platform) {
    _selectedPlatform = _selectedPlatform == platform ? null : platform;
    notifyListeners();
  }

  void toggleTag(String tag) {
    _selectedTag = _selectedTag == tag ? null : tag;
    notifyListeners();
  }

  void setSortMode(ExploreSortMode mode) {
    if (_sortMode == mode) return;
    _sortMode = mode;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _filter = ExploreFilter.all;
    _selectedPlatform = null;
    _selectedTag = null;
    notifyListeners();
  }

  Future<void> togglePin(String itemId) => _library.togglePin(itemId);

  void _onLibraryChanged() => notifyListeners();

  @override
  void dispose() {
    _library.removeListener(_onLibraryChanged);
    super.dispose();
  }
}

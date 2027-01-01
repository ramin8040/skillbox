import 'package:skillbox/domain/models/item_models.dart';

/// Metadata for a user-selected Android SAF directory.
class SafFolderInfo {
  const SafFolderInfo({
    required this.uri,
    required this.name,
    required this.canWrite,
  });

  final String uri;
  final String name;
  final bool canWrite;
}

/// Strategy when resolving a sync conflict between local and remote versions.
enum ConflictResolution {
  keepLocal,
  keepRemote,
  keepBoth,
}

/// Represents an item that differs between local DB and the SAF sync folder.
class SyncConflict {
  const SyncConflict({
    required this.itemId,
    required this.title,
    required this.localUpdatedAt,
    required this.remoteUpdatedAt,
    required this.remoteItem,
    required this.remoteAttachments,
  });

  final String itemId;
  final String title;
  final DateTime localUpdatedAt;
  final DateTime remoteUpdatedAt;
  final VaultItem remoteItem;
  final Map<String, List<int>> remoteAttachments;
}

/// Summary returned after running a SAF sync or backup/restore operation.
class SyncSummary {
  const SyncSummary({
    this.pushed = 0,
    this.pulled = 0,
    this.conflicts = const [],
    this.errors = const [],
  });

  final int pushed;
  final int pulled;
  final List<SyncConflict> conflicts;
  final List<String> errors;

  bool get hasConflicts => conflicts.isNotEmpty;
}

/// Result of importing files, ZIP archives, JSON backups, or GitHub URLs.
class ImportResult {
  const ImportResult({
    this.importedItems = 0,
    this.importedCollections = 0,
    this.createdItemIds = const [],
    this.message = '',
  });

  final int importedItems;
  final int importedCollections;
  final List<String> createdItemIds;
  final String message;
}

/// Incoming file shared from another Android app via Share Sheet.
class SharedFile {
  const SharedFile({required this.path, required this.name});

  final String path;
  final String name;
}

/// Incoming Android Share Sheet payload.
class SharedPayload {
  const SharedPayload({
    this.text,
    this.subject,
    this.files = const [],
  });

  final String? text;
  final String? subject;
  final List<SharedFile> files;
}

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import 'package:skillbox/data/seed/starter_pack.dart';
import 'package:skillbox/data/services/database_service.dart';
import 'package:skillbox/data/services/file_storage_service.dart';
import 'package:skillbox/data/services/settings_service.dart';
import 'package:skillbox/data/services/widget_service.dart';
import 'package:skillbox/domain/models/item_models.dart';
import 'package:skillbox/domain/models/prompt_variable.dart';
import 'package:skillbox/domain/utils/slug_utils.dart';

/// Single source of truth for Prompts, Skills, Collections, Versions, and Attachments.
class LibraryRepository extends ChangeNotifier {
  LibraryRepository({
    required this._dbService,
    required this._fileStorage,
    required this._settings,
    required this._widgetService,
  });

  final DatabaseService _dbService;
  final FileStorageService _fileStorage;
  final SettingsService _settings;
  final WidgetService _widgetService;
  static const _uuid = Uuid();

  List<VaultItem> _items = const [];
  List<CollectionModel> _collections = const [];
  bool _initialized = false;

  List<VaultItem> get items => _items;
  List<CollectionModel> get collections => _collections;
  bool get initialized => _initialized;

  List<String> get allTags {
    final set = <String>{};
    for (final item in _items) {
      set.addAll(item.tags);
    }
    final list = set.toList()..sort();
    return list;
  }

  List<String> get allPlatforms {
    final set = <String>{};
    for (final item in _items) {
      set.addAll(item.platforms);
    }
    final list = set.toList()..sort();
    return list;
  }

  List<VaultItem> get pinnedPrompts =>
      _items.where((i) => i.type == ItemType.prompt && i.isPinned).toList();

  Future<void> initialize() async {
    if (!_settings.isStarterSeeded) {
      await seedStarterPack();
      await _settings.setStarterSeeded(true);
    }
    await reload();
    _initialized = true;
    notifyListeners();
  }

  Future<void> reload() async {
    final db = await _dbService.database;

    final itemRows = await db.query('items', orderBy: 'updated_at DESC');
    final relRows = await db.query('item_collections');
    final attRows = await db.query('attachments', orderBy: 'relative_path ASC');
    final verCountsRaw = await db.rawQuery(
      'SELECT item_id, COUNT(*) AS cnt FROM versions GROUP BY item_id',
    );

    final colByItem = <String, List<String>>{};
    final countByCol = <String, int>{};
    for (final r in relRows) {
      final itemId = r['item_id'] as String;
      final colId = r['collection_id'] as String;
      colByItem.putIfAbsent(itemId, () => []).add(colId);
      countByCol[colId] = (countByCol[colId] ?? 0) + 1;
    }

    final attByItem = <String, List<SkillAttachment>>{};
    for (final r in attRows) {
      final att = SkillAttachment.fromMap(r);
      attByItem.putIfAbsent(att.itemId, () => []).add(att);
    }

    final verByItem = <String, int>{};
    for (final r in verCountsRaw) {
      verByItem[r['item_id'] as String] = (r['cnt'] as int?) ?? 0;
    }

    _items = itemRows
        .map(
          (row) => VaultItem.fromDbMap(
            row,
            collectionIds: colByItem[row['id'] as String] ?? const [],
            attachments: attByItem[row['id'] as String] ?? const [],
            versionCount: verByItem[row['id'] as String] ?? 0,
          ),
        )
        .toList();

    final colRows = await db.query('collections', orderBy: 'created_at ASC');
    _collections = colRows
        .map(
          (row) => CollectionModel.fromMap(
            row,
            itemCount: countByCol[row['id'] as String] ?? 0,
          ),
        )
        .toList();

    await syncWidget();
    notifyListeners();
  }

  VaultItem? findById(String id) {
    for (final item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }

  /// Syncs the Android Home Screen Widget with current pinned prompts & lock state.
  Future<void> syncWidget() async {
    await _widgetService.updatePinnedPrompts(
      pinnedPrompts: pinnedPrompts,
      lockEnabled: _settings.isLockEnabled,
    );
  }

  Future<void> saveItem(
    VaultItem item, {
    bool saveVersionSnapshot = true,
    bool preserveTimestamps = false,
  }) async {
    final db = await _dbService.database;
    final existingRows = await db.query(
      'items',
      where: 'id = ?',
      whereArgs: [item.id],
      limit: 1,
    );

    final now = DateTime.now();
    final updatedItem = item.copyWith(
      slug: item.slug.trim().isEmpty
          ? SlugUtils.toSafeSlug(item.title, fallbackId: item.id)
          : item.slug,
      createdAt: preserveTimestamps ? item.createdAt : (existingRows.isEmpty ? now : item.createdAt),
      updatedAt: preserveTimestamps ? item.updatedAt : now,
    );

    await db.transaction((txn) async {
      if (existingRows.isNotEmpty && saveVersionSnapshot) {
        final prev = existingRows.first;
        final contentChanged = (prev['body'] as String? ?? '') != updatedItem.body ||
            (prev['title'] as String? ?? '') != updatedItem.title ||
            (prev['description'] as String? ?? '') != updatedItem.description ||
            (prev['frontmatter_json'] as String? ?? '{}') !=
                jsonEncode(updatedItem.frontmatter);
        if (contentChanged) {
          final maxRow = await txn.rawQuery(
            'SELECT COALESCE(MAX(version_number), 0) AS m FROM versions WHERE item_id = ?',
            [updatedItem.id],
          );
          final nextVer = ((maxRow.first['m'] as int?) ?? 0) + 1;
          await txn.insert(
            'versions',
            ItemVersion(
              id: _uuid.v4(),
              itemId: updatedItem.id,
              versionNumber: nextVer,
              title: (prev['title'] as String?) ?? '',
              description: (prev['description'] as String?) ?? '',
              body: (prev['body'] as String?) ?? '',
              frontmatterJson: (prev['frontmatter_json'] as String?) ?? '{}',
              variablesJson: (prev['variables_json'] as String?) ?? '[]',
              createdAt: now,
            ).toMap(),
          );
        }
      }

      await txn.insert(
        'items',
        updatedItem.toDbMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      await txn.delete(
        'item_collections',
        where: 'item_id = ?',
        whereArgs: [updatedItem.id],
      );
      for (final colId in updatedItem.collectionIds.toSet()) {
        final colExists = await txn.query(
          'collections',
          columns: ['id'],
          where: 'id = ?',
          whereArgs: [colId],
          limit: 1,
        );
        if (colExists.isNotEmpty) {
          await txn.insert(
            'item_collections',
            {'item_id': updatedItem.id, 'collection_id': colId},
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        }
      }
    });

    await reload();
  }

  Future<void> togglePin(String itemId) async {
    final item = findById(itemId);
    if (item == null) return;
    await saveItem(
      item.copyWith(isPinned: !item.isPinned),
      saveVersionSnapshot: false,
    );
  }

  Future<void> setItemCollections(String itemId, List<String> collectionIds) async {
    final item = findById(itemId);
    if (item == null) return;
    await saveItem(
      item.copyWith(collectionIds: collectionIds),
      saveVersionSnapshot: false,
    );
  }

  Future<void> deleteItem(String itemId) async {
    final item = findById(itemId);
    final db = await _dbService.database;
    await db.delete('items', where: 'id = ?', whereArgs: [itemId]);
    await _fileStorage.deleteItemDirectory(itemId);
    if (item?.coverPath != null) {
      await _fileStorage.deleteFile(item!.coverPath);
    }
    await reload();
  }

  Future<SkillAttachment> addAttachmentBytes({
    required String itemId,
    required String relativePath,
    required List<int> bytes,
  }) async {
    final saved = await _fileStorage.saveAttachmentBytes(
      itemId: itemId,
      relativePath: relativePath,
      bytes: bytes,
    );
    final db = await _dbService.database;

    // Replace existing attachment at same relative path
    await db.delete(
      'attachments',
      where: 'item_id = ? AND relative_path = ?',
      whereArgs: [itemId, saved.relativePath],
    );

    final attachment = SkillAttachment(
      id: _uuid.v4(),
      itemId: itemId,
      relativePath: saved.relativePath,
      localPath: saved.localPath,
      mimeType: saved.mimeType,
      sizeBytes: saved.sizeBytes,
      createdAt: DateTime.now(),
    );
    await db.insert('attachments', attachment.toMap());
    await reload();
    return attachment;
  }

  Future<void> deleteAttachment(SkillAttachment attachment) async {
    final db = await _dbService.database;
    await db.delete('attachments', where: 'id = ?', whereArgs: [attachment.id]);
    await _fileStorage.deleteFile(attachment.localPath);
    await reload();
  }

  Future<List<ItemVersion>> getVersions(String itemId) async {
    final db = await _dbService.database;
    final rows = await db.query(
      'versions',
      where: 'item_id = ?',
      whereArgs: [itemId],
      orderBy: 'version_number DESC',
    );
    return rows.map(ItemVersion.fromMap).toList();
  }

  Future<void> restoreVersion(String itemId, ItemVersion version) async {
    final item = findById(itemId);
    if (item == null) return;
    Map<String, dynamic> fm = const {};
    try {
      final decoded = jsonDecode(version.frontmatterJson);
      if (decoded is Map<String, dynamic>) fm = decoded;
    } catch (_) {}

    await saveItem(
      item.copyWith(
        title: version.title,
        description: version.description,
        body: version.body,
        frontmatter: fm,
        variables: PromptVariable.decodeList(version.variablesJson),
      ),
      saveVersionSnapshot: true,
    );
  }

  Future<CollectionModel> createCollection({
    required String name,
    String description = '',
    int gradientIndex = 0,
    String iconName = 'folder',
    String? customId,
  }) async {
    final db = await _dbService.database;
    final now = DateTime.now();
    final col = CollectionModel(
      id: customId ?? _uuid.v4(),
      name: name.trim(),
      description: description.trim(),
      gradientIndex: gradientIndex,
      iconName: iconName,
      createdAt: now,
      updatedAt: now,
    );
    await db.insert(
      'collections',
      col.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await reload();
    return col;
  }

  Future<void> updateCollection(CollectionModel collection) async {
    final db = await _dbService.database;
    await db.update(
      'collections',
      collection.copyWith(updatedAt: DateTime.now()).toMap(),
      where: 'id = ?',
      whereArgs: [collection.id],
    );
    await reload();
  }

  Future<void> deleteCollection(String id) async {
    final db = await _dbService.database;
    await db.delete('collections', where: 'id = ?', whereArgs: [id]);
    await reload();
  }

  /// Inserts or restores the curated starter prompts & skills.
  Future<int> seedStarterPack() async {
    final db = await _dbService.database;
    final now = DateTime.now();
    final cols = StarterPack.buildCollections(now);
    final entries = StarterPack.buildItems(now);

    for (final col in cols) {
      await db.insert(
        'collections',
        col.toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    var added = 0;
    for (final entry in entries) {
      final exists = await db.query(
        'items',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [entry.item.id],
        limit: 1,
      );
      if (exists.isNotEmpty) continue;

      await db.insert('items', entry.item.toDbMap());
      for (final colId in entry.item.collectionIds) {
        await db.insert(
          'item_collections',
          {'item_id': entry.item.id, 'collection_id': colId},
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      for (final spec in entry.attachments) {
        final saved = await _fileStorage.saveAttachmentBytes(
          itemId: entry.item.id,
          relativePath: spec.relativePath,
          bytes: utf8.encode(spec.content),
        );
        await db.insert(
          'attachments',
          SkillAttachment(
            id: _uuid.v4(),
            itemId: entry.item.id,
            relativePath: saved.relativePath,
            localPath: saved.localPath,
            mimeType: saved.mimeType,
            sizeBytes: saved.sizeBytes,
            createdAt: now,
          ).toMap(),
        );
      }
      added++;
    }

    await reload();
    return added;
  }

  /// Deletes all starter items and empty starter collections in one tap.
  Future<int> removeStarterPack() async {
    final db = await _dbService.database;
    final starterRows = await db.query('items', where: 'is_starter = 1');
    for (final row in starterRows) {
      final id = row['id'] as String;
      await _fileStorage.deleteItemDirectory(id);
      await db.delete('items', where: 'id = ?', whereArgs: [id]);
    }
    // Remove starter collections only if they are now empty
    final starterColIds = [
      'starter-col-writing',
      'starter-col-coding',
      'starter-col-visual',
    ];
    for (final cid in starterColIds) {
      final remaining = await db.rawQuery(
        'SELECT COUNT(*) AS cnt FROM item_collections WHERE collection_id = ?',
        [cid],
      );
      if (((remaining.first['cnt'] as int?) ?? 0) == 0) {
        await db.delete('collections', where: 'id = ?', whereArgs: [cid]);
      }
    }
    await reload();
    return starterRows.length;
  }
}

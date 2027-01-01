import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import 'package:skillbox/data/repositories/library_repository.dart';
import 'package:skillbox/data/services/file_storage_service.dart';
import 'package:skillbox/data/services/github_import_service.dart';
import 'package:skillbox/data/services/saf_service.dart';
import 'package:skillbox/data/services/settings_service.dart';
import 'package:skillbox/domain/models/item_models.dart';
import 'package:skillbox/domain/models/prompt_variable.dart';
import 'package:skillbox/domain/models/skill_frontmatter.dart';
import 'package:skillbox/domain/models/sync_models.dart';
import 'package:skillbox/domain/utils/slug_utils.dart';

/// Handles ZIP/JSON export & import, single SKILL.md / Markdown import,
/// GitHub URL downloads, and human-readable SAF folder synchronization.
class SyncRepository {
  SyncRepository({
    required this._library,
    required this._fileStorage,
    required SafService safService,
    required this._settings,
    required GitHubImportService githubService,
  })  : _saf = safService,
        _github = githubService;

  final LibraryRepository _library;
  final FileStorageService _fileStorage;
  final SafService _saf;
  final SettingsService _settings;
  final GitHubImportService _github;
  static const _uuid = Uuid();

  /// Encodes a single Skill into a standard folder-structured ZIP archive.
  Future<Uint8List> exportSkillZipBytes(VaultItem skill) async {
    final archive = Archive();
    final skillRoot = SlugUtils.toSafeSlug(skill.slug, fallbackId: skill.id);
    final skillMd = ParsedSkillDocument.serialize(
      name: skill.frontmatter['name']?.toString() ?? skill.title,
      description: skill.description,
      body: skill.body,
      extraFrontmatter: skill.frontmatter,
    );
    final mdBytes = utf8.encode(skillMd);
    archive.addFile(ArchiveFile('$skillRoot/SKILL.md', mdBytes.length, mdBytes));

    for (final att in skill.attachments) {
      final bytes = await _fileStorage.readBytes(att.localPath);
      if (bytes != null) {
        archive.addFile(
          ArchiveFile('$skillRoot/${att.relativePath}', bytes.length, bytes),
        );
      }
    }

    final encoded = ZipEncoder().encode(archive);
    return Uint8List.fromList(encoded);
  }

  /// Exports the entire SkillBox library as a human-readable + manifest ZIP backup.
  Future<Uint8List> exportFullBackupZipBytes() async {
    final archive = Archive();
    final manifest = _buildManifestJson();
    final manifestBytes = utf8.encode(const JsonEncoder.withIndent('  ').convert(manifest));
    archive.addFile(ArchiveFile('manifest.json', manifestBytes.length, manifestBytes));

    for (final item in _library.items) {
      if (item.type == ItemType.skill) {
        final folder = 'skills/${_itemFolderName(item)}';
        final mdBytes = utf8.encode(_serializeItemMarkdown(item));
        archive.addFile(ArchiveFile('$folder/SKILL.md', mdBytes.length, mdBytes));
        for (final att in item.attachments) {
          final bytes = await _fileStorage.readBytes(att.localPath);
          if (bytes != null) {
            archive.addFile(ArchiveFile('$folder/${att.relativePath}', bytes.length, bytes));
          }
        }
      } else {
        final path = 'prompts/${_itemFolderName(item)}.md';
        final mdBytes = utf8.encode(_serializeItemMarkdown(item));
        archive.addFile(ArchiveFile(path, mdBytes.length, mdBytes));
      }

      if (item.coverPath != null && item.coverPath!.isNotEmpty) {
        final coverBytes = await _fileStorage.readBytes(item.coverPath!);
        if (coverBytes != null) {
          final ext = p.extension(item.coverPath!).isNotEmpty
              ? p.extension(item.coverPath!)
              : '.jpg';
          archive.addFile(
            ArchiveFile('covers/${item.id}$ext', coverBytes.length, coverBytes),
          );
        }
      }
    }

    final encoded = ZipEncoder().encode(archive);
    return Uint8List.fromList(encoded);
  }

  /// Exports library metadata and item texts as a single JSON backup string.
  String exportFullBackupJson() {
    return const JsonEncoder.withIndent('  ').convert(_buildManifestJson());
  }

  /// Imports a local file (`.zip`, `.json`, `.md`, `.txt`) into SkillBox.
  Future<ImportResult> importFromFile(String filePath, {String? displayName}) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw Exception('فایل انتخاب‌شده یافت نشد.');
    }
    final name = displayName ?? p.basename(filePath);
    final bytes = await file.readAsBytes();
    return importFromBytes(bytes, fileName: name);
  }

  /// Imports raw bytes based on file extension / contents.
  Future<ImportResult> importFromBytes(
    Uint8List bytes, {
    required String fileName,
  }) async {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.zip')) {
      return _importZipArchive(bytes, fallbackName: fileName);
    }
    if (lower.endsWith('.json')) {
      final text = utf8.decode(bytes, allowMalformed: true);
      return importFromJsonString(text);
    }
    // Markdown or plain text file
    final text = utf8.decode(bytes, allowMalformed: true);
    return importFromText(
      text,
      suggestedTitle: p.basenameWithoutExtension(fileName),
      fileName: fileName,
    );
  }

  /// Imports a plain text or `SKILL.md` string.
  Future<ImportResult> importFromText(
    String rawText, {
    String? suggestedTitle,
    String? fileName,
  }) async {
    final now = DateTime.now();
    final isSkillFile = (fileName?.toLowerCase().endsWith('skill.md') ?? false) ||
        rawText.trimLeft().startsWith('---\n') ||
        rawText.trimLeft().startsWith('---\r\n');

    final id = _uuid.v4();
    if (isSkillFile) {
      final parsed = ParsedSkillDocument.parse(
        rawText,
        fallbackName: suggestedTitle ?? 'اسکیل جدید',
      );
      final title = parsed.name.isNotEmpty ? parsed.name : (suggestedTitle ?? 'اسکیل واردشده');
      final item = VaultItem(
        id: id,
        slug: SlugUtils.toSafeSlug(title, fallbackId: id),
        type: ItemType.skill,
        title: title,
        description: parsed.description,
        body: parsed.body,
        platforms: const ['Claude', 'Gemini'],
        tags: const ['imported', 'skill'],
        collectionIds: const [],
        variables: const [],
        frontmatter: parsed.frontmatter,
        gradientIndex: now.second % 8,
        createdAt: now,
        updatedAt: now,
      );
      await _library.saveItem(item, saveVersionSnapshot: false);
      return ImportResult(
        importedItems: 1,
        createdItemIds: [id],
        message: 'اسکیل «$title» با موفقیت اضافه شد.',
      );
    }

    final title = (suggestedTitle != null && suggestedTitle.trim().isNotEmpty)
        ? suggestedTitle.trim()
        : _deriveTitleFromText(rawText);
    final item = VaultItem(
      id: id,
      slug: SlugUtils.toSafeSlug(title, fallbackId: id),
      type: ItemType.prompt,
      title: title,
      description: '',
      body: rawText.trim(),
      platforms: const ['ChatGPT', 'Gemini', 'Claude'],
      tags: const ['imported'],
      collectionIds: const [],
      variables: const [],
      frontmatter: const {},
      gradientIndex: now.second % 8,
      createdAt: now,
      updatedAt: now,
    );
    await _library.saveItem(item, saveVersionSnapshot: false);
    return ImportResult(
      importedItems: 1,
      createdItemIds: [id],
      message: 'پرامپت «$title» با موفقیت ذخیره شد.',
    );
  }

  /// Imports a SkillBox JSON manifest string (or single prompt JSON object).
  Future<ImportResult> importFromJsonString(String rawJson) async {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('فرمت JSON معتبر نیست.');
    }

    var colsAdded = 0;
    final colList = decoded['collections'];
    if (colList is List) {
      for (final c in colList) {
        if (c is! Map<String, dynamic>) continue;
        final cid = c['id']?.toString() ?? _uuid.v4();
        final exists = _library.collections.any((e) => e.id == cid);
        if (!exists) {
          await _library.createCollection(
            customId: cid,
            name: c['name']?.toString() ?? 'کالکشن',
            description: c['description']?.toString() ?? '',
            gradientIndex: (c['gradientIndex'] as int?) ?? 0,
            iconName: c['iconName']?.toString() ?? 'folder',
          );
          colsAdded++;
        }
      }
    }

    final createdIds = <String>[];
    final itemsList = decoded['items'];
    if (itemsList is List) {
      for (final rawItem in itemsList) {
        if (rawItem is! Map<String, dynamic>) continue;
        final item = _itemFromExportJson(rawItem);
        await _library.saveItem(
          item,
          saveVersionSnapshot: false,
          preserveTimestamps: true,
        );
        createdIds.add(item.id);
      }
    } else if (decoded.containsKey('body') || decoded.containsKey('title')) {
      final item = _itemFromExportJson(decoded);
      await _library.saveItem(item, saveVersionSnapshot: false);
      createdIds.add(item.id);
    }

    return ImportResult(
      importedItems: createdIds.length,
      importedCollections: colsAdded,
      createdItemIds: createdIds,
      message: '${createdIds.length} آیتم و $colsAdded کالکشن وارد شد.',
    );
  }

  /// Downloads and imports a file or entire Skill folder from a public GitHub URL.
  Future<ImportResult> importFromGitHubUrl(String url) async {
    final bundle = await _github.fetchFromUrl(url);
    if (!bundle.isDirectory && bundle.files.length == 1) {
      final entry = bundle.files.entries.first;
      return importFromBytes(entry.value, fileName: entry.key);
    }

    // Check if it's a SkillBox backup or a standard Skill folder
    final skillMdEntry = bundle.files.entries.cast<MapEntry<String, Uint8List>?>().firstWhere(
          (e) => e != null && e.key.toLowerCase().endsWith('skill.md'),
          orElse: () => null,
        );

    final now = DateTime.now();
    if (skillMdEntry != null) {
      final basePrefix = skillMdEntry.key.contains('/')
          ? '${p.dirname(skillMdEntry.key)}/'
          : '';
      final rawMd = utf8.decode(skillMdEntry.value, allowMalformed: true);
      final parsed = ParsedSkillDocument.parse(rawMd, fallbackName: bundle.name);
      final id = _uuid.v4();
      final title = parsed.name.isNotEmpty ? parsed.name : bundle.name;
      final item = VaultItem(
        id: id,
        slug: SlugUtils.toSafeSlug(title, fallbackId: id),
        type: ItemType.skill,
        title: title,
        description: parsed.description,
        body: parsed.body,
        platforms: const ['Claude', 'Cursor', 'Gemini'],
        tags: const ['github', 'skill'],
        collectionIds: const [],
        variables: const [],
        frontmatter: {
          ...parsed.frontmatter,
          'source_url': url.trim(),
        },
        gradientIndex: now.second % 8,
        createdAt: now,
        updatedAt: now,
      );
      await _library.saveItem(item, saveVersionSnapshot: false);

      var attached = 0;
      for (final f in bundle.files.entries) {
        if (f.key == skillMdEntry.key) continue;
        if (basePrefix.isNotEmpty && !f.key.startsWith(basePrefix)) continue;
        final rel = basePrefix.isEmpty ? f.key : f.key.substring(basePrefix.length);
        await _library.addAttachmentBytes(
          itemId: id,
          relativePath: rel,
          bytes: f.value,
        );
        attached++;
      }

      return ImportResult(
        importedItems: 1,
        createdItemIds: [id],
        message: 'اسکیل «$title» همراه با $attached فایل ضمیمه از GitHub وارد شد.',
      );
    }

    // Otherwise import markdown/text files as prompts/skills
    final created = <String>[];
    for (final f in bundle.files.entries) {
      if (f.key.toLowerCase().endsWith('.md') || f.key.toLowerCase().endsWith('.txt')) {
        final text = utf8.decode(f.value, allowMalformed: true);
        final res = await importFromText(
          text,
          suggestedTitle: p.basenameWithoutExtension(f.key),
          fileName: f.key,
        );
        created.addAll(res.createdItemIds);
      }
    }
    return ImportResult(
      importedItems: created.length,
      createdItemIds: created,
      message: '${created.length} فایل متنی/مارک‌داون از GitHub وارد شد.',
    );
  }

  /// Two-way sync with the user-selected Android SAF folder using readable files:
  /// `manifest.json`, `skills/<slug-id>/SKILL.md` (+ attachments), `prompts/<slug-id>.md`.
  Future<SyncSummary> syncWithSafFolder() async {
    final treeUri = _settings.safTreeUri;
    if (treeUri == null || treeUri.isEmpty) {
      throw Exception('ابتدا یک پوشه همگام‌سازی (SAF) انتخاب کنید.');
    }

    final errors = <String>[];
    final conflicts = <SyncConflict>[];
    var pushed = 0;
    var pulled = 0;

    // 1. Read remote manifest if present
    Map<String, dynamic>? remoteManifest;
    final manifestBytes = await _saf.readFile(treeUri, 'manifest.json');
    if (manifestBytes != null) {
      try {
        remoteManifest = jsonDecode(utf8.decode(manifestBytes)) as Map<String, dynamic>;
      } catch (e) {
        errors.add('خطا در خواندن manifest.json: $e');
      }
    }

    // 2. Import missing remote collections first
    if (remoteManifest != null && remoteManifest['collections'] is List) {
      for (final c in remoteManifest['collections'] as List<dynamic>) {
        if (c is! Map<String, dynamic>) continue;
        final cid = c['id']?.toString();
        if (cid == null || _library.collections.any((col) => col.id == cid)) continue;
        await _library.createCollection(
          customId: cid,
          name: c['name']?.toString() ?? 'کالکشن',
          description: c['description']?.toString() ?? '',
          gradientIndex: (c['gradientIndex'] as int?) ?? 0,
          iconName: c['iconName']?.toString() ?? 'folder',
        );
      }
    }

    final remoteItemsById = <String, VaultItem>{};
    if (remoteManifest != null && remoteManifest['items'] is List) {
      for (final r in remoteManifest['items'] as List<dynamic>) {
        if (r is! Map<String, dynamic>) continue;
        final parsed = _itemFromExportJson(r);
        remoteItemsById[parsed.id] = parsed;
      }
    }

    final remoteFiles = await _saf.listFiles(treeUri);
    final localById = {for (final item in _library.items) item.id: item};

    // 3. Reconcile remote items vs local items
    for (final entry in remoteItemsById.entries) {
      final remoteItem = entry.value;
      final localItem = localById[entry.key];

      if (localItem == null) {
        await _library.saveItem(
          remoteItem,
          saveVersionSnapshot: false,
          preserveTimestamps: true,
        );
        final attMap = await _downloadRemoteSkillAttachments(treeUri, remoteItem, remoteFiles);
        for (final att in attMap.entries) {
          await _library.addAttachmentBytes(
            itemId: remoteItem.id,
            relativePath: att.key,
            bytes: att.value,
          );
        }
        pulled++;
      } else {
        final diffMs = (remoteItem.updatedAt.millisecondsSinceEpoch -
                localItem.updatedAt.millisecondsSinceEpoch)
            .abs();
        final contentDiffers = localItem.body != remoteItem.body ||
            localItem.title != remoteItem.title ||
            localItem.description != remoteItem.description;

        if (contentDiffers && diffMs > 2000) {
          final attMap = await _downloadRemoteSkillAttachments(treeUri, remoteItem, remoteFiles);
          conflicts.add(
            SyncConflict(
              itemId: localItem.id,
              title: localItem.title,
              localUpdatedAt: localItem.updatedAt,
              remoteUpdatedAt: remoteItem.updatedAt,
              remoteItem: remoteItem,
              remoteAttachments: attMap,
            ),
          );
        }
      }
    }

    // 4. Push local items that are newer or missing remotely (skip conflicted IDs)
    final conflictedIds = conflicts.map((c) => c.itemId).toSet();
    for (final localItem in _library.items) {
      if (conflictedIds.contains(localItem.id)) continue;
      final remoteItem = remoteItemsById[localItem.id];
      final shouldPush = remoteItem == null ||
          localItem.updatedAt.isAfter(
            remoteItem.updatedAt.add(const Duration(seconds: 2)),
          );
      if (!shouldPush) continue;

      try {
        await _writeItemToSaf(treeUri, localItem);
        pushed++;
      } catch (e) {
        errors.add('خطا در ذخیره «${localItem.title}»: $e');
      }
    }

    // 5. Write merged manifest.json
    try {
      final manifestJson = const JsonEncoder.withIndent('  ').convert(_buildManifestJson());
      await _saf.writeFile(
        treeUri: treeUri,
        relativePath: 'manifest.json',
        bytes: Uint8List.fromList(utf8.encode(manifestJson)),
        mimeType: 'application/json',
      );
    } catch (e) {
      errors.add('خطا در به‌روزرسانی manifest.json: $e');
    }

    await _settings.setLastSyncAt(DateTime.now());
    return SyncSummary(
      pushed: pushed,
      pulled: pulled,
      conflicts: conflicts,
      errors: errors,
    );
  }

  /// Resolves a single sync conflict according to user choice.
  Future<void> resolveConflict(SyncConflict conflict, ConflictResolution choice) async {
    final treeUri = _settings.safTreeUri;
    final localItem = _library.findById(conflict.itemId);
    if (localItem == null) return;

    switch (choice) {
      case ConflictResolution.keepLocal:
        if (treeUri != null && treeUri.isNotEmpty) {
          await _writeItemToSaf(treeUri, localItem);
        }
      case ConflictResolution.keepRemote:
        await _library.saveItem(
          conflict.remoteItem.copyWith(id: localItem.id),
          saveVersionSnapshot: true,
          preserveTimestamps: true,
        );
        for (final att in conflict.remoteAttachments.entries) {
          await _library.addAttachmentBytes(
            itemId: localItem.id,
            relativePath: att.key,
            bytes: att.value,
          );
        }
      case ConflictResolution.keepBoth:
        final copyId = _uuid.v4();
        final copyItem = conflict.remoteItem.copyWith(
          id: copyId,
          title: '${conflict.remoteItem.title} (نسخه ابری)',
          slug: SlugUtils.toSafeSlug(conflict.remoteItem.slug, fallbackId: copyId),
        );
        await _library.saveItem(copyItem, saveVersionSnapshot: false);
        for (final att in conflict.remoteAttachments.entries) {
          await _library.addAttachmentBytes(
            itemId: copyId,
            relativePath: att.key,
            bytes: att.value,
          );
        }
        if (treeUri != null && treeUri.isNotEmpty) {
          await _writeItemToSaf(treeUri, localItem);
          await _writeItemToSaf(treeUri, copyItem);
        }
    }

    if (treeUri != null && treeUri.isNotEmpty) {
      final manifestJson = const JsonEncoder.withIndent('  ').convert(_buildManifestJson());
      await _saf.writeFile(
        treeUri: treeUri,
        relativePath: 'manifest.json',
        bytes: Uint8List.fromList(utf8.encode(manifestJson)),
        mimeType: 'application/json',
      );
    }
  }

  Future<void> _writeItemToSaf(String treeUri, VaultItem item) async {
    final folderName = _itemFolderName(item);
    final mdBytes = Uint8List.fromList(utf8.encode(_serializeItemMarkdown(item)));

    if (item.type == ItemType.skill) {
      await _saf.writeFile(
        treeUri: treeUri,
        relativePath: 'skills/$folderName/SKILL.md',
        bytes: mdBytes,
        mimeType: 'text/markdown',
      );
      for (final att in item.attachments) {
        final bytes = await _fileStorage.readBytes(att.localPath);
        if (bytes != null) {
          await _saf.writeFile(
            treeUri: treeUri,
            relativePath: 'skills/$folderName/${att.relativePath}',
            bytes: bytes,
            mimeType: att.mimeType,
          );
        }
      }
    } else {
      await _saf.writeFile(
        treeUri: treeUri,
        relativePath: 'prompts/$folderName.md',
        bytes: mdBytes,
        mimeType: 'text/markdown',
      );
    }
  }

  Future<Map<String, List<int>>> _downloadRemoteSkillAttachments(
    String treeUri,
    VaultItem item,
    List<SafFileEntry> allFiles,
  ) async {
    if (item.type != ItemType.skill) return const {};
    final prefix = 'skills/${_itemFolderName(item)}/';
    final result = <String, List<int>>{};
    for (final file in allFiles) {
      if (!file.path.startsWith(prefix)) continue;
      final rel = file.path.substring(prefix.length);
      if (rel.toLowerCase() == 'skill.md') continue;
      final bytes = await _saf.readFile(treeUri, file.path);
      if (bytes != null) result[rel] = bytes;
    }
    return result;
  }

  Future<ImportResult> _importZipArchive(
    Uint8List bytes, {
    required String fallbackName,
  }) async {
    final archive = ZipDecoder().decodeBytes(bytes);
    final fileMap = <String, Uint8List>{};
    for (final file in archive) {
      if (!file.isFile) continue;
      final normalized = file.name.replaceAll('\\', '/');
      if (normalized.contains('__MACOSX/')) continue;
      fileMap[normalized] = Uint8List.fromList(file.content as List<int>);
    }

    // 1. Check if this is a full SkillBox backup archive with manifest.json
    final manifestBytes = fileMap['manifest.json'];
    if (manifestBytes != null) {
      final res = await importFromJsonString(utf8.decode(manifestBytes, allowMalformed: true));
      // Restore attachments & cover files from the ZIP
      for (final item in _library.items) {
        if (item.type == ItemType.skill) {
          final prefix = 'skills/${_itemFolderName(item)}/';
          for (final entry in fileMap.entries) {
            if (!entry.key.startsWith(prefix)) continue;
            final rel = entry.key.substring(prefix.length);
            if (rel.toLowerCase() == 'skill.md') continue;
            await _library.addAttachmentBytes(
              itemId: item.id,
              relativePath: rel,
              bytes: entry.value,
            );
          }
        }
        // Restore local cover if present in ZIP
        final coverEntry = fileMap.entries.cast<MapEntry<String, Uint8List>?>().firstWhere(
              (e) => e != null && e.key.startsWith('covers/${item.id}.'),
              orElse: () => null,
            );
        if (coverEntry != null) {
          final ext = p.extension(coverEntry.key);
          final coverPath = await _fileStorage.saveCoverBytes(
            coverEntry.value,
            item.id,
            ext,
          );
          await _library.saveItem(
            item.copyWith(coverPath: coverPath),
            saveVersionSnapshot: false,
            preserveTimestamps: true,
          );
        }
      }
      return ImportResult(
        importedItems: res.importedItems,
        importedCollections: res.importedCollections,
        createdItemIds: res.createdItemIds,
        message: 'بک‌آپ کامل ZIP با موفقیت بازیابی شد (${res.importedItems} آیتم).',
      );
    }

    // 2. Otherwise check if this ZIP represents a standard Skill bundle (contains SKILL.md)
    final skillEntry = fileMap.entries.cast<MapEntry<String, Uint8List>?>().firstWhere(
          (e) => e != null && p.basename(e.key).toLowerCase() == 'skill.md',
          orElse: () => null,
        );
    if (skillEntry != null) {
      final rawMd = utf8.decode(skillEntry.value, allowMalformed: true);
      final parsed = ParsedSkillDocument.parse(
        rawMd,
        fallbackName: p.basenameWithoutExtension(fallbackName),
      );
      final rootPrefix = skillEntry.key.contains('/')
          ? '${p.dirname(skillEntry.key)}/'
          : '';
      final id = _uuid.v4();
      final now = DateTime.now();
      final title = parsed.name.isNotEmpty
          ? parsed.name
          : p.basenameWithoutExtension(fallbackName);
      final item = VaultItem(
        id: id,
        slug: SlugUtils.toSafeSlug(title, fallbackId: id),
        type: ItemType.skill,
        title: title,
        description: parsed.description,
        body: parsed.body,
        platforms: const ['Claude', 'Gemini'],
        tags: const ['zip', 'skill'],
        collectionIds: const [],
        variables: const [],
        frontmatter: parsed.frontmatter,
        gradientIndex: now.second % 8,
        createdAt: now,
        updatedAt: now,
      );
      await _library.saveItem(item, saveVersionSnapshot: false);

      var attCount = 0;
      for (final f in fileMap.entries) {
        if (f.key == skillEntry.key) continue;
        if (rootPrefix.isNotEmpty && !f.key.startsWith(rootPrefix)) continue;
        final rel = rootPrefix.isEmpty ? f.key : f.key.substring(rootPrefix.length);
        await _library.addAttachmentBytes(
          itemId: id,
          relativePath: rel,
          bytes: f.value,
        );
        attCount++;
      }
      return ImportResult(
        importedItems: 1,
        createdItemIds: [id],
        message: 'اسکیل «$title» همراه با $attCount فایل ضمیمه وارد شد.',
      );
    }

    // 3. Fallback: import every .md/.txt file in the ZIP
    final created = <String>[];
    for (final f in fileMap.entries) {
      final lower = f.key.toLowerCase();
      if (lower.endsWith('.md') || lower.endsWith('.txt')) {
        final res = await importFromText(
          utf8.decode(f.value, allowMalformed: true),
          suggestedTitle: p.basenameWithoutExtension(f.key),
          fileName: f.key,
        );
        created.addAll(res.createdItemIds);
      }
    }
    return ImportResult(
      importedItems: created.length,
      createdItemIds: created,
      message: '${created.length} فایل از آرشیو ZIP وارد شد.',
    );
  }

  Map<String, dynamic> _buildManifestJson() => {
        'schemaVersion': 1,
        'app': 'SkillBox',
        'exportedAt': DateTime.now().toIso8601String(),
        'collections': _library.collections.map((c) => c.toJson()).toList(),
        'items': _library.items.map((i) => i.toExportJson()).toList(),
      };

  VaultItem _itemFromExportJson(Map<String, dynamic> map) {
    final now = DateTime.now();
    final id = map['id']?.toString() ?? _uuid.v4();
    final typeName = map['type']?.toString() ?? 'prompt';
    final title = map['title']?.toString() ?? 'آیتم بدون عنوان';
    return VaultItem(
      id: id,
      slug: map['slug']?.toString() ?? SlugUtils.toSafeSlug(title, fallbackId: id),
      type: typeName == 'skill' ? ItemType.skill : ItemType.prompt,
      title: title,
      description: map['description']?.toString() ?? '',
      body: map['body']?.toString() ?? '',
      platforms: (map['platforms'] as List<dynamic>?)?.map((e) => e.toString()).toList() ??
          const [],
      tags: (map['tags'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? const [],
      collectionIds: (map['collectionIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      variables: (map['variables'] as List<dynamic>?)
              ?.whereType<Map<String, dynamic>>()
              .map(PromptVariable.fromJson)
              .toList() ??
          const [],
      frontmatter: (map['frontmatter'] as Map<String, dynamic>?) ?? const {},
      coverUrl: map['coverUrl']?.toString(),
      gradientIndex: (map['gradientIndex'] as int?) ?? 0,
      isPinned: (map['isPinned'] as bool?) ?? false,
      isStarter: (map['isStarter'] as bool?) ?? false,
      createdAt: DateTime.tryParse(map['createdAt']?.toString() ?? '') ?? now,
      updatedAt: DateTime.tryParse(map['updatedAt']?.toString() ?? '') ?? now,
    );
  }

  String _itemFolderName(VaultItem item) {
    final shortId = item.id.length > 8 ? item.id.substring(0, 8) : item.id;
    return '${SlugUtils.toSafeSlug(item.slug, fallbackId: item.id)}_$shortId';
  }

  String _serializeItemMarkdown(VaultItem item) {
    final extra = <String, dynamic>{
      ...item.frontmatter,
      'skillbox_id': item.id,
      'type': item.type.name,
      if (item.platforms.isNotEmpty) 'platforms': item.platforms,
      if (item.tags.isNotEmpty) 'tags': item.tags,
      'pinned': item.isPinned,
    };
    return ParsedSkillDocument.serialize(
      name: item.title,
      description: item.description,
      body: item.body,
      extraFrontmatter: extra,
    );
  }

  String _deriveTitleFromText(String text) {
    final firstLine = text
        .split('\n')
        .map((e) => e.trim())
        .firstWhere((e) => e.isNotEmpty, orElse: () => 'پرامپت جدید');
    final clean = firstLine.replaceFirst(RegExp(r'^#+\s*'), '');
    return clean.length > 52 ? '${clean.substring(0, 52)}...' : clean;
  }
}

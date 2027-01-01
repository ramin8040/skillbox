import 'dart:io';
import 'dart:typed_data';

import 'package:mime/mime.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:skillbox/domain/utils/slug_utils.dart';

/// Stores cover images and Skill attachment bundles locally under app documents.
class FileStorageService {
  Directory? _rootDir;

  Future<Directory> get rootDir async {
    if (_rootDir != null) return _rootDir!;
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'skillbox_files'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _rootDir = dir;
    return dir;
  }

  /// Copies a user-picked cover image into persistent app storage and returns its path.
  Future<String> saveCoverFromFile(String sourcePath, String itemId) async {
    final root = await rootDir;
    final coversDir = Directory(p.join(root.path, 'covers'));
    if (!await coversDir.exists()) await coversDir.create(recursive: true);

    final ext = p.extension(sourcePath).isNotEmpty ? p.extension(sourcePath) : '.jpg';
    final destPath = p.join(coversDir.path, '${itemId}_${DateTime.now().millisecondsSinceEpoch}$ext');
    await File(sourcePath).copy(destPath);
    return destPath;
  }

  /// Saves raw bytes as a skill cover image.
  Future<String> saveCoverBytes(List<int> bytes, String itemId, String ext) async {
    final root = await rootDir;
    final coversDir = Directory(p.join(root.path, 'covers'));
    if (!await coversDir.exists()) await coversDir.create(recursive: true);

    final cleanExt = ext.startsWith('.') ? ext : '.$ext';
    final destPath = p.join(coversDir.path, '${itemId}_${DateTime.now().millisecondsSinceEpoch}$cleanExt');
    await File(destPath).writeAsBytes(bytes, flush: true);
    return destPath;
  }

  /// Saves a skill attachment file at `<root>/attachments/<itemId>/<relativePath>`.
  Future<({String localPath, String relativePath, String mimeType, int sizeBytes})>
      saveAttachmentBytes({
    required String itemId,
    required String relativePath,
    required List<int> bytes,
  }) async {
    final root = await rootDir;
    final safeRel = SlugUtils.sanitizeRelativePath(relativePath);
    final destPath = p.join(root.path, 'attachments', itemId, safeRel);
    final file = File(destPath);
    if (!await file.parent.exists()) {
      await file.parent.create(recursive: true);
    }
    await file.writeAsBytes(bytes, flush: true);
    final mime = lookupMimeType(safeRel) ?? 'application/octet-stream';
    return (
      localPath: destPath,
      relativePath: safeRel,
      mimeType: mime,
      sizeBytes: bytes.length,
    );
  }

  /// Reads raw bytes from a local file if it exists.
  Future<Uint8List?> readBytes(String localPath) async {
    final file = File(localPath);
    if (!await file.exists()) return null;
    return file.readAsBytes();
  }

  /// Writes a temporary file (e.g., ZIP archive for Share Sheet export) and returns its path.
  Future<String> writeTempFile(String fileName, List<int> bytes) async {
    final temp = await getTemporaryDirectory();
    final safeName = fileName.replaceAll(RegExp(r'[/\\:*?"<>|]'), '_');
    final file = File(p.join(temp.path, safeName));
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  /// Deletes all local attachments stored for a specific item.
  Future<void> deleteItemDirectory(String itemId) async {
    final root = await rootDir;
    final dir = Directory(p.join(root.path, 'attachments', itemId));
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  }

  /// Deletes a single local file safely.
  Future<void> deleteFile(String? path) async {
    if (path == null || path.isEmpty) return;
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  }
}

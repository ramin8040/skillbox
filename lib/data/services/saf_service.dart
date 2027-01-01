import 'package:flutter/services.dart';
import 'package:skillbox/domain/models/sync_models.dart';

/// Represents a file entry discovered inside a SAF directory tree.
class SafFileEntry {
  const SafFileEntry({
    required this.path,
    required this.size,
    required this.lastModified,
  });

  final String path;
  final int size;
  final DateTime lastModified;
}

/// Platform-channel client wrapping Android Storage Access Framework (SAF).
class SafService {
  static const _channel = MethodChannel('com.skillbox.app/saf');

  Future<SafFolderInfo?> pickFolder() async {
    final map = await _channel.invokeMapMethod<String, dynamic>('pickFolder');
    if (map == null) return null;
    return SafFolderInfo(
      uri: map['uri'] as String,
      name: (map['name'] as String?) ?? 'پوشه انتخابی',
      canWrite: (map['canWrite'] as bool?) ?? false,
    );
  }

  Future<SafFolderInfo?> getFolderInfo(String treeUri) async {
    final map = await _channel.invokeMapMethod<String, dynamic>(
      'getFolderInfo',
      {'treeUri': treeUri},
    );
    if (map == null) return null;
    return SafFolderInfo(
      uri: map['uri'] as String,
      name: (map['name'] as String?) ?? 'پوشه همگام‌سازی',
      canWrite: (map['canWrite'] as bool?) ?? false,
    );
  }

  Future<List<SafFileEntry>> listFiles(String treeUri) async {
    final list = await _channel.invokeListMethod<dynamic>(
      'listFiles',
      {'treeUri': treeUri},
    );
    if (list == null) return const [];
    return list.whereType<Map<dynamic, dynamic>>().map((e) {
      return SafFileEntry(
        path: e['path'] as String,
        size: (e['size'] as int?) ?? 0,
        lastModified: DateTime.fromMillisecondsSinceEpoch(
          (e['lastModified'] as int?) ?? 0,
        ),
      );
    }).toList();
  }

  Future<Uint8List?> readFile(String treeUri, String relativePath) async {
    return _channel.invokeMethod<Uint8List>(
      'readFile',
      {
        'treeUri': treeUri,
        'relativePath': relativePath,
      },
    );
  }

  Future<void> writeFile({
    required String treeUri,
    required String relativePath,
    required Uint8List bytes,
    String mimeType = 'application/octet-stream',
  }) async {
    await _channel.invokeMethod<bool>(
      'writeFile',
      {
        'treeUri': treeUri,
        'relativePath': relativePath,
        'bytes': bytes,
        'mimeType': mimeType,
      },
    );
  }

  Future<bool> deleteFile(String treeUri, String relativePath) async {
    final result = await _channel.invokeMethod<bool>(
      'deleteFile',
      {
        'treeUri': treeUri,
        'relativePath': relativePath,
      },
    );
    return result ?? false;
  }

  Future<void> releaseFolder(String treeUri) async {
    await _channel.invokeMethod<bool>(
      'releaseFolder',
      {'treeUri': treeUri},
    );
  }
}

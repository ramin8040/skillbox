import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// Downloaded payload from a GitHub raw file or directory/repository URL.
class DownloadedGitHubBundle {
  const DownloadedGitHubBundle({
    required this.name,
    required this.isDirectory,
    required this.files,
  });

  final String name;
  final bool isDirectory;

  /// Map of relative file path -> raw bytes.
  final Map<String, Uint8List> files;
}

/// Fetches raw files or full Skill folders from public GitHub URLs.
class GitHubImportService {
  GitHubImportService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const _headers = {
    'Accept': 'application/vnd.github+json',
    'User-Agent': 'SkillBox-Android',
  };

  /// Downloads either a single raw/blob file or an entire public GitHub folder/repo.
  Future<DownloadedGitHubBundle> fetchFromUrl(String rawUrl) async {
    final trimmed = rawUrl.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme) {
      throw const FormatException('آدرس اینترنتی معتبر نیست.');
    }

    // 1. Direct raw URL (raw.githubusercontent.com or any direct file URL)
    if (uri.host == 'raw.githubusercontent.com' ||
        uri.path.endsWith('.md') ||
        uri.path.endsWith('.txt') ||
        uri.path.endsWith('.json') ||
        uri.path.endsWith('.zip')) {
      final downloadUri = _convertBlobToRaw(uri);
      final resp = await _client.get(downloadUri, headers: _headers);
      if (resp.statusCode != 200) {
        throw Exception('دانلود فایل ناموفق بود (کد ${resp.statusCode}).');
      }
      final fileName = downloadUri.pathSegments.isNotEmpty
          ? downloadUri.pathSegments.last
          : 'imported.md';
      return DownloadedGitHubBundle(
        name: fileName,
        isDirectory: false,
        files: {fileName: resp.bodyBytes},
      );
    }

    // 2. GitHub repo or tree folder URL
    if (uri.host == 'github.com' || uri.host == 'www.github.com') {
      final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
      if (segments.length < 2) {
        throw const FormatException('لینک گیت‌هاب ناقص است.');
      }

      final owner = segments[0];
      final repo = segments[1].replaceAll(RegExp(r'\.git$'), '');

      if (segments.length >= 4 && segments[2] == 'blob') {
        final rawUri = _convertBlobToRaw(uri);
        final resp = await _client.get(rawUri, headers: _headers);
        if (resp.statusCode != 200) {
          throw Exception('دانلود فایل از گیت‌هاب ناموفق بود (${resp.statusCode}).');
        }
        final fileName = segments.last;
        return DownloadedGitHubBundle(
          name: fileName,
          isDirectory: false,
          files: {fileName: resp.bodyBytes},
        );
      }

      String? branch;
      var subPath = '';
      if (segments.length >= 4 && segments[2] == 'tree') {
        branch = segments[3];
        if (segments.length > 4) {
          subPath = segments.sublist(4).join('/');
        }
      }

      branch ??= await _fetchDefaultBranch(owner, repo);
      final files = await _downloadFolderRecursive(
        owner: owner,
        repo: repo,
        branch: branch,
        subPath: subPath,
      );

      if (files.isEmpty) {
        throw Exception('فایلی در این پوشه گیت‌هاب پیدا نشد.');
      }

      final folderName = subPath.isNotEmpty ? subPath.split('/').last : repo;
      return DownloadedGitHubBundle(
        name: folderName,
        isDirectory: true,
        files: files,
      );
    }

    // 3. Fallback: try downloading any URL directly
    final resp = await _client.get(uri, headers: _headers);
    if (resp.statusCode != 200) {
      throw Exception('دریافت لینک ناموفق بود (کد ${resp.statusCode}).');
    }
    final fileName = uri.pathSegments.isNotEmpty ? uri.pathSegments.last : 'imported.md';
    return DownloadedGitHubBundle(
      name: fileName,
      isDirectory: false,
      files: {fileName: resp.bodyBytes},
    );
  }

  Uri _convertBlobToRaw(Uri uri) {
    if (uri.host == 'github.com' || uri.host == 'www.github.com') {
      final segments = uri.pathSegments;
      if (segments.length >= 5 && segments[2] == 'blob') {
        final owner = segments[0];
        final repo = segments[1];
        final branch = segments[3];
        final filePath = segments.sublist(4).join('/');
        return Uri.parse('https://raw.githubusercontent.com/$owner/$repo/$branch/$filePath');
      }
    }
    return uri;
  }

  Future<String> _fetchDefaultBranch(String owner, String repo) async {
    final api = Uri.parse('https://api.github.com/repos/$owner/$repo');
    final resp = await _client.get(api, headers: _headers);
    if (resp.statusCode != 200) {
      return 'main';
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    return (data['default_branch'] as String?) ?? 'main';
  }

  Future<Map<String, Uint8List>> _downloadFolderRecursive({
    required String owner,
    required String repo,
    required String branch,
    required String subPath,
  }) async {
    final encodedPath = subPath
        .split('/')
        .where((s) => s.isNotEmpty)
        .map(Uri.encodeComponent)
        .join('/');
    final treeApi = Uri.parse(
      'https://api.github.com/repos/$owner/$repo/git/trees/${Uri.encodeComponent(branch)}?recursive=1',
    );
    final resp = await _client.get(treeApi, headers: _headers);
    if (resp.statusCode != 200) {
      throw Exception('خواندن ساختار ریپو ناموفق بود (کد ${resp.statusCode}).');
    }

    final json = jsonDecode(resp.body) as Map<String, dynamic>;
    final tree = (json['tree'] as List<dynamic>? ?? const []);
    final prefix = encodedPath.isEmpty ? '' : '${subPath.replaceAll(RegExp(r'^/|/$'), '')}/';

    final collected = <String, Uint8List>{};
    var count = 0;

    for (final node in tree) {
      if (node is! Map<String, dynamic>) continue;
      if (node['type'] != 'blob') continue;
      final path = node['path']?.toString() ?? '';
      if (prefix.isNotEmpty && !path.startsWith(prefix)) continue;

      // Guardrail against downloading giant unrelated repos
      final size = (node['size'] as int?) ?? 0;
      if (size > 3 * 1024 * 1024) continue;
      if (count >= 40) break;

      final relPath = prefix.isEmpty ? path : path.substring(prefix.length);
      final rawUrl = Uri.parse(
        'https://raw.githubusercontent.com/$owner/$repo/$branch/$path',
      );
      final fileResp = await _client.get(rawUrl, headers: _headers);
      if (fileResp.statusCode == 200) {
        collected[relPath] = fileResp.bodyBytes;
        count++;
      }
    }

    return collected;
  }
}

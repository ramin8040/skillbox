import 'package:flutter/widgets.dart';

/// Utilities for detecting text directionality in mixed Persian/English content.
abstract final class BidiUtils {
  static final RegExp _rtlCharRegex = RegExp(
    r'[\u0591-\u07FF\u200F\u202B\u202E\uFB1D-\uFDFD\uFE70-\uFEFC]',
  );
  static final RegExp _latinCharRegex = RegExp(r'[A-Za-z]');

  /// Returns `TextDirection.rtl` when Persian/Arabic letters dominate,
  /// otherwise `TextDirection.ltr` (ideal for English prompts, YAML, and code).
  static TextDirection detectDirection(String text) {
    final sample = text.length > 400 ? text.substring(0, 400) : text;
    final rtlCount = _rtlCharRegex.allMatches(sample).length;
    final latinCount = _latinCharRegex.allMatches(sample).length;
    if (rtlCount == 0 && latinCount == 0) return TextDirection.rtl;
    if (rtlCount == 0) return TextDirection.ltr;
    return rtlCount >= latinCount * 0.35 ? TextDirection.rtl : TextDirection.ltr;
  }

  /// True when a file extension typically represents code or structured config.
  static bool isCodeFile(String path) {
    final lower = path.toLowerCase();
    const exts = [
      '.py',
      '.js',
      '.ts',
      '.dart',
      '.sh',
      '.bash',
      '.json',
      '.yaml',
      '.yml',
      '.toml',
      '.xml',
      '.html',
      '.css',
      '.sql',
      '.kt',
      '.java',
      '.go',
      '.rs',
      '.c',
      '.cpp',
      '.h',
      '.csv',
    ];
    return exts.any(lower.endsWith);
  }

  /// True when a file path is an image asset.
  static bool isImageFile(String path) {
    final lower = path.toLowerCase();
    return lower.endsWith('.png') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.webp') ||
        lower.endsWith('.gif');
  }

  /// True when a file path can be previewed as plain text / markdown.
  static bool isTextFile(String path) {
    final lower = path.toLowerCase();
    return isCodeFile(lower) ||
        lower.endsWith('.md') ||
        lower.endsWith('.txt') ||
        lower.endsWith('.env') ||
        lower.endsWith('.gitignore') ||
        lower.endsWith('.rst');
  }
}

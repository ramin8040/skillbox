/// Generates stable, filesystem-safe slugs for SAF folders and ZIP exports.
abstract final class SlugUtils {
  /// Converts a title and short ID suffix into a safe folder/file slug.
  static String toSafeSlug(String input, {String? fallbackId}) {
    final trimmed = input.trim().toLowerCase();
    // Preserve ASCII letters, digits, hyphens, and underscores.
    final ascii = trimmed
        .replaceAll(RegExp(r'\s+'), '-')
        .replaceAll(RegExp(r'[^a-z0-9\-_]'), '')
        .replaceAll(RegExp(r'-{2,}'), '-')
        .replaceAll(RegExp(r'^[\-_]+|[\-_]+$'), '');

    if (ascii.length >= 3) {
      return ascii.length > 48 ? ascii.substring(0, 48) : ascii;
    }

    final suffix = (fallbackId ?? DateTime.now().millisecondsSinceEpoch.toString())
        .replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
    final shortSuffix = suffix.length > 8 ? suffix.substring(0, 8) : suffix;
    return ascii.isEmpty ? 'item-$shortSuffix' : '$ascii-$shortSuffix';
  }

  /// Ensures a relative attachment path stays inside allowed skill folders without traversal.
  static String sanitizeRelativePath(String rawPath) {
    final normalized = rawPath.replaceAll('\\', '/').trim();
    final parts = normalized
        .split('/')
        .where((p) => p.isNotEmpty && p != '.' && p != '..')
        .toList();
    if (parts.isEmpty) return 'references/attachment.txt';
    return parts.join('/');
  }
}

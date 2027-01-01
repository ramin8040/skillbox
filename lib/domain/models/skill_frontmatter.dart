import 'package:yaml/yaml.dart';

/// Parsed representation of a standard `SKILL.md` file with YAML frontmatter.
class ParsedSkillDocument {
  const ParsedSkillDocument({
    required this.name,
    required this.description,
    required this.body,
    required this.frontmatter,
  });

  final String name;
  final String description;
  final String body;
  final Map<String, dynamic> frontmatter;

  /// Parses a raw `SKILL.md` string containing optional `--- ... ---` YAML frontmatter.
  static ParsedSkillDocument parse(String raw, {String fallbackName = ''}) {
    final normalized = raw.replaceAll('\r\n', '\n');
    final match = RegExp(
      r'^---\s*\n([\s\S]*?)\n---\s*(?:\n([\s\S]*))?$',
    ).firstMatch(normalized);

    if (match == null) {
      return ParsedSkillDocument(
        name: fallbackName,
        description: '',
        body: normalized.trim(),
        frontmatter: const {},
      );
    }

    final yamlText = match.group(1) ?? '';
    final body = (match.group(2) ?? '').trim();
    final map = <String, dynamic>{};

    try {
      final loaded = loadYaml(yamlText);
      if (loaded is YamlMap) {
        for (final entry in loaded.entries) {
          map[entry.key.toString()] = _convertYamlNode(entry.value);
        }
      }
    } catch (_) {
      // Fallback simple key: value parser when user-typed YAML has minor formatting quirks
      for (final line in yamlText.split('\n')) {
        final idx = line.indexOf(':');
        if (idx > 0) {
          final k = line.substring(0, idx).trim();
          final v = line.substring(idx + 1).trim();
          if (k.isNotEmpty) map[k] = v;
        }
      }
    }

    return ParsedSkillDocument(
      name: map['name']?.toString().trim().isNotEmpty == true
          ? map['name'].toString().trim()
          : fallbackName,
      description: map['description']?.toString().trim() ?? '',
      body: body,
      frontmatter: map,
    );
  }

  /// Serializes frontmatter metadata and Markdown body into a standard `SKILL.md`.
  static String serialize({
    required String name,
    required String description,
    required String body,
    Map<String, dynamic> extraFrontmatter = const {},
  }) {
    final buffer = StringBuffer()..writeln('---');
    final merged = <String, dynamic>{
      ...extraFrontmatter,
      'name': name,
      if (description.trim().isNotEmpty) 'description': description.trim(),
    };

    for (final entry in merged.entries) {
      final value = entry.value;
      if (value == null) continue;
      if (value is List) {
        buffer.writeln('${entry.key}:');
        for (final item in value) {
          buffer.writeln('  - ${_escapeYamlScalar(item.toString())}');
        }
      } else {
        buffer.writeln('${entry.key}: ${_escapeYamlScalar(value.toString())}');
      }
    }

    buffer
      ..writeln('---')
      ..writeln()
      ..write(body.trim());
    return buffer.toString();
  }

  static String _escapeYamlScalar(String value) {
    final singleLine = value.replaceAll('\n', ' ').trim();
    if (singleLine.contains(':') ||
        singleLine.contains('#') ||
        singleLine.startsWith('"') ||
        singleLine.startsWith("'") ||
        singleLine.startsWith('[') ||
        singleLine.startsWith('{')) {
      return '"${singleLine.replaceAll('"', r'\"')}"';
    }
    return singleLine;
  }

  static dynamic _convertYamlNode(dynamic node) {
    if (node is YamlMap) {
      return {
        for (final e in node.entries) e.key.toString(): _convertYamlNode(e.value),
      };
    }
    if (node is YamlList) {
      return node.map(_convertYamlNode).toList();
    }
    return node;
  }
}

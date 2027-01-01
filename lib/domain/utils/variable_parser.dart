import 'package:skillbox/domain/models/prompt_variable.dart';

/// Parses and interpolates smart `{{...}}` placeholders inside prompt text.
///
/// Supported inline syntaxes:
/// - `{{topic}}` -> simple text input
/// - `{{topic:بازاریابی}}` -> text input with default value
/// - `{{details::multiline}}` -> multiline text input
/// - `{{details::multiline:توضیح پیش‌فرض}}` -> multiline with default
/// - `{{tone|رسمی,دوستانه,فنی}}` -> choice selector (first option as default)
abstract final class VariableParser {
  static final RegExp _tokenRegex = RegExp(r'\{\{\s*([^{}]+?)\s*\}\}');

  /// Extracts unique variables in appearance order, merging optional saved overrides.
  static List<PromptVariable> extractVariables(
    String template, {
    List<PromptVariable> overrides = const [],
  }) {
    final overrideMap = {
      for (final v in overrides) v.name.trim(): v,
    };
    final seen = <String>{};
    final result = <PromptVariable>[];

    for (final match in _tokenRegex.allMatches(template)) {
      final raw = match.group(1)?.trim() ?? '';
      if (raw.isEmpty) continue;
      final parsed = _parseToken(raw);
      if (parsed.name.isEmpty || !seen.add(parsed.name)) continue;

      final saved = overrideMap[parsed.name];
      if (saved != null) {
        result.add(
          parsed.copyWith(
            defaultValue: saved.defaultValue.isNotEmpty
                ? saved.defaultValue
                : parsed.defaultValue,
            type: saved.type != VariableInputType.text ? saved.type : parsed.type,
            options: saved.options.isNotEmpty ? saved.options : parsed.options,
            label: saved.label ?? parsed.label,
          ),
        );
      } else {
        result.add(parsed);
      }
    }

    return result;
  }

  /// Replaces all `{{...}}` tokens in [template] with user-provided [values].
  /// Falls back to each variable's default value, or keeps the raw token if empty.
  static String interpolate(
    String template,
    Map<String, String> values, {
    List<PromptVariable> overrides = const [],
  }) {
    final varsByName = {
      for (final v in extractVariables(template, overrides: overrides)) v.name: v,
    };

    return template.replaceAllMapped(_tokenRegex, (match) {
      final raw = match.group(1)?.trim() ?? '';
      if (raw.isEmpty) return match.group(0) ?? '';
      final parsed = _parseToken(raw);
      final provided = values[parsed.name];
      if (provided != null && provided.isNotEmpty) {
        return provided;
      }
      final def = varsByName[parsed.name]?.defaultValue ?? parsed.defaultValue;
      if (def.isNotEmpty) return def;
      return match.group(0) ?? '';
    });
  }

  static PromptVariable _parseToken(String raw) {
    // Choice syntax: name|opt1,opt2,opt3
    final pipeIdx = raw.indexOf('|');
    if (pipeIdx > 0) {
      final name = raw.substring(0, pipeIdx).trim();
      final rest = raw.substring(pipeIdx + 1).trim();
      final options = rest
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      if (options.isNotEmpty) {
        return PromptVariable(
          name: name,
          type: VariableInputType.choice,
          options: options,
          defaultValue: options.first,
        );
      }
    }

    // Multiline syntax: name::multiline or name::multiline:default
    final dblColonIdx = raw.indexOf('::');
    if (dblColonIdx > 0) {
      final name = raw.substring(0, dblColonIdx).trim();
      final meta = raw.substring(dblColonIdx + 2).trim();
      if (meta.toLowerCase().startsWith('multiline')) {
        final after = meta.length > 9 && meta[9] == ':'
            ? meta.substring(10).trim()
            : '';
        return PromptVariable(
          name: name,
          type: VariableInputType.multiline,
          defaultValue: after,
        );
      }
    }

    // Default value syntax: name:defaultValue
    final colonIdx = raw.indexOf(':');
    if (colonIdx > 0) {
      final name = raw.substring(0, colonIdx).trim();
      final def = raw.substring(colonIdx + 1).trim();
      return PromptVariable(
        name: name,
        type: VariableInputType.text,
        defaultValue: def,
      );
    }

    return PromptVariable(name: raw.trim());
  }
}

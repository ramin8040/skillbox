import 'dart:convert';

/// Defines the input style for a smart prompt variable.
enum VariableInputType {
  text,
  multiline,
  choice,
}

/// Represents a fillable placeholder declared inside a prompt template.
class PromptVariable {
  const PromptVariable({
    required this.name,
    this.defaultValue = '',
    this.type = VariableInputType.text,
    this.options = const [],
    this.label,
  });

  final String name;
  final String defaultValue;
  final VariableInputType type;
  final List<String> options;
  final String? label;

  String get displayLabel => (label != null && label!.trim().isNotEmpty) ? label! : name;

  PromptVariable copyWith({
    String? name,
    String? defaultValue,
    VariableInputType? type,
    List<String>? options,
    String? label,
  }) {
    return PromptVariable(
      name: name ?? this.name,
      defaultValue: defaultValue ?? this.defaultValue,
      type: type ?? this.type,
      options: options ?? this.options,
      label: label ?? this.label,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'defaultValue': defaultValue,
        'type': type.name,
        'options': options,
        if (label != null) 'label': label,
      };

  factory PromptVariable.fromJson(Map<String, dynamic> json) {
    final typeName = json['type']?.toString() ?? 'text';
    final type = VariableInputType.values.firstWhere(
      (e) => e.name == typeName,
      orElse: () => VariableInputType.text,
    );
    return PromptVariable(
      name: json['name']?.toString() ?? '',
      defaultValue: json['defaultValue']?.toString() ?? '',
      type: type,
      options: (json['options'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      label: json['label']?.toString(),
    );
  }

  static String encodeList(List<PromptVariable> list) =>
      jsonEncode(list.map((e) => e.toJson()).toList());

  static List<PromptVariable> decodeList(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map<String, dynamic>>()
            .map(PromptVariable.fromJson)
            .where((v) => v.name.isNotEmpty)
            .toList();
      }
    } catch (_) {}
    return const [];
  }
}

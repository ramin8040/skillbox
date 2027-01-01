import 'dart:convert';

import 'package:skillbox/domain/models/prompt_variable.dart';

/// Distinguishes between a reusable Prompt template and a structured AI Skill package.
enum ItemType {
  prompt,
  skill;

  String get labelFa => this == ItemType.prompt ? 'پرامپت' : 'اسکیل';
}

/// Sort modes available in the Explore screen.
enum ExploreSortMode {
  newest,
  titleAsc,
  pinnedFirst;

  String get labelFa => switch (this) {
        ExploreSortMode.newest => 'جدیدترین',
        ExploreSortMode.titleAsc => 'عنوان (الفبا)',
        ExploreSortMode.pinnedFirst => 'پین‌شده‌ها',
      };
}

/// Represents a file attached inside a Skill (`scripts/`, `references/`, `assets/`).
class SkillAttachment {
  const SkillAttachment({
    required this.id,
    required this.itemId,
    required this.relativePath,
    required this.localPath,
    required this.mimeType,
    required this.sizeBytes,
    required this.createdAt,
  });

  final String id;
  final String itemId;

  /// Relative path inside the skill folder, e.g. `scripts/format.py`.
  final String relativePath;

  /// Absolute local path stored inside app documents directory.
  final String localPath;
  final String mimeType;
  final int sizeBytes;
  final DateTime createdAt;

  String get folderCategory {
    final parts = relativePath.split('/');
    if (parts.length > 1) return parts.first;
    return 'root';
  }

  String get fileName {
    final parts = relativePath.split('/');
    return parts.last;
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'item_id': itemId,
        'relative_path': relativePath,
        'local_path': localPath,
        'mime_type': mimeType,
        'size_bytes': sizeBytes,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  factory SkillAttachment.fromMap(Map<String, dynamic> map) => SkillAttachment(
        id: map['id'] as String,
        itemId: map['item_id'] as String,
        relativePath: map['relative_path'] as String,
        localPath: map['local_path'] as String,
        mimeType: (map['mime_type'] as String?) ?? 'application/octet-stream',
        sizeBytes: (map['size_bytes'] as int?) ?? 0,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          (map['created_at'] as int?) ?? 0,
        ),
      );
}

/// Represents a historical snapshot saved automatically before editing an item.
class ItemVersion {
  const ItemVersion({
    required this.id,
    required this.itemId,
    required this.versionNumber,
    required this.title,
    required this.description,
    required this.body,
    required this.frontmatterJson,
    required this.variablesJson,
    required this.createdAt,
  });

  final String id;
  final String itemId;
  final int versionNumber;
  final String title;
  final String description;
  final String body;
  final String frontmatterJson;
  final String variablesJson;
  final DateTime createdAt;

  Map<String, dynamic> toMap() => {
        'id': id,
        'item_id': itemId,
        'version_number': versionNumber,
        'title': title,
        'description': description,
        'body': body,
        'frontmatter_json': frontmatterJson,
        'variables_json': variablesJson,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  factory ItemVersion.fromMap(Map<String, dynamic> map) => ItemVersion(
        id: map['id'] as String,
        itemId: map['item_id'] as String,
        versionNumber: (map['version_number'] as int?) ?? 1,
        title: (map['title'] as String?) ?? '',
        description: (map['description'] as String?) ?? '',
        body: (map['body'] as String?) ?? '',
        frontmatterJson: (map['frontmatter_json'] as String?) ?? '{}',
        variablesJson: (map['variables_json'] as String?) ?? '[]',
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          (map['created_at'] as int?) ?? 0,
        ),
      );
}

/// Represents a flexible Instagram-style Collection (an item can belong to many).
class CollectionModel {
  const CollectionModel({
    required this.id,
    required this.name,
    required this.description,
    required this.gradientIndex,
    required this.iconName,
    required this.createdAt,
    required this.updatedAt,
    this.itemCount = 0,
  });

  final String id;
  final String name;
  final String description;
  final int gradientIndex;
  final String iconName;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int itemCount;

  CollectionModel copyWith({
    String? id,
    String? name,
    String? description,
    int? gradientIndex,
    String? iconName,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? itemCount,
  }) {
    return CollectionModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      gradientIndex: gradientIndex ?? this.gradientIndex,
      iconName: iconName ?? this.iconName,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      itemCount: itemCount ?? this.itemCount,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'description': description,
        'gradient_index': gradientIndex,
        'icon_name': iconName,
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
      };

  factory CollectionModel.fromMap(Map<String, dynamic> map, {int itemCount = 0}) =>
      CollectionModel(
        id: map['id'] as String,
        name: (map['name'] as String?) ?? '',
        description: (map['description'] as String?) ?? '',
        gradientIndex: (map['gradient_index'] as int?) ?? 0,
        iconName: (map['icon_name'] as String?) ?? 'folder',
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          (map['created_at'] as int?) ?? 0,
        ),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(
          (map['updated_at'] as int?) ?? 0,
        ),
        itemCount: itemCount,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'gradientIndex': gradientIndex,
        'iconName': iconName,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };
}

/// Core domain model representing either a Prompt or a Skill in SkillBox.
class VaultItem {
  const VaultItem({
    required this.id,
    required this.slug,
    required this.type,
    required this.title,
    required this.description,
    required this.body,
    required this.platforms,
    required this.tags,
    required this.collectionIds,
    required this.variables,
    required this.frontmatter,
    this.coverPath,
    this.coverUrl,
    this.gradientIndex = 0,
    this.isPinned = false,
    this.isStarter = false,
    this.attachments = const [],
    this.versionCount = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String slug;
  final ItemType type;
  final String title;
  final String description;
  final String body;
  final List<String> platforms;
  final List<String> tags;
  final List<String> collectionIds;
  final List<PromptVariable> variables;
  final Map<String, dynamic> frontmatter;

  /// Local image path copied inside app documents folder (optional).
  final String? coverPath;

  /// Remote cover image URL (optional).
  final String? coverUrl;

  /// Used for auto-generated gradient cover card when no image is set.
  final int gradientIndex;
  final bool isPinned;
  final bool isStarter;
  final List<SkillAttachment> attachments;
  final int versionCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get hasCustomCover =>
      (coverPath != null && coverPath!.isNotEmpty) ||
      (coverUrl != null && coverUrl!.isNotEmpty);

  VaultItem copyWith({
    String? id,
    String? slug,
    ItemType? type,
    String? title,
    String? description,
    String? body,
    List<String>? platforms,
    List<String>? tags,
    List<String>? collectionIds,
    List<PromptVariable>? variables,
    Map<String, dynamic>? frontmatter,
    String? coverPath,
    bool clearCoverPath = false,
    String? coverUrl,
    bool clearCoverUrl = false,
    int? gradientIndex,
    bool? isPinned,
    bool? isStarter,
    List<SkillAttachment>? attachments,
    int? versionCount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return VaultItem(
      id: id ?? this.id,
      slug: slug ?? this.slug,
      type: type ?? this.type,
      title: title ?? this.title,
      description: description ?? this.description,
      body: body ?? this.body,
      platforms: platforms ?? this.platforms,
      tags: tags ?? this.tags,
      collectionIds: collectionIds ?? this.collectionIds,
      variables: variables ?? this.variables,
      frontmatter: frontmatter ?? this.frontmatter,
      coverPath: clearCoverPath ? null : (coverPath ?? this.coverPath),
      coverUrl: clearCoverUrl ? null : (coverUrl ?? this.coverUrl),
      gradientIndex: gradientIndex ?? this.gradientIndex,
      isPinned: isPinned ?? this.isPinned,
      isStarter: isStarter ?? this.isStarter,
      attachments: attachments ?? this.attachments,
      versionCount: versionCount ?? this.versionCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toDbMap() => {
        'id': id,
        'slug': slug,
        'type': type.name,
        'title': title,
        'description': description,
        'body': body,
        'platforms_json': jsonEncode(platforms),
        'tags_json': jsonEncode(tags),
        'variables_json': PromptVariable.encodeList(variables),
        'frontmatter_json': jsonEncode(frontmatter),
        'cover_path': coverPath,
        'cover_url': coverUrl,
        'gradient_index': gradientIndex,
        'is_pinned': isPinned ? 1 : 0,
        'is_starter': isStarter ? 1 : 0,
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
      };

  factory VaultItem.fromDbMap(
    Map<String, dynamic> map, {
    List<String> collectionIds = const [],
    List<SkillAttachment> attachments = const [],
    int versionCount = 0,
  }) {
    List<String> decodeStringList(String? raw) {
      if (raw == null || raw.isEmpty) return const [];
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) return decoded.map((e) => e.toString()).toList();
      } catch (_) {}
      return const [];
    }

    Map<String, dynamic> decodeMap(String? raw) {
      if (raw == null || raw.isEmpty) return const {};
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) return decoded;
      } catch (_) {}
      return const {};
    }

    final typeName = (map['type'] as String?) ?? 'prompt';
    return VaultItem(
      id: map['id'] as String,
      slug: (map['slug'] as String?) ?? map['id'] as String,
      type: typeName == 'skill' ? ItemType.skill : ItemType.prompt,
      title: (map['title'] as String?) ?? '',
      description: (map['description'] as String?) ?? '',
      body: (map['body'] as String?) ?? '',
      platforms: decodeStringList(map['platforms_json'] as String?),
      tags: decodeStringList(map['tags_json'] as String?),
      collectionIds: collectionIds,
      variables: PromptVariable.decodeList(map['variables_json'] as String?),
      frontmatter: decodeMap(map['frontmatter_json'] as String?),
      coverPath: map['cover_path'] as String?,
      coverUrl: map['cover_url'] as String?,
      gradientIndex: (map['gradient_index'] as int?) ?? 0,
      isPinned: (map['is_pinned'] as int? ?? 0) == 1,
      isStarter: (map['is_starter'] as int? ?? 0) == 1,
      attachments: attachments,
      versionCount: versionCount,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (map['created_at'] as int?) ?? 0,
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        (map['updated_at'] as int?) ?? 0,
      ),
    );
  }

  Map<String, dynamic> toExportJson() => {
        'id': id,
        'slug': slug,
        'type': type.name,
        'title': title,
        'description': description,
        'body': body,
        'platforms': platforms,
        'tags': tags,
        'collectionIds': collectionIds,
        'variables': variables.map((e) => e.toJson()).toList(),
        'frontmatter': frontmatter,
        'coverUrl': coverUrl,
        'gradientIndex': gradientIndex,
        'isPinned': isPinned,
        'isStarter': isStarter,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };
}

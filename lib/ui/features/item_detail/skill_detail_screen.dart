import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:skillbox/data/repositories/library_repository.dart';
import 'package:skillbox/data/repositories/sync_repository.dart';
import 'package:skillbox/data/services/file_storage_service.dart';
import 'package:skillbox/domain/models/item_models.dart';
import 'package:skillbox/domain/models/skill_frontmatter.dart';
import 'package:skillbox/domain/utils/bidi_utils.dart';
import 'package:skillbox/domain/utils/slug_utils.dart';
import 'package:skillbox/ui/core/widgets/bidi_text.dart';
import 'package:skillbox/ui/core/widgets/cover_art.dart';
import 'package:skillbox/ui/core/widgets/platform_badge.dart';
import 'package:skillbox/ui/features/editor/item_editor_screen.dart';
import 'package:skillbox/ui/features/item_detail/version_history_sheet.dart';

/// Detail view for an AI Skill package compatible with Agent/Claude Skills (`SKILL.md`
/// + `scripts/`, `references/`, `assets/`).
class SkillDetailScreen extends StatefulWidget {
  const SkillDetailScreen({super.key, required this.itemId});

  final String itemId;

  @override
  State<SkillDetailScreen> createState() => _SkillDetailScreenState();
}

class _SkillDetailScreenState extends State<SkillDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  bool _exportingZip = false;

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _exportSkillZip(BuildContext context, VaultItem item) async {
    setState(() => _exportingZip = true);
    try {
      final syncRepo = context.read<SyncRepository>();
      final fileStorage = context.read<FileStorageService>();
      final zipBytes = await syncRepo.exportSkillZipBytes(item);
      final slug = SlugUtils.toSafeSlug(item.slug, fallbackId: item.id);
      final tempPath = await fileStorage.writeTempFile('$slug.zip', zipBytes);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(tempPath, mimeType: 'application/zip')],
          subject: item.title,
          text: 'بسته اسکیل «${item.title}» (SkillBox)',
        ),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطا در ساخت ZIP: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _exportingZip = false);
    }
  }

  Future<void> _addAttachmentFile(BuildContext context, VaultItem item) async {
    final picked = await FilePicker.pickFile(type: FileType.any);
    if (picked == null || picked.path == null) return;

    if (!context.mounted) return;
    final folder = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('انتخاب زیرپوشه در اسکیل'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.of(ctx).pop('scripts'),
            child: const Text('scripts/ (اسکریپت‌ها)'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.of(ctx).pop('references'),
            child: const Text('references/ (مستندات و مراجع)'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.of(ctx).pop('assets'),
            child: const Text('assets/ (فایل‌ها و تصاویر)'),
          ),
        ],
      ),
    );
    if (folder == null) return;

    final bytes = await File(picked.path!).readAsBytes();
    if (!context.mounted) return;
    await context.read<LibraryRepository>().addAttachmentBytes(
          itemId: item.id,
          relativePath: '$folder/${picked.name}',
          bytes: bytes,
        );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('فایل $folder/${picked.name} اضافه شد')),
      );
    }
  }

  Future<void> _previewAttachment(
    BuildContext context,
    SkillAttachment att,
  ) async {
    final file = File(att.localPath);
    if (!await file.exists()) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('فایل محلی یافت نشد.')),
        );
      }
      return;
    }

    if (!context.mounted) return;
    if (BidiUtils.isImageFile(att.relativePath)) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(att.relativePath),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(file, fit: BoxFit.contain),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('بستن'),
                ),
              ],
            ),
          ),
        ),
      );
      return;
    }

    final bytes = await file.readAsBytes();
    final text = utf8.decode(bytes, allowMalformed: true);
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.94,
        builder: (ctx, scrollCtrl) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        att.relativePath,
                        textAlign: TextAlign.left,
                        style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                              fontFamily: 'JetBrainsMono',
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'کپی فایل',
                    icon: const Icon(Icons.copy_rounded),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: text));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('محتوای فایل کپی شد')),
                      );
                    },
                  ),
                  IconButton(
                    tooltip: 'اشتراک‌گذاری',
                    icon: const Icon(Icons.share_rounded),
                    onPressed: () {
                      SharePlus.instance.share(
                        ShareParams(
                          files: [XFile(att.localPath)],
                          subject: att.fileName,
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.only(bottom: 24),
                  child: CodeBlockBox(
                    content: text,
                    forceLtr: BidiUtils.isCodeFile(att.relativePath),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, VaultItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف اسکیل'),
        content: Text('آیا از حذف «${item.title}» و فایل‌های ضمیمه آن مطمئن هستید؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await context.read<LibraryRepository>().deleteItem(item.id);
      if (context.mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryRepository>();
    final item = library.findById(widget.itemId);
    if (item == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('اسکیل')),
        body: const Center(child: Text('این اسکیل پیدا نشد.')),
      );
    }

    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final fullSkillMd = ParsedSkillDocument.serialize(
      name: item.frontmatter['name']?.toString() ?? item.title,
      description: item.description,
      body: item.body,
      extraFrontmatter: item.frontmatter,
    );

    final bodyDir = BidiUtils.detectDirection(item.body);

    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (ctx, _) => [
          SliverAppBar(
            expandedHeight: item.hasCustomCover ? 210 : 140,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  CoverArt(item: item, height: 210, showSnippetOverlay: false),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.25),
                          Colors.black.withValues(alpha: 0.45),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 14,
                    right: 16,
                    child: ItemTypeBadge(type: item.type, onImage: true),
                  ),
                ],
              ),
            ),
            actions: [
              IconButton(
                tooltip: item.isPinned ? 'برداشتن پین' : 'پین کردن',
                icon: Icon(
                  item.isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                ),
                onPressed: () => library.togglePin(item.id),
              ),
              IconButton(
                tooltip: 'ذخیره در کالکشن',
                icon: const Icon(Icons.bookmark_add_outlined),
                onPressed: () => showAssignCollectionsSheet(context, item),
              ),
              PopupMenuButton<String>(
                onSelected: (value) async {
                  switch (value) {
                    case 'edit':
                      await Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ItemEditorScreen(existing: item),
                        ),
                      );
                    case 'history':
                      await showVersionHistorySheet(context, item.id);
                    case 'export_zip':
                      await _exportSkillZip(context, item);
                    case 'delete':
                      await _confirmDelete(context, item);
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'edit', child: Text('ویرایش')),
                  PopupMenuItem(
                    value: 'history',
                    child: Text('تاریخچه نسخه‌ها (${item.versionCount})'),
                  ),
                  const PopupMenuItem(value: 'export_zip', child: Text('خروجی ZIP')),
                  const PopupMenuItem(value: 'delete', child: Text('حذف')),
                ],
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BidiText(
                    item.title,
                    style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  if (item.description.trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    BidiText(
                      item.description,
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ...item.platforms.map((p) => PlatformBadge(platform: p)),
                      ...item.tags.map(
                        (t) => Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text('#$t'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: TabBar(
              controller: _tabs,
              tabs: [
                const Tab(text: 'SKILL.md'),
                Tab(text: 'فایل‌ها (${item.attachments.length})'),
              ],
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabs,
          children: [
            // Tab 1: YAML frontmatter + Markdown preview
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
              children: [
                if (item.frontmatter.isNotEmpty) ...[
                  Text(
                    'فراداده YAML',
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Card(
                    color: scheme.surfaceContainerLow,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: item.frontmatter.entries.map((e) {
                            final val = e.value is List
                                ? (e.value as List).join(', ')
                                : e.value.toString();
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: RichText(
                                text: TextSpan(
                                  style: textTheme.bodySmall?.copyWith(
                                    fontFamily: 'JetBrainsMono',
                                    color: scheme.onSurface,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: '${e.key}: ',
                                      style: TextStyle(
                                        color: scheme.primary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    TextSpan(text: val),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                Card(
                  color: scheme.surfaceContainerLowest,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Directionality(
                      textDirection: bodyDir,
                      child: MarkdownBody(
                        data: item.body.isEmpty ? '_بدون محتوا_' : item.body,
                        selectable: true,
                        styleSheet: MarkdownStyleSheet.fromMaterialUiTheme(
                          Theme.of(context),
                        ).copyWith(
                          code: TextStyle(
                            fontFamily: 'JetBrainsMono',
                            fontSize: 12.5,
                            backgroundColor: scheme.surfaceContainerHigh,
                          ),
                          codeblockDecoration: BoxDecoration(
                            color: scheme.surfaceContainer,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: scheme.outlineVariant),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Tab 2: Attachments grouped by folder
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
              children: [
                FilledButton.tonalIcon(
                  onPressed: () => _addAttachmentFile(context, item),
                  icon: const Icon(Icons.upload_file_rounded),
                  label: const Text('افزودن فایل به scripts / references / assets'),
                ),
                const SizedBox(height: 14),
                if (item.attachments.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Icon(Icons.folder_open_rounded,
                              size: 40, color: scheme.outline),
                          const SizedBox(height: 8),
                          const Text('هنوز فایل ضمیمه‌ای اضافه نشده است'),
                        ],
                      ),
                    ),
                  )
                else
                  ...item.attachments.map((att) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: scheme.primaryContainer.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              BidiUtils.isImageFile(att.relativePath)
                                  ? Icons.image_outlined
                                  : (BidiUtils.isCodeFile(att.relativePath)
                                      ? Icons.code_rounded
                                      : Icons.description_outlined),
                              size: 20,
                              color: scheme.primary,
                            ),
                          ),
                          title: Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              att.relativePath,
                              textAlign: TextAlign.left,
                              style: textTheme.bodyMedium?.copyWith(
                                fontFamily: 'JetBrainsMono',
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          subtitle: Text('${_formatBytes(att.sizeBytes)} • ${att.folderCategory}'),
                          trailing: IconButton(
                            tooltip: 'حذف فایل',
                            icon: Icon(Icons.delete_outline_rounded, color: scheme.error),
                            onPressed: () => library.deleteAttachment(att),
                          ),
                          onTap: () => _previewAttachment(context, att),
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLowest,
            border: Border(top: BorderSide(color: scheme.outlineVariant)),
          ),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: FilledButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: fullSkillMd));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('فایل کامل SKILL.md کپی شد')),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded),
                  label: const Text('کپی SKILL.md'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton.tonalIcon(
                  onPressed: _exportingZip ? null : () => _exportSkillZip(context, item),
                  icon: _exportingZip
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.folder_zip_outlined),
                  label: const Text('خروجی ZIP'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

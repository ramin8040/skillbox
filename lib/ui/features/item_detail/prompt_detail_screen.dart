import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:skillbox/data/repositories/library_repository.dart';
import 'package:skillbox/domain/models/item_models.dart';
import 'package:skillbox/domain/models/prompt_variable.dart';
import 'package:skillbox/domain/utils/bidi_utils.dart';
import 'package:skillbox/domain/utils/variable_parser.dart';
import 'package:skillbox/ui/core/widgets/bidi_text.dart';
import 'package:skillbox/ui/core/widgets/cover_art.dart';
import 'package:skillbox/ui/core/widgets/platform_badge.dart';
import 'package:skillbox/ui/features/editor/item_editor_screen.dart';
import 'package:skillbox/ui/features/item_detail/version_history_sheet.dart';

/// Detail view for a Prompt item featuring smart variable inputs,
/// live preview, one-tap copy, Share Sheet export, and version history.
class PromptDetailScreen extends StatefulWidget {
  const PromptDetailScreen({super.key, required this.itemId});

  final String itemId;

  @override
  State<PromptDetailScreen> createState() => _PromptDetailScreenState();
}

class _PromptDetailScreenState extends State<PromptDetailScreen> {
  final Map<String, String> _values = {};
  final Map<String, TextEditingController> _controllers = {};

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerFor(PromptVariable variable) {
    return _controllers.putIfAbsent(variable.name, () {
      final initial = _values[variable.name] ?? variable.defaultValue;
      return TextEditingController(text: initial);
    });
  }

  Future<void> _confirmDelete(BuildContext context, VaultItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف پرامپت'),
        content: Text('آیا از حذف «${item.title}» مطمئن هستید؟'),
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
        appBar: AppBar(title: const Text('پرامپت')),
        body: const Center(child: Text('این آیتم پیدا نشد.')),
      );
    }

    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final variables = VariableParser.extractVariables(
      item.body,
      overrides: item.variables,
    );
    final previewText = VariableParser.interpolate(
      item.body,
      _values,
      overrides: item.variables,
    );

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: item.hasCustomCover ? 220 : 148,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  CoverArt(item: item, height: 220, showSnippetOverlay: false),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.28),
                          Colors.transparent,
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
                tooltip: item.isPinned ? 'برداشتن پین' : 'پین کردن روی ویجت',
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
                    case 'copy_raw':
                      await Clipboard.setData(ClipboardData(text: item.body));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('متن خام قالب کپی شد')),
                        );
                      }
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
                  const PopupMenuItem(value: 'copy_raw', child: Text('کپی قالب خام')),
                  const PopupMenuItem(value: 'delete', child: Text('حذف')),
                ],
              ),
            ],
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
            sliver: SliverList.list(
              children: [
                BidiText(
                  item.title,
                  style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
                if (item.description.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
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

                // Smart variables form
                if (variables.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Icon(Icons.tune_rounded, size: 20, color: scheme.primary),
                      const SizedBox(width: 8),
                      Text(
                        'متغیرهای هوشمند (${variables.length})',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _values.clear();
                            for (final v in variables) {
                              _controllers[v.name]?.text = v.defaultValue;
                            }
                          });
                        },
                        child: const Text('بازنشانی'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < variables.length; i++) ...[
                            if (i > 0) const SizedBox(height: 14),
                            _buildVariableInput(variables[i], scheme, textTheme),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],

                // Live Preview
                const SizedBox(height: 22),
                Row(
                  children: [
                    Icon(Icons.visibility_outlined, size: 20, color: scheme.primary),
                    const SizedBox(width: 8),
                    Text(
                      variables.isNotEmpty ? 'پیش‌نمایش زنده خروجی' : 'متن پرامپت',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Card(
                  color: scheme.surfaceContainerLow,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: BidiText(
                      previewText,
                      selectable: true,
                      style: textTheme.bodyMedium?.copyWith(
                        height: 1.75,
                        fontFamily: BidiUtils.detectDirection(previewText) ==
                                TextDirection.ltr
                            ? 'JetBrainsMono'
                            : 'Vazirmatn',
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: () => showVersionHistorySheet(context, item.id),
                      icon: const Icon(Icons.history_rounded, size: 18),
                      label: Text('تاریخچه (${item.versionCount})'),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ItemEditorScreen(existing: item),
                        ),
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('ویرایش'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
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
                    Clipboard.setData(ClipboardData(text: previewText));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('پرامپت نهایی کپی شد'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded),
                  label: const Text('کپی سریع'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton.tonalIcon(
                  onPressed: () {
                    SharePlus.instance.share(
                      ShareParams(
                        text: previewText,
                        subject: item.title,
                      ),
                    );
                  },
                  icon: const Icon(Icons.share_rounded),
                  label: const Text('ارسال به AI'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVariableInput(
    PromptVariable variable,
    ColorScheme scheme,
    TextTheme textTheme,
  ) {
    if (variable.type == VariableInputType.choice) {
      final selected = _values[variable.name] ?? variable.defaultValue;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            variable.displayLabel,
            style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: variable.options.map((opt) {
              return ChoiceChip(
                label: Text(opt),
                selected: selected == opt,
                onSelected: (_) => setState(() => _values[variable.name] = opt),
              );
            }).toList(),
          ),
        ],
      );
    }

    final controller = _controllerFor(variable);
    return TextField(
      controller: controller,
      maxLines: variable.type == VariableInputType.multiline ? 4 : 1,
      minLines: variable.type == VariableInputType.multiline ? 3 : 1,
      textDirection: BidiUtils.detectDirection(
        controller.text.isNotEmpty ? controller.text : variable.defaultValue,
      ),
      onChanged: (val) => setState(() => _values[variable.name] = val),
      decoration: InputDecoration(
        labelText: variable.displayLabel,
        hintText: variable.defaultValue.isNotEmpty
            ? 'پیش‌فرض: ${variable.defaultValue}'
            : 'مقدار را وارد کنید...',
      ),
    );
  }
}

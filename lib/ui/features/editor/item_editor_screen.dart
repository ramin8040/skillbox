import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import 'package:skillbox/data/repositories/library_repository.dart';
import 'package:skillbox/data/services/file_storage_service.dart';
import 'package:skillbox/domain/models/item_models.dart';
import 'package:skillbox/domain/utils/bidi_utils.dart';
import 'package:skillbox/domain/utils/slug_utils.dart';
import 'package:skillbox/ui/core/constants.dart';

/// Full-screen editor for creating or modifying either a Prompt or an AI Skill.
class ItemEditorScreen extends StatefulWidget {
  const ItemEditorScreen({
    super.key,
    this.existing,
    this.initialType = ItemType.prompt,
  });

  final VaultItem? existing;
  final ItemType initialType;

  @override
  State<ItemEditorScreen> createState() => _ItemEditorScreenState();
}

class _ItemEditorScreenState extends State<ItemEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late ItemType _type;
  late TextEditingController _titleCtrl;
  late TextEditingController _descCtrl;
  late TextEditingController _bodyCtrl;
  late TextEditingController _tagsCtrl;
  late TextEditingController _coverUrlCtrl;
  late TextEditingController _slugCtrl;
  late TextEditingController _versionCtrl;
  late List<String> _selectedPlatforms;
  late List<String> _selectedCollectionIds;
  late int _gradientIndex;
  String? _localCoverPath;
  bool _isPinned = false;
  bool _saving = false;

  static const _uuid = Uuid();

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = e?.type ?? widget.initialType;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _descCtrl = TextEditingController(text: e?.description ?? '');
    _bodyCtrl = TextEditingController(text: e?.body ?? '');
    _tagsCtrl = TextEditingController(text: e?.tags.join(', ') ?? '');
    _coverUrlCtrl = TextEditingController(text: e?.coverUrl ?? '');
    _slugCtrl = TextEditingController(text: e?.slug ?? '');
    _versionCtrl = TextEditingController(
      text: e?.frontmatter['version']?.toString() ?? '1.0.0',
    );
    _selectedPlatforms = List<String>.from(e?.platforms ?? const ['ChatGPT', 'Gemini']);
    _selectedCollectionIds = List<String>.from(e?.collectionIds ?? const []);
    _gradientIndex = e?.gradientIndex ?? (DateTime.now().second % AppConstants.cardGradients.length);
    _localCoverPath = e?.coverPath;
    _isPinned = e?.isPinned ?? false;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _bodyCtrl.dispose();
    _tagsCtrl.dispose();
    _coverUrlCtrl.dispose();
    _slugCtrl.dispose();
    _versionCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickCoverImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;
    final storage = context.read<FileStorageService>();
    final tempId = widget.existing?.id ?? _uuid.v4();
    final savedPath = await storage.saveCoverFromFile(picked.path, tempId);
    setState(() {
      _localCoverPath = savedPath;
      _coverUrlCtrl.clear();
    });
  }

  void _insertSnippet(String snippet) {
    final text = _bodyCtrl.text;
    final selection = _bodyCtrl.selection;
    if (!selection.isValid) {
      _bodyCtrl.text = '$text$snippet';
      return;
    }
    final newText = text.replaceRange(selection.start, selection.end, snippet);
    _bodyCtrl.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: selection.start + snippet.length),
    );
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);

    try {
      final library = context.read<LibraryRepository>();
      final now = DateTime.now();
      final id = widget.existing?.id ?? _uuid.v4();
      final title = _titleCtrl.text.trim();
      final desc = _descCtrl.text.trim();
      final slug = SlugUtils.toSafeSlug(
        _slugCtrl.text.trim().isNotEmpty ? _slugCtrl.text.trim() : title,
        fallbackId: id,
      );
      final tags = _tagsCtrl.text
          .split(RegExp(r'[,،]'))
          .map((e) => e.trim().replaceFirst('#', ''))
          .where((e) => e.isNotEmpty)
          .toSet()
          .toList();

      final frontmatter = _type == ItemType.skill
          ? <String, dynamic>{
              ...(widget.existing?.frontmatter ?? const {}),
              'name': slug,
              'description': desc,
              if (_versionCtrl.text.trim().isNotEmpty) 'version': _versionCtrl.text.trim(),
            }
          : <String, dynamic>{};

      final item = VaultItem(
        id: id,
        slug: slug,
        type: _type,
        title: title,
        description: desc,
        body: _bodyCtrl.text.trim(),
        platforms: _selectedPlatforms,
        tags: tags,
        collectionIds: _selectedCollectionIds,
        variables: widget.existing?.variables ?? const [],
        frontmatter: frontmatter,
        coverPath: _localCoverPath,
        coverUrl: _coverUrlCtrl.text.trim().isEmpty ? null : _coverUrlCtrl.text.trim(),
        gradientIndex: _gradientIndex,
        isPinned: _isPinned,
        isStarter: widget.existing?.isStarter ?? false,
        attachments: widget.existing?.attachments ?? const [],
        versionCount: widget.existing?.versionCount ?? 0,
        createdAt: widget.existing?.createdAt ?? now,
        updatedAt: now,
      );

      await library.saveItem(item, saveVersionSnapshot: widget.existing != null);
      if (mounted) Navigator.of(context).pop(item.id);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryRepository>();
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isEditing = widget.existing != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEditing
              ? 'ویرایش ${_type.labelFa}'
              : 'افزودن ${_type.labelFa} جدید',
        ),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('ذخیره'),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 48),
          children: [
            if (!isEditing) ...[
              SegmentedButton<ItemType>(
                segments: const [
                  ButtonSegment(
                    value: ItemType.prompt,
                    label: Text('پرامپت'),
                    icon: Icon(Icons.auto_awesome_rounded),
                  ),
                  ButtonSegment(
                    value: ItemType.skill,
                    label: Text('اسکیل (SKILL.md)'),
                    icon: Icon(Icons.extension_rounded),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (s) => setState(() => _type = s.first),
              ),
              const SizedBox(height: 16),
            ],

            TextFormField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'عنوان *',
                hintText: 'مثلاً: دستیار نوشتن کپشن یا اسکیل بازبینی کد',
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'عنوان الزامی است' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'توضیح کوتاه',
                hintText: 'خلاصه کاربرد برای نمایش در کارت اکسپلور',
              ),
            ),

            if (_type == ItemType.skill) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _slugCtrl,
                      textDirection: TextDirection.ltr,
                      decoration: const InputDecoration(
                        labelText: 'شناسه (name / slug)',
                        hintText: 'my-agent-skill',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _versionCtrl,
                      textDirection: TextDirection.ltr,
                      decoration: const InputDecoration(
                        labelText: 'نسخه',
                        hintText: '1.0.0',
                      ),
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  _type == ItemType.skill ? 'دستورالعمل SKILL.md (Markdown)' : 'متن پرامپت',
                  style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                Icon(
                  Icons.text_fields_rounded,
                  size: 16,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
            if (_type == ItemType.prompt) ...[
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ActionChip(
                      label: const Text('+ {{متغیر}}'),
                      onPressed: () => _insertSnippet('{{topic}}'),
                    ),
                    const SizedBox(width: 6),
                    ActionChip(
                      label: const Text('+ با پیش‌فرض'),
                      onPressed: () => _insertSnippet('{{topic:مقدار پیش‌فرض}}'),
                    ),
                    const SizedBox(width: 6),
                    ActionChip(
                      label: const Text('+ چندخطی'),
                      onPressed: () => _insertSnippet('{{notes::multiline:}}'),
                    ),
                    const SizedBox(width: 6),
                    ActionChip(
                      label: const Text('+ لیست انتخابی'),
                      onPressed: () => _insertSnippet('{{tone|رسمی,دوستانه,فنی}}'),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
            TextFormField(
              controller: _bodyCtrl,
              maxLines: 10,
              minLines: 6,
              textDirection: BidiUtils.detectDirection(_bodyCtrl.text),
              style: textTheme.bodyMedium?.copyWith(
                fontFamily: _type == ItemType.skill ? 'JetBrainsMono' : 'Vazirmatn',
                height: 1.6,
              ),
              decoration: InputDecoration(
                hintText: _type == ItemType.skill
                    ? '# Skill Title\n\nInstructions for the AI agent...'
                    : 'متن پرامپت را بنویسید. می‌توانید از {{variable}} استفاده کنید.',
                alignLabelWithHint: true,
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'متن اصلی نباید خالی باشد' : null,
            ),

            const SizedBox(height: 18),
            Text(
              'ابزارهای هوش مصنوعی هدف',
              style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AppConstants.aiPlatforms.map((platform) {
                final active = _selectedPlatforms.contains(platform);
                return FilterChip(
                  label: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(platform),
                  ),
                  selected: active,
                  onSelected: (checked) {
                    setState(() {
                      if (checked) {
                        _selectedPlatforms.add(platform);
                      } else {
                        _selectedPlatforms.remove(platform);
                      }
                    });
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 16),
            TextFormField(
              controller: _tagsCtrl,
              decoration: const InputDecoration(
                labelText: 'تگ‌ها (با کاما جدا کنید)',
                hintText: 'کدنویسی, تولید محتوا, بهره‌وری',
                prefixIcon: Icon(Icons.tag_rounded),
              ),
            ),

            if (library.collections.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text(
                'کالکشن‌ها',
                style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: library.collections.map((col) {
                  final active = _selectedCollectionIds.contains(col.id);
                  return FilterChip(
                    label: Text(col.name),
                    selected: active,
                    onSelected: (checked) {
                      setState(() {
                        if (checked) {
                          _selectedCollectionIds.add(col.id);
                        } else {
                          _selectedCollectionIds.remove(col.id);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
            ],

            const SizedBox(height: 18),
            Text(
              'کاور کارت در اکسپلور',
              style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: _pickCoverImage,
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('انتخاب از گالری'),
                ),
                if (_localCoverPath != null || _coverUrlCtrl.text.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => setState(() {
                      _localCoverPath = null;
                      _coverUrlCtrl.clear();
                    }),
                    child: const Text('حذف تصویر'),
                  ),
                ],
              ],
            ),
            if (_localCoverPath != null && File(_localCoverPath!).existsSync()) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.file(
                  File(_localCoverPath!),
                  height: 120,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ],
            const SizedBox(height: 10),
            TextFormField(
              controller: _coverUrlCtrl,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(
                labelText: 'یا لینک مستقیم تصویر کاور (اختیاری)',
                hintText: 'https://...',
                prefixIcon: Icon(Icons.link_rounded),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'رنگ کاور خودکار (در صورت نبود تصویر)',
              style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: List.generate(AppConstants.cardGradients.length, (i) {
                final selected = i == _gradientIndex;
                return InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => setState(() => _gradientIndex = i),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: AppConstants.gradientAt(i),
                      ),
                      border: selected
                          ? Border.all(color: scheme.onSurface, width: 2.5)
                          : null,
                    ),
                    child: selected
                        ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                        : null,
                  ),
                );
              }),
            ),

            const SizedBox(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('پین کردن (نمایش در ویجت صفحه اصلی)'),
              subtitle: const Text('برای پرامپت‌های پرکاربرد توصیه می‌شود'),
              value: _isPinned,
              onChanged: (v) => setState(() => _isPinned = v),
            ),
          ],
        ),
      ),
    );
  }
}

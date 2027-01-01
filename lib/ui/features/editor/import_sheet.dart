import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:skillbox/data/repositories/sync_repository.dart';
import 'package:skillbox/domain/models/item_models.dart';
import 'package:skillbox/ui/features/editor/item_editor_screen.dart';

/// Quick (+) modal bottom sheet for creating new items or importing from files / GitHub.
Future<void> showCreateOrImportSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    builder: (ctx) => const _CreateOrImportSheet(),
  );
}

class _CreateOrImportSheet extends StatelessWidget {
  const _CreateOrImportSheet();

  Future<void> _importLocalFile(BuildContext context) async {
    final syncRepo = context.read<SyncRepository>();
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();

    try {
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['md', 'txt', 'json', 'zip'],
      );
      if (picked == null || picked.path == null) return;
      final res = await syncRepo.importFromFile(
        picked.path!,
        displayName: picked.name,
      );
      messenger.showSnackBar(SnackBar(content: Text(res.message)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('خطا در ایمپورت: $e')));
    }
  }

  Future<void> _importFromGitHubDialog(BuildContext context) async {
    final syncRepo = context.read<SyncRepository>();
    final messenger = ScaffoldMessenger.of(context);
    final urlCtrl = TextEditingController();

    Navigator.of(context).pop();
    final url = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ایمپورت از GitHub'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'لینک خام فایل (raw.githubusercontent.com) یا لینک پوشه/ریپوی عمومی اسکیل را وارد کنید:',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: urlCtrl,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(
                hintText: 'https://github.com/user/repo/tree/main/skills/my-skill',
                prefixIcon: Icon(Icons.link_rounded),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(urlCtrl.text.trim()),
            child: const Text('دانلود و افزودن'),
          ),
        ],
      ),
    );
    urlCtrl.dispose();

    if (url == null || url.isEmpty) return;
    messenger.showSnackBar(
      const SnackBar(content: Text('در حال دریافت از GitHub...')),
    );
    try {
      final res = await syncRepo.importFromGitHubUrl(url);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(SnackBar(content: Text(res.message)));
    } catch (e) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(SnackBar(content: Text('خطا در دریافت از GitHub: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'افزودن یا ایمپورت',
              style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _ActionTile(
                    icon: Icons.auto_awesome_rounded,
                    color: const Color(0xFF0D9488),
                    title: 'پرامپت جدید',
                    subtitle: 'متن + متغیر هوشمند',
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const ItemEditorScreen(
                            initialType: ItemType.prompt,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ActionTile(
                    icon: Icons.extension_rounded,
                    color: const Color(0xFF4F46E5),
                    title: 'اسکیل جدید',
                    subtitle: 'SKILL.md + فایل‌ها',
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const ItemEditorScreen(
                            initialType: ItemType.skill,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Card(
              color: scheme.surfaceContainerLow,
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(Icons.file_open_outlined, color: scheme.primary),
                    title: const Text('ایمپورت فایل (.md, .txt, .json, .zip)'),
                    subtitle: const Text('سازگار با SKILL.md و آرشیو بک‌آپ'),
                    onTap: () => _importLocalFile(context),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(Icons.cloud_download_outlined, color: scheme.primary),
                    title: const Text('ایمپورت از لینک GitHub'),
                    subtitle: const Text('لینک خام فایل یا پوشه کامل اسکیل'),
                    onTap: () => _importFromGitHubDialog(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: Colors.white, size: 22),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

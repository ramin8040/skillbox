import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:skillbox/data/repositories/library_repository.dart';
import 'package:skillbox/data/repositories/sync_repository.dart';
import 'package:skillbox/data/services/file_storage_service.dart';
import 'package:skillbox/data/services/saf_service.dart';
import 'package:skillbox/data/services/settings_service.dart';
import 'package:skillbox/domain/models/sync_models.dart';
import 'package:skillbox/ui/core/theme.dart';
import 'package:skillbox/ui/core/widgets/pin_pad_dialog.dart';
import 'package:skillbox/ui/features/lock/lock_controller.dart';

/// Settings screen for SAF cloud folder sync, ZIP/JSON backup & restore,
/// theme customization, PIN/biometric security, and starter pack management.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _busy = false;

  String _formatDate(DateTime? dt) {
    if (dt == null) return 'هنوز همگام‌سازی نشده';
    final y = dt.year;
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$y/$m/$d • $hh:$mm';
  }

  Future<void> _pickSafFolder() async {
    final saf = context.read<SafService>();
    final settings = context.read<SettingsService>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      final info = await saf.pickFolder();
      if (info == null) return;
      await settings.setSafFolder(uri: info.uri, name: info.name);
      if (mounted) setState(() {});
      messenger.showSnackBar(
        SnackBar(content: Text('پوشه «${info.name}» برای همگام‌سازی تنظیم شد')),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('خطا در انتخاب پوشه: $e')));
    }
  }

  Future<void> _clearSafFolder() async {
    final saf = context.read<SafService>();
    final settings = context.read<SettingsService>();
    final uri = settings.safTreeUri;
    if (uri != null) {
      await saf.releaseFolder(uri);
    }
    await settings.setSafFolder(uri: null, name: null);
    if (mounted) setState(() {});
  }

  Future<void> _runSafSync() async {
    final syncRepo = context.read<SyncRepository>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final summary = await syncRepo.syncWithSafFolder();
      if (!mounted) return;

      for (final conflict in summary.conflicts) {
        final choice = await _askConflictResolution(conflict);
        if (choice != null) {
          await syncRepo.resolveConflict(conflict, choice);
        }
      }

      final msg = StringBuffer(
        'همگام‌سازی کامل شد • ارسال: ${summary.pushed} | دریافت: ${summary.pulled}',
      );
      if (summary.conflicts.isNotEmpty) {
        msg.write(' | تداخل: ${summary.conflicts.length}');
      }
      if (summary.errors.isNotEmpty) {
        msg.write(' (${summary.errors.length} خطا)');
      }
      messenger.showSnackBar(SnackBar(content: Text(msg.toString())));
      if (mounted) setState(() {});
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('خطا در همگام‌سازی: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<ConflictResolution?> _askConflictResolution(SyncConflict conflict) {
    return showDialog<ConflictResolution>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('تداخل در همگام‌سازی'),
        content: Text(
          'آیتم «${conflict.title}» هم روی گوشی و هم در پوشه ابری تغییر کرده است.\n'
          'ویرایش گوشی: ${_formatDate(conflict.localUpdatedAt)}\n'
          'ویرایش پوشه: ${_formatDate(conflict.remoteUpdatedAt)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(ConflictResolution.keepLocal),
            child: const Text('نگه داشتن گوشی'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(ConflictResolution.keepRemote),
            child: const Text('استفاده از پوشه'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ConflictResolution.keepBoth),
            child: const Text('نگه داشتن هر دو'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportZip() async {
    final syncRepo = context.read<SyncRepository>();
    final storage = context.read<FileStorageService>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final bytes = await syncRepo.exportFullBackupZipBytes();
      final name = 'skillbox_backup_${DateTime.now().millisecondsSinceEpoch}.zip';
      final path = await storage.writeTempFile(name, bytes);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(path, mimeType: 'application/zip')],
          subject: 'بک‌آپ کامل اسکیل‌باکس',
        ),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('خطا در ساخت ZIP: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportJson() async {
    final syncRepo = context.read<SyncRepository>();
    final storage = context.read<FileStorageService>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final jsonStr = syncRepo.exportFullBackupJson();
      final name = 'skillbox_backup_${DateTime.now().millisecondsSinceEpoch}.json';
      final path = await storage.writeTempFile(name, Uint8List.fromList(utf8.encode(jsonStr)));
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(path, mimeType: 'application/json')],
          subject: 'بک‌آپ JSON اسکیل‌باکس',
        ),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('خطا در ساخت JSON: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importBackupFile() async {
    final syncRepo = context.read<SyncRepository>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['zip', 'json', 'md', 'txt'],
      );
      if (picked == null || picked.path == null) return;
      setState(() => _busy = true);
      final res = await syncRepo.importFromFile(
        picked.path!,
        displayName: picked.name,
      );
      messenger.showSnackBar(SnackBar(content: Text(res.message)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('خطا در بازیابی: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.read<SettingsService>();
    final library = context.watch<LibraryRepository>();
    final themeCtrl = context.watch<ThemeController>();
    final lockCtrl = context.watch<LockController>();
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final safFolder = settings.safFolderName;
    final hasSaf = settings.safTreeUri != null && settings.safTreeUri!.isNotEmpty;
    final starterCount = library.items.where((i) => i.isStarter).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('تنظیمات و همگام‌سازی'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          if (_busy) ...[
            const LinearProgressIndicator(),
            const SizedBox(height: 12),
          ],

          // Sync via SAF
          _SectionTitle(title: 'همگام‌سازی با پوشه ابری / Google Drive (SAF)'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        hasSaf ? Icons.cloud_done_rounded : Icons.folder_outlined,
                        color: hasSaf ? scheme.primary : scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              hasSaf ? (safFolder ?? 'پوشه متصل') : 'پوشه‌ای انتخاب نشده',
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'آخرین سینک: ${_formatDate(settings.lastSyncAt)}',
                              style: textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (hasSaf)
                        IconButton(
                          tooltip: 'قطع اتصال پوشه',
                          icon: const Icon(Icons.link_off_rounded),
                          onPressed: _clearSafFolder,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'فایل‌ها به‌صورت خوانا داخل پوشه انتخابی ذخیره می‌شوند (skills/name/SKILL.md و prompts/name.md + manifest.json) تا از کامپیوتر و Google Drive هم قابل مشاهده باشند.',
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _busy ? null : _pickSafFolder,
                          icon: const Icon(Icons.folder_open_rounded),
                          label: Text(hasSaf ? 'تغییر پوشه' : 'انتخاب پوشه SAF'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: (_busy || !hasSaf) ? null : _runSafSync,
                          icon: const Icon(Icons.sync_rounded),
                          label: const Text('همگام‌سازی'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),
          _SectionTitle(title: 'بک‌آپ و بازیابی دستی'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.folder_zip_outlined, color: scheme.primary),
                  title: const Text('اکسپورت آرشیو کامل (ZIP)'),
                  subtitle: const Text('شامل پرامپت‌ها، اسکیل‌ها، ضمیمه‌ها و کاورها'),
                  onTap: _busy ? null : _exportZip,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.data_object_rounded, color: scheme.primary),
                  title: const Text('اکسپورت متنی (JSON)'),
                  subtitle: const Text('مناسب برای انتقال سبک و پشتیبان سریع'),
                  onTap: _busy ? null : _exportJson,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.restore_rounded, color: scheme.primary),
                  title: const Text('بازیابی یا ورود فایل'),
                  subtitle: const Text('پشتیبانی از ZIP، JSON، SKILL.md، MD و TXT'),
                  onTap: _busy ? null : _importBackupFile,
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          _SectionTitle(title: 'امنیت و قفل برنامه'),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(Icons.lock_outline_rounded, color: scheme.primary),
                  title: const Text('قفل رمز عبور (PIN)'),
                  subtitle: const Text(
                    'در حالت قفل، ویجت فقط عنوان را نشان می‌دهد و برای کپی قفل را باز می‌کند',
                  ),
                  value: lockCtrl.isLockEnabled,
                  onChanged: (enabled) async {
                    if (enabled) {
                      final newPin = await showPinSetupDialog(context);
                      if (newPin != null) {
                        await lockCtrl.enableLockWithPin(newPin);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('قفل امنیتی فعال شد')),
                          );
                        }
                      }
                    } else {
                      await lockCtrl.disableLock();
                    }
                  },
                ),
                if (lockCtrl.isLockEnabled) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.pin_outlined),
                    title: const Text('تغییر رمز ۴ رقمی'),
                    onTap: () async {
                      final newPin = await showPinSetupDialog(context);
                      if (newPin != null && context.mounted) {
                        await lockCtrl.updatePin(newPin);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('رمز عبور به‌روزرسانی شد')),
                          );
                        }
                      }
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.fingerprint_rounded),
                    title: const Text('ورود با اثر انگشت / بیومتریک'),
                    subtitle: Text(
                      lockCtrl.biometricAvailable
                          ? 'باز کردن سریع قفل با حسگر دستگاه'
                          : 'روی این دستگاه در دسترس نیست',
                    ),
                    value: lockCtrl.isBiometricEnabled,
                    onChanged: lockCtrl.biometricAvailable
                        ? (v) => lockCtrl.setBiometricEnabled(v)
                        : null,
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 18),
          _SectionTitle(title: 'ظاهر و تم'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.system,
                    label: Text('سیستم'),
                    icon: Icon(Icons.brightness_auto_rounded),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    label: Text('روشن'),
                    icon: Icon(Icons.light_mode_rounded),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    label: Text('تیره'),
                    icon: Icon(Icons.dark_mode_rounded),
                  ),
                ],
                selected: {themeCtrl.mode},
                onSelectionChanged: (set) => themeCtrl.setMode(set.first),
              ),
            ),
          ),

          const SizedBox(height: 18),
          _SectionTitle(title: 'پک اولیه نمونه'),
          Card(
            child: ListTile(
              leading: Icon(Icons.auto_awesome_outlined, color: scheme.primary),
              title: Text(
                starterCount > 0
                    ? 'حذف پک نمونه ($starterCount آیتم)'
                    : 'بازگردانی پک نمونه',
              ),
              subtitle: Text(
                starterCount > 0
                    ? 'پاک کردن همه پرامپت‌ها و اسکیل‌های پیش‌فرض با یک لمس'
                    : 'افزودن مجدد پرامپت‌ها و اسکیل‌های آموزشی',
              ),
              onTap: () async {
                final messenger = ScaffoldMessenger.of(context);
                if (starterCount > 0) {
                  final removed = await library.removeStarterPack();
                  messenger.showSnackBar(
                    SnackBar(content: Text('$removed آیتم نمونه حذف شد')),
                  );
                } else {
                  final added = await library.seedStarterPack();
                  messenger.showSnackBar(
                    SnackBar(content: Text('$added آیتم نمونه اضافه شد')),
                  );
                }
              },
            ),
          ),

          const SizedBox(height: 16),
          Center(
            child: Text(
              'اسکیل‌باکس (SkillBox) • نسخه 1.0.0 • ${library.items.length} آیتم محلی',
              style: textTheme.bodySmall?.copyWith(color: scheme.outline),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

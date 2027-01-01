import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:skillbox/data/repositories/library_repository.dart';
import 'package:skillbox/data/repositories/sync_repository.dart';
import 'package:skillbox/data/services/share_intent_service.dart';
import 'package:skillbox/data/services/widget_service.dart';
import 'package:skillbox/domain/models/item_models.dart';
import 'package:skillbox/domain/models/sync_models.dart';
import 'package:skillbox/ui/features/collections/collections_screen.dart';
import 'package:skillbox/ui/features/editor/import_sheet.dart';
import 'package:skillbox/ui/features/explore/explore_screen.dart';
import 'package:skillbox/ui/features/item_detail/prompt_detail_screen.dart';
import 'package:skillbox/ui/features/item_detail/skill_detail_screen.dart';
import 'package:skillbox/ui/features/lock/lock_controller.dart';
import 'package:skillbox/ui/features/settings/settings_screen.dart';

/// Adaptive root navigation shell hosting Explore, Collections, Quick Add (+),
/// Settings, incoming Share Sheet payloads, and post-unlock widget copy requests.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkIncomingShare();
      _handlePendingWidgetCopy();
    });
  }

  Future<void> _checkIncomingShare() async {
    final shareService = context.read<ShareIntentService>();
    shareService.listen(_processSharedPayload);
    final initial = await shareService.getInitialPayload();
    if (initial != null && mounted) {
      await _processSharedPayload(initial);
    }
  }

  Future<void> _processSharedPayload(SharedPayload payload) async {
    final syncRepo = context.read<SyncRepository>();
    final messenger = ScaffoldMessenger.of(context);

    try {
      if (payload.files.isNotEmpty) {
        var total = 0;
        for (final file in payload.files) {
          final res = await syncRepo.importFromFile(
            file.path,
            displayName: file.name,
          );
          total += res.importedItems;
        }
        messenger.showSnackBar(
          SnackBar(content: Text('$total آیتم از Share Sheet ذخیره شد')),
        );
      } else if (payload.text != null && payload.text!.trim().isNotEmpty) {
        final raw = payload.text!.trim();
        // If user shared a GitHub URL, fetch it directly
        if (raw.startsWith('http') && raw.contains('github')) {
          final res = await syncRepo.importFromGitHubUrl(raw);
          messenger.showSnackBar(SnackBar(content: Text(res.message)));
        } else {
          final res = await syncRepo.importFromText(
            raw,
            suggestedTitle: payload.subject,
          );
          messenger.showSnackBar(SnackBar(content: Text(res.message)));
        }
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('خطا در دریافت محتوای اشتراک‌گذاری‌شده: $e')),
      );
    }
  }

  Future<void> _handlePendingWidgetCopy() async {
    final lockCtrl = context.read<LockController>();
    final promptId = lockCtrl.consumePendingWidgetPromptId();
    if (promptId == null || !mounted) return;

    final library = context.read<LibraryRepository>();
    final widgetService = context.read<WidgetService>();
    final item = library.findById(promptId);
    if (item == null) return;

    await widgetService.copyToClipboard(item.body);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('پرامپت «${item.title}» پس از باز کردن قفل کپی شد')),
    );
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => item.type == ItemType.skill
            ? SkillDetailScreen(itemId: item.id)
            : PromptDetailScreen(itemId: item.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      ExploreScreen(onOpenImport: () => showCreateOrImportSheet(context)),
      const CollectionsScreen(),
      const SettingsScreen(),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final useRail = constraints.maxWidth >= 600;

        if (useRail) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: _index,
                  onDestinationSelected: (i) => setState(() => _index = i),
                  labelType: NavigationRailLabelType.all,
                  leading: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: FloatingActionButton(
                      onPressed: () => showCreateOrImportSheet(context),
                      tooltip: 'افزودن یا ایمپورت',
                      child: const Icon(Icons.add_rounded),
                    ),
                  ),
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.explore_outlined),
                      selectedIcon: Icon(Icons.explore_rounded),
                      label: Text('اکسپلور'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.collections_bookmark_outlined),
                      selectedIcon: Icon(Icons.collections_bookmark_rounded),
                      label: Text('کالکشن‌ها'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.settings_outlined),
                      selectedIcon: Icon(Icons.settings_rounded),
                      label: Text('تنظیمات'),
                    ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: IndexedStack(index: _index, children: screens),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          body: IndexedStack(index: _index, children: screens),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => showCreateOrImportSheet(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text('افزودن'),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.explore_outlined),
                selectedIcon: Icon(Icons.explore_rounded),
                label: 'اکسپلور',
              ),
              NavigationDestination(
                icon: Icon(Icons.collections_bookmark_outlined),
                selectedIcon: Icon(Icons.collections_bookmark_rounded),
                label: 'کالکشن‌ها',
              ),
              NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings_rounded),
                label: 'تنظیمات',
              ),
            ],
          ),
        );
      },
    );
  }
}

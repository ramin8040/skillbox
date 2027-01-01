import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:skillbox/domain/models/item_models.dart';
import 'package:skillbox/ui/core/constants.dart';
import 'package:skillbox/ui/features/collections/collection_detail_screen.dart';
import 'package:skillbox/ui/features/collections/collections_view_model.dart';

/// Displays Instagram-style multi-membership Collections, Pinned items, and Tags.
class CollectionsScreen extends StatelessWidget {
  const CollectionsScreen({super.key});

  Future<void> _showCreateEditDialog(
    BuildContext context, {
    CollectionModel? existing,
  }) async {
    final vm = context.read<CollectionsViewModel>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    var selectedGrad = existing?.gradientIndex ?? 0;
    var selectedIcon = existing?.iconName ?? 'folder';

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existing == null ? 'کالکشن جدید' : 'ویرایش کالکشن'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'نام کالکشن',
                    hintText: 'مثلاً: پرامپت‌های برنامه‌نویسی',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'توضیح کوتاه (اختیاری)',
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'رنگ کاور',
                  style: Theme.of(ctx).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: List.generate(AppConstants.cardGradients.length, (i) {
                    final selected = i == selectedGrad;
                    return InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => setState(() => selectedGrad = i),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: AppConstants.gradientAt(i),
                          ),
                          border: selected
                              ? Border.all(
                                  color: Theme.of(ctx).colorScheme.onSurface,
                                  width: 2.5,
                                )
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
                Text(
                  'آیکون',
                  style: Theme.of(ctx).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: AppConstants.collectionIcons.entries.map((e) {
                    final active = selectedIcon == e.key;
                    return ChoiceChip(
                      label: Icon(e.value, size: 18),
                      selected: active,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => selectedIcon = e.key),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty) return;
                Navigator.of(ctx).pop(true);
              },
              child: const Text('ذخیره'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && nameCtrl.text.trim().isNotEmpty) {
      if (existing == null) {
        await vm.createCollection(
          name: nameCtrl.text.trim(),
          description: descCtrl.text.trim(),
          gradientIndex: selectedGrad,
          iconName: selectedIcon,
        );
      } else {
        await vm.updateCollection(
          existing.copyWith(
            name: nameCtrl.text.trim(),
            description: descCtrl.text.trim(),
            gradientIndex: selectedGrad,
            iconName: selectedIcon,
          ),
        );
      }
    }

    nameCtrl.dispose();
    descCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CollectionsViewModel>();
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final collections = vm.collections;
    final tags = vm.tags;
    final pinnedCount = vm.pinnedItems.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('کالکشن‌ها و تگ‌ها'),
        actions: [
          IconButton(
            tooltip: 'کالکشن جدید',
            icon: const Icon(Icons.create_new_folder_outlined),
            onPressed: () => _showCreateEditDialog(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          // Pinned shortcut card
          Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const CollectionDetailScreen.pinned(),
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFFF59E0B).withValues(alpha: 0.16),
                      const Color(0xFFEF4444).withValues(alpha: 0.08),
                    ],
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.push_pin_rounded,
                        color: Color(0xFFD97706),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'پین‌شده‌ها و ویجت',
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '$pinnedCount مورد پین شده • پرامپت‌ها روی ویجت نمایش داده می‌شوند',
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 20),
          Row(
            children: [
              Text(
                'کالکشن‌ها',
                style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => _showCreateEditDialog(context),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('جدید'),
              ),
            ],
          ),
          const SizedBox(height: 8),

          if (collections.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(Icons.collections_bookmark_outlined,
                        size: 40, color: scheme.outline),
                    const SizedBox(height: 8),
                    const Text('هنوز کالکشنی نساخته‌اید'),
                    const SizedBox(height: 4),
                    Text(
                      'هر پرامپت یا اسکیل می‌تواند همزمان در چند کالکشن باشد.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final cols = constraints.maxWidth >= 600 ? 3 : 2;
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cols,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.08,
                  ),
                  itemCount: collections.length,
                  itemBuilder: (ctx, i) {
                    final col = collections[i];
                    final colors = AppConstants.gradientAt(col.gradientIndex);
                    return Card(
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => CollectionDetailScreen.collection(col),
                            ),
                          );
                        },
                        onLongPress: () => _showCreateEditDialog(context, existing: col),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              flex: 3,
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: colors,
                                    begin: Alignment.topRight,
                                    end: Alignment.bottomLeft,
                                  ),
                                ),
                                child: Stack(
                                  children: [
                                    Center(
                                      child: Icon(
                                        AppConstants.iconForName(col.iconName),
                                        color: Colors.white,
                                        size: 34,
                                      ),
                                    ),
                                    Positioned(
                                      top: 6,
                                      left: 6,
                                      child: PopupMenuButton<String>(
                                        icon: const Icon(
                                          Icons.more_horiz_rounded,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                        onSelected: (value) async {
                                          if (value == 'edit') {
                                            await _showCreateEditDialog(
                                              context,
                                              existing: col,
                                            );
                                          } else if (value == 'delete') {
                                            await vm.deleteCollection(col.id);
                                          }
                                        },
                                        itemBuilder: (_) => const [
                                          PopupMenuItem(
                                            value: 'edit',
                                            child: Text('ویرایش'),
                                          ),
                                          PopupMenuItem(
                                            value: 'delete',
                                            child: Text('حذف کالکشن'),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      col.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${col.itemCount} آیتم',
                                      style: textTheme.bodySmall?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),

          if (tags.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(
              'برچسب‌ها (Tags)',
              style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: tags.map((tag) {
                final count = vm.countForTag(tag);
                return ActionChip(
                  avatar: Icon(Icons.tag_rounded, size: 15, color: scheme.primary),
                  label: Text('$tag ($count)'),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => CollectionDetailScreen.tag(tag),
                      ),
                    );
                  },
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}

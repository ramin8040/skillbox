import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:skillbox/data/repositories/library_repository.dart';
import 'package:skillbox/domain/models/item_models.dart';
import 'package:skillbox/ui/core/widgets/bidi_text.dart';

/// Modal bottom sheet displaying saved version snapshots with one-tap rollback.
Future<void> showVersionHistorySheet(BuildContext context, String itemId) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => _VersionHistorySheet(itemId: itemId),
  );
}

class _VersionHistorySheet extends StatelessWidget {
  const _VersionHistorySheet({required this.itemId});

  final String itemId;

  String _formatDate(DateTime dt) {
    final y = dt.year;
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$y/$m/$d • $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final library = context.read<LibraryRepository>();
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      minChildSize: 0.35,
      builder: (ctx, scrollCtrl) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'تاریخچه نسخه‌ها',
                style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'هر بار که محتوا ویرایش می‌شود، نسخه قبلی به‌صورت خودکار اینجا ذخیره می‌گردد.',
                style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: FutureBuilder<List<ItemVersion>>(
                  future: library.getVersions(itemId),
                  builder: (ctx, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final versions = snapshot.data ?? const [];
                    if (versions.isEmpty) {
                      return Center(
                        child: Text(
                          'هنوز نسخه قبلی ثبت نشده است.',
                          style: textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      );
                    }
                    return ListView.separated(
                      controller: scrollCtrl,
                      itemCount: versions.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (ctx, i) {
                        final v = versions[i];
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: scheme.primaryContainer,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Directionality(
                                        textDirection: TextDirection.ltr,
                                        child: Text(
                                          'v${v.versionNumber}',
                                          style: textTheme.labelSmall?.copyWith(
                                            fontFamily: 'JetBrainsMono',
                                            fontWeight: FontWeight.w700,
                                            color: scheme.onPrimaryContainer,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _formatDate(v.createdAt),
                                        style: textTheme.bodySmall?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                    FilledButton.tonal(
                                      onPressed: () async {
                                        await library.restoreVersion(itemId, v);
                                        if (ctx.mounted) {
                                          Navigator.of(ctx).pop();
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'نسخه v${v.versionNumber} بازیابی شد',
                                              ),
                                            ),
                                          );
                                        }
                                      },
                                      child: const Text('بازگردانی'),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                BidiText(
                                  v.title,
                                  style: textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: scheme.surfaceContainer,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: BidiText(
                                    v.body,
                                    maxLines: 5,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.bodySmall,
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
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}

/// Dialog allowing quick assignment of an item to multiple Instagram-style collections.
Future<void> showAssignCollectionsSheet(BuildContext context, VaultItem item) async {
  final library = context.read<LibraryRepository>();
  final selected = item.collectionIds.toSet();

  await showModalBottomSheet<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        final collections = library.collections;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'ذخیره در کالکشن‌ها',
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 12),
              if (collections.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text('ابتدا از تب کالکشن‌ها یک کالکشن جدید بسازید.'),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: ListView(
                    shrinkWrap: true,
                    children: collections.map((col) {
                      final isMember = selected.contains(col.id);
                      return CheckboxListTile(
                        value: isMember,
                        title: Text(col.name),
                        subtitle: Text('${col.itemCount} آیتم'),
                        onChanged: (checked) {
                          setState(() {
                            if (checked == true) {
                              selected.add(col.id);
                            } else {
                              selected.remove(col.id);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () async {
                  await library.setItemCollections(item.id, selected.toList());
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                child: const Text('اعمال تغییرات'),
              ),
            ],
          ),
        );
      },
    ),
  );
}

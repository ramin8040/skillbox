import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:skillbox/data/repositories/library_repository.dart';
import 'package:skillbox/domain/models/item_models.dart';
import 'package:skillbox/ui/features/explore/widgets/explore_card.dart';
import 'package:skillbox/ui/features/item_detail/prompt_detail_screen.dart';
import 'package:skillbox/ui/features/item_detail/skill_detail_screen.dart';

enum CollectionDetailMode { collection, tag, pinned }

/// Displays a masonry grid filtered by a specific Collection, Tag, or Pinned state.
class CollectionDetailScreen extends StatelessWidget {
  const CollectionDetailScreen._({
    required this.mode,
    required this.title,
    this.collectionId,
    this.tag,
  });

  factory CollectionDetailScreen.collection(CollectionModel col) =>
      CollectionDetailScreen._(
        mode: CollectionDetailMode.collection,
        title: col.name,
        collectionId: col.id,
      );

  factory CollectionDetailScreen.tag(String tag) => CollectionDetailScreen._(
        mode: CollectionDetailMode.tag,
        title: '#$tag',
        tag: tag,
      );

  const CollectionDetailScreen.pinned({super.key})
      : mode = CollectionDetailMode.pinned,
        title = 'پین‌شده‌ها',
        collectionId = null,
        tag = null;

  final CollectionDetailMode mode;
  final String title;
  final String? collectionId;
  final String? tag;

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryRepository>();
    final items = switch (mode) {
      CollectionDetailMode.collection => library.items
          .where((e) => e.collectionIds.contains(collectionId))
          .toList(),
      CollectionDetailMode.tag =>
        library.items.where((e) => e.tags.contains(tag)).toList(),
      CollectionDetailMode.pinned => library.items.where((e) => e.isPinned).toList(),
    };

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: items.isEmpty
          ? Center(
              child: Text(
                'هنوز آیتمی در این بخش قرار ندارد.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                final cols = constraints.maxWidth >= 900
                    ? 4
                    : (constraints.maxWidth >= 600 ? 3 : 2);
                return MasonryGridView.count(
                  padding: const EdgeInsets.all(16),
                  crossAxisCount: cols,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  itemCount: items.length,
                  itemBuilder: (ctx, i) {
                    final item = items[i];
                    return ExploreCard(
                      item: item,
                      index: i,
                      onTogglePin: () => library.togglePin(item.id),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => item.type == ItemType.skill
                                ? SkillDetailScreen(itemId: item.id)
                                : PromptDetailScreen(itemId: item.id),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
    );
  }
}

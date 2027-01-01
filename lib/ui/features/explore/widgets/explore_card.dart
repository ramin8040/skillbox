import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:skillbox/domain/models/item_models.dart';
import 'package:skillbox/ui/core/widgets/bidi_text.dart';
import 'package:skillbox/ui/core/widgets/cover_art.dart';
import 'package:skillbox/ui/core/widgets/platform_badge.dart';

/// Pinterest/Instagram Explore-inspired card with hybrid cover art, type badge,
/// snippet preview, platform tags, and quick pin/copy actions.
class ExploreCard extends StatelessWidget {
  const ExploreCard({
    super.key,
    required this.item,
    required this.index,
    required this.onTap,
    required this.onTogglePin,
  });

  final VaultItem item;
  final int index;
  final VoidCallback onTap;
  final VoidCallback onTogglePin;

  double get _coverHeight {
    if (item.hasCustomCover) {
      return (index % 3 == 0) ? 168 : 136;
    }
    // Slight varied visual rhythm for an authentic Pinterest/Explore masonry look
    return switch (index % 4) {
      0 => 116,
      1 => 92,
      2 => 104,
      _ => 86,
    };
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                CoverArt(
                  item: item,
                  height: _coverHeight,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: ItemTypeBadge(type: item.type, onImage: true),
                ),
                Positioned(
                  top: 4,
                  left: 4,
                  child: Material(
                    color: Colors.black.withValues(alpha: 0.36),
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onTogglePin,
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Icon(
                          item.isPinned
                              ? Icons.push_pin_rounded
                              : Icons.push_pin_outlined,
                          size: 16,
                          color: item.isPinned ? const Color(0xFFFBBF24) : Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
                if (item.type == ItemType.skill && item.attachments.isNotEmpty)
                  Positioned(
                    bottom: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.attach_file_rounded, size: 11, color: Colors.white),
                          const SizedBox(width: 2),
                          Text(
                            '${item.attachments.length}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'JetBrainsMono',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BidiText(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                  if (item.description.trim().isNotEmpty) ...[
                    const SizedBox(height: 5),
                    BidiText(
                      item.description,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                  ],
                  if (item.platforms.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: item.platforms
                          .take(2)
                          .map((p) => PlatformBadge(platform: p, compact: true))
                          .toList(),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: item.tags.isNotEmpty
                            ? Text(
                                '#${item.tags.first}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.labelSmall?.copyWith(
                                  color: scheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                      InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: item.body));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                item.type == ItemType.skill
                                    ? 'متن SKILL.md کپی شد'
                                    : 'پرامپت کپی شد',
                              ),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            Icons.copy_rounded,
                            size: 16,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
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

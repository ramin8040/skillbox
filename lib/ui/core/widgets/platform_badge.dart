import 'package:material_ui/material_ui.dart';

import 'package:skillbox/domain/models/item_models.dart';
import 'package:skillbox/ui/core/constants.dart';

/// Compact glass/solid badge distinguishing Prompt vs Skill items.
class ItemTypeBadge extends StatelessWidget {
  const ItemTypeBadge({
    super.key,
    required this.type,
    this.onImage = false,
  });

  final ItemType type;
  final bool onImage;

  @override
  Widget build(BuildContext context) {
    final isSkill = type == ItemType.skill;
    final bg = onImage
        ? Colors.black.withValues(alpha: 0.48)
        : (isSkill
            ? const Color(0xFF4F46E5).withValues(alpha: 0.14)
            : const Color(0xFF0D9488).withValues(alpha: 0.14));
    final fg = onImage
        ? Colors.white
        : (isSkill ? const Color(0xFF4F46E5) : const Color(0xFF0D9488));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isSkill ? Icons.extension_rounded : Icons.auto_awesome_rounded,
            size: 12,
            color: fg,
          ),
          const SizedBox(width: 4),
          Text(
            type.labelFa,
            style: TextStyle(
              color: fg,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              fontFamily: 'Vazirmatn',
            ),
          ),
        ],
      ),
    );
  }
}

/// Colored compact badge for target AI platforms (ChatGPT, Gemini, Claude, etc.).
class PlatformBadge extends StatelessWidget {
  const PlatformBadge({
    super.key,
    required this.platform,
    this.compact = false,
  });

  final String platform;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = AppConstants.platformColor(platform);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Text(
          platform,
          style: TextStyle(
            color: color,
            fontSize: compact ? 10 : 11.5,
            fontWeight: FontWeight.w600,
            fontFamily: 'Vazirmatn',
          ),
        ),
      ),
    );
  }
}

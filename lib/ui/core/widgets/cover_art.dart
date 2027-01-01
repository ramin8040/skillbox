import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'package:skillbox/domain/models/item_models.dart';
import 'package:skillbox/ui/core/constants.dart';

/// Renders either a custom cover image (local file / remote URL) or a polished
/// auto-generated gradient artwork featuring type icon and subtle geometric circles.
class CoverArt extends StatelessWidget {
  const CoverArt({
    super.key,
    required this.item,
    required this.height,
    this.borderRadius = BorderRadius.zero,
    this.showSnippetOverlay = true,
  });

  final VaultItem item;
  final double height;
  final BorderRadius borderRadius;
  final bool showSnippetOverlay;

  @override
  Widget build(BuildContext context) {
    Widget child;
    final coverPath = item.coverPath;
    final coverUrl = item.coverUrl;

    if (coverPath != null && coverPath.isNotEmpty && File(coverPath).existsSync()) {
      child = Image.file(
        File(coverPath),
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _buildGradientArt(),
      );
    } else if (coverUrl != null && coverUrl.trim().isNotEmpty) {
      child = Image.network(
        coverUrl.trim(),
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _buildGradientArt(),
        loadingBuilder: (context, img, progress) {
          if (progress == null) return img;
          return _buildGradientArt();
        },
      );
    } else {
      child = _buildGradientArt();
    }

    return ClipRRect(
      borderRadius: borderRadius,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: child,
      ),
    );
  }

  Widget _buildGradientArt() {
    final colors = AppConstants.gradientAt(item.gradientIndex);
    final isSkill = item.type == ItemType.skill;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -28,
            left: -24,
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.12),
              ),
            ),
          ),
          Positioned(
            bottom: -34,
            right: -18,
            child: Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.black.withValues(alpha: 0.14),
              ),
            ),
          ),
          if (showSnippetOverlay)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 38, 12, 12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      isSkill ? Icons.extension_rounded : Icons.auto_awesome_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ],
              ),
            )
          else
            Center(
              child: Icon(
                isSkill ? Icons.extension_rounded : Icons.auto_awesome_rounded,
                color: Colors.white.withValues(alpha: 0.9),
                size: 36,
              ),
            ),
        ],
      ),
    );
  }
}

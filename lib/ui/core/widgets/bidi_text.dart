import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:skillbox/domain/utils/bidi_utils.dart';

/// Displays Persian/English text with automatic LTR/RTL direction detection.
class BidiText extends StatelessWidget {
  const BidiText(
    this.text, {
    super.key,
    this.style,
    this.maxLines,
    this.overflow,
    this.selectable = false,
  });

  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    final direction = BidiUtils.detectDirection(text);
    final align = direction == TextDirection.ltr ? TextAlign.left : TextAlign.right;

    if (selectable) {
      return Directionality(
        textDirection: direction,
        child: SelectableText(
          text,
          style: style,
          textAlign: align,
          maxLines: maxLines,
        ),
      );
    }

    return Directionality(
      textDirection: direction,
      child: Text(
        text,
        style: style,
        textAlign: align,
        maxLines: maxLines,
        overflow: overflow,
      ),
    );
  }
}

/// Renders monospace LTR code / YAML / raw prompt content with a quick-copy header.
class CodeBlockBox extends StatelessWidget {
  const CodeBlockBox({
    super.key,
    required this.content,
    this.title,
    this.forceLtr = true,
  });

  final String content;
  final String? title;
  final bool forceLtr;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dir = forceLtr ? TextDirection.ltr : BidiUtils.detectDirection(content);

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh.withValues(alpha: 0.6),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        title!,
                        textAlign: TextAlign.left,
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              fontFamily: 'JetBrainsMono',
                              fontWeight: FontWeight.w500,
                              color: scheme.onSurfaceVariant,
                            ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'کپی',
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: content));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('محتوا کپی شد')),
                      );
                    },
                  ),
                ],
              ),
            ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(14),
            child: Directionality(
              textDirection: dir,
              child: SelectableText(
                content,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontFamily: dir == TextDirection.ltr ? 'JetBrainsMono' : 'Vazirmatn',
                      height: 1.6,
                      color: scheme.onSurface,
                    ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

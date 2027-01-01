import 'package:flutter/services.dart';
import 'package:skillbox/domain/models/item_models.dart';

/// Synchronizes pinned prompts and lock state with the Android Home Screen Widget.
class WidgetService {
  static const _channel = MethodChannel('com.skillbox.app/widget');

  void Function(String promptId)? _onWidgetPromptRequested;

  void listen(void Function(String promptId) onPromptRequested) {
    _onWidgetPromptRequested = onPromptRequested;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onWidgetPromptRequested') {
        final id = call.arguments?.toString();
        if (id != null && id.isNotEmpty) {
          _onWidgetPromptRequested?.call(id);
        }
      }
    });
  }

  Future<void> updatePinnedPrompts({
    required List<VaultItem> pinnedPrompts,
    required bool lockEnabled,
  }) async {
    try {
      final payload = pinnedPrompts
          .where((e) => e.type == ItemType.prompt)
          .take(4)
          .map((item) => {
                'id': item.id,
                'title': item.title,
                'platform': item.platforms.isNotEmpty ? item.platforms.first : '',
                'body': lockEnabled ? '' : item.body,
              })
          .toList();
      await _channel.invokeMethod<bool>(
        'updatePinnedPrompts',
        {
          'items': payload,
          'lockEnabled': lockEnabled,
        },
      );
    } catch (_) {
      // Safe no-op in tests or non-Android hosts
    }
  }

  Future<String?> consumePendingPromptId() async {
    try {
      return await _channel.invokeMethod<String>('consumePendingWidgetPromptId');
    } catch (_) {
      return null;
    }
  }

  Future<void> copyToClipboard(String text) async {
    try {
      await _channel.invokeMethod<bool>('copyToClipboard', {'text': text});
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: text));
    }
  }
}

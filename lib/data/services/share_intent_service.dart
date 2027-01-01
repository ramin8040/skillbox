import 'package:flutter/services.dart';
import 'package:skillbox/domain/models/sync_models.dart';

/// Receives text and file payloads shared into SkillBox via Android Share Sheet.
class ShareIntentService {
  static const _channel = MethodChannel('com.skillbox.app/share_intent');

  void Function(SharedPayload payload)? _onPayload;

  void listen(void Function(SharedPayload payload) onPayload) {
    _onPayload = onPayload;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onSharedPayload') {
        final parsed = _parsePayload(call.arguments);
        if (parsed != null) {
          _onPayload?.call(parsed);
        }
      }
    });
  }

  Future<SharedPayload?> getInitialPayload() async {
    try {
      final raw = await _channel.invokeMethod<dynamic>('getInitialSharedPayload');
      return _parsePayload(raw);
    } catch (_) {
      return null;
    }
  }

  SharedPayload? _parsePayload(dynamic raw) {
    if (raw is! Map) return null;
    final text = raw['text'] as String?;
    final subject = raw['subject'] as String?;
    final filesRaw = raw['files'];
    final files = <SharedFile>[];
    if (filesRaw is List) {
      for (final f in filesRaw) {
        if (f is Map && f['path'] != null) {
          files.add(
            SharedFile(
              path: f['path'].toString(),
              name: (f['name'] ?? 'shared_file').toString(),
            ),
          );
        }
      }
    }
    if ((text == null || text.trim().isEmpty) && files.isEmpty) return null;
    return SharedPayload(text: text, subject: subject, files: files);
  }
}

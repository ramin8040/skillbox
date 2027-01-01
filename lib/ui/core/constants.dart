import 'package:material_ui/material_ui.dart';

/// Shared visual presets for AI platforms, auto-generated card gradients, and collection icons.
abstract final class AppConstants {
  static const String appName = 'اسکیل‌باکس';
  static const String appNameEn = 'SkillBox';

  /// Curated target AI tools users can tag on prompts and skills.
  static const List<String> aiPlatforms = [
    'ChatGPT',
    'Gemini',
    'Claude',
    'Cursor',
    'Midjourney',
    'Perplexity',
    'Flux',
    'Copilot',
  ];

  /// Colors for platform badges.
  static Color platformColor(String platform) {
    return switch (platform.toLowerCase()) {
      'chatgpt' || 'openai' => const Color(0xFF10A37F),
      'gemini' => const Color(0xFF3B82F6),
      'claude' => const Color(0xFFD97757),
      'cursor' => const Color(0xFF6366F1),
      'midjourney' => const Color(0xFFEC4899),
      'perplexity' => const Color(0xFF06B6D4),
      'flux' => const Color(0xFF8B5CF6),
      'copilot' => const Color(0xFF0EA5E9),
      _ => const Color(0xFF64748B),
    };
  }

  /// Harmonious gradient pairs for auto-generated Explore cards & Collection covers.
  static const List<List<Color>> cardGradients = [
    [Color(0xFF4F46E5), Color(0xFF7C3AED)], // Indigo -> Violet
    [Color(0xFF0F766E), Color(0xFF06B6D4)], // Teal -> Cyan
    [Color(0xFF1E293B), Color(0xFF4338CA)], // Slate -> Royal Indigo
    [Color(0xFFB45309), Color(0xFFEA580C)], // Amber -> Sunset Orange
    [Color(0xFFBE185D), Color(0xFF7E22CE)], // Rose -> Purple
    [Color(0xFF0369A1), Color(0xFF14B8A6)], // Sky -> Mint
    [Color(0xFF312E81), Color(0xFFEC4899)], // Midnight -> Pink
    [Color(0xFF166534), Color(0xFF0D9488)], // Emerald -> Teal
  ];

  static List<Color> gradientAt(int index) =>
      cardGradients[index.abs() % cardGradients.length];

  static const Map<String, IconData> collectionIcons = {
    'folder': Icons.folder_rounded,
    'edit': Icons.edit_note_rounded,
    'code': Icons.code_rounded,
    'palette': Icons.palette_rounded,
    'sparkles': Icons.auto_awesome_rounded,
    'rocket': Icons.rocket_launch_rounded,
    'book': Icons.menu_book_rounded,
    'work': Icons.work_rounded,
  };

  static IconData iconForName(String name) =>
      collectionIcons[name] ?? Icons.folder_rounded;
}

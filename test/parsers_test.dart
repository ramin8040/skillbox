import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:skillbox/domain/models/prompt_variable.dart';
import 'package:skillbox/domain/models/skill_frontmatter.dart';
import 'package:skillbox/domain/utils/bidi_utils.dart';
import 'package:skillbox/domain/utils/slug_utils.dart';
import 'package:skillbox/domain/utils/variable_parser.dart';

void main() {
  group('VariableParser', () {
    test('extracts simple, default, multiline, and choice variables', () {
      const tpl = '''
موضوع: {{topic:بازاریابی}}
جزئیات: {{details::multiline:متن نمونه}}
لحن: {{tone|رسمی,دوستانه,فنی}}
تکرار: {{topic}}
ساده: {{audience}}
''';
      final vars = VariableParser.extractVariables(tpl);
      expect(vars.map((v) => v.name).toList(), [
        'topic',
        'details',
        'tone',
        'audience',
      ]);
      expect(vars[0].defaultValue, 'بازاریابی');
      expect(vars[1].type, VariableInputType.multiline);
      expect(vars[1].defaultValue, 'متن نمونه');
      expect(vars[2].type, VariableInputType.choice);
      expect(vars[2].options, ['رسمی', 'دوستانه', 'فنی']);
      expect(vars[2].defaultValue, 'رسمی');
      expect(vars[3].type, VariableInputType.text);
    });

    test('interpolates user values and falls back to defaults', () {
      const tpl = 'سلام {{name:دوست من}}، لحن {{tone|رسمی,صمیمی}} درباره {{topic}}.';
      final out = VariableParser.interpolate(
        tpl,
        {'topic': 'فلاتر'},
      );
      expect(out, 'سلام دوست من، لحن رسمی درباره فلاتر.');

      final out2 = VariableParser.interpolate(
        tpl,
        {'name': 'علی', 'tone': 'صمیمی', 'topic': 'دارت'},
      );
      expect(out2, 'سلام علی، لحن صمیمی درباره دارت.');
    });
  });

  group('ParsedSkillDocument', () {
    test('parses YAML frontmatter and body cleanly', () {
      const raw = '''---
name: flutter-reviewer
description: Reviews Flutter PRs
version: 1.2.0
triggers:
  - review code
  - check pr
---

# Instructions
Check architecture carefully.
''';
      final parsed = ParsedSkillDocument.parse(raw);
      expect(parsed.name, 'flutter-reviewer');
      expect(parsed.description, 'Reviews Flutter PRs');
      expect(parsed.frontmatter['version'], '1.2.0');
      expect(parsed.frontmatter['triggers'], ['review code', 'check pr']);
      expect(parsed.body, contains('# Instructions'));
    });

    test('round-trips serialized SKILL.md', () {
      final md = ParsedSkillDocument.serialize(
        name: 'my-skill',
        description: 'Handles tasks: fast #1',
        body: '# Body\nUse carefully.',
        extraFrontmatter: const {'version': '1.0.0'},
      );
      final parsed = ParsedSkillDocument.parse(md);
      expect(parsed.name, 'my-skill');
      expect(parsed.description, 'Handles tasks: fast #1');
      expect(parsed.body, '# Body\nUse carefully.');
    });
  });

  group('BidiUtils & SlugUtils', () {
    test('detects RTL vs LTR properly', () {
      expect(
        BidiUtils.detectDirection('این یک پرامپت فارسی برای ChatGPT است'),
        TextDirection.rtl,
      );
      expect(
        BidiUtils.detectDirection('Write a clean Flutter service class in Dart.'),
        TextDirection.ltr,
      );
    });

    test('sanitizes slugs and prevents path traversal', () {
      expect(SlugUtils.toSafeSlug('My Agent Skill!'), 'my-agent-skill');
      expect(
        SlugUtils.toSafeSlug('پرامپت فارسی', fallbackId: '1234567890'),
        'item-12345678',
      );
      expect(
        SlugUtils.sanitizeRelativePath('../../etc/../scripts/run.py'),
        'etc/scripts/run.py',
      );
    });
  });
}

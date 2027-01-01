import 'package:skillbox/domain/models/item_models.dart';

/// Definition of a starter skill attachment before saving to disk.
class StarterAttachmentSpec {
  const StarterAttachmentSpec({
    required this.relativePath,
    required this.content,
  });

  final String relativePath;
  final String content;
}

/// Starter seed definition inserted once on first launch (and removable in Settings).
class StarterPack {
  static List<CollectionModel> buildCollections(DateTime now) => [
        CollectionModel(
          id: 'starter-col-writing',
          name: 'تولید محتوا و کپی‌رایتینگ',
          description: 'پرامپت‌های نوشتاری، کپشن و ایمیل فارسی و انگلیسی',
          gradientIndex: 0,
          iconName: 'edit',
          createdAt: now,
          updatedAt: now,
        ),
        CollectionModel(
          id: 'starter-col-coding',
          name: 'برنامه‌نویسی و ایجنت‌ها',
          description: 'اسکیل‌های استاندارد کدنویسی، بازبینی کد و مستندسازی',
          gradientIndex: 2,
          iconName: 'code',
          createdAt: now,
          updatedAt: now,
        ),
        CollectionModel(
          id: 'starter-col-visual',
          name: 'طراحی و تصویرسازی AI',
          description: 'پرامپت‌های میدجرنی، استایل بصری و سناریوی تصویر',
          gradientIndex: 4,
          iconName: 'palette',
          createdAt: now,
          updatedAt: now,
        ),
      ];

  static List<({VaultItem item, List<StarterAttachmentSpec> attachments})>
      buildItems(DateTime now) => [
            (
              item: VaultItem(
                id: 'starter-prompt-instagram',
                slug: 'instagram-carousel-writer',
                type: ItemType.prompt,
                title: 'نویسنده پست اسلایدی اینستاگرام',
                description:
                    'تبدیل یک ایده ساده به اسلایدهای جذاب با قلاب، بدنه و کال‌تو‌اکشن',
                body: '''به‌عنوان یک استراتژیست محتوای اینستاگرام، یک پست اسلایدی {{slides:7}} اسلایدی درباره موضوع «{{topic:مدیریت زمان با هوش مصنوعی}}» بنویس.

مخاطب هدف: {{audience:برنامه‌نویسان و فریلنسرهای فارسی‌زبان}}
لحن نگارش: {{tone|دوستانه و حرفه‌ای,صمیمی و خودمونی,رسمی و آموزشی,چالشی و کنجکاوکننده}}

ساختار خروجی:
1. اسلاید ۱: یک قلاب کوتاه و ضربه‌دار (حداکثر ۱۰ کلمه)
2. اسلایدهای میانی: در هر اسلاید یک نکته کاربردی + مثال ملموس
3. اسلاید آخر: جمع‌بندی و یک CTA برای ذخیره و اشتراک‌گذاری
4. در پایان یک کپشن کوتاه همراه با ۵ هشتگ مرتبط اضافه کن.''',
                platforms: const ['ChatGPT', 'Gemini', 'Claude'],
                tags: const ['محتوا', 'اینستاگرام', 'کپی‌رایتینگ'],
                collectionIds: const ['starter-col-writing'],
                variables: const [],
                frontmatter: const {},
                gradientIndex: 0,
                isPinned: true,
                isStarter: true,
                createdAt: now.subtract(const Duration(minutes: 10)),
                updatedAt: now.subtract(const Duration(minutes: 10)),
              ),
              attachments: const [],
            ),
            (
              item: VaultItem(
                id: 'starter-skill-flutter-review',
                slug: 'flutter-pr-reviewer',
                type: ItemType.skill,
                title: 'اسکیل بازبینی کد Flutter و Dart',
                description:
                    'اسکیل استاندارد برای بررسی معماری، کارایی و خوانایی Pull Requestهای فلاتر',
                body: '''# Flutter Code Review Skill

When reviewing Flutter or Dart code, systematically check:

## 1. Architecture & State
- Confirm separation between Views, ViewModels (`ChangeNotifier` / state), and Repositories.
- Flag business logic, HTTP calls, or SQL directly inside `build()`.

## 2. Performance & Layout
- Check unnecessary rebuilds and missing `const` constructors.
- Watch for unbounded `ListView`/`Column` overflows inside scrollable parents.
- Ensure `dispose()` is called on controllers and focus nodes.

## 3. Accessibility & RTL
- Verify Persian/RTL directional safety (`EdgeInsetsDirectional`, `AlignmentDirectional`).
- Ensure interactive targets are at least `48x48` dp with semantic labels.

## Output Format
Group findings into:
1. **Critical** (bugs, crashes, leaks)
2. **Improvements** (architecture, readability)
3. **Nits** (style, naming)

See `references/checklist.md` and `scripts/quick_audit.sh` for automated checks.''',
                platforms: const ['Claude', 'Cursor', 'Gemini'],
                tags: const ['flutter', 'code-review', 'skill'],
                collectionIds: const ['starter-col-coding'],
                variables: const [],
                frontmatter: const {
                  'name': 'flutter-pr-reviewer',
                  'description':
                      'Reviews Flutter/Dart code for architecture, performance, leaks, and RTL/accessibility.',
                  'version': '1.0.0',
                  'triggers': ['review flutter', 'PR review', 'بررسی کد فلاتر'],
                },
                gradientIndex: 2,
                isPinned: false,
                isStarter: true,
                createdAt: now.subtract(const Duration(minutes: 25)),
                updatedAt: now.subtract(const Duration(minutes: 25)),
              ),
              attachments: const [
                StarterAttachmentSpec(
                  relativePath: 'references/checklist.md',
                  content: '''# Flutter Review Checklist

- [ ] No hardcoded `EdgeInsets.only(left/right)` for RTL layouts
- [ ] All `TextEditingController` and `StreamSubscription` disposed
- [ ] Async calls guard `mounted` before calling `setState` or `Navigator`
- [ ] Error states shown clearly to user instead of silent catches
''',
                ),
                StarterAttachmentSpec(
                  relativePath: 'scripts/quick_audit.sh',
                  content: '''#!/usr/bin/env bash
set -euo pipefail
flutter analyze
flutter test
echo "Quick audit passed!"
''',
                ),
              ],
            ),
            (
              item: VaultItem(
                id: 'starter-prompt-midjourney',
                slug: 'editorial-product-photo',
                type: ItemType.prompt,
                title: 'عکاسی تبلیغاتی مینیمال (Midjourney)',
                description:
                    'پرامپت آماده برای ساخت تصویر محصول با نورپردازی استودیویی مدرن',
                body: '''Studio editorial product photography of {{subject:matte black wireless headphones}}, resting on a sculpted {{surface:warm travertine stone pedestal}}, soft directional golden hour window light casting crisp organic shadows, minimalist composition, ultra-clean {{mood|Luxury Dark,Warm Minimal,Futuristic Neon,Pastel Daylight}} aesthetic, shot on Hasselblad 80mm f/2.8, shallow depth of field, subtle film grain, hyper-realistic textures --ar {{ratio|4:5,1:1,16:9,9:16}} --v 6.1 --style raw''',
                platforms: const ['Midjourney', 'Gemini'],
                tags: const ['midjourney', 'تصویرسازی', 'محصول'],
                collectionIds: const ['starter-col-visual'],
                variables: const [],
                frontmatter: const {},
                gradientIndex: 4,
                isPinned: true,
                isStarter: true,
                createdAt: now.subtract(const Duration(minutes: 40)),
                updatedAt: now.subtract(const Duration(minutes: 40)),
              ),
              attachments: const [],
            ),
            (
              item: VaultItem(
                id: 'starter-prompt-summary',
                slug: 'smart-text-summarizer',
                type: ItemType.prompt,
                title: 'خلاصه‌ساز و استخراج اکشن‌پلن',
                description:
                    'تبدیل مقالات طولانی یا یادداشت جلسات به نکات کلیدی و لیست کارها',
                body: '''متن زیر را با دقت تحلیل کن و خروجی را در ۳ بخش ارائه بده:
۱. **خلاصه اجرایی** (حداکثر ۴ خط)
۲. **نکات کلیدی** (بولت‌های کوتاه و بدون حاشیه)
۳. **اقدامات بعدی (Action Items)** در قالب جدول شامل کار، اولویت و خروجی مورد انتظار

سطح جزئیات: {{depth|خیلی خلاصه,استاندارد,تحلیلی و عمیق}}

متن ورودی:
{{notes::multiline:متن یا یادداشت جلسه را اینجا قرار دهید...}}''',
                platforms: const ['ChatGPT', 'Claude', 'Gemini'],
                tags: const ['بهره‌وری', 'خلاصه‌سازی', 'جلسات'],
                collectionIds: const ['starter-col-writing'],
                variables: const [],
                frontmatter: const {},
                gradientIndex: 1,
                isPinned: true,
                isStarter: true,
                createdAt: now.subtract(const Duration(hours: 1)),
                updatedAt: now.subtract(const Duration(hours: 1)),
              ),
              attachments: const [],
            ),
            (
              item: VaultItem(
                id: 'starter-skill-persian-editor',
                slug: 'persian-ux-microcopy',
                type: ItemType.skill,
                title: 'اسکیل ویراستاری و UX Writing فارسی',
                description:
                    'تنظیم نیم‌فاصله‌ها، لحن طبیعی، پیام‌های خطا و متن دکمه‌های اپلیکیشن فارسی',
                body: '''# Persian UX Microcopy Skill

Use this skill whenever writing or refining Persian UI text, onboarding screens, empty states, or error messages.

## Core Principles
1. **نیم‌فاصله استاندارد (ZWNJ):** Always apply proper zero-width non-joiner (`می‌شود`, `پرامپت‌ها`, `کپی‌شده`).
2. **کوتاه و شفاف:** Button labels should use 1-2 clear verbs (`ذخیره`, `افزودن اسکیل`, `همگام‌سازی`).
3. **لحن انسانی در خطاها:** Explain *what happened* and *what the user can do next* without blaming the user.
4. **متن‌های ترکیبی:** Keep English product names, code tokens, and filenames wrapped cleanly in LTR spans.

## Workflow
- Audit the copy against `references/glossary.md`.
- Output a Before/After table with a concise reason for each change.''',
                platforms: const ['Claude', 'ChatGPT', 'Gemini'],
                tags: const ['persian', 'ux-writing', 'ویراستاری'],
                collectionIds: const ['starter-col-writing', 'starter-col-coding'],
                variables: const [],
                frontmatter: const {
                  'name': 'persian-ux-microcopy',
                  'description':
                      'Polishes Persian UI strings with correct ZWNJ, concise button verbs, and friendly error copy.',
                  'language': 'fa',
                },
                gradientIndex: 5,
                isPinned: false,
                isStarter: true,
                createdAt: now.subtract(const Duration(hours: 2)),
                updatedAt: now.subtract(const Duration(hours: 2)),
              ),
              attachments: const [
                StarterAttachmentSpec(
                  relativePath: 'references/glossary.md',
                  content: '''# واژه‌نامه پیشنهادی UX فارسی

| انگلیسی | ترجیح فارسی |
|---|---|
| Save | ذخیره |
| Cancel | انصراف |
| Import | ورود / ایمپورت |
| Export | خروجی / اکسپورت |
| Pinned | پین‌شده |
| Collection | کالکشن |
''',
                ),
              ],
            ),
            (
              item: VaultItem(
                id: 'starter-prompt-bug-hunter',
                slug: 'root-cause-debugger',
                type: ItemType.prompt,
                title: 'تحلیلگر ریشه‌ای خطا و استک‌تریس',
                description:
                    'پیدا کردن علت اصلی باگ بدون حدس و گمان و ارائه حداقل تغییر لازم',
                body: '''You are a senior debugging engineer. Analyze the following error in {{stack:Flutter / Dart}}:

Error / Stack trace:
```
{{error::multiline:Paste the error log or stack trace here}}
```

Context / What I tried:
{{context:Occurs on Android release build}}

Please respond in Persian (with code blocks in English):
1. **Root cause** (why this happens)
2. **Exact minimal fix** (code diff)
3. **Verification step** (how to prove the bug is fixed)
4. **Preventive rule** (one check to avoid it next time)''',
                platforms: const ['Claude', 'Cursor', 'ChatGPT'],
                tags: const ['debugging', 'کدنویسی', 'خطایابی'],
                collectionIds: const ['starter-col-coding'],
                variables: const [],
                frontmatter: const {},
                gradientIndex: 3,
                isPinned: false,
                isStarter: true,
                createdAt: now.subtract(const Duration(hours: 3)),
                updatedAt: now.subtract(const Duration(hours: 3)),
              ),
              attachments: const [],
            ),
            (
              item: VaultItem(
                id: 'starter-skill-commit-writer',
                slug: 'conventional-commits',
                type: ItemType.skill,
                title: 'اسکیل ساخت Commit و Changelog',
                description:
                    'تولید پیام کامیت استاندارد Conventional Commits از روی diff کدها',
                body: '''# Conventional Commits Skill

Generate crisp, meaningful git commit messages and release notes from a staged diff.

## Rules
- Format: `<type>(<scope>): <imperative summary>`
- Allowed types: `feat`, `fix`, `refactor`, `perf`, `docs`, `test`, `chore`
- Keep subject line under 72 characters.
- Add a short body explaining **why**, not just repeating the diff.
- Flag breaking changes with `BREAKING CHANGE:`.

Use `scripts/format_check.py` to validate commit titles automatically.''',
                platforms: const ['Cursor', 'Claude'],
                tags: const ['git', 'skill', 'automation'],
                collectionIds: const ['starter-col-coding'],
                variables: const [],
                frontmatter: const {
                  'name': 'conventional-commits',
                  'description':
                      'Writes standardized Conventional Commit messages and changelogs from git diffs.',
                },
                gradientIndex: 6,
                isPinned: false,
                isStarter: true,
                createdAt: now.subtract(const Duration(hours: 5)),
                updatedAt: now.subtract(const Duration(hours: 5)),
              ),
              attachments: const [
                StarterAttachmentSpec(
                  relativePath: 'scripts/format_check.py',
                  content: '''import re
import sys

PATTERN = re.compile(r"^(feat|fix|refactor|perf|docs|test|chore)(\\([a-z0-9_-]+\\))?!?: .{1,72}\$")

def check(msg: str) -> bool:
    first_line = msg.strip().splitlines()[0]
    return bool(PATTERN.match(first_line))

if __name__ == "__main__":
    text = sys.stdin.read()
    sys.exit(0 if check(text) else 1)
''',
                ),
              ],
            ),
            (
              item: VaultItem(
                id: 'starter-prompt-email',
                slug: 'professional-email-polisher',
                type: ItemType.prompt,
                title: 'بازنویسی ایمیل حرفه‌ای و متقاعدکننده',
                description:
                    'تبدیل متن خام به یک ایمیل شفاف، محترمانه و آماده ارسال',
                body: '''متن زیر را به یک ایمیل {{lang|فارسی حرفه‌ای,انگلیسی تجاری (Business English),دوزبانه فارسی و انگلیسی}} تبدیل کن.

هدف ایمیل: {{goal:پیگیری وضعیت پروژه و تعیین جلسه هماهنگی}}
لحن: {{tone|محترمانه و رسمی,دوستانه و کاری,قاطع و شفاف}}

متن خام من:
{{draft::multiline:متن کوتاه یا نکاتی که می‌خواهید در ایمیل باشد...}}

خروجی شامل:
- ۳ پیشنهاد موضوع (Subject)
- متن نهایی ایمیل
- یک نسخه کوتاه‌تر مناسب پیام رسان (تلگرام/واتساپ/اسلک)''',
                platforms: const ['ChatGPT', 'Gemini', 'Claude'],
                tags: const ['ایمیل', 'مکاتبات', 'بهره‌وری'],
                collectionIds: const ['starter-col-writing'],
                variables: const [],
                frontmatter: const {},
                gradientIndex: 7,
                isPinned: false,
                isStarter: true,
                createdAt: now.subtract(const Duration(hours: 8)),
                updatedAt: now.subtract(const Duration(hours: 8)),
              ),
              attachments: const [],
            ),
          ];
}

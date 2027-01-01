import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:skillbox/domain/models/item_models.dart';
import 'package:skillbox/ui/core/theme.dart';
import 'package:skillbox/ui/features/explore/widgets/explore_card.dart';

void main() {
  testWidgets('ExploreCard renders Persian title, badge, and toggles pin',
      (WidgetTester tester) async {
    var pinnedToggled = false;
    final now = DateTime(2026, 12, 31);
    final item = VaultItem(
      id: 'test-1',
      slug: 'test-prompt',
      type: ItemType.prompt,
      title: 'نویسنده پست اینستاگرام',
      description: 'تولید اسلاید و کپشن حرفه‌ای',
      body: 'متن نمونه با {{topic}}',
      platforms: const ['ChatGPT', 'Gemini'],
      tags: const ['محتوا'],
      collectionIds: const [],
      variables: const [],
      frontmatter: const {},
      createdAt: now,
      updatedAt: now,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: SizedBox(
              width: 220,
              child: ExploreCard(
                item: item,
                index: 0,
                onTap: () {},
                onTogglePin: () => pinnedToggled = true,
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('نویسنده پست اینستاگرام'), findsOneWidget);
    expect(find.text('پرامپت'), findsOneWidget);
    expect(find.text('ChatGPT'), findsOneWidget);
    expect(find.text('#محتوا'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.push_pin_outlined));
    await tester.pump();
    expect(pinnedToggled, isTrue);
  });
}

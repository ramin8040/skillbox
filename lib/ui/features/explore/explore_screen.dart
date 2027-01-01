import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:skillbox/domain/models/item_models.dart';
import 'package:skillbox/ui/core/constants.dart';
import 'package:skillbox/ui/features/explore/explore_view_model.dart';
import 'package:skillbox/ui/features/explore/widgets/explore_card.dart';
import 'package:skillbox/ui/features/item_detail/prompt_detail_screen.dart';
import 'package:skillbox/ui/features/item_detail/skill_detail_screen.dart';

/// Main Pinterest/Instagram Explore-inspired discovery screen.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key, required this.onOpenImport});

  final VoidCallback onOpenImport;

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openItem(BuildContext context, VaultItem item) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => item.type == ItemType.skill
            ? SkillDetailScreen(itemId: item.id)
            : PromptDetailScreen(itemId: item.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ExploreViewModel>();
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final items = vm.filteredItems;
    final platforms = vm.availablePlatforms;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final crossAxisCount = constraints.maxWidth >= 900
                ? 4
                : (constraints.maxWidth >= 600 ? 3 : 2);

            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: AppConstants.gradientAt(0),
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.auto_awesome_mosaic_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppConstants.appName,
                                style: textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                'اکسپلور پرامپت‌ها و اسکیل‌های AI',
                                style: textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        PopupMenuButton<ExploreSortMode>(
                          tooltip: 'مرتب‌سازی',
                          initialValue: vm.sortMode,
                          icon: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainerLowest,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: scheme.outlineVariant),
                            ),
                            child: const Icon(Icons.sort_rounded, size: 20),
                          ),
                          onSelected: vm.setSortMode,
                          itemBuilder: (ctx) => ExploreSortMode.values
                              .map(
                                (mode) => PopupMenuItem<ExploreSortMode>(
                                  value: mode,
                                  child: Row(
                                    children: [
                                      if (mode == vm.sortMode)
                                        Icon(Icons.check_rounded,
                                            size: 18, color: scheme.primary)
                                      else
                                        const SizedBox(width: 18),
                                      const SizedBox(width: 8),
                                      Text(mode.labelFa),
                                    ],
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                ),

                // Search bar
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                  sliver: SliverToBoxAdapter(
                    child: TextField(
                      controller: _searchController,
                      onChanged: vm.setSearchQuery,
                      decoration: InputDecoration(
                        hintText: 'جستجو در عنوان، متن، متغیرها، تگ و فایل‌ها...',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: vm.searchQuery.isNotEmpty
                            ? IconButton(
                                tooltip: 'پاک کردن',
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () {
                                  _searchController.clear();
                                  vm.setSearchQuery('');
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: scheme.surfaceContainerLowest,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide(color: scheme.outlineVariant),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide(color: scheme.outlineVariant),
                        ),
                      ),
                    ),
                  ),
                ),

                // Primary type filter chips
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 44,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        for (final f in ExploreFilter.values)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(end: 8),
                            child: ChoiceChip(
                              label: Text(f.labelFa),
                              selected: vm.filter == f,
                              showCheckmark: false,
                              onSelected: (_) => vm.setFilter(f),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                // Platform filter chips
                if (platforms.isNotEmpty)
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 40,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                        children: [
                          for (final platform in platforms)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: 6),
                              child: FilterChip(
                                label: Directionality(
                                  textDirection: TextDirection.ltr,
                                  child: Text(platform),
                                ),
                                selected: vm.selectedPlatform == platform,
                                visualDensity: VisualDensity.compact,
                                onSelected: (_) => vm.togglePlatform(platform),
                              ),
                            ),
                          if (vm.selectedTag != null)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: 6),
                              child: InputChip(
                                label: Text('#${vm.selectedTag}'),
                                onDeleted: () => vm.toggleTag(vm.selectedTag!),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),

                const SliverToBoxAdapter(child: SizedBox(height: 12)),

                // Content grid or empty state
                if (items.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.explore_off_rounded,
                              size: 56,
                              color: scheme.outline,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'موردی پیدا نشد',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'فیلترها را پاک کنید یا یک پرامپت/اسکیل جدید اضافه کنید.',
                              textAlign: TextAlign.center,
                              style: textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 10,
                              children: [
                                if (vm.searchQuery.isNotEmpty ||
                                    vm.filter != ExploreFilter.all ||
                                    vm.selectedPlatform != null ||
                                    vm.selectedTag != null)
                                  OutlinedButton(
                                    onPressed: () {
                                      _searchController.clear();
                                      vm.clearFilters();
                                    },
                                    child: const Text('حذف فیلترها'),
                                  ),
                                FilledButton.icon(
                                  onPressed: widget.onOpenImport,
                                  icon: const Icon(Icons.add_rounded),
                                  label: const Text('افزودن آیتم'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                    sliver: SliverMasonryGrid.count(
                      crossAxisCount: crossAxisCount,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childCount: items.length,
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return ExploreCard(
                          item: item,
                          index: index,
                          onTap: () => _openItem(context, item),
                          onTogglePin: () => vm.togglePin(item.id),
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

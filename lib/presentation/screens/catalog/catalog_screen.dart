import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:seaward/core/constants/app_constants.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_spacing.dart';
import 'package:seaward/core/theme/app_text_styles.dart';
import 'package:seaward/presentation/screens/profile/favorites_screen.dart';
import 'package:seaward/presentation/widgets/biota_card.dart';
import 'package:seaward/presentation/widgets/public_report_card.dart';
import 'package:seaward/viewmodels/catalog_viewmodel.dart';

class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key});

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  final _searchController = TextEditingController();
  bool _isGridView = true; // Default 2-column grid sesuai mockup Katalog Biota

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final catalogState = ref.watch(catalogViewModelProvider);
    final userProfile = ref.watch(currentUserProfileProvider);
    final user = userProfile.valueOrNull;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final favIds = user != null
        ? ref.watch(userFavoritesStreamProvider(user.id)).valueOrNull ?? []
        : <String>[];

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: const Text('Katalog Biota Laut Bintan'),
        actions: [
          IconButton(
            icon: Icon(_isGridView ? Icons.view_agenda_outlined : Icons.grid_view_rounded),
            tooltip: _isGridView ? 'Tampilan Daftar' : 'Tampilan Grid',
            onPressed: () => setState(() => _isGridView = !_isGridView),
          ),
          IconButton(
            icon: const Icon(Icons.sync_rounded),
            tooltip: 'Sinkronisasi Data',
            onPressed: () async {
              try {
                await ref.read(biotaRepositoryProvider).seedInitialDataIfEmpty();
                await ref.read(biotaRepositoryProvider).syncKatalog();
                await ref.read(catalogViewModelProvider.notifier).loadBiotaList();
                if (!context.mounted) return;
                ref.invalidate(allBiotaListProvider);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Katalog disinkronkan dari server.')),
                );
              } catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Sinkronisasi katalog gagal: $e'),
                    backgroundColor: AppColors.error,
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar (Sesuai Mockup: #EAF2F8 Soft Blue Pill/12dp)
          Container(
            color: isDark ? AppColors.surfaceDark : AppColors.surface,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  style: AppTextStyles.bodyMedium,
                  decoration: InputDecoration(
                    hintText: 'Cari biota...',
                    filled: true,
                    fillColor: isDark
                        ? AppColors.surfaceVariantDark
                        : const Color(0xFFEAF2F8),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: isDark ? AppColors.secondaryLight : AppColors.primary,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _searchController.clear();
                              ref.read(catalogViewModelProvider.notifier).setSearchQuery('');
                            },
                          )
                        : null,
                  ),
                  onChanged: (val) {
                    ref.read(catalogViewModelProvider.notifier).setSearchQuery(val);
                  },
                ),
                const SizedBox(height: 12),

                // Group Filter Chips (Pill Solid #0B5FA5 sesuai Mockup)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildGroupChip('semua', 'Semua Kategori'),
                      ...AppConstants.biotaGroups.entries.map(
                        (e) => _buildGroupChip(e.key, e.value),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 8),

                // IUCN Status Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildIucnChip('semua', 'Semua Status'),
                      _buildIucnChip('CR', 'CR (Kritis)'),
                      _buildIucnChip('EN', 'EN (Genting)'),
                      _buildIucnChip('VU', 'VU (Rentan)'),
                      _buildIucnChip('NT', 'NT (Hampir Terancam)'),
                      _buildIucnChip('LC', 'LC (Risiko Rendah)'),
                      _buildIucnChip('DD', 'DD (Kurang Data)'),
                      _buildIucnChip('NE', 'NE (Belum Dievaluasi)'),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Biota Grid / List
          Expanded(
            child: catalogState.isLoading
                ? const Center(child: CircularProgressIndicator())
                : catalogState.biotaList.isEmpty
                    ? EmptyStateWidget(
                        icon: Icons.search_off_rounded,
                        title: 'Biota Tidak Ditemukan',
                        description:
                            'Tidak ada spesies biota laut yang cocok dengan kriteria pencarian Anda.',
                        actionLabel: 'Reset Filter',
                        onAction: () {
                          _searchController.clear();
                          ref.read(catalogViewModelProvider.notifier).resetFilters();
                        },
                      )
                    : _isGridView
                        ? GridView.builder(
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: AppSpacing.tabScrollPadding(
                              context,
                              top: 14,
                            ),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: 0.84,
                            ),
                            itemCount: catalogState.biotaList.length,
                            itemBuilder: (context, index) {
                              final biota = catalogState.biotaList[index];
                              return BiotaGridTile(
                                biota: biota,
                                onTap: () => context.push('/catalog/${biota.id}'),
                              );
                            },
                          )
                        : ListView.builder(
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: AppSpacing.tabScrollPadding(
                              context,
                              horizontal: 0,
                              top: 8,
                            ),
                            itemCount: catalogState.biotaList.length,
                            itemBuilder: (context, index) {
                              final biota = catalogState.biotaList[index];
                              final isFav = favIds.contains(biota.id);
                              return BiotaCard(
                                biota: biota,
                                isFavorite: isFav,
                                onTap: () => context.push('/catalog/${biota.id}'),
                                onFavoriteTap: user != null
                                    ? () {
                                        ref
                                            .read(catalogViewModelProvider.notifier)
                                            .toggleFavorite(user.id, biota.id);
                                      }
                                    : null,
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupChip(String key, String label) {
    final catalogState = ref.watch(catalogViewModelProvider);
    final isSelected = catalogState.filter.selectedGroup == key;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bgColor = isSelected
        ? AppColors.primary
        : (isDark ? AppColors.surfaceVariantDark : const Color(0xFFEAF2F8));
    final textColor = isSelected
        ? Colors.white
        : (isDark ? AppColors.onSurfaceDark : AppColors.onSurface);

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () {
          ref.read(catalogViewModelProvider.notifier).setSelectedGroup(key);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Text(
            label,
            style: AppTextStyles.labelMedium.copyWith(
              color: textColor,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIucnChip(String key, String label) {
    final catalogState = ref.watch(catalogViewModelProvider);
    final isSelected = catalogState.filter.selectedIucn == key;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bgColor = isSelected
        ? AppColors.primaryDark
        : (isDark ? AppColors.surfaceVariantDark : Colors.white);
    final textColor = isSelected
        ? Colors.white
        : (isDark ? AppColors.onSurfaceVariantDark : AppColors.onSurfaceVariant);
    final borderColor = isSelected
        ? AppColors.primaryDark
        : (isDark ? AppColors.glassBorderDark : const Color(0xFFD6E4F0));

    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: GestureDetector(
        onTap: () {
          ref.read(catalogViewModelProvider.notifier).setSelectedIucn(key);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor),
          ),
          child: Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: textColor,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

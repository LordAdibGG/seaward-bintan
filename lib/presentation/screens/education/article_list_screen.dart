import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:seaward/core/constants/app_constants.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_spacing.dart';
import 'package:seaward/core/theme/app_text_styles.dart';
import 'package:seaward/viewmodels/home_viewmodel.dart';

class ArticleListScreen extends ConsumerStatefulWidget {
  const ArticleListScreen({super.key});

  @override
  ConsumerState<ArticleListScreen> createState() => _ArticleListScreenState();
}

class _ArticleListScreenState extends ConsumerState<ArticleListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _categories = ['semua', 'ekosistem', 'konservasi', 'panduan'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _categories.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edukasi & Konservasi Laut'),
        actions: [
          IconButton(
            icon: const Icon(Icons.quiz_outlined),
            tooltip: 'Kuis Laut',
            onPressed: () => context.push('/quizzes'),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: AppColors.primaryBlue,
          indicatorColor: AppColors.primaryBlue,
          tabs: const [
            Tab(text: 'Semua'),
            Tab(text: 'Ekosistem'),
            Tab(text: 'Konservasi'),
            Tab(text: 'Panduan Perilaku'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: _categories.map((cat) => _buildArticleTab(cat)).toList(),
      ),
    );
  }

  Widget _buildArticleTab(String category) {
    final articlesAsync = ref.watch(articlesStreamProvider(category));

    return articlesAsync.when(
      data: (articles) {
        if (articles.isEmpty) {
          return const Center(child: Text('Belum ada artikel pada kategori ini.'));
        }

        return ListView.builder(
          padding: AppSpacing.tabScrollPadding(
            context,
            horizontal: 0,
            top: 12,
          ),
          itemCount: articles.length,
          itemBuilder: (context, index) {
            final article = articles[index];
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              elevation: 2,
              child: InkWell(
                onTap: () => context.push('/article/${article.id}', extra: article),
                borderRadius: BorderRadius.circular(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (article.urlGambar != null)
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                        child: AspectRatio(
                          aspectRatio: 16 / 9,
                          child: article.urlGambar!.startsWith('assets/')
                              ? Image.asset(
                                  article.urlGambar!,
                                  fit: BoxFit.cover,
                                  cacheWidth: 800,
                                  errorBuilder: (context, error, stackTrace) => Container(
                                    color: AppColors.surfaceVariant,
                                    child: const Icon(Icons.menu_book, size: 40, color: Colors.grey),
                                  ),
                                )
                              : CachedNetworkImage(
                                  imageUrl: article.urlGambar!,
                                  fit: BoxFit.cover,
                                  memCacheWidth: 800,
                                  placeholder: (context, url) => Container(
                                    color: AppColors.surfaceVariant,
                                    child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                                  ),
                                  errorWidget: (context, url, error) => Image.asset(
                                    'assets/images/${article.id}.jpg',
                                    fit: BoxFit.cover,
                                    cacheWidth: 800,
                                    errorBuilder: (context, err, stack) => Container(
                                      color: AppColors.surfaceVariant,
                                      child: const Icon(Icons.menu_book, size: 40, color: Colors.grey),
                                    ),
                                  ),
                                ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlue.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              AppConstants.articleCategories[article.kategori] ?? article.kategori,
                              style: AppTextStyles.labelSmall.copyWith(
                                color: AppColors.primaryBlue,
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            article.judul,
                            style: AppTextStyles.titleMedium.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            article.isi,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(child: Text('Gagal memuat artikel: $err')),
    );
  }
}

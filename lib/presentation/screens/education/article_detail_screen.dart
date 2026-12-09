import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_spacing.dart';
import 'package:seaward/core/theme/app_text_styles.dart';
import 'package:seaward/viewmodels/home_viewmodel.dart';

class ArticleDetailScreen extends ConsumerWidget {
  final String articleId;

  const ArticleDetailScreen({super.key, required this.articleId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final articlesAsync = ref.watch(articlesStreamProvider(null));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Artikel Edukasi'),
      ),
      body: articlesAsync.when(
        data: (articles) {
          final matches = articles.where((a) => a.id == articleId);
          if (matches.isEmpty) {
            return const Center(child: Text('Artikel tidak ditemukan.'));
          }
          final article = matches.first;

          return SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: AppSpacing.pageScrollPadding(
                context,
                horizontal: 0,
                top: 0,
              ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (article.urlGambar != null)
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: article.urlGambar!.startsWith('assets/')
                        ? Image.asset(
                            article.urlGambar!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Container(
                              color: AppColors.surfaceVariant,
                              child: const Icon(Icons.menu_book, size: 40, color: Colors.grey),
                            ),
                          )
                        : CachedNetworkImage(
                            imageUrl: article.urlGambar!,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              color: AppColors.surfaceVariant,
                              child: const Center(child: CircularProgressIndicator()),
                            ),
                            errorWidget: (context, url, error) => Image.asset(
                              'assets/images/${article.id}.jpg',
                              fit: BoxFit.cover,
                              errorBuilder: (context, err, stack) => Container(
                                color: AppColors.surfaceVariant,
                                child: const Icon(Icons.broken_image, size: 40),
                              ),
                            ),
                          ),
                  ),

                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          article.kategori.toUpperCase(),
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.primaryBlue,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        article.judul,
                        style: AppTextStyles.headlineSmall.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const Divider(height: 32),

                      // Article Content
                      Text(
                        article.isi,
                        textAlign: TextAlign.justify,
                        style: AppTextStyles.bodyLarge.copyWith(
                          height: 1.6,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Quick behavior guidance & emergency notice box
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.turquoise.withValues(alpha: 0.5)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.info, color: AppColors.turquoise),
                                const SizedBox(width: 8),
                                Text(
                                  'Panduan Singkat Perilaku',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              '• Jangan mengejar, menyentuh, atau memberi makan biota laut liar.\n'
                              '• Pertahankan jarak aman minimal 3 meter saat snorkeling atau melaut.\n'
                              '• Jika menemukan satwa terluka/terdampar, segera hubungi kontak instansi berwenang.',
                              style: TextStyle(height: 1.4),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: () => context.push('/emergency-contacts'),
                              icon: const Icon(Icons.phone),
                              label: const Text('Kontak Instansi Berwenang'),
                            ),
                          ],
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
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Gagal memuat: $err')),
      ),
    );
  }
}

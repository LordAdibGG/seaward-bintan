import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/core/services/firebase_suite_service.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_spacing.dart';
import 'package:seaward/core/theme/app_text_styles.dart';
import 'package:seaward/presentation/screens/profile/favorites_screen.dart';
import 'package:seaward/presentation/widgets/status_badge.dart';
import 'package:seaward/viewmodels/catalog_viewmodel.dart';

class BiotaDetailScreen extends ConsumerStatefulWidget {
  final String biotaId;

  const BiotaDetailScreen({super.key, required this.biotaId});

  @override
  ConsumerState<BiotaDetailScreen> createState() => _BiotaDetailScreenState();
}

class _BiotaDetailScreenState extends ConsumerState<BiotaDetailScreen> {
  String? _loggedBiotaId;

  @override
  Widget build(BuildContext context) {
    final biotaId = widget.biotaId;
    final biotaAsync = ref.watch(biotaDetailProvider(biotaId));
    final userProfile = ref.watch(currentUserProfileProvider);
    final user = userProfile.valueOrNull;
    final favs = user != null ? ref.watch(userFavoritesStreamProvider(user.id)).valueOrNull ?? [] : <String>[];
    final isFav = favs.contains(biotaId);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Biota Laut'),
        actions: [
          if (user != null)
            IconButton(
              icon: Icon(
                isFav ? Icons.favorite : Icons.favorite_border,
                color: isFav ? Colors.red : null,
              ),
              tooltip: isFav ? 'Hapus dari Favorit' : 'Tambah ke Favorit',
              onPressed: () {
                ref.read(catalogViewModelProvider.notifier).toggleFavorite(user.id, biotaId);
                FirebaseSuiteService.instance.logToggleFavorite(
                  biotaId: biotaId,
                  added: !isFav,
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(isFav
                        ? 'Dihapus dari biota favorit.'
                        : 'Ditambahkan ke biota favorit!'),
                    duration: const Duration(seconds: 1),
                  ),
                );
              },
            ),
        ],
      ),
      body: biotaAsync.when(
        data: (biota) {
          if (biota == null) {
            return const Center(child: Text('Data biota tidak ditemukan.'));
          }

          if (_loggedBiotaId != biota.id) {
            _loggedBiotaId = biota.id;
            FirebaseSuiteService.instance.logViewBiota(
              biotaId: biota.id,
              namaLokal: biota.namaLokal,
              statusIucn: biota.statusIucn,
            );
          }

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
                // Hero Image
                AspectRatio(
                  aspectRatio: 16 / 10,
                  child: biota.urlFoto.startsWith('assets/')
                      ? Image.asset(
                          biota.urlFoto,
                          fit: BoxFit.cover,
                          cacheWidth: 900,
                          errorBuilder: (context, error, stackTrace) =>
                              _buildHeroFallback(context, biota.namaLokal),
                        )
                      : CachedNetworkImage(
                          imageUrl: biota.urlFoto,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            color: AppColors.surfaceVariant,
                            child: const Center(
                                child: CircularProgressIndicator()),
                          ),
                          errorWidget: (context, url, error) => Image.asset(
                            'assets/images/${biota.id}.jpg',
                            fit: BoxFit.cover,
                            errorBuilder: (context, err, stack) =>
                                _buildHeroFallback(context, biota.namaLokal),
                          ),
                        ),
                ),

                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Name & Badges
                      Text(
                        biota.namaLokal,
                        style: AppTextStyles.headlineSmall.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        biota.namaIlmiah,
                        style: AppTextStyles.titleMedium.copyWith(
                          fontStyle: FontStyle.italic,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                      const SizedBox(height: 12),

                      Row(
                        children: [
                          IucnBadge(status: biota.statusIucn),
                          const SizedBox(width: 8),
                          ProtectionBadge(status: biota.statusPerlindungan),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Call to action: "Laporkan Jenis Ini" (FR-24)
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () {
                            context.push('/report', extra: biota);
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primaryBlue,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          icon: const Icon(Icons.add_a_photo),
                          label: const Text(
                            'Laporkan Penemuan Jenis Ini',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                        ),
                      ),
                      const Divider(height: 36),

                      // Detail Sections
                      _buildDetailSection(context, 'Ciri-ciri Morfologi', biota.ciriCiri, Icons.info_outline),
                      _buildDetailSection(context, 'Habitat Alami', biota.habitat, Icons.water_drop_outlined),
                      _buildDetailSection(context, 'Penyebaran di Bintan & Sekitarnya', biota.penyebaran, Icons.map_outlined),
                      _buildDetailSection(context, 'Ancaman Utama & Kepunahan', biota.ancaman, Icons.warning_amber_outlined),

                      // Scientific Source Reference (Mandatory per BR-08 & NFR-13)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.blue.withValues(alpha: 0.2)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.menu_book, size: 18, color: AppColors.primaryBlue),
                                const SizedBox(width: 6),
                                Text(
                                  'Sumber Rujukan Ilmiah',
                                  style: AppTextStyles.labelMedium.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primaryBlue,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              biota.sumberRujukan,
                              textAlign: TextAlign.justify,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                                fontStyle: FontStyle.italic,
                              ),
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
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
    );
  }

  Widget _buildHeroFallback(BuildContext context, String namaLokal) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primaryBlue.withValues(alpha: 0.2),
            AppColors.teal.withValues(alpha: 0.3),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.water, size: 48, color: AppColors.primaryBlue.withValues(alpha: 0.8)),
            const SizedBox(height: 8),
            Text(
              namaLokal,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailSection(BuildContext context, String title, String content, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: AppColors.primaryBlue),
              const SizedBox(width: 8),
              Text(
                title,
                style: AppTextStyles.titleSmall.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            content,
            textAlign: TextAlign.justify,
            style: AppTextStyles.bodyMedium.copyWith(
              height: 1.5,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

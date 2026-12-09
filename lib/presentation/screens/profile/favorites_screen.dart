import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/core/theme/app_spacing.dart';
import 'package:seaward/presentation/widgets/biota_card.dart';
import 'package:seaward/presentation/widgets/public_report_card.dart';
import 'package:seaward/viewmodels/catalog_viewmodel.dart';

final userFavoritesStreamProvider =
    StreamProvider.family<List<String>, String>((ref, userId) {
  final firestore = ref.watch(firestoreServiceProvider);
  return firestore.getUserFavoritesStream(userId);
});

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProfileProvider).valueOrNull;
    if (user == null) {
      return const Scaffold(body: Center(child: Text('Silakan login terlebih dahulu')));
    }

    final favsAsync = ref.watch(userFavoritesStreamProvider(user.id));
    final allBiotaAsync = ref.watch(allBiotaListProvider);
    final catalogState = ref.watch(catalogViewModelProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Biota Laut Favorit')),
      body: favsAsync.when(
        data: (favIds) {
          if (favIds.isEmpty) {
            return const EmptyStateWidget(
              icon: Icons.favorite_border,
              title: 'Belum Ada Biota Favorit',
              description: 'Tandai spesies biota laut pada katalog untuk menyimpannya di sini.',
            );
          }

          final sourceList = allBiotaAsync.value?.isNotEmpty == true
              ? allBiotaAsync.value!
              : catalogState.biotaList;
          final favoriteBiotaList = sourceList
              .where((b) => favIds.contains(b.id))
              .toList();

          return SafeArea(
            top: false,
            child: ListView.builder(
              padding: AppSpacing.pageScrollPadding(
                context,
                horizontal: 0,
                top: 12,
              ),
            itemCount: favoriteBiotaList.length,
            itemBuilder: (context, index) {
              final biota = favoriteBiotaList[index];
              return BiotaCard(
                biota: biota,
                isFavorite: true,
                onTap: () => context.push('/catalog/${biota.id}'),
                onFavoriteTap: () {
                  ref.read(catalogViewModelProvider.notifier).toggleFavorite(user.id, biota.id);
                },
              );
            },
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/data/models/biota_model.dart';
import 'package:seaward/data/repositories/biota_repository.dart';

class CatalogFilter {
  final String searchQuery;
  final String selectedGroup; // 'semua' or group id
  final String selectedIucn;  // 'semua' or status code
  final String selectedProtection; // 'semua', 'dilindungi', 'tidak_dilindungi'

  const CatalogFilter({
    this.searchQuery = '',
    this.selectedGroup = 'semua',
    this.selectedIucn = 'semua',
    this.selectedProtection = 'semua',
  });

  CatalogFilter copyWith({
    String? searchQuery,
    String? selectedGroup,
    String? selectedIucn,
    String? selectedProtection,
  }) {
    return CatalogFilter(
      searchQuery: searchQuery ?? this.searchQuery,
      selectedGroup: selectedGroup ?? this.selectedGroup,
      selectedIucn: selectedIucn ?? this.selectedIucn,
      selectedProtection: selectedProtection ?? this.selectedProtection,
    );
  }
}

class CatalogState {
  final bool isLoading;
  final List<BiotaModel> biotaList;
  final CatalogFilter filter;
  final List<String> favoriteIds;
  final String? errorMessage;

  const CatalogState({
    this.isLoading = false,
    this.biotaList = const [],
    this.filter = const CatalogFilter(),
    this.favoriteIds = const [],
    this.errorMessage,
  });

  CatalogState copyWith({
    bool? isLoading,
    List<BiotaModel>? biotaList,
    CatalogFilter? filter,
    List<String>? favoriteIds,
    String? errorMessage,
  }) {
    return CatalogState(
      isLoading: isLoading ?? this.isLoading,
      biotaList: biotaList ?? this.biotaList,
      filter: filter ?? this.filter,
      favoriteIds: favoriteIds ?? this.favoriteIds,
      errorMessage: errorMessage,
    );
  }
}

class CatalogViewModel extends StateNotifier<CatalogState> {
  final IBiotaRepository _biotaRepository;
  int _loadSeq = 0;

  CatalogViewModel(this._biotaRepository) : super(const CatalogState()) {
    loadBiotaList();
  }

  Future<void> loadBiotaList() async {
    final seq = ++_loadSeq;
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final list = await _biotaRepository.getBiotaList(
        query: state.filter.searchQuery,
        idKelompok: state.filter.selectedGroup,
        statusIucn: state.filter.selectedIucn,
        statusPerlindungan: state.filter.selectedProtection,
      );

      if (!mounted || seq != _loadSeq) return;
      state = state.copyWith(
        isLoading: false,
        biotaList: list,
      );
    } catch (e) {
      if (!mounted || seq != _loadSeq) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  void setSearchQuery(String query) {
    state = state.copyWith(
      filter: state.filter.copyWith(searchQuery: query),
    );
    loadBiotaList();
  }

  void setSelectedGroup(String group) {
    state = state.copyWith(
      filter: state.filter.copyWith(selectedGroup: group),
    );
    loadBiotaList();
  }

  void setSelectedIucn(String iucn) {
    state = state.copyWith(
      filter: state.filter.copyWith(selectedIucn: iucn),
    );
    loadBiotaList();
  }

  void setSelectedProtection(String protection) {
    state = state.copyWith(
      filter: state.filter.copyWith(selectedProtection: protection),
    );
    loadBiotaList();
  }

  void resetFilters() {
    state = state.copyWith(filter: const CatalogFilter());
    loadBiotaList();
  }

  Future<void> toggleFavorite(String userId, String biotaId) async {
    await _biotaRepository.toggleFavorite(userId, biotaId);
  }
}

final catalogViewModelProvider =
    StateNotifierProvider<CatalogViewModel, CatalogState>((ref) {
  return CatalogViewModel(ref.watch(biotaRepositoryProvider));
});

final biotaDetailProvider = FutureProvider.family<BiotaModel?, String>((ref, id) async {
  final repo = ref.watch(biotaRepositoryProvider);
  return await repo.getBiotaById(id);
});

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/providers.dart';
import '../../../domain/entities/product.dart';

class WishlistViewModel extends Notifier<List<Product>> {
  @override
  List<Product> build() {
    Future.microtask(loadWishlist);
    return const [];
  }

  Future<void> loadWishlist() async {
    if (!ref.read(apiClientProvider).isConfigured) return;
    try {
      final repo = ref.read(shopRepositoryProvider);
      final ids = await repo.getWishlist();
      if (ids.isEmpty) {
        state = const [];
        return;
      }
      final catalog = await repo.getProducts(limit: 50);
      final byId = {for (final p in catalog) p.id: p};
      state = ids.map((id) => byId[id]).whereType<Product>().toList();
    } catch (_) {}
  }

  bool isWishlisted(String productId) =>
      state.any((product) => product.id == productId);

  Future<void> syncOnLogin() async {
    if (!ref.read(apiClientProvider).isConfigured) return;
    try {
      final repo = ref.read(shopRepositoryProvider);
      final ids = state.isNotEmpty
          ? await repo.mergeWishlist(state.map((p) => p.id).toList())
          : await repo.getWishlist();
      final catalog = await repo.getProducts(limit: 50);
      final byId = {for (final p in catalog) p.id: p};
      state = ids.map((id) => byId[id]).whereType<Product>().toList();
    } catch (_) {}
  }

  void toggleWishlist(Product product) {
    final exists = isWishlisted(product.id);
    if (ref.read(apiClientProvider).isConfigured) {
      final repo = ref.read(shopRepositoryProvider);
      if (exists) {
        repo.removeWishlistItem(product.id).catchError((_) {});
      } else {
        repo.addWishlistItem(product.id).catchError((_) {});
      }
    }
    if (exists) {
      state = state.where((p) => p.id != product.id).toList();
    } else {
      state = [...state, product];
    }
  }

  void remove(String productId) {
    if (ref.read(apiClientProvider).isConfigured) {
      ref.read(shopRepositoryProvider).removeWishlistItem(productId).catchError((_) {});
    }
    state = state.where((p) => p.id != productId).toList();
  }
}

final wishlistViewModelProvider =
    NotifierProvider<WishlistViewModel, List<Product>>(
  WishlistViewModel.new,
);

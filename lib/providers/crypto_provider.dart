import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import '../models/crypto_currency.dart';
import '../services/crypto_api_service.dart';

part 'crypto_provider.freezed.dart';

@freezed
class CryptoState with _$CryptoState {
  const factory CryptoState({
    @Default([]) List<CryptoCurrency> cryptocurrencies,
    @Default([]) List<CryptoCurrency> favorites,
    @Default(false) bool isLoading,
    @Default(false) bool isLoadingMore,
    @Default(true) bool hasMore,
    @Default(1) int currentPage,
    @Default('') String error,
    @Default('') String searchQuery,
  }) = _CryptoState;
}

class CryptoNotifier extends StateNotifier<CryptoState> {
  CryptoNotifier() : super(const CryptoState()) {
    _loadFavorites();
    fetchTopCryptocurrencies();
  }

  List<CryptoCurrency> get filteredCryptocurrencies {
    if (state.searchQuery.isEmpty) {
      return state.cryptocurrencies;
    }
    return state.cryptocurrencies.where((crypto) =>
        crypto.name.toLowerCase().contains(state.searchQuery.toLowerCase()) ||
        crypto.symbol.toLowerCase().contains(state.searchQuery.toLowerCase())
    ).toList();
  }

  Future<void> fetchTopCryptocurrencies() async {
    state = state.copyWith(
        isLoading: true, error: '', currentPage: 1, hasMore: true);
    try {
      final coins = await CryptoApiService.getTopCryptocurrencies(page: 1);
      state = state.copyWith(
        cryptocurrencies: coins,
        isLoading: false,
        currentPage: 1,
        hasMore: coins.length >= 20,
      );
    } catch (e) {
      state = state.copyWith(error: _friendlyError(e), isLoading: false);
    }
  }

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore || state.searchQuery.isNotEmpty) {
      return;
    }
    state = state.copyWith(isLoadingMore: true, error: '');
    try {
      final nextPage = state.currentPage + 1;
      final coins =
          await CryptoApiService.getTopCryptocurrencies(page: nextPage);
      state = state.copyWith(
        cryptocurrencies: [...state.cryptocurrencies, ...coins],
        isLoadingMore: false,
        currentPage: nextPage,
        hasMore: coins.length >= 20,
      );
    } catch (e) {
      state = state.copyWith(
          isLoadingMore: false, error: _friendlyError(e));
    }
  }

  Future<void> searchCryptocurrencies(String query) async {
    state = state.copyWith(searchQuery: query);

    if (query.isEmpty) {
      await fetchTopCryptocurrencies();
      return;
    }

    state = state.copyWith(isLoading: true, error: '');

    try {
      final cryptocurrencies = await CryptoApiService.searchCryptocurrencies(query);
      state = state.copyWith(cryptocurrencies: cryptocurrencies, isLoading: false);
    } catch (e) {
      state = state.copyWith(error: _friendlyError(e), isLoading: false);
    }
  }

  void updateSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  bool isFavorite(String cryptoId) {
    return state.favorites.any((crypto) => crypto.id == cryptoId);
  }

  Future<void> toggleFavorite(CryptoCurrency crypto) async {
    List<CryptoCurrency> updatedFavorites;
    if (isFavorite(crypto.id)) {
      updatedFavorites = state.favorites.where((favorite) => favorite.id != crypto.id).toList();
    } else {
      updatedFavorites = [...state.favorites, crypto];
    }
    state = state.copyWith(favorites: updatedFavorites);
    await _saveFavorites();
  }

  Future<void> _loadFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final favoritesJson = prefs.getStringList('favorites') ?? [];
      final favorites = <CryptoCurrency>[];
      for (final s in favoritesJson) {
        try {
          // New format: JSON string
          favorites.add(CryptoCurrency.fromJson(
              Map<String, dynamic>.from(jsonDecode(s) as Map)));
        } catch (_) {
          try {
            // Legacy format: URI query string (all values are strings)
            // Convert numeric fields back to their proper types
            final raw = Uri.splitQueryString(s);
            favorites.add(CryptoCurrency.fromJson({
              'id': raw['id'] ?? '',
              'symbol': raw['symbol'] ?? '',
              'name': raw['name'] ?? '',
              'image': raw['image'] ?? '',
              'current_price': num.tryParse(raw['current_price'] ?? '0') ?? 0,
              'market_cap': int.tryParse(raw['market_cap'] ?? ''),
              'market_cap_rank': int.tryParse(raw['market_cap_rank'] ?? ''),
              'price_change_percentage_24h':
                  double.tryParse(raw['price_change_percentage_24h'] ?? ''),
              'total_volume':
                  double.tryParse(raw['total_volume'] ?? ''),
            }));
          } catch (_) {
            // skip corrupt entry
          }
        }
      }
      state = state.copyWith(favorites: favorites);
    } catch (e) {
      state = state.copyWith(error: 'Failed to load favorites: $e');
    }
  }

  Future<void> _saveFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final favoritesJson = state.favorites
          .map((crypto) => jsonEncode(crypto.toJson()))
          .toList();
      await prefs.setStringList('favorites', favoritesJson);
    } catch (e) {
      state = state.copyWith(error: 'Failed to save favorites: $e');
    }
  }

  Future<void> refresh() async {
    if (state.searchQuery.isNotEmpty) {
      await searchCryptocurrencies(state.searchQuery);
    } else {
      await fetchTopCryptocurrencies();
    }
  }

  String _friendlyError(Object e) {
    final msg = e.toString();
    if (msg.contains('429')) return '請求太頻繁，請稍候 30 秒後再試';
    if (msg.contains('SocketException') || msg.contains('connection')) {
      return '網路連線異常，請檢查網路後重試';
    }
    return '載入失敗，請重試';
  }
}

// Provider
final cryptoProvider = StateNotifierProvider<CryptoNotifier, CryptoState>((ref) {
  return CryptoNotifier();
});
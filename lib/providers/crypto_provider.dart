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

      final favorites = favoritesJson.map((jsonString) {
        final Map<String, dynamic> json = Map<String, dynamic>.from(
          Uri.splitQueryString(jsonString)
        );
        return CryptoCurrency.fromJson(json);
      }).toList();

      state = state.copyWith(favorites: favorites);
    } catch (e) {
      state = state.copyWith(error: 'Failed to load favorites: $e');
    }
  }

  Future<void> _saveFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final favoritesJson = state.favorites.map((crypto) {
        final json = crypto.toJson();
        return Uri(queryParameters: json.map((key, value) => MapEntry(key, value.toString()))).query;
      }).toList();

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
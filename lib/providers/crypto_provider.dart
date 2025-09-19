import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/crypto_currency.dart';
import '../services/crypto_api_service.dart';

class CryptoProvider with ChangeNotifier {
  List<CryptoCurrency> _cryptocurrencies = [];
  List<CryptoCurrency> _favorites = [];
  bool _isLoading = false;
  String _error = '';
  String _searchQuery = '';

  List<CryptoCurrency> get cryptocurrencies => _cryptocurrencies;
  List<CryptoCurrency> get favorites => _favorites;
  bool get isLoading => _isLoading;
  String get error => _error;
  String get searchQuery => _searchQuery;

  List<CryptoCurrency> get filteredCryptocurrencies {
    if (_searchQuery.isEmpty) {
      return _cryptocurrencies;
    }
    return _cryptocurrencies.where((crypto) =>
        crypto.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
        crypto.symbol.toLowerCase().contains(_searchQuery.toLowerCase())
    ).toList();
  }

  CryptoProvider() {
    loadFavorites();
    fetchTopCryptocurrencies();
  }

  Future<void> fetchTopCryptocurrencies() async {
    _setLoading(true);
    _setError('');

    try {
      _cryptocurrencies = await CryptoApiService.getTopCryptocurrencies();
      notifyListeners();
    } catch (e) {
      _setError('Failed to load cryptocurrencies: $e');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> searchCryptocurrencies(String query) async {
    _searchQuery = query;

    if (query.isEmpty) {
      await fetchTopCryptocurrencies();
      return;
    }

    _setLoading(true);
    _setError('');

    try {
      _cryptocurrencies = await CryptoApiService.searchCryptocurrencies(query);
      notifyListeners();
    } catch (e) {
      _setError('Failed to search cryptocurrencies: $e');
    } finally {
      _setLoading(false);
    }
  }

  void updateSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  bool isFavorite(String cryptoId) {
    return _favorites.any((crypto) => crypto.id == cryptoId);
  }

  Future<void> toggleFavorite(CryptoCurrency crypto) async {
    if (isFavorite(crypto.id)) {
      _favorites.removeWhere((favorite) => favorite.id == crypto.id);
    } else {
      _favorites.add(crypto);
    }
    await _saveFavorites();
    notifyListeners();
  }

  Future<void> loadFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final favoritesJson = prefs.getStringList('favorites') ?? [];

      _favorites = favoritesJson.map((jsonString) {
        final Map<String, dynamic> json = Map<String, dynamic>.from(
          Uri.splitQueryString(jsonString)
        );
        return CryptoCurrency.fromJson(json);
      }).toList();

      notifyListeners();
    } catch (e) {
      _setError('Failed to load favorites: $e');
    }
  }

  Future<void> _saveFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final favoritesJson = _favorites.map((crypto) {
        final json = crypto.toJson();
        return Uri(queryParameters: json.map((key, value) => MapEntry(key, value.toString()))).query;
      }).toList();

      await prefs.setStringList('favorites', favoritesJson);
    } catch (e) {
      _setError('Failed to save favorites: $e');
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _error = error;
    notifyListeners();
  }

  Future<void> refresh() async {
    if (_searchQuery.isNotEmpty) {
      await searchCryptocurrencies(_searchQuery);
    } else {
      await fetchTopCryptocurrencies();
    }
  }
}
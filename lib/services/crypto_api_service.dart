import 'package:dio/dio.dart';
import '../models/crypto_currency.dart';

class CryptoApiService {
  static const String _baseUrl = 'https://api.coingecko.com/api/v3';
  static final Dio _dio = Dio(BaseOptions(
    baseUrl: _baseUrl,
    connectTimeout: const Duration(seconds: 30),
    receiveTimeout: const Duration(seconds: 30),
    sendTimeout: const Duration(seconds: 30),
    headers: {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    },
  ));

  static Future<List<CryptoCurrency>> getTopCryptocurrencies({int limit = 10}) async {
    try {
      final response = await _dio.get(
        '/coins/markets',
        queryParameters: {
          'vs_currency': 'usd',
          'order': 'market_cap_desc',
          'per_page': limit,
          'page': 1,
          'sparkline': false,
        },
      );

      final List<dynamic> data = response.data;
      return data.map((json) => CryptoCurrency.fromJson(json)).toList();
    } catch (e) {
      throw Exception('Error fetching data: $e');
    }
  }

  static Future<List<CryptoCurrency>> searchCryptocurrencies(String query) async {
    try {
      if (query.isEmpty) {
        return getTopCryptocurrencies();
      }

      try {
        final response = await _dio.get(
          '/coins/markets',
          queryParameters: {
            'vs_currency': 'usd',
            'ids': query,
            'order': 'market_cap_desc',
            'per_page': 100,
            'page': 1,
            'sparkline': false,
          },
        );

        final List<dynamic> data = response.data;
        return data.map((json) => CryptoCurrency.fromJson(json)).toList();
      } catch (e) {
        final searchResponse = await _dio.get(
          '/search',
          queryParameters: {'query': query},
        );

        final searchData = searchResponse.data;
        final coins = searchData['coins'] as List;

        if (coins.isNotEmpty) {
          final coinIds = coins.take(10).map((coin) => coin['id']).join(',');
          return getCryptocurrenciesByIds(coinIds);
        }
        return [];
      }
    } catch (e) {
      throw Exception('Error searching cryptocurrencies: $e');
    }
  }

  static Future<List<CryptoCurrency>> getCryptocurrenciesByIds(String ids) async {
    try {
      final response = await _dio.get(
        '/coins/markets',
        queryParameters: {
          'vs_currency': 'usd',
          'ids': ids,
          'order': 'market_cap_desc',
          'per_page': 100,
          'page': 1,
          'sparkline': false,
        },
      );

      final List<dynamic> data = response.data;
      return data.map((json) => CryptoCurrency.fromJson(json)).toList();
    } catch (e) {
      throw Exception('Error fetching cryptocurrencies by IDs: $e');
    }
  }
}
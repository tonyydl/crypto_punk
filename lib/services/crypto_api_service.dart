import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/crypto_currency.dart';

class CryptoApiService {
  static const String _baseUrl = 'https://api.coingecko.com/api/v3';

  static Future<List<CryptoCurrency>> getTopCryptocurrencies({int limit = 10}) async {
    try {
      final response = await http.get(
        Uri.parse(
          '$_baseUrl/coins/markets?vs_currency=usd&order=market_cap_desc&per_page=$limit&page=1&sparkline=false'
        ),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => CryptoCurrency.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load cryptocurrencies: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching data: $e');
    }
  }

  static Future<List<CryptoCurrency>> searchCryptocurrencies(String query) async {
    try {
      if (query.isEmpty) {
        return getTopCryptocurrencies();
      }

      final response = await http.get(
        Uri.parse(
          '$_baseUrl/coins/markets?vs_currency=usd&ids=$query&order=market_cap_desc&per_page=100&page=1&sparkline=false'
        ),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => CryptoCurrency.fromJson(json)).toList();
      } else {
        final searchResponse = await http.get(
          Uri.parse('$_baseUrl/search?query=$query'),
        );

        if (searchResponse.statusCode == 200) {
          final searchData = json.decode(searchResponse.body);
          final coins = searchData['coins'] as List;

          if (coins.isNotEmpty) {
            final coinIds = coins.take(10).map((coin) => coin['id']).join(',');
            return getCryptocurrenciesByIds(coinIds);
          }
        }
        return [];
      }
    } catch (e) {
      throw Exception('Error searching cryptocurrencies: $e');
    }
  }

  static Future<List<CryptoCurrency>> getCryptocurrenciesByIds(String ids) async {
    try {
      final response = await http.get(
        Uri.parse(
          '$_baseUrl/coins/markets?vs_currency=usd&ids=$ids&order=market_cap_desc&per_page=100&page=1&sparkline=false'
        ),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => CryptoCurrency.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load cryptocurrencies by IDs: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching cryptocurrencies by IDs: $e');
    }
  }
}
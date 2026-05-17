import 'package:dio/dio.dart';
import 'package:k_chart/entity/k_line_entity.dart';
import '../models/crypto_currency.dart';

// Retries once on 429 after a delay, transparent to callers.
class _RateLimitInterceptor extends Interceptor {
  final Dio dio;
  static const _retryDelay = Duration(seconds: 30);

  _RateLimitInterceptor(this.dio);

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 429) {
      await Future.delayed(_retryDelay);
      try {
        final response = await dio.fetch(err.requestOptions);
        handler.resolve(response);
        return;
      } catch (_) {
        // retry failed — fall through to original error
      }
    }
    handler.next(err);
  }
}

class CryptoApiService {
  static const String _baseUrl = 'https://api.coingecko.com/api/v3';
  static final Dio _dio = _buildDio();

  static Dio _buildDio() {
    final dio = Dio(BaseOptions(
      baseUrl: _baseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 30),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ));
    dio.interceptors.add(_RateLimitInterceptor(dio));
    return dio;
  }

  static Future<List<CryptoCurrency>> getTopCryptocurrencies(
      {int limit = 20, int page = 1}) async {
    try {
      final response = await _dio.get(
        '/coins/markets',
        queryParameters: {
          'vs_currency': 'usd',
          'order': 'market_cap_desc',
          'per_page': limit,
          'page': page,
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

  // Returns OHLC candle data for k_chart.
  // CoinGecko OHLC response: each item is [timestamp_ms, open, high, low, close].
  static Future<List<KLineEntity>> getOhlc(String coinId, int days) async {
    try {
      final response = await _dio.get(
        '/coins/$coinId/ohlc',
        queryParameters: {
          'vs_currency': 'usd',
          'days': days,
        },
      );
      final List<dynamic> data = response.data;
      return data.map((item) {
        final entry = item as List<dynamic>;
        return KLineEntity.fromCustom(
          time: (entry[0] as num).toInt(),
          open: (entry[1] as num).toDouble(),
          high: (entry[2] as num).toDouble(),
          low: (entry[3] as num).toDouble(),
          close: (entry[4] as num).toDouble(),
          vol: 0, // CoinGecko OHLC endpoint does not provide per-candle volume
          amount: null,
        );
      }).toList();
    } catch (e) {
      throw Exception('Error fetching OHLC data: $e');
    }
  }
}
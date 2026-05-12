# Coin Detail Chart Screen Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a `CoinDetailScreen` with OHLC K-line chart, time-range selector (1D/7D/30D/90D/1Y), and market stats (Market Cap, 24h Volume), accessible by tapping any coin in the existing list.

**Architecture:** A `CoinDetailNotifier` (StateNotifier.family keyed by coinId) fetches OHLC data from CoinGecko's `/coins/{id}/ohlc` endpoint and holds chart state. `CoinDetailScreen` consumes the provider and renders via `k_chart`'s `KChartWidget`. Navigation is triggered by tapping `CryptoListItem`.

**Tech Stack:** Flutter, Riverpod (StateNotifier.family), Freezed, Dio, k_chart (K-line chart engine)

---

## File Map

| Action | File | Responsibility |
|--------|------|----------------|
| Modify | `pubspec.yaml` | Add `k_chart` dependency |
| Modify | `lib/models/crypto_currency.dart` | Add `totalVolume` field |
| Modify | `lib/models/crypto_currency.g.dart` | Regenerated — do not edit |
| Modify | `lib/services/crypto_api_service.dart` | Add `getOhlc` static method |
| Create | `lib/providers/coin_detail_provider.dart` | `CoinDetailRange` enum + `CoinDetailState` (freezed) + `CoinDetailNotifier` + `coinDetailProvider` |
| Create | `lib/providers/coin_detail_provider.freezed.dart` | Regenerated — do not edit |
| Create | `lib/screens/coin_detail_screen.dart` | `CoinDetailScreen` and its private sub-widgets |
| Modify | `lib/widgets/crypto_list_item.dart` | Add `onTap` → `Navigator.push` to `CoinDetailScreen` |

---

## Task 1: Add k_chart dependency and totalVolume field

**Files:**
- Modify: `pubspec.yaml`
- Modify: `lib/models/crypto_currency.dart`
- Modify: `lib/models/crypto_currency.g.dart` (regenerated)

- [ ] **Step 1: Add k_chart to pubspec.yaml**

In `pubspec.yaml`, under `dependencies:`, add `k_chart: ^0.6.0` after `freezed_annotation`. Full dependencies block:

```yaml
dependencies:
  flutter:
    sdk: flutter
  cupertino_icons: ^1.0.8
  dio: ^5.4.3+1
  flutter_riverpod: ^2.5.1
  shared_preferences: ^2.2.2
  json_annotation: ^4.9.0
  freezed_annotation: ^2.4.1
  k_chart: ^0.6.0
```

- [ ] **Step 2: Run flutter pub get**

```bash
flutter pub get
```

Expected: dependencies resolved with no errors. If version conflict, run `flutter pub outdated` and replace `^0.6.0` with the latest compatible version shown.

- [ ] **Step 3: Add totalVolume field to CryptoCurrency**

Replace the entire contents of `lib/models/crypto_currency.dart`:

```dart
import 'package:json_annotation/json_annotation.dart';

part 'crypto_currency.g.dart';

@JsonSerializable()
class CryptoCurrency {
  final String id;
  final String symbol;
  final String name;
  final String image;
  @JsonKey(name: 'current_price')
  final double currentPrice;
  @JsonKey(name: 'market_cap')
  final int? marketCap;
  @JsonKey(name: 'market_cap_rank')
  final int? marketCapRank;
  @JsonKey(name: 'price_change_percentage_24h')
  final double? priceChangePercentage24h;
  @JsonKey(name: 'total_volume')
  final double? totalVolume;

  CryptoCurrency({
    required this.id,
    required this.symbol,
    required this.name,
    required this.image,
    required this.currentPrice,
    this.marketCap,
    this.marketCapRank,
    this.priceChangePercentage24h,
    this.totalVolume,
  });

  factory CryptoCurrency.fromJson(Map<String, dynamic> json) =>
      _$CryptoCurrencyFromJson(json);

  Map<String, dynamic> toJson() => _$CryptoCurrencyToJson(this);

  @override
  String toString() =>
      'CryptoCurrency(id: $id, name: $name, currentPrice: $currentPrice)';
}
```

- [ ] **Step 4: Regenerate crypto_currency.g.dart**

```bash
dart run build_runner build --delete-conflicting-outputs
```

Expected: `lib/models/crypto_currency.g.dart` regenerated, no errors.

- [ ] **Step 5: Verify**

```bash
flutter analyze
```

Expected: No issues.

- [ ] **Step 6: Commit**

```bash
git add pubspec.yaml pubspec.lock lib/models/crypto_currency.dart lib/models/crypto_currency.g.dart
git commit -m "feat: add k_chart dependency and totalVolume to CryptoCurrency"
```

---

## Task 2: Add getOhlc to CryptoApiService

**Files:**
- Modify: `lib/services/crypto_api_service.dart`

- [ ] **Step 1: Add import and getOhlc method**

Replace the entire contents of `lib/services/crypto_api_service.dart`:

```dart
import 'package:dio/dio.dart';
import 'package:k_chart/entity/k_line_entity.dart';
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
      if (query.isEmpty) return getTopCryptocurrencies();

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
        final coins = searchResponse.data['coins'] as List;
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
          customTime: (entry[0] as num).toInt(),
          open: (entry[1] as num).toDouble(),
          high: (entry[2] as num).toDouble(),
          low: (entry[3] as num).toDouble(),
          close: (entry[4] as num).toDouble(),
          vol: 0,
          amount: 0,
        );
      }).toList();
    } catch (e) {
      throw Exception('Error fetching OHLC data: $e');
    }
  }
}
```

- [ ] **Step 2: Verify**

```bash
flutter analyze
```

Expected: No issues.

If `KLineEntity.fromCustom` raises a compile error, find the installed package to check the correct constructor:

```bash
find ~/.pub-cache/hosted -path "*/k_chart*/lib/entity/k_line_entity.dart" | head -1 | xargs head -60
```

Use whatever named constructor or positional constructor the package exposes.

- [ ] **Step 3: Commit**

```bash
git add lib/services/crypto_api_service.dart
git commit -m "feat: add getOhlc method to CryptoApiService"
```

---

## Task 3: Create CoinDetailProvider

**Files:**
- Create: `lib/providers/coin_detail_provider.dart`
- Create: `lib/providers/coin_detail_provider.freezed.dart` (generated)

- [ ] **Step 1: Create coin_detail_provider.dart**

Create `lib/providers/coin_detail_provider.dart` with this exact content:

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:k_chart/entity/k_line_entity.dart';
import '../services/crypto_api_service.dart';

part 'coin_detail_provider.freezed.dart';

enum CoinDetailRange {
  day1,
  day7,
  day30,
  day90,
  year1;

  int get days {
    switch (this) {
      case CoinDetailRange.day1:
        return 1;
      case CoinDetailRange.day7:
        return 7;
      case CoinDetailRange.day30:
        return 30;
      case CoinDetailRange.day90:
        return 90;
      case CoinDetailRange.year1:
        return 365;
    }
  }

  String get label {
    switch (this) {
      case CoinDetailRange.day1:
        return '1D';
      case CoinDetailRange.day7:
        return '7D';
      case CoinDetailRange.day30:
        return '30D';
      case CoinDetailRange.day90:
        return '90D';
      case CoinDetailRange.year1:
        return '1Y';
    }
  }
}

@freezed
class CoinDetailState with _$CoinDetailState {
  factory CoinDetailState({
    @Default([]) List<KLineEntity> klineData,
    @Default(CoinDetailRange.day7) CoinDetailRange selectedRange,
    @Default(false) bool isLoading,
    String? error,
  }) = _CoinDetailState;
}

class CoinDetailNotifier extends StateNotifier<CoinDetailState> {
  final String coinId;

  CoinDetailNotifier(this.coinId) : super(CoinDetailState()) {
    fetchOhlc(CoinDetailRange.day7);
  }

  Future<void> fetchOhlc(CoinDetailRange range) async {
    state = state.copyWith(isLoading: true, error: null, selectedRange: range);
    try {
      final data = await CryptoApiService.getOhlc(coinId, range.days);
      state = state.copyWith(klineData: data, isLoading: false);
    } catch (e) {
      state = state.copyWith(
        error: 'Failed to load chart data: $e',
        isLoading: false,
      );
    }
  }

  void selectRange(CoinDetailRange range) {
    if (range == state.selectedRange && state.error == null) return;
    fetchOhlc(range);
  }
}

final coinDetailProvider = StateNotifierProvider.family<
    CoinDetailNotifier, CoinDetailState, String>(
  (ref, coinId) => CoinDetailNotifier(coinId),
);
```

- [ ] **Step 2: Run build_runner**

```bash
dart run build_runner build --delete-conflicting-outputs
```

Expected: `lib/providers/coin_detail_provider.freezed.dart` created, no errors.

- [ ] **Step 3: Verify**

```bash
flutter analyze
```

Expected: No issues.

- [ ] **Step 4: Commit**

```bash
git add lib/providers/coin_detail_provider.dart lib/providers/coin_detail_provider.freezed.dart
git commit -m "feat: add CoinDetailProvider with CoinDetailRange and CoinDetailNotifier"
```

---

## Task 4: Create CoinDetailScreen

**Files:**
- Create: `lib/screens/coin_detail_screen.dart`

- [ ] **Step 1: Create coin_detail_screen.dart**

Create `lib/screens/coin_detail_screen.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:k_chart/flutter_k_chart.dart';
import '../models/crypto_currency.dart';
import '../providers/coin_detail_provider.dart';

class CoinDetailScreen extends ConsumerWidget {
  final CryptoCurrency crypto;

  const CoinDetailScreen({super.key, required this.crypto});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(coinDetailProvider(crypto.id));
    final notifier = ref.read(coinDetailProvider(crypto.id).notifier);
    final priceChange = crypto.priceChangePercentage24h ?? 0;
    final isPositive = priceChange >= 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${crypto.symbol.toUpperCase()} / ${crypto.name}',
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: Colors.deepPurple,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Header(
            crypto: crypto,
            isPositive: isPositive,
            priceChange: priceChange,
          ),
          const SizedBox(height: 8),
          _TimeRangeSelector(
            selectedRange: state.selectedRange,
            onRangeSelected: notifier.selectRange,
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _ChartArea(
              state: state,
              onRetry: () => notifier.fetchOhlc(state.selectedRange),
            ),
          ),
          _StatsRow(crypto: crypto),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final CryptoCurrency crypto;
  final bool isPositive;
  final double priceChange;

  const _Header({
    required this.crypto,
    required this.isPositive,
    required this.priceChange,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        children: [
          CircleAvatar(
            backgroundImage: NetworkImage(crypto.image),
            backgroundColor: Colors.grey[200],
            radius: 24,
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '\$${crypto.currentPrice.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Row(
                children: [
                  Icon(
                    isPositive ? Icons.arrow_upward : Icons.arrow_downward,
                    color: isPositive ? Colors.green : Colors.red,
                    size: 14,
                  ),
                  Text(
                    '${priceChange.toStringAsFixed(2)}% (24h)',
                    style: TextStyle(
                      color: isPositive ? Colors.green : Colors.red,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimeRangeSelector extends StatelessWidget {
  final CoinDetailRange selectedRange;
  final ValueChanged<CoinDetailRange> onRangeSelected;

  const _TimeRangeSelector({
    required this.selectedRange,
    required this.onRangeSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: CoinDetailRange.values.map((range) {
          final isSelected = range == selectedRange;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => onRangeSelected(range),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.deepPurple : Colors.grey[200],
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  range.label,
                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.black87,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _ChartArea extends StatelessWidget {
  final CoinDetailState state;
  final VoidCallback onRetry;

  const _ChartArea({required this.state, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              state.error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }
    if (state.klineData.isEmpty) {
      return const Center(child: Text('No chart data available'));
    }
    return KChartWidget(
      state.klineData,
      ChartStyle(),
      ChartColors(),
      isLine: false,
      mainState: MainState.NONE,
      secondaryStateLi: const {},
      volHidden: false,
      isTapShowInfoDialog: false,
    );
  }
}

class _StatsRow extends StatelessWidget {
  final CryptoCurrency crypto;

  const _StatsRow({required this.crypto});

  String _formatLargeNumber(double? value) {
    if (value == null) return 'N/A';
    if (value >= 1e12) return '\$${(value / 1e12).toStringAsFixed(2)}T';
    if (value >= 1e9) return '\$${(value / 1e9).toStringAsFixed(2)}B';
    if (value >= 1e6) return '\$${(value / 1e6).toStringAsFixed(2)}M';
    return '\$${value.toStringAsFixed(0)}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Colors.grey[300]!)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Market Cap',
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
                Text(
                  _formatLargeNumber(crypto.marketCap?.toDouble()),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '24h Volume',
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
                Text(
                  _formatLargeNumber(crypto.totalVolume),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: Verify**

```bash
flutter analyze
```

Expected: No issues.

If `KChartWidget` constructor params differ from what's installed, check the package:

```bash
find ~/.pub-cache/hosted -path "*/k_chart*/lib/chart_widget.dart" | head -1 | xargs head -80
```

Adjust the named params to match what the installed version exposes.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/coin_detail_screen.dart
git commit -m "feat: add CoinDetailScreen with K-line chart and stats"
```

---

## Task 5: Wire navigation from CryptoListItem

**Files:**
- Modify: `lib/widgets/crypto_list_item.dart`

- [ ] **Step 1: Add onTap to CryptoListItem**

Replace the entire contents of `lib/widgets/crypto_list_item.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/crypto_currency.dart';
import '../providers/crypto_provider.dart';
import '../screens/coin_detail_screen.dart';

class CryptoListItem extends ConsumerWidget {
  final CryptoCurrency crypto;

  const CryptoListItem({
    super.key,
    required this.crypto,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cryptoNotifier = ref.read(cryptoProvider.notifier);
    final isFavorite = cryptoNotifier.isFavorite(crypto.id);
    final priceChange = crypto.priceChangePercentage24h ?? 0;
    final isPositive = priceChange >= 0;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CoinDetailScreen(crypto: crypto),
            ),
          );
        },
        leading: CircleAvatar(
          backgroundImage: NetworkImage(crypto.image),
          backgroundColor: Colors.grey[200],
        ),
        title: Text(
          crypto.name,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Text(
          crypto.symbol.toUpperCase(),
          style: TextStyle(color: Colors.grey[600], fontSize: 14),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '\$${crypto.currentPrice.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                if (crypto.priceChangePercentage24h != null)
                  Text(
                    '${isPositive ? '+' : ''}${priceChange.toStringAsFixed(2)}%',
                    style: TextStyle(
                      color: isPositive ? Colors.green : Colors.red,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: Icon(
                isFavorite ? Icons.favorite : Icons.favorite_border,
                color: isFavorite ? Colors.red : Colors.grey,
              ),
              onPressed: () {
                cryptoNotifier.toggleFavorite(crypto);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      isFavorite
                          ? 'Removed ${crypto.name} from favorites'
                          : 'Added ${crypto.name} to favorites',
                    ),
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Verify full build**

```bash
flutter analyze
```

Expected: No issues.

- [ ] **Step 3: Run the app and manually verify the golden path**

```bash
flutter run
```

Verify in order:
1. Home screen loads coin list — no regression
2. Tap a coin → `CoinDetailScreen` opens with correct name in AppBar
3. Header shows price and 24h% with correct color (green/red)
4. After ~1-2 seconds, K-line candles appear
5. Tap `1D`, `30D`, `1Y` — chart reloads with different granularity
6. Market Cap and 24h Volume display at the bottom (e.g. `$1.32T`, `$34.2B`)
7. Back button returns to the home screen without issues
8. Favorites tab still works correctly

- [ ] **Step 4: Commit**

```bash
git add lib/widgets/crypto_list_item.dart
git commit -m "feat: navigate to CoinDetailScreen on coin tap"
```

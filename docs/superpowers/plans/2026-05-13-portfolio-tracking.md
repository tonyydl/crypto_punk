# Portfolio Tracking Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add portfolio tracking — record quantity and average cost price per coin, display current value and P&L on the detail screen, and show a Portfolio overview tab.

**Architecture:** A standalone `PortfolioNotifier` (StateNotifierProvider) owns a `Map<String, PortfolioEntry>` state, persisted via shared_preferences. A `PortfolioSection` widget sits in `CoinDetailScreen` for editing; a new `PortfolioScreen` provides the overview. `HomeScreen` gets a third tab.

**Tech Stack:** Flutter, Riverpod (StateNotifier), Freezed, json_serializable, shared_preferences

---

## File Map

| Action | File | Responsibility |
|--------|------|----------------|
| Create | `lib/models/portfolio_entry.dart` | `PortfolioEntry` data class |
| Create | `lib/models/portfolio_entry.g.dart` | Generated |
| Create | `lib/providers/portfolio_provider.dart` | `PortfolioState` + `PortfolioNotifier` + `portfolioProvider` |
| Create | `lib/providers/portfolio_provider.freezed.dart` | Generated |
| Create | `lib/widgets/portfolio_section.dart` | `PortfolioSection` + edit BottomSheet |
| Create | `lib/screens/portfolio_screen.dart` | Portfolio Tab UI |
| Modify | `lib/screens/coin_detail_screen.dart` | Add `PortfolioSection` below `_StatsRow` |
| Modify | `lib/screens/home_screen.dart` | Add third Portfolio tab |

---

## Task 1: PortfolioEntry model

**Files:**
- Create: `lib/models/portfolio_entry.dart`
- Create: `lib/models/portfolio_entry.g.dart` (generated)

- [ ] **Step 1: Create portfolio_entry.dart**

Create `lib/models/portfolio_entry.dart`:

```dart
import 'package:json_annotation/json_annotation.dart';

part 'portfolio_entry.g.dart';

@JsonSerializable()
class PortfolioEntry {
  final String coinId;
  final double quantity;
  @JsonKey(name: 'avg_cost_price')
  final double avgCostPrice;

  const PortfolioEntry({
    required this.coinId,
    required this.quantity,
    required this.avgCostPrice,
  });

  double currentValue(double currentPrice) => quantity * currentPrice;

  double pnlAmount(double currentPrice) =>
      currentValue(currentPrice) - quantity * avgCostPrice;

  double pnlPercent(double currentPrice) => avgCostPrice == 0
      ? 0
      : (currentPrice - avgCostPrice) / avgCostPrice * 100;

  factory PortfolioEntry.fromJson(Map<String, dynamic> json) =>
      _$PortfolioEntryFromJson(json);

  Map<String, dynamic> toJson() => _$PortfolioEntryToJson(this);
}
```

- [ ] **Step 2: Run build_runner**

```bash
dart run build_runner build --delete-conflicting-outputs
```

Expected: `lib/models/portfolio_entry.g.dart` created, no errors.

- [ ] **Step 3: Verify**

```bash
flutter analyze
```

Expected: No issues.

- [ ] **Step 4: Commit**

```bash
git add lib/models/portfolio_entry.dart lib/models/portfolio_entry.g.dart
git commit -m "feat: add PortfolioEntry model"
```

---

## Task 2: PortfolioProvider

**Files:**
- Create: `lib/providers/portfolio_provider.dart`
- Create: `lib/providers/portfolio_provider.freezed.dart` (generated)

- [ ] **Step 1: Create portfolio_provider.dart**

Create `lib/providers/portfolio_provider.dart`:

```dart
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/portfolio_entry.dart';

part 'portfolio_provider.freezed.dart';

@freezed
class PortfolioState with _$PortfolioState {
  const factory PortfolioState({
    @Default({}) Map<String, PortfolioEntry> entries,
  }) = _PortfolioState;
}

class PortfolioNotifier extends StateNotifier<PortfolioState> {
  static const _prefsKey = 'portfolio_entries';

  PortfolioNotifier() : super(const PortfolioState()) {
    _loadEntries();
  }

  PortfolioEntry? getEntry(String coinId) => state.entries[coinId];

  Future<void> setEntry(
      String coinId, double quantity, double avgCostPrice) async {
    final entry = PortfolioEntry(
      coinId: coinId,
      quantity: quantity,
      avgCostPrice: avgCostPrice,
    );
    state = state.copyWith(entries: {...state.entries, coinId: entry});
    await _saveEntries();
  }

  Future<void> removeEntry(String coinId) async {
    final updated = Map<String, PortfolioEntry>.from(state.entries)
      ..remove(coinId);
    state = state.copyWith(entries: updated);
    await _saveEntries();
  }

  Future<void> _loadEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = prefs.getStringList(_prefsKey) ?? [];
    final entries = <String, PortfolioEntry>{};
    for (final s in jsonList) {
      final entry = PortfolioEntry.fromJson(
          Map<String, dynamic>.from(jsonDecode(s) as Map));
      entries[entry.coinId] = entry;
    }
    state = state.copyWith(entries: entries);
  }

  Future<void> _saveEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList =
        state.entries.values.map((e) => jsonEncode(e.toJson())).toList();
    await prefs.setStringList(_prefsKey, jsonList);
  }
}

final portfolioProvider =
    StateNotifierProvider<PortfolioNotifier, PortfolioState>(
  (ref) => PortfolioNotifier(),
);
```

- [ ] **Step 2: Run build_runner**

```bash
dart run build_runner build --delete-conflicting-outputs
```

Expected: `lib/providers/portfolio_provider.freezed.dart` created, no errors.

- [ ] **Step 3: Verify**

```bash
flutter analyze
```

Expected: No issues.

- [ ] **Step 4: Commit**

```bash
git add lib/providers/portfolio_provider.dart lib/providers/portfolio_provider.freezed.dart
git commit -m "feat: add PortfolioProvider with persistence"
```

---

## Task 3: PortfolioSection widget + CoinDetailScreen integration

**Files:**
- Create: `lib/widgets/portfolio_section.dart`
- Modify: `lib/screens/coin_detail_screen.dart`

- [ ] **Step 1: Create portfolio_section.dart**

Create `lib/widgets/portfolio_section.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/crypto_currency.dart';
import '../models/portfolio_entry.dart';
import '../providers/portfolio_provider.dart';

class PortfolioSection extends ConsumerWidget {
  final CryptoCurrency crypto;

  const PortfolioSection({super.key, required this.crypto});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entry = ref.watch(portfolioProvider).entries[crypto.id];
    final notifier = ref.read(portfolioProvider.notifier);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Colors.grey[300]!)),
      ),
      child: entry == null
          ? TextButton.icon(
              onPressed: () =>
                  _showEditSheet(context, notifier, null),
              icon: const Icon(Icons.add),
              label: const Text('加入持倉'),
            )
          : _PortfolioDetails(
              crypto: crypto,
              entry: entry,
              onEdit: () => _showEditSheet(context, notifier, entry),
            ),
    );
  }

  void _showEditSheet(
    BuildContext context,
    PortfolioNotifier notifier,
    PortfolioEntry? entry,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PortfolioEditSheet(
        coinId: crypto.id,
        symbol: crypto.symbol,
        notifier: notifier,
        initialQuantity: entry?.quantity,
        initialCost: entry?.avgCostPrice,
      ),
    );
  }
}

class _PortfolioDetails extends StatelessWidget {
  final CryptoCurrency crypto;
  final PortfolioEntry entry;
  final VoidCallback onEdit;

  const _PortfolioDetails({
    required this.crypto,
    required this.entry,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final currentValue = entry.currentValue(crypto.currentPrice);
    final pnlAmount = entry.pnlAmount(crypto.currentPrice);
    final pnlPercent = entry.pnlPercent(crypto.currentPrice);
    final isPositive = pnlAmount >= 0;
    final sign = isPositive ? '+' : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('我的持倉',
                style:
                    TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            TextButton(onPressed: onEdit, child: const Text('編輯')),
          ],
        ),
        _Row('持有數量',
            '${entry.quantity} ${crypto.symbol.toUpperCase()}'),
        _Row('成本價', '\$${entry.avgCostPrice.toStringAsFixed(2)}'),
        _Row('現值', '\$${currentValue.toStringAsFixed(2)}'),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('損益',
                  style:
                      TextStyle(color: Colors.grey[600], fontSize: 13)),
              Text(
                '$sign\$${pnlAmount.toStringAsFixed(2)}  ($sign${pnlPercent.toStringAsFixed(2)}%)',
                style: TextStyle(
                  color: isPositive ? Colors.green : Colors.red,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  const _Row(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(color: Colors.grey[600], fontSize: 13)),
          Text(value, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }
}

class _PortfolioEditSheet extends StatefulWidget {
  final String coinId;
  final String symbol;
  final PortfolioNotifier notifier;
  final double? initialQuantity;
  final double? initialCost;

  const _PortfolioEditSheet({
    required this.coinId,
    required this.symbol,
    required this.notifier,
    this.initialQuantity,
    this.initialCost,
  });

  @override
  State<_PortfolioEditSheet> createState() => _PortfolioEditSheetState();
}

class _PortfolioEditSheetState extends State<_PortfolioEditSheet> {
  late final TextEditingController _qtyController;
  late final TextEditingController _costController;

  @override
  void initState() {
    super.initState();
    _qtyController = TextEditingController(
        text: widget.initialQuantity?.toString() ?? '');
    _costController = TextEditingController(
        text: widget.initialCost?.toString() ?? '');
  }

  @override
  void dispose() {
    _qtyController.dispose();
    _costController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialQuantity != null;
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isEditing ? '編輯持倉' : '加入持倉',
            style: const TextStyle(
                fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _qtyController,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: '持有數量 (${widget.symbol.toUpperCase()})',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _costController,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: '平均成本價 (USD)',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              final qty = double.tryParse(_qtyController.text);
              final cost = double.tryParse(_costController.text);
              if (qty != null && qty > 0 && cost != null && cost > 0) {
                widget.notifier.setEntry(widget.coinId, qty, cost);
                Navigator.pop(context);
              }
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple),
            child: const Text('儲存',
                style: TextStyle(color: Colors.white)),
          ),
          if (isEditing) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                widget.notifier.removeEntry(widget.coinId);
                Navigator.pop(context);
              },
              child: const Text('刪除持倉',
                  style: TextStyle(color: Colors.red)),
            ),
          ],
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: Add PortfolioSection to CoinDetailScreen**

In `lib/screens/coin_detail_screen.dart`, add the import:

```dart
import '../widgets/portfolio_section.dart';
```

In `CoinDetailScreen.build`, add `PortfolioSection` after `_StatsRow` in the body `Column`:

```dart
          _StatsRow(crypto: crypto),
          PortfolioSection(crypto: crypto),
```

The full `body` Column children become:

```dart
        children: [
          _Header(
            crypto: crypto,
            isPositive: isPositive,
            priceChange: priceChange,
          ),
          const SizedBox(height: 8),
          _ChartControlsRow(
            selectedRange: state.selectedRange,
            onRangeSelected: notifier.selectRange,
            isLine: state.isLine,
            onToggleChartType: notifier.toggleChartType,
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _ChartArea(
              state: state,
              onRetry: notifier.retry,
            ),
          ),
          _StatsRow(crypto: crypto),
          PortfolioSection(crypto: crypto),
        ],
```

- [ ] **Step 3: Verify**

```bash
flutter analyze
```

Expected: No issues.

- [ ] **Step 4: Commit**

```bash
git add lib/widgets/portfolio_section.dart lib/screens/coin_detail_screen.dart
git commit -m "feat: add PortfolioSection to CoinDetailScreen"
```

---

## Task 4: PortfolioScreen + HomeScreen third tab

**Files:**
- Create: `lib/screens/portfolio_screen.dart`
- Modify: `lib/screens/home_screen.dart`

- [ ] **Step 1: Create portfolio_screen.dart**

Create `lib/screens/portfolio_screen.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/crypto_currency.dart';
import '../providers/crypto_provider.dart';
import '../providers/portfolio_provider.dart';
import 'coin_detail_screen.dart';

class PortfolioScreen extends ConsumerWidget {
  const PortfolioScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final portfolioState = ref.watch(portfolioProvider);
    final cryptoState = ref.watch(cryptoProvider);

    if (portfolioState.entries.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.pie_chart_outline, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('尚無持倉',
                style: TextStyle(fontSize: 16, color: Colors.grey)),
            SizedBox(height: 8),
            Text('前往幣種詳情頁加入持倉',
                style: TextStyle(fontSize: 14, color: Colors.grey)),
          ],
        ),
      );
    }

    final allCoins = <String, CryptoCurrency>{
      for (final c in [
        ...cryptoState.cryptocurrencies,
        ...cryptoState.favorites,
      ])
        c.id: c,
    };

    double totalValue = 0;
    double totalCost = 0;
    for (final entry in portfolioState.entries.values) {
      final coin = allCoins[entry.coinId];
      if (coin != null) {
        totalValue += entry.currentValue(coin.currentPrice);
        totalCost += entry.quantity * entry.avgCostPrice;
      }
    }

    final totalPnl = totalValue - totalCost;
    final totalPnlPct =
        totalCost == 0 ? 0.0 : totalPnl / totalCost * 100;
    final isTotalPositive = totalPnl >= 0;
    final sign = isTotalPositive ? '+' : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          color: Colors.deepPurple.shade50,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('總市值',
                  style:
                      TextStyle(color: Colors.grey[600], fontSize: 13)),
              Text(
                '\$${totalValue.toStringAsFixed(2)}',
                style: const TextStyle(
                    fontSize: 28, fontWeight: FontWeight.bold),
              ),
              Row(
                children: [
                  Icon(
                    isTotalPositive
                        ? Icons.arrow_upward
                        : Icons.arrow_downward,
                    color: isTotalPositive ? Colors.green : Colors.red,
                    size: 14,
                  ),
                  Text(
                    '$sign\$${totalPnl.toStringAsFixed(2)}'
                    '  ($sign${totalPnlPct.toStringAsFixed(2)}%)',
                    style: TextStyle(
                      color: isTotalPositive ? Colors.green : Colors.red,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            children: portfolioState.entries.values
                .where((e) => allCoins.containsKey(e.coinId))
                .map((entry) {
              final coin = allCoins[entry.coinId]!;
              final val = entry.currentValue(coin.currentPrice);
              final pnlPct = entry.pnlPercent(coin.currentPrice);
              final isPos = pnlPct >= 0;
              return ListTile(
                leading: CircleAvatar(
                  backgroundImage: NetworkImage(coin.image),
                  backgroundColor: Colors.grey[200],
                ),
                title: Text(coin.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold)),
                subtitle: Text(
                  '${entry.quantity} ${coin.symbol.toUpperCase()}',
                  style: TextStyle(color: Colors.grey[600]),
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('\$${val.toStringAsFixed(2)}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold)),
                    Text(
                      '${isPos ? '+' : ''}${pnlPct.toStringAsFixed(2)}%',
                      style: TextStyle(
                        color: isPos ? Colors.green : Colors.red,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => CoinDetailScreen(crypto: coin)),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}
```

- [ ] **Step 2: Update HomeScreen to add Portfolio tab**

In `lib/screens/home_screen.dart`, add the import:

```dart
import '../screens/portfolio_screen.dart';
```

Change `TabController(length: 2, ...)` to `TabController(length: 3, ...)`:

```dart
    _tabController = TabController(length: 3, vsync: this);
```

Add the third tab in the `TabBar`:

```dart
          tabs: const [
            Tab(text: 'Top Coins'),
            Tab(text: 'Favorites'),
            Tab(text: 'Portfolio'),
          ],
```

Add `PortfolioScreen()` as the third child in `TabBarView`:

```dart
              children: [
                _buildCryptocurrencyList(),
                _buildFavoritesList(),
                const PortfolioScreen(),
              ],
```

- [ ] **Step 3: Verify**

```bash
flutter analyze
```

Expected: No issues.

- [ ] **Step 4: Run the app and verify manually**

```bash
flutter run
```

Verify:
1. HomeScreen has three tabs: Top Coins / Favorites / Portfolio
2. Portfolio tab shows empty state with "尚無持倉"
3. Tap a coin → CoinDetailScreen shows "加入持倉" button at bottom
4. Tap "加入持倉" → BottomSheet opens with quantity and cost fields
5. Enter valid values → tap 儲存 → section updates with持倉 data and P&L
6. Switch to Portfolio tab → coin appears with value and P&L%
7. Back to CoinDetailScreen → tap 編輯 → can update or delete
8. Deleting removes from both detail page and Portfolio tab
9. Hot restart → data persists (loaded from shared_preferences)

- [ ] **Step 5: Commit**

```bash
git add lib/screens/portfolio_screen.dart lib/screens/home_screen.dart
git commit -m "feat: add PortfolioScreen and Portfolio tab to HomeScreen"
```

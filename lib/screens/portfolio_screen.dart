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

    // Show loading indicator while coin prices are not yet available
    if (cryptoState.isLoading && cryptoState.cryptocurrencies.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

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

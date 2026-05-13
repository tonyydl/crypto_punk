import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:k_chart/flutter_k_chart.dart';
import '../models/crypto_currency.dart';
import '../providers/coin_detail_provider.dart';
import '../widgets/portfolio_section.dart';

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

class _ChartControlsRow extends StatelessWidget {
  final CoinDetailRange selectedRange;
  final ValueChanged<CoinDetailRange> onRangeSelected;
  final bool isLine;
  final VoidCallback onToggleChartType;

  const _ChartControlsRow({
    required this.selectedRange,
    required this.onRangeSelected,
    required this.isLine,
    required this.onToggleChartType,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: CoinDetailRange.values.map((range) {
              final isSelected = range == selectedRange;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () => onRangeSelected(range),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.deepPurple : Colors.grey[200],
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      range.label,
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.black87,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(16),
              // clipBehavior prevents inner pill from bleeding outside rounded corners
            ),
            clipBehavior: Clip.antiAlias,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: isLine ? null : onToggleChartType,
                  child: _ChartTypeButton(label: '折線', isSelected: isLine),
                ),
                GestureDetector(
                  onTap: isLine ? onToggleChartType : null,
                  child: _ChartTypeButton(label: 'K棒', isSelected: !isLine),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartTypeButton extends StatelessWidget {
  final String label;
  final bool isSelected;

  const _ChartTypeButton({required this.label, required this.isSelected});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isSelected ? Colors.deepPurple : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: isSelected ? Colors.white : Colors.black87,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          fontSize: 13,
        ),
      ),
    );
  }
}

class _ChartArea extends StatelessWidget {
  static final _chartStyle = ChartStyle();
  static final _chartColors = ChartColors();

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
    final klineData = state.rangeCache[state.selectedRange] ?? [];
    if (klineData.isEmpty) {
      return const Center(child: Text('No chart data available'));
    }
    // Note: k_chart only renders MA lines in candle mode (isLine: false)
    return KChartWidget(
      klineData,
      _chartStyle,
      _chartColors,
      isTrendLine: false,
      isLine: state.isLine,
      mainState: MainState.MA,
      secondaryState: SecondaryState.NONE,
      volHidden: false,
      isTapShowInfoDialog: false,
      maDayList: const [5, 10, 20],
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

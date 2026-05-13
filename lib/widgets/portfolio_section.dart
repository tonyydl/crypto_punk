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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Colors.grey[300]!)),
      ),
      child: entry == null
          ? TextButton.icon(
              onPressed: () => _showEditSheet(context, null),
              icon: const Icon(Icons.add),
              label: const Text('加入持倉'),
            )
          : _PortfolioDetails(
              crypto: crypto,
              entry: entry,
              onEdit: () => _showEditSheet(context, entry),
            ),
    );
  }

  void _showEditSheet(
    BuildContext context,
    PortfolioEntry? entry,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PortfolioEditSheet(
        coinId: crypto.id,
        symbol: crypto.symbol,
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

class _PortfolioEditSheet extends ConsumerStatefulWidget {
  final String coinId;
  final String symbol;
  final double? initialQuantity;
  final double? initialCost;

  const _PortfolioEditSheet({
    required this.coinId,
    required this.symbol,
    this.initialQuantity,
    this.initialCost,
  });

  @override
  ConsumerState<_PortfolioEditSheet> createState() =>
      _PortfolioEditSheetState();
}

class _PortfolioEditSheetState extends ConsumerState<_PortfolioEditSheet> {
  late final TextEditingController _qtyController;
  late final TextEditingController _costController;
  String? _errorText;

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
              border: OutlineInputBorder(),
            ),
          ),
          if (_errorText != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _errorText!,
                style: const TextStyle(color: Colors.red, fontSize: 13),
              ),
            ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () async {
              final qty = double.tryParse(_qtyController.text);
              final cost = double.tryParse(_costController.text);
              if (qty != null && qty > 0 && cost != null && cost > 0) {
                setState(() => _errorText = null);
                await ref.read(portfolioProvider.notifier).setEntry(
                    widget.coinId, qty, cost);
                if (context.mounted) Navigator.pop(context);
              } else {
                setState(() =>
                    _errorText = '請輸入有效的數量和成本價');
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
              onPressed: () async {
                await ref
                    .read(portfolioProvider.notifier)
                    .removeEntry(widget.coinId);
                if (context.mounted) Navigator.pop(context);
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

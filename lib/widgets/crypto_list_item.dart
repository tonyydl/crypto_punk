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
        leading: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (crypto.marketCapRank != null)
              SizedBox(
                width: 32,
                child: Text(
                  '#${crypto.marketCapRank}',
                  style: TextStyle(
                    color: Colors.grey[500],
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            CircleAvatar(
              backgroundImage: NetworkImage(crypto.image),
              backgroundColor: Colors.grey[200],
            ),
          ],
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
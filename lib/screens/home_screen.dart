import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/crypto_provider.dart';
import '../widgets/crypto_list_item.dart';
import 'portfolio_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with TickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  late TabController _tabController;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Crypto Punk',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.deepPurple,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'Coins'),
            Tab(text: 'Favorites'),
            Tab(text: 'Portfolio'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Search Bar — hidden on Portfolio tab
          if (_tabController.index != 2)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search all cryptocurrencies...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _debounce?.cancel();
                            _searchController.clear();
                            ref
                                .read(cryptoProvider.notifier)
                                .searchCryptocurrencies('');
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                  filled: true,
                  fillColor: Colors.grey[100],
                ),
                onChanged: (value) {
                  setState(() {}); // rebuild suffix icon
                  _debounce?.cancel();
                  _debounce = Timer(const Duration(milliseconds: 500), () {
                    ref
                        .read(cryptoProvider.notifier)
                        .searchCryptocurrencies(value);
                  });
                },
              ),
            ),
          // Tab View
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildCryptocurrencyList(),
                _buildFavoritesList(),
                const PortfolioScreen(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCryptocurrencyList() {
    final cryptoState = ref.watch(cryptoProvider);
    final cryptoNotifier = ref.read(cryptoProvider.notifier);

    if (cryptoState.isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (cryptoState.error.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'Error: ${cryptoState.error}',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 16,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => cryptoNotifier.refresh(),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final cryptocurrencies = cryptoNotifier.filteredCryptocurrencies;

    if (cryptocurrencies.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'No cryptocurrencies found',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 16,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => cryptoNotifier.refresh(),
      child: ListView.builder(
        itemCount: cryptocurrencies.length + 1,
        itemBuilder: (context, index) {
          if (index < cryptocurrencies.length) {
            return CryptoListItem(crypto: cryptocurrencies[index]);
          }
          // Bottom: load more button or end indicator (search mode hides it)
          if (cryptoState.searchQuery.isNotEmpty) {
            return const SizedBox.shrink();
          }
          if (cryptoState.isLoadingMore) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (!cryptoState.hasMore) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: Text('已顯示所有幣種',
                    style: TextStyle(color: Colors.grey[500], fontSize: 13)),
              ),
            );
          }
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            child: OutlinedButton(
              onPressed: () => cryptoNotifier.loadMore(),
              child: const Text('載入更多'),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFavoritesList() {
    final cryptoState = ref.watch(cryptoProvider);
    final favorites = cryptoState.favorites;

    if (favorites.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.favorite_border,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'No favorites yet',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap the heart icon to add cryptocurrencies to your favorites',
              style: TextStyle(
                color: Colors.grey[500],
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: favorites.length,
      itemBuilder: (context, index) {
        return CryptoListItem(crypto: favorites[index]);
      },
    );
  }
}
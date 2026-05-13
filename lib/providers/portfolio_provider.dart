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
  late final Future<void> _initialized;

  PortfolioNotifier() : super(const PortfolioState()) {
    _initialized = _loadEntries();
  }

  PortfolioEntry? getEntry(String coinId) => state.entries[coinId];

  Future<void> setEntry(
      String coinId, double quantity, double avgCostPrice) async {
    await _initialized;
    final entry = PortfolioEntry(
      coinId: coinId,
      quantity: quantity,
      avgCostPrice: avgCostPrice,
    );
    state = state.copyWith(entries: {...state.entries, coinId: entry});
    await _saveEntries();
  }

  Future<void> removeEntry(String coinId) async {
    await _initialized;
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
      try {
        final entry = PortfolioEntry.fromJson(
            Map<String, dynamic>.from(jsonDecode(s) as Map));
        entries[entry.coinId] = entry;
      } catch (_) {
        // skip corrupt or incompatible entry
      }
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

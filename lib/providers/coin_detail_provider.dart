import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:k_chart/entity/k_line_entity.dart';
import 'package:k_chart/utils/data_util.dart';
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
  const factory CoinDetailState({
    @Default([]) List<KLineEntity> klineData,
    @Default(CoinDetailRange.day7) CoinDetailRange selectedRange,
    @Default(false) bool isLoading,
    String? error,
  }) = _CoinDetailState;
}

class CoinDetailNotifier extends StateNotifier<CoinDetailState> {
  final String coinId;

  CoinDetailNotifier(this.coinId) : super(const CoinDetailState()) {
    fetchOhlc(CoinDetailRange.day7);
  }

  Future<void> fetchOhlc(CoinDetailRange range) async {
    state = state.copyWith(isLoading: true, error: null, selectedRange: range);
    try {
      final data = await CryptoApiService.getOhlc(coinId, range.days);
      DataUtil.calculate(data);
      if (!mounted) return;
      state = state.copyWith(klineData: data, isLoading: false);
    } catch (e) {
      if (!mounted) return;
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

  void retry() => fetchOhlc(state.selectedRange);
}

final coinDetailProvider = StateNotifierProvider.family<
    CoinDetailNotifier, CoinDetailState, String>(
  (ref, coinId) => CoinDetailNotifier(coinId),
);

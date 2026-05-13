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

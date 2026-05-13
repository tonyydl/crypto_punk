// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'portfolio_entry.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PortfolioEntry _$PortfolioEntryFromJson(Map<String, dynamic> json) =>
    PortfolioEntry(
      coinId: json['coinId'] as String,
      quantity: (json['quantity'] as num).toDouble(),
      avgCostPrice: (json['avg_cost_price'] as num).toDouble(),
    );

Map<String, dynamic> _$PortfolioEntryToJson(PortfolioEntry instance) =>
    <String, dynamic>{
      'coinId': instance.coinId,
      'quantity': instance.quantity,
      'avg_cost_price': instance.avgCostPrice,
    };

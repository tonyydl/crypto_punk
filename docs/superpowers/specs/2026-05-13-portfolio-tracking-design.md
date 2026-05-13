# Portfolio Tracking — Design Spec

**Date:** 2026-05-13  
**Feature:** 投資組合追蹤（持有數量 + 成本價 + 損益計算）

---

## 概述

新增投資組合功能，讓使用者記錄每個幣的持有數量和平均成本價，並即時計算現值和損益。入口有兩處：幣種詳情頁的持倉區塊（編輯），以及新的 Portfolio Tab（總覽）。

---

## 架構

### 新增檔案

| 檔案 | 說明 |
|------|------|
| `lib/models/portfolio_entry.dart` | `PortfolioEntry` 資料模型（json_serializable） |
| `lib/models/portfolio_entry.g.dart` | 自動生成 |
| `lib/providers/portfolio_provider.dart` | `PortfolioState` (freezed) + `PortfolioNotifier` + provider |
| `lib/providers/portfolio_provider.freezed.dart` | 自動生成 |
| `lib/screens/portfolio_screen.dart` | Portfolio Tab 內容 widget |
| `lib/widgets/portfolio_section.dart` | `CoinDetailScreen` 用的持倉區塊 |

### 修改檔案

| 檔案 | 變更 |
|------|------|
| `lib/screens/home_screen.dart` | 新增第三個 Tab「Portfolio」 |
| `lib/screens/coin_detail_screen.dart` | 在 `_StatsRow` 下方加入 `PortfolioSection` |

---

## 資料模型

### `PortfolioEntry`（json_serializable）

```dart
@JsonSerializable()
class PortfolioEntry {
  final String coinId;
  final double quantity;
  final double avgCostPrice;
  
  // Computed helpers (not stored):
  double currentValue(double currentPrice) => quantity * currentPrice;
  double pnlAmount(double currentPrice) =>
      currentValue(currentPrice) - quantity * avgCostPrice;
  double pnlPercent(double currentPrice) =>
      (currentPrice - avgCostPrice) / avgCostPrice * 100;
}
```

### `PortfolioState`（freezed）

```dart
@freezed
class PortfolioState with _$PortfolioState {
  const factory PortfolioState({
    @Default({}) Map<String, PortfolioEntry> entries,  // coinId → entry
  }) = _PortfolioState;
}
```

### `PortfolioNotifier`（StateNotifier）

```dart
class PortfolioNotifier extends StateNotifier<PortfolioState> {
  void setEntry(String coinId, double quantity, double avgCostPrice);
  void removeEntry(String coinId);
  PortfolioEntry? getEntry(String coinId);
}
```

### 持久化

- `shared_preferences` key: `portfolio_entries`
- 格式：`List<String>`，每筆為 JSON (`PortfolioEntry.toJson()`)

---

## 狀態流程

```
PortfolioNotifier
  └── setEntry(coinId, qty, cost)  ←  PortfolioSection BottomSheet 儲存
  └── removeEntry(coinId)          ←  PortfolioSection BottomSheet 刪除
  └── getEntry(coinId)             ←  PortfolioSection + PortfolioScreen 讀取
```

現價來源：`cryptoProvider`（已有，不需新 API）

---

## UI

### A. `PortfolioSection`（加在 `CoinDetailScreen` `_StatsRow` 下方）

**無持倉：**
```
[+ 加入持倉]  （TextButton）
```

**有持倉：**
```
我的持倉                          [編輯]
持有數量    {quantity} {symbol}
成本價      ${avgCostPrice}
現值        ${currentValue}
損益        ${pnlAmount}  ({pnlPercent}%)   ← 綠/紅
```

點「加入持倉」或「編輯」→ `showModalBottomSheet`：
- TextField：持有數量（`TextInputType.numberWithOptions(decimal: true)`）
- TextField：平均成本價（USD）
- 「儲存」按鈕 → `portfolioNotifier.setEntry(...)`
- 「刪除持倉」按鈕（有持倉時才顯示）→ `portfolioNotifier.removeEntry(...)`

### B. `PortfolioScreen`（新 Portfolio Tab）

**有持倉時：**
```
總市值
$xxx,xxx.xx
損益  +/-$xxx.xx  (+/-xx.xx%)   ← 綠/紅

─── 持倉列表 ───
[幣圖]  幣名              持有數量
        現值    損益 %    ← 綠/紅
（點擊 → CoinDetailScreen）
```

**無持倉時：**
```
📊 尚無持倉
前往幣種詳情頁加入持倉
```

Portfolio 的現價需要對應的 `CryptoCurrency` 物件。取法：
- 遍歷 `portfolioState.entries`，從 `cryptoProvider.state.cryptocurrencies` 和 `cryptoProvider.state.favorites` 中找對應的 `CryptoCurrency`
- 若找不到（幣不在已載入清單中）→ 現價顯示「--」

### C. `HomeScreen` Tab 變更

```dart
TabController(length: 3, ...)  // 原本 2
tabs: ['Top Coins', 'Favorites', 'Portfolio']
```

---

## 不在本次範圍內

- 多幣種交易記錄（只記單一持倉均價）
- 歷史損益圖表
- 多幣種匯率（僅 USD）
- 雲端同步

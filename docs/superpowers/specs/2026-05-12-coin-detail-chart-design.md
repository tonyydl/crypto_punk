# Coin Detail Chart Screen — Design Spec

**Date:** 2026-05-12  
**Feature:** 幣種詳情頁（K 線圖 + 多時間範圍 + 市場數據）

---

## 概述

新增 `CoinDetailScreen`，讓使用者點擊任一幣種後進入詳情頁，查看 OHLC K 線圖、多時間範圍切換、市值與成交量。使用 `k_chart` 套件作為圖表引擎（專為加密貨幣設計，內建 K 棒 + 成交量）。

---

## 架構

### 導航流程

```
HomeScreen (TabBar: Top Coins / Favorites)
  └── CryptoListItem (tap)
        └── CoinDetailScreen  ← 新增
```

### 新增檔案

| 檔案 | 說明 |
|------|------|
| `lib/models/ohlc_data.dart` | OHLC 數據模型（json_serializable） |
| `lib/models/ohlc_data.g.dart` | 自動生成，勿手動編輯 |
| `lib/providers/coin_detail_provider.dart` | CoinDetailState (freezed) + CoinDetailNotifier |
| `lib/providers/coin_detail_provider.freezed.dart` | 自動生成，勿手動編輯 |
| `lib/screens/coin_detail_screen.dart` | 詳情頁 UI 主體 |

### 新增依賴

```yaml
# pubspec.yaml
dependencies:
  k_chart: ^0.6.0  # 加密貨幣 K 線圖套件
```

---

## 狀態管理

### `CoinDetailRange` enum

```dart
enum CoinDetailRange {
  day1,   // 1D → days=1
  day7,   // 7D → days=7
  day30,  // 30D → days=30
  day90,  // 90D → days=90
  year1,  // 1Y → days=365
}
```

### `CoinDetailState`（freezed）

```dart
@freezed
class CoinDetailState with _$CoinDetailState {
  factory CoinDetailState({
    @Default([]) List<KLineEntity> klineData,
    @Default(CoinDetailRange.day7) CoinDetailRange selectedRange,
    @Default(false) bool isLoading,
    String? error,
  });
}
```

### `CoinDetailNotifier`（StateNotifier）

- 建構時以 `coinId` 為參數，自動 fetch 預設範圍（7D）
- `selectRange(CoinDetailRange range)` — 切換範圍並重新 fetch
- 將 CoinGecko OHLC 陣列 `[timestamp, open, high, low, close]` 轉換成 `KLineEntity`

### Provider

```dart
final coinDetailProvider = StateNotifierProvider.family<
    CoinDetailNotifier, CoinDetailState, String>(
  (ref, coinId) => CoinDetailNotifier(coinId),
);
```

---

## API

### 新增端點（`CryptoApiService`）

```
GET /coins/{id}/ohlc?vs_currency=usd&days={days}
```

- 回傳：`List<List<num>>` — 每筆為 `[timestamp, open, high, low, close]`
- 免費 tier，有 rate limit，無需 API key
- `days=1` 時每筆間隔 30 分鐘；`days=7/30` 每 4 小時；`days=90/365` 每天

### 現有欄位直接使用（無需額外 call）

- `CryptoCurrency.marketCap` — 市值
- `CryptoCurrency.totalVolume` — 24h 成交量
- `CryptoCurrency.priceChangePercentage24h` — 24h 漲跌幅

---

## UI 佈局

```
AppBar: [← 返回]  {symbol} / {name}
──────────────────────────────────────
Header:
  [幣圖示]  ${currentPrice}
             ▲/▼ {priceChangePercentage24h}% (24h)

──────────────────────────────────────
TimeRange Selector:
  [1D]  [7D✓]  [30D]  [90D]  [1Y]

──────────────────────────────────────
KChart Widget
  - 預設 K 線（candle）模式
  - 支援手勢縮放 / 左右滑動
  - 底部顯示成交量 bar

──────────────────────────────────────
Stats Row（固定底部）:
  Market Cap          24h Volume
  ${marketCap}        ${totalVolume}
──────────────────────────────────────
```

---

## 狀態顯示

| 狀態 | 顯示行為 |
|------|----------|
| Loading | `CircularProgressIndicator` 置中於圖表區域 |
| Error | 錯誤訊息文字 + `Retry` 按鈕，點擊重新呼叫 fetch |
| 成功 | 完整 KChart + Stats |

切換時間範圍時，圖表區域顯示 loading 狀態（不清空已有數據，避免閃爍）。

---

## 不在本次範圍內

- 技術指標（MA、BOLL、KDJ）— k_chart 支援，但本次不啟用
- 折線 / K 棒模式切換按鈕 — 本次僅 K 棒
- 投資組合追蹤
- 價格提醒通知

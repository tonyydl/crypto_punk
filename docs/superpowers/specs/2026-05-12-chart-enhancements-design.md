# Chart Enhancements — Design Spec

**Date:** 2026-05-12  
**Feature:** K 線圖增強（折線/K棒切換 + MA5/10/20 指標）

---

## 概述

在現有 `CoinDetailScreen` 的圖表控制列加入兩項增強：
1. **折線 / K棒切換** — 右側 pill 按鈕，與時間範圍選擇同一行
2. **MA5 / MA10 / MA20 移動平均線** — 常駐顯示於圖表，k_chart 預設值剛好符合需求

---

## 架構

### 變更檔案

| 檔案 | 變更內容 |
|------|----------|
| `lib/providers/coin_detail_provider.dart` | `CoinDetailState` 加 `isLine` 欄位；`CoinDetailNotifier` 加 `toggleChartType()` |
| `lib/providers/coin_detail_provider.freezed.dart` | 重新生成 |
| `lib/screens/coin_detail_screen.dart` | `_TimeRangeSelector` 改名為 `_ChartControlsRow`，加切換按鈕；`_ChartArea` 更新參數 |

### 無需變更

- `CryptoApiService` — 不需要新 API
- `CryptoCurrency` model — 不影響
- `pubspec.yaml` — k_chart 已安裝

---

## 狀態管理

### `CoinDetailState` 新增欄位

```dart
@Default(false) bool isLine,  // false = K棒（預設）, true = 折線
```

### `CoinDetailNotifier` 新增方法

```dart
void toggleChartType() => state = state.copyWith(isLine: !state.isLine);
```

---

## UI 佈局

### `_ChartControlsRow`（原 `_TimeRangeSelector` 改名）

```
[1D] [7D✓] [30D] [90D] [1Y]        [折線 | K棒]
```

- 左側：時間範圍 pills（現有，不變）
- 右側：`Row` 包含兩顆 `GestureDetector` pill
  - 選中 = `Colors.deepPurple` 底 + 白字
  - 未選中 = `Colors.grey[200]` 底 + 黑字
  - `state.isLine` 為 true 時「折線」選中，false 時「K棒」選中
- 整行用 `Row(mainAxisAlignment: MainAxisAlignment.spaceBetween)` 排列

### `_ChartArea` 變更

```dart
// 舊
isLine: false,
mainState: MainState.NONE,

// 新
isLine: state.isLine,
mainState: MainState.MA,   // 啟用 MA5/10/20（k_chart ChartStyle 預設值）
```

---

## MA 指標

k_chart 的 `ChartStyle` 預設 MA 週期為 `[5, 10, 20]`，顏色預設為黃/藍/粉紅三色。無需額外設定，直接使用 `MainState.MA` 即可啟用。

---

## 不在本次範圍內

- BOLL、KDJ、MACD 等其他技術指標
- 使用者自訂 MA 週期
- MA 顯示/隱藏獨立開關

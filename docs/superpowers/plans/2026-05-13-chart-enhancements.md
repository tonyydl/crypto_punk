# Chart Enhancements Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a line/candle toggle button and MA5/10/20 indicators to the existing CoinDetailScreen chart.

**Architecture:** `CoinDetailState` gains an `isLine` boolean field; `CoinDetailNotifier` gains `toggleChartType()`. The existing `_TimeRangeSelector` widget is renamed `_ChartControlsRow` and extended with a two-pill toggle on its right side. `KChartWidget` parameters are updated to read `isLine` from state and enable `MainState.MA`.

**Tech Stack:** Flutter, Riverpod (StateNotifier), Freezed, k_chart

---

## File Map

| Action | File | Change |
|--------|------|--------|
| Modify | `lib/providers/coin_detail_provider.dart` | Add `isLine` field to `CoinDetailState`; add `toggleChartType()` to notifier |
| Modify | `lib/providers/coin_detail_provider.freezed.dart` | Regenerated |
| Modify | `lib/screens/coin_detail_screen.dart` | Rename `_TimeRangeSelector` → `_ChartControlsRow`, add toggle pills; update `_ChartArea` params |

---

## Task 1: Add isLine to CoinDetailState and toggleChartType to notifier

**Files:**
- Modify: `lib/providers/coin_detail_provider.dart`
- Modify: `lib/providers/coin_detail_provider.freezed.dart` (regenerated)

- [ ] **Step 1: Add `isLine` field to `CoinDetailState`**

In `lib/providers/coin_detail_provider.dart`, update `CoinDetailState` to add `isLine` as the last field:

```dart
@freezed
class CoinDetailState with _$CoinDetailState {
  const factory CoinDetailState({
    @Default({}) Map<CoinDetailRange, List<KLineEntity>> rangeCache,
    @Default(CoinDetailRange.day7) CoinDetailRange selectedRange,
    @Default(false) bool isLoading,
    String? error,
    @Default(false) bool isLine,
  }) = _CoinDetailState;
}
```

- [ ] **Step 2: Add `toggleChartType()` method to `CoinDetailNotifier`**

After the `retry()` method in `CoinDetailNotifier`, add:

```dart
  void toggleChartType() => state = state.copyWith(isLine: !state.isLine);
```

The notifier should now look like this at the bottom:

```dart
  void retry() => fetchOhlc(state.selectedRange);

  void toggleChartType() => state = state.copyWith(isLine: !state.isLine);

  String _friendlyError(Object e) {
    final msg = e.toString();
    if (msg.contains('429')) return '請求太頻繁，請稍候 30 秒後再試';
    if (msg.contains('SocketException') || msg.contains('connection')) {
      return '網路連線異常，請檢查網路後重試';
    }
    return '載入圖表失敗，請重試';
  }
}
```

- [ ] **Step 3: Run build_runner to regenerate freezed file**

```bash
dart run build_runner build --delete-conflicting-outputs
```

Expected: `lib/providers/coin_detail_provider.freezed.dart` updated, no errors.

- [ ] **Step 4: Verify**

```bash
flutter analyze
```

Expected: No issues.

- [ ] **Step 5: Commit**

```bash
git add lib/providers/coin_detail_provider.dart lib/providers/coin_detail_provider.freezed.dart
git commit -m "feat: add isLine state and toggleChartType to CoinDetailNotifier"
```

---

## Task 2: Update CoinDetailScreen with toggle UI and MA indicator

**Files:**
- Modify: `lib/screens/coin_detail_screen.dart`

- [ ] **Step 1: Update `CoinDetailScreen.build` to pass new props**

In `CoinDetailScreen.build`, replace the `_TimeRangeSelector(...)` call with `_ChartControlsRow(...)`:

```dart
          _ChartControlsRow(
            selectedRange: state.selectedRange,
            onRangeSelected: notifier.selectRange,
            isLine: state.isLine,
            onToggleChartType: notifier.toggleChartType,
          ),
```

The surrounding context (full `body` column) looks like:

```dart
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Header(
            crypto: crypto,
            isPositive: isPositive,
            priceChange: priceChange,
          ),
          const SizedBox(height: 8),
          _ChartControlsRow(
            selectedRange: state.selectedRange,
            onRangeSelected: notifier.selectRange,
            isLine: state.isLine,
            onToggleChartType: notifier.toggleChartType,
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _ChartArea(
              state: state,
              onRetry: notifier.retry,
            ),
          ),
          _StatsRow(crypto: crypto),
        ],
      ),
```

- [ ] **Step 2: Replace `_TimeRangeSelector` class with `_ChartControlsRow`**

Delete the entire `_TimeRangeSelector` class and replace it with `_ChartControlsRow` and a helper `_ChartTypeButton`:

```dart
class _ChartControlsRow extends StatelessWidget {
  final CoinDetailRange selectedRange;
  final ValueChanged<CoinDetailRange> onRangeSelected;
  final bool isLine;
  final VoidCallback onToggleChartType;

  const _ChartControlsRow({
    required this.selectedRange,
    required this.onRangeSelected,
    required this.isLine,
    required this.onToggleChartType,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: CoinDetailRange.values.map((range) {
              final isSelected = range == selectedRange;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () => onRangeSelected(range),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.deepPurple : Colors.grey[200],
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      range.label,
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.black87,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          GestureDetector(
            onTap: onToggleChartType,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _ChartTypeButton(label: '折線', isSelected: isLine),
                  _ChartTypeButton(label: 'K棒', isSelected: !isLine),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartTypeButton extends StatelessWidget {
  final String label;
  final bool isSelected;

  const _ChartTypeButton({required this.label, required this.isSelected});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isSelected ? Colors.deepPurple : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: isSelected ? Colors.white : Colors.black87,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          fontSize: 13,
        ),
      ),
    );
  }
}
```

- [ ] **Step 3: Update `_ChartArea` — enable `isLine` and `MainState.MA`**

In `_ChartArea.build`, replace the `KChartWidget(...)` call:

```dart
    return KChartWidget(
      klineData,
      _chartStyle,
      _chartColors,
      isTrendLine: false,
      isLine: state.isLine,
      mainState: MainState.MA,
      secondaryState: SecondaryState.NONE,
      volHidden: false,
      isTapShowInfoDialog: false,
    );
```

- [ ] **Step 4: Verify**

```bash
flutter analyze
```

Expected: No issues.

- [ ] **Step 5: Run the app and verify manually**

```bash
flutter run
```

Verify:
1. Time range pills and toggle appear on same row
2. Default shows K棒 selected (deepPurple), 折線 unselected
3. Tapping 折線 switches to line chart, toggle highlight moves
4. Tapping K棒 switches back to candle chart
5. MA5/MA10/MA20 lines visible on K棒 and 折線 charts
6. Switching time range preserves the current chart type (line or candle)
7. Back navigation to home list works correctly

- [ ] **Step 6: Commit**

```bash
git add lib/screens/coin_detail_screen.dart
git commit -m "feat: add line/candle toggle and MA5/10/20 to chart controls"
```

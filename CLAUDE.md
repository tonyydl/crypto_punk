# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
# Run the app
flutter run

# Run tests
flutter test

# Run a single test file
flutter test test/widget_test.dart

# Lint / static analysis
flutter analyze

# Regenerate code (freezed + json_serializable)
dart run build_runner build --delete-conflicting-outputs

# Watch mode for code generation during development
dart run build_runner watch --delete-conflicting-outputs
```

## Architecture

This is a Flutter cryptocurrency tracker app using **Riverpod** for state management, **Dio** for HTTP, and **Freezed** + **json_serializable** for data classes and code generation.

```
lib/
  main.dart                    # App entry point, wraps app in ProviderScope
  models/
    crypto_currency.dart       # @JsonSerializable data class (hand-written)
    crypto_currency.g.dart     # Generated — do not edit
  providers/
    crypto_provider.dart       # CryptoState (@freezed) + CryptoNotifier (StateNotifier)
    crypto_provider.freezed.dart  # Generated — do not edit
  services/
    crypto_api_service.dart    # Static Dio client hitting CoinGecko API v3
  screens/
    home_screen.dart           # ConsumerStatefulWidget with TabBar (Top Coins / Favorites)
  widgets/
    crypto_list_item.dart      # Reusable list row widget
```

### State flow

`CryptoNotifier` (a `StateNotifier<CryptoState>`) is the single source of truth. `CryptoState` is a `@freezed` class holding the coin list, favorites, loading/error state, and search query. The notifier calls `CryptoApiService` (static methods, shared `Dio` instance) and persists favorites via `shared_preferences` using URI query-string encoding.

### Code generation

`CryptoCurrency` uses `json_annotation` / `json_serializable` — its generated file is `crypto_currency.g.dart`. `CryptoState` uses `freezed` — its generated file is `crypto_provider.freezed.dart`. Always run `build_runner` after modifying annotated classes.

### External API

CoinGecko public API (`https://api.coingecko.com/api/v3`). No API key required for the free tier. Rate limits apply — the search flow first tries `/coins/markets?ids=<query>`, then falls back to `/search` + a second `/coins/markets` call.

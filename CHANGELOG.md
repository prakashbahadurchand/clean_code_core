## 1.1.0

* **GraphQL Support** (Ferry or any `gql` client, no new dependencies):
  * Added `BaseGraphQLRemoteSource` with `execute` and `watch`, which unwrap errors and select non-null data. Clients plug in through `GraphQLPayload`; raw `Link` responses are adapted by `.payloads`.
  * Added `BaseRemoteRepository` with `safeCall`, `safeMappedCall`, `safeMappedListCall`, `safeMappedStream`, and an overridable `mapFailure`.
  * Added `Mapper<M, E>` for model-to-entity conversion, with `.list` for collections.
  * Added the sealed `RemoteException` (`GraphQLRemoteException`, `EmptyDataException`).
* **Error Handling**:
  * Added `FailureMapper`, now used by `Result.fromAsync`, with support for GraphQL and `LinkException` errors.
  * Added optional `ServerFailure.code`, which keeps a GraphQL error's `extensions['code']`.
  * **Behavior change**: `SocketException`, `TlsException`, `HttpException` and `DioException` now map to specific failures instead of `UnexpectedFailure`.
  * **Fix**: Exceptions extending `AppException` now compare by value.
* **GraphQLLoggerLink**:
  * **Behavior change**: Logs in debug builds only; previously also in profile builds.
  * Redacts passwords, tokens and other sensitive values from variables and data, and no longer prints request headers when a link fails.
  * Logs GraphQL error codes and paths. Added `sensitiveKeys` and `output` options.
* **DevTools**:
  * **Fix**: `DevtoolsGraphqlLink` no longer swallows link errors; callers never saw them while the inspector was attached.
  * Rebuilt the GraphQL inspector: split view on wide screens, type/error/in-flight filters, live subscriptions, cancelled operations, HTTP status, headers, error codes, highlighted documents, and copy as JSON.
  * `DevtoolsGraphqlLink` redacts sensitive values and adds a summary of each operation to the Logger tab. `controller` is now optional.
  * Added `DevtoolsLogger.hookFlutterLogger()` and `FlutterLogger.onLog` to mirror app logs into the Logger tab.
  * **Fix**: Copied cURL commands are quoted correctly for the shell.
* **State Management**:
  * Added `BaseUiCubit.executeStream` for `Stream<Result<T>>`.
  * Added `UiFailure.failure` and `UiState.failureOrNull`, exposing the domain `Failure` behind an error message.
  * **Fix**: `BasePagingCubit` crashed on its first page, and could mix in a page superseded by `refresh()`.
* **Authentication**:
  * **Fix**: `AuthInterceptor` signs the user out only when the server rejects the session, not when a refresh or retry fails because of the network or a server error. Concurrent 401s now refresh the token once.
  * **Fix**: `AccountSwitcherService.saveAccount` now stores the account's tokens as the current credentials, and refreshed tokens are kept when switching.
  * **Behavior change**: `onAccountChanged` also runs when `saveAccount` activates a different account, and no longer runs when an inactive account is removed.
* **Docs**: Added GraphQL and DevTools walkthroughs to the README, and removed APIs that are not part of this package.

## 1.0.17

* **Dependency Cleanup & Upgrades**:
  * Removed 28 unused dependencies from `pubspec.yaml` for a leaner, more decoupled footprint.
  * Upgraded `flutter_pdfview` to `^2.0.0` and updated transitive dependencies across the package and `example/`.
* **Granular Barrel Exports**:
  * Added modular entry points (`network.dart`, `di.dart`, `form.dart`, `storage.dart`, `widgets.dart`, `admin.dart`, `devtools.dart`, `firebase.dart`, `services.dart`, `theme.dart`, `extensions.dart`, `utilities.dart`, `routing.dart`, `base.dart`, `blocs.dart`) alongside `clean_code_core.dart`.

## 1.0.16

* **Rebrand & Pure Package Conversion**:
  * Rebranded package and symbols from `flutter_prakash_core` (`FpCore`, `FpDI`, `FpRouteGuard`, `FpEffect`, etc.) to `clean_code_core` (`CleanCodeCore`, `CleanCodeDI`, `CleanCodeRouteGuard`, `CleanCodeEffect`, etc.).
  * Converted from a hybrid Flutter plugin to a pure Flutter pub.dev package by removing `android/`, `ios/`, `lib/src/plugins/`, and the `flutter.plugin` configuration.

## 1.0.15

* **Flutter 3.47.9 Compatibility**: Reverted `material_ui` imports back to `package:flutter/material.dart`.
* **ReactiveTextField**: Added `errorBuilder` and `decoration` parameters for per-field error widget and decoration customization.

## 1.0.14

* **Material UI Migration**: Migrated all `package:flutter/material.dart` imports across `lib/`, `test/`, and `example/` to `package:material_ui/material_ui.dart`.

## 1.0.13

* **Secure Storage Abstraction**: Added `SecureStorage` contract, `CleanCodeSecureStorage` facade, `FlutterSecureStorageClient`, and `CleanCodeStorageKeys` under `src/storage/`. Provides a testable, injectable facade with safe Android KeyStore and iOS keychain defaults. Purely additive; no existing API changed.

## 1.0.12

* **Enterprise Admin Dashboard Framework**:
  * **Adaptive Layout Scaffold**: Added modular `AdminPanelScaffold` featuring collapsible desktop navigation rails, nested submenus, persistent top headers, user profile dropdowns, and mobile drawers.
  * **Domain Types & RBAC Navigation**: Added `AdminNavItem` supporting unique IDs, routes, role-based access control (RBAC), live badges, dividers, and hierarchical child menus.
  * **Theme & Style Defaults**: Added `AdminThemeConfig` with production-ready defaults (`AdminThemeConfig.defaultConfig()`) and `AdminTheme` InheritedWidget.
  * **Responsive Grid System**: Added `ResponsiveGridRow` and `ResponsiveGridCol` 12-column responsive layout engine and auto-adapting `ResponsiveGrid`.
  * **Enterprise KPI Metric Cards**: Added `MetricCard` with multi-variant styling, trend trajectories, inverted sentiment support, status badges, and skeleton shimmer loading.
  * **Standardized Page Headers**: Added `PageHeader` with interactive dynamic breadcrumbs, subtitles, and responsive action bar wrapping.
  * **Enterprise Tabular Wrapper**: Added `DataTableCard` with live search, filter slots, refresh controls, export actions, loading overlays, empty and error state builders.
* **Toast & Notification Engine**: Enhanced responsive viewport bounds, margins, and dismissal physics in `ToastOverlay`.
* **Example & Web Experience**:
  * Added custom enterprise web loader in `example/web/index.html` with animated progress bar and smooth frame-detection exit.
  * Complete showcase of `AdminPanelShellPage` and `AdminOverviewPage` with interactive mock business data and `ViewEditDeleteButton`.

## 1.0.11

* **Dependency Updates**: Upgraded packages across the core and example suite (`equatable` to `^3.0.0`, `file_picker` to `^13.1.0`, `home_widget` to `^0.10.0`, `skeletonizer` to `^3.0.0`).
* **Exports & Accessibility**: Exported `src` library and `pretty_dio_logger` through top-level entry point.
* **Example Enhancements**: Configured dependency overrides and upgraded dependencies for seamless interoperability.
* **Maintenance**: Excluded environment and local config files in `.pubignore`.

## 1.0.10

* **BLoC State Management Engine**: Integrated zero-boilerplate `BaseBloc`, `BaseCubit`, `BaseUiCubit`, `BaseFormCubit` (with reactive forms), and `BasePagingCubit`.
* **Single-Shot Side-Effects Channel**: Added `CleanCodeEffect` stream channel and `CleanCodeEffectListener` for handling Toasts, Navigation, and Dialogs.
* **Reactive Form & Validator Suite**: Declarative `Field<T>`, chained fluent `Validators`, and reactive UI components (`ReactiveTextField`, `ReactivePinCodeField`, etc.).
* **Supabase Suite**: Added `SupabaseEngine` supporting `supabase_flutter` v2.8+ Auth, Realtime DB, Postgrest CRUD, and Storage.
* **Firebase Suite**: Added unified `FirebaseEngine` manager initializing Auth, Firestore, Messaging, Crashlytics, Remote Config, Analytics, and Performance.
* **Hot App Restart Engine**: Added `AppRestartWrapper` enabling key-based hot app resets and cache re-initialization.
* **Design System & Theme Engine**: Added `AppThemeBuilder` with tokenized `AppColors`, `AppSpacing`, `AppRadii`, and `AppElevation`.
* **Clean Architecture Helpers**: Added `BaseRepository.safeCall<T>()` and `ResultToUiStateX.toUiState()` extension.
* **Interactive Example App**: Refactored example app with Clean Architecture, `LoginCubit`, `ExampleAuthGuard`, and 4 interactive BLoC engine tabs.

## 0.0.1

* Ultimate Enterprise Multi-App Core Engine & Hybrid Plugin Framework.
* Core: `Result<T, Failure>`, `AsyncValue<T>`, exceptions, extensions, logger, GetIt DI.
* REST (Dio) engine with auth-token injection & retry; GraphQL HTTP + WS engine.
* Firebase (Auth, Firestore, FCM, Crashlytics, Analytics, Remote Config) & Supabase engines.
* AdMob monetization: banner, interstitial, rewarded, native ads with bundled test IDs.
* Media engine: audio player, PDF viewer, image picker & compressor.
* Maps & location: `flutter_map` wrapper, marker clustering, permission + location services.
* Storage: typed key-value (`shared_preferences`) and object store (`hive_ce`).
* Typed native bridge (`IPrakashNativeBridge`) with Android (Kotlin) and iOS (Swift) handlers:
  platform version, device model, current location.
* Services: deep links, share, home widgets, speech-to-text, QR, notifications, permissions, device info.
* Theme & UI: M3 theme builder, design tokens, universal image loader, shimmers, paginated lists.
* Full-featured example app covering every engine.
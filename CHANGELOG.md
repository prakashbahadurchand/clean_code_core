## 2.0.0

* **Flutter 3.50**:
  * **Breaking change**: Requires Flutter 3.50.1 and Dart 3.14 or later.
  * **Breaking change**: Uses `material_ui` instead of the deprecated `package:flutter/material.dart`. Types such as `ThemeData` differ between the two, so migrate your app with `dart fix --apply --code=migrate_design_widgets`.
  * Upgraded to `bloc` 9.2.3 and `flutter_bloc` 9.1.4.
  * The example builds with Android Gradle Plugin 9.3.1, Gradle 9.5.0 and Kotlin 2.4.20.
  * Android apps need `minSdk = 28`, as `flutter_pdfview` 2 requires. This was already the case and is now documented.
  * Declares Android, iOS and web support; pub.dev listed Android only.
  * No longer uses `dart:io` on the web: `FilePreviewContainer` shows picked images there, and the App Data tab explains that it is unavailable.
* **Widgets**:
  * **Fix**: `LoadingOverlay` now blocks back navigation, as documented.
  * **Fix**: Desktop toasts can be swiped away in both directions; right-aligned ones only moved toward the center.
  * **Fix**: Long lists scroll inside `showAppBottomSheet` instead of overflowing.
  * **Fix**: `ReactiveSwitch` shows its validation error.
* **DevTools**:
  * **Fix**: `DevtoolsNetworkInspectorInterceptor` redacts passwords, tokens and other sensitive values from URLs, bodies and extras, not only from some headers. Add your own field names with `sensitiveKeys`.
* **Firebase**:
  * **Fix**: `FirebaseCloudMessagingManager.initialize` takes `onBackgroundMessage`; it used to replace the app's own background handler.
* **Forms**:
  * **Fix**: The `email` validator no longer says "Email Address address" for fields named that way.
* **Extensions**:
  * **Fix**: `num.compact` returns `1.0M` for 999,950 instead of `1000.0K`.

## 1.1.0

* **GraphQL Support** (Ferry or any `gql` client, no new dependencies):
  * Added `BaseGraphQLRemoteSource` with `execute` and `watch`, which unwrap errors and select non-null data. Clients plug in through `GraphQLPayload`; raw `Link` responses are adapted by `.payloads`.
  * Added `BaseRemoteRepository` with `safeCall`, `safeMappedCall`, `safeMappedListCall`, `safeMappedStream`, and an overridable `mapFailure`.
  * Added `Mapper<M, E>` for model-to-entity conversion, with `.list` for collections.
  * Added the sealed `RemoteException` (`GraphQLRemoteException`, `EmptyDataException`).
  * Added `GraphQLAuthLink`, which attaches the access token, refreshes it once for all rejected operations, resends them, and calls `onSessionExpired` only when the refresh is refused.
  * `execute` times out after 30 seconds by default (`timeout`).
  * Added `BaseRemoteRepository.failureCodes` to map backend error codes, and the `onError` hook to report errors.
  * Added `FakeLink` in the new `testing.dart` entry point.
* **Error Handling**:
  * Added `FailureMapper`, now used by `Result.fromAsync`, with support for GraphQL and `LinkException` errors.
  * Added optional `ServerFailure.code`, which keeps a GraphQL error's `extensions['code']`.
  * Field errors of GraphQL validation errors and of HTTP 400/422 responses are kept in `ValidationFailure.errors`.
  * **Behavior change**: `SocketException`, `TlsException`, `HttpException` and `DioException` now map to specific failures instead of `UnexpectedFailure`.
  * **Fix**: Exceptions extending `AppException` now compare by value.
* **GraphQLLoggerLink**:
  * **Behavior change**: Logs in debug builds only; previously also in profile builds.
  * Redacts passwords, tokens and other sensitive values from variables and data, and no longer prints request headers when a link fails.
  * Logs GraphQL error codes and paths. Added `enabled`, `sensitiveKeys` and `onLog` options.
* **DevTools**:
  * **Fix**: `DevtoolsGraphqlLink` no longer swallows link errors; callers never saw them while the inspector was attached.
  * Rebuilt the GraphQL inspector: split view on wide screens, type/error/in-flight filters, live subscriptions, cancelled operations, HTTP status, headers, error codes, highlighted documents, and copy as JSON.
  * `DevtoolsGraphqlLink` redacts sensitive values and adds a summary of each operation to the Logger tab. `controller` is now optional.
  * Added `DevtoolsLogger.hookFlutterLogger()` and `FlutterLogger.onLog` to mirror app logs into the Logger tab.
  * **Fix**: Copied cURL commands are quoted correctly for the shell.
  * The Logger tab shows time, level and tag, colored by level.
  * **Fix**: Editing a string list in the Preferences tab failed to save, and saving reformatted stored JSON.
  * **Fix**: Changing a filter in the App Data tab emptied open folders.
  * **Fix**: Custom options registered after `load()` ignored their saved value.
* **State Management**:
  * Added `BaseUiCubit.executeStream` for `Stream<Result<T>>`.
  * Added `UiFailure.failure` and `UiState.failureOrNull`, exposing the domain `Failure` behind an error message.
  * `BaseUiCubit` ignores stale responses, turns thrown errors into failures, and has `retry()`, `onFailure`, an optional initial state, and `showLoading`/`keepDataOnLoading` for pull-to-refresh.
  * Added `BasePaginatedCubit` for cursor- or offset-based lists, with `keyOf` deduplication, `PagingInfo` and `PaginatedResult`. `BasePagingCubit` is built on it, and `PagingListView` shows both.
  * Added `ModelFormCubit` for forms that edit one model: dirty and touched tracking, server field errors, and `reset()`.
  * Added `UiSelector`, `UiDataSelector`, `FormFieldSelector`, `context.isUiLoading` and `context.selectUiData` for selective rebuilds, and `UiStateBuilder.onRetry`.
  * Added `SafeEmitMixin`, `EffectEmitterMixin`, `RequestGuardMixin` and `DebouncedActionMixin`.
  * Added the sealed `UiEffect` for the built-in effects, and `HapticEffect`.
  * **Behavior change**: `CleanCodeEffectListener` without `onEffect` now shows `ShowDialogEffect`, which it used to ignore.
  * **Fix**: `BaseBloc.handleResult` no longer stays in loading when the call throws.
  * **Fix**: `BasePagingCubit` crashed on its first page, and could mix in a page superseded by `refresh()`.
  * **Fix**: `PaginatedListView`, `PaginatedGridView` and `PaginatedSliverList` never loaded their first page. Paging now also stops after a short page, and `insertItem`/`updateItem`/`removeItem` no longer cause pages to be fetched twice.
  * **Fix**: Clearing a paginated search also clears its text, and typing back to the applied query cancels the pending search.
  * **Fix**: `PagingListView` loads on when a page is shorter than the screen, and offers a retry when a later page fails.
  * Failed pages throw `PageLoadException`, which carries the `Failure`. `PaginatedState.isEmpty` is true only after a successful load.
* **Forms**:
  * **Fix**: `Field.update(null)` clears a nullable field; it used to keep the old value.
  * **Fix**: `FormCubit` and `BaseFormCubit` ignore repeated submits, and end in failure instead of loading forever when the call throws.
  * **Fix**: `ReactiveDatePicker` crashed when today was outside its range. Its default range now starts in 1900.
  * **Fix**: `ReactiveSegmentedButton` could not change its value with `multiSelectionEnabled`; `ReactivePinCodeField` highlights the focused box and fits narrow screens.
  * **Behavior change**: `url` requires a host, `phone` at least 7 digits, `strongPassword` accepts any symbol, and `ipAddress` accepts compressed IPv6.
* **Admin**:
  * **Fix**: `AdminPanelScaffold` reported and highlighted the wrong destination when roles hid an item, or when the menu had headers or dividers on mobile.
  * **Behavior change**: An empty `currentUserRoles` hides restricted items instead of showing all of them. Roles now also apply to child items.
  * `AdminNavItem.route` of child items and `AdminBreadcrumbItem.route` now navigate when there is no `onTap`.
  * **Fix**: `context.screenWidth` and `context.screenHeight` did not compile when importing the whole package.
  * **Fix**: `ViewEditDeleteButton` never deletes without confirmation.
* **Widgets**:
  * **Fix**: `FilePreviewContainer` opens network and asset PDFs, and shows an error when one fails to load.
  * **Fix**: `InAppWebViewContainer` no longer replaces a working page with an error when only an image or script fails.
  * **Fix**: `showAppPromptDialog` used its controller after disposing it.
  * **Fix**: `DebugBanner` no longer forces right-to-left apps to left-to-right.
  * **Fix**: `AppAvatar` falls back to the initials when its image fails, `AppCard` shows its ripple, and long texts no longer overflow `AppSectionHeader` and `AppKeyValueRow`.
* **Storage, Routing & Firebase**:
  * **Fix**: `BasePrefs` returned the default for string lists after an app restart.
  * **Fix**: A `CleanCodeRouteGuard` that throws denies access instead of leaving navigation hanging.
  * **Fix**: Initializing `FirebaseCrashlyticsManager` twice made its error handlers call themselves forever.
* **Authentication**:
  * **Fix**: `AuthInterceptor` signs the user out only when the server rejects the session, not when a refresh or retry fails because of the network or a server error. Concurrent 401s now refresh the token once.
  * **Fix**: `AccountSwitcherService.saveAccount` now stores the account's tokens as the current credentials, and refreshed tokens are kept when switching.
  * **Behavior change**: `onAccountChanged` also runs when `saveAccount` activates a different account, and no longer runs when an inactive account is removed.
* **Docs**: Added GraphQL and DevTools walkthroughs to the README, and removed APIs that are not part of this package.
* **Example**: Tokens moved to secure storage, sessions survive a restart, the auth guard no longer allows access on errors, and ads consent no longer delays the first frame.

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
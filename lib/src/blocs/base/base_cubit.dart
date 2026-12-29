import 'package:flutter_bloc/flutter_bloc.dart';

import 'clean_code_effects.dart';
import 'cubit_mixins.dart';

/// Enterprise base Cubit with lifecycle-safe emit and one-shot side-effect stream.
///
/// ### Features:
/// - [safeEmit] — guards against `emit` after `close()` to prevent `StateError`.
/// - [emitEffect] — fires one-shot side-effects (toasts, navigation) via [effectStream].
/// - [effectStream] — consumed by [CleanCodeEffectListener] widget in the UI layer.
///
/// ### Usage:
/// ```dart
/// @injectable
/// class SettingsCubit extends BaseCubit<SettingsState> {
///   SettingsCubit() : super(const SettingsState());
///
///   void toggleDarkMode(bool value) {
///     safeEmit(state.copyWith(isDarkMode: value));
///     emitEffect(ShowToastEffect(value ? 'Dark mode on' : 'Dark mode off'));
///   }
/// }
/// ```
abstract class BaseCubit<S> extends Cubit<S>
    with SafeEmitMixin<S>, EffectEmitterMixin<CleanCodeEffect>
    implements CleanCodeEffectEmitter {
  BaseCubit(super.initialState);

  /// Stream of one-shot side-effects consumed by [CleanCodeEffectListener].
  @override
  Stream<CleanCodeEffect> get effectStream => effects;
}

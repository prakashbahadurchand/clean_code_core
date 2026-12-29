import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Base class for all side-effects emitted by [BaseCubit].
///
/// Side-effects are one-shot signals (toasts, navigation, dialogs) that
/// should NOT be part of the BLoC state tree — they fire once and are consumed.
abstract class CleanCodeEffect {
  const CleanCodeEffect();
}

/// The effects this package handles itself. Sealed, so a `switch` over a
/// [UiEffect] is checked for completeness; app-specific effects extend
/// [CleanCodeEffect].
sealed class UiEffect extends CleanCodeEffect {
  const UiEffect();
}

/// Emits a toast/snackbar message to the UI layer.
///
/// ```dart
/// emitEffect(const ShowToastEffect('Item saved successfully!'));
/// ```
class ShowToastEffect extends UiEffect {
  final String message;
  const ShowToastEffect(this.message);

  @override
  String toString() => 'ShowToastEffect($message)';
}

/// Emits a navigation signal to the UI layer.
class NavigateEffect extends UiEffect {
  final String route;
  final Object? arguments;
  const NavigateEffect(this.route, {this.arguments});

  @override
  String toString() => 'NavigateEffect($route)';
}

/// Emits a dialog show signal to the UI layer.
class ShowDialogEffect extends UiEffect {
  final String title;
  final String message;
  const ShowDialogEffect({required this.title, required this.message});

  @override
  String toString() => 'ShowDialogEffect($title: $message)';
}

/// Strength of a [HapticEffect].
enum HapticType { selection, light, medium, heavy }

/// Emits a haptic feedback signal to the UI layer.
class HapticEffect extends UiEffect {
  final HapticType type;
  const HapticEffect([this.type = HapticType.light]);

  @override
  String toString() => 'HapticEffect(${type.name})';
}

/// Interface for components (such as [BaseCubit] and [BaseBloc]) that emit one-shot [CleanCodeEffect] instances.
abstract interface class CleanCodeEffectEmitter {
  /// Stream of one-shot side-effects consumed by [CleanCodeEffectListener].
  Stream<CleanCodeEffect> get effectStream;
}

/// Callback signature for handling [CleanCodeEffect] instances.
typedef EffectHandler = void Function(
  BuildContext context,
  CleanCodeEffect effect,
);

/// A widget that listens to the `effectStream` of a [BaseCubit] or [BaseBloc] and fires
/// one-shot side-effects (toasts, navigation, dialogs) without polluting BLoC state.
///
/// ### Usage:
/// ```dart
/// CleanCodeEffectListener(
///   cubit: myCubit,
///   onEffect: (context, effect) => switch (effect) {
///     ShowToastEffect(:final message) => showToast(message),
///     NavigateEffect(:final route) => navigate(route),
///     _ => null,
///   },
///   child: const MyView(),
/// )
/// ```
///
/// ### Default Toast Handler:
/// ```dart
/// CleanCodeEffectListener.fromCubit(
///   cubit: myCubit,
///   child: const MyView(),
/// )
/// ```
class CleanCodeEffectListener extends StatefulWidget {
  /// The cubit or bloc whose `effectStream` to listen to.
  /// Can be any [CleanCodeEffectEmitter] or dynamic object exposing a `Stream<CleanCodeEffect> get effectStream`.
  final dynamic cubit;

  /// Custom effect handler. If null, uses default toast handling.
  final EffectHandler? onEffect;

  /// The child widget.
  final Widget child;

  const CleanCodeEffectListener({
    super.key,
    required this.cubit,
    this.onEffect,
    required this.child,
  });

  /// Factory constructor that provides default [ShowToastEffect] handling
  /// via [ScaffoldMessenger].
  factory CleanCodeEffectListener.fromCubit({
    Key? key,
    required dynamic cubit,
    EffectHandler? onEffect,
    required Widget child,
  }) {
    return CleanCodeEffectListener(
      key: key,
      cubit: cubit,
      onEffect: onEffect,
      child: child,
    );
  }

  @override
  State<CleanCodeEffectListener> createState() =>
      _CleanCodeEffectListenerState();
}

class _CleanCodeEffectListenerState extends State<CleanCodeEffectListener> {
  StreamSubscription<CleanCodeEffect>? _subscription;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void didUpdateWidget(covariant CleanCodeEffectListener oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cubit != widget.cubit) {
      _unsubscribe();
      _subscribe();
    }
  }

  void _subscribe() {
    final cubit = widget.cubit;
    if (cubit != null) {
      try {
        final Stream<CleanCodeEffect>? stream = cubit is CleanCodeEffectEmitter
            ? cubit.effectStream
            : (cubit as dynamic).effectStream as Stream<CleanCodeEffect>?;
        if (stream != null) {
          _subscription = stream.listen(_handleEffect);
        }
      } catch (e) {
        // In debug mode, surface the error so developers notice wrong cubit types.
        assert(
          () {
            debugPrint(
              'CleanCodeEffectListener: cubit ${cubit.runtimeType} does not expose '
              'effectStream — $e',
            );
            return true;
          }(),
          'CleanCodeEffectListener received a cubit that does not expose effectStream.',
        );
      }
    }
  }

  void _handleEffect(CleanCodeEffect effect) {
    if (!mounted) return;

    if (widget.onEffect != null) {
      widget.onEffect!(context, effect);
      return;
    }

    if (effect is! UiEffect) return;
    switch (effect) {
      case ShowToastEffect(:final message):
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(message),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 2),
            ),
          );
      case NavigateEffect(:final route, :final arguments):
        unawaited(Navigator.of(context).pushNamed(route, arguments: arguments));
      case ShowDialogEffect(:final title, :final message):
        unawaited(
          showDialog<void>(
            context: context,
            builder: (context) => AlertDialog(
              title: Text(title),
              content: Text(message),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(MaterialLocalizations.of(context).okButtonLabel),
                ),
              ],
            ),
          ),
        );
      case HapticEffect(:final type):
        unawaited(switch (type) {
          HapticType.selection => HapticFeedback.selectionClick(),
          HapticType.light => HapticFeedback.lightImpact(),
          HapticType.medium => HapticFeedback.mediumImpact(),
          HapticType.heavy => HapticFeedback.heavyImpact(),
        });
    }
  }

  void _unsubscribe() {
    unawaited(_subscription?.cancel());
    _subscription = null;
  }

  @override
  void dispose() {
    _unsubscribe();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

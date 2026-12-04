import 'dart:async';

import 'package:flutter/widgets.dart';

import 'package:controlled_app_lock/src/app_lock_lifecycle_observer.dart';
import 'package:controlled_app_lock/src/app_lock_screen_exemption.dart';
import 'package:controlled_app_lock/src/app_lock_state.dart';
import 'package:controlled_app_lock/src/app_lock_suppression.dart';
import 'package:controlled_app_lock/src/app_lock_suppression_mode.dart';
import 'package:controlled_app_lock/src/app_lock_exemption_lifecycle_policy.dart';

/// Controls application lock state, inactivity timeouts, lifecycle locking,
/// task suppressions, and screen-level exemptions.
class AppLockController {
  AppLockState _state;

  final StreamController<AppLockState> _stateStreamController = StreamController<AppLockState>.broadcast();

  final StreamController<bool> _screenExemptionStreamController = StreamController<bool>.broadcast();

  final Map<int, AppLockSuppressionMode> _activeSuppressions = {};
  final Set<int> _activeScreenExemptions = {};

  int _nextSuppressionId = 0;
  int _nextScreenExemptionId = 0;

  bool _wasBackgrounded = false;

  Duration? _idleTimeout;
  Timer? _idleTimer;

  late final AppLockLifecycleObserver _lifecycleObserver = AppLockLifecycleObserver(onStateChanged: _handleLifecycleStateChanged);

  /// Creates an [AppLockController] with an optional [exemptionLifecyclePolicy].
  AppLockController({this.exemptionLifecyclePolicy = AppLockExemptionLifecyclePolicy.ignoreBackgroundResumeLock}) : _state = AppLockState();

  /// The current lock and enablement state of the application.
  AppLockState get state => _state;

  /// A broadcast stream emitting updates whenever [state] changes.
  Stream<AppLockState> get stateStream => _stateStreamController.stream;

  /// Whether at least one screen exemption is currently active.
  bool get isScreenExempt => _activeScreenExemptions.isNotEmpty;

  /// A broadcast stream emitting `true` or `false` when screen exemption status changes.
  Stream<bool> get screenExemptionStream => _screenExemptionStreamController.stream;

  /// Determines how background-resume locking behaves while a screen is exempt.
  final AppLockExemptionLifecyclePolicy exemptionLifecyclePolicy;

  bool _lockedByBackgroundResume = false;

  /// Whether the lock screen should be displayed over an otherwise exempt screen.
  bool get shouldShowLockOnExemptScreen =>
      exemptionLifecyclePolicy == AppLockExemptionLifecyclePolicy.lockOnBackgroundResume && _state.isLocked && _lockedByBackgroundResume;

  void _emit(AppLockState newState) {
    _state = newState;
    _stateStreamController.add(newState);
  }

  /// Enables AppLock and starts the idle timer.
  void enable() {
    if (!_state.isEnabled) {
      _emit(_state.copyWith(isEnabled: true));
    }

    _resetIdleTimer();
  }

  /// Disables AppLock and cancels the idle timer.
  void disable() {
    _cancelIdleTimer();
    _lockedByBackgroundResume = false;

    if (_state.isEnabled) {
      _emit(_state.copyWith(isEnabled: false, isLocked: false));
    }
  }

  /// Immediately locks the application when AppLock is enabled.
  void lock() {
    if (!_state.isEnabled || _state.isLocked) return;

    _cancelIdleTimer();
    _lockedByBackgroundResume = false;
    _emit(_state.copyWith(isLocked: true));
  }

  /// Background-resume locking bypasses task suppression.
  void _lockForBackgroundResume() {
    _cancelIdleTimer();

    if (!_state.isEnabled) return;

    _lockedByBackgroundResume = true;

    if (_state.isEnabled && !_state.isLocked) {
      _emit(_state.copyWith(isLocked: true));
    }
  }

  /// Unlocks the application and restarts the idle timer.
  void unlock() {
    if (_state.isEnabled && _state.isLocked) {
      _lockedByBackgroundResume = false;
      _emit(_state.copyWith(isLocked: false));
      _resetIdleTimer();
    }
  }

  /// Registers a temporary task suppression using the given [mode].
  AppLockSuppression suppress(AppLockSuppressionMode mode) {
    final id = _nextSuppressionId++;
    _activeSuppressions[id] = mode;

    _resetIdleTimer();

    return AppLockSuppression(mode: mode, onRelease: () => _releaseSuppression(id));
  }

  /// Release only the matching suppression.
  void _releaseSuppression(int id) {
    final removed = _activeSuppressions.remove(id);

    if (removed == null) return;

    _resetIdleTimer();
  }

  /// Runs an asynchronous [task] while suppressing locking with [mode],
  /// automatically releasing the suppression when the task completes.
  Future<T> runWithSuppression<T>(AppLockSuppressionMode mode, Future<T> Function() task) async {
    final suppression = suppress(mode);

    try {
      return await task();
    } finally {
      suppression.release();
    }
  }

  /// Starts observing application lifecycle state changes.
  void startLifecycleObservation() {
    _lifecycleObserver.start();
  }

  /// Stops observing application lifecycle state changes without disposing the controller.
  void stopLifecycleObservation() {
    _lifecycleObserver.dispose();
  }

  /// Process app lifecycle changes.
  void _handleLifecycleStateChanged(AppLifecycleState state) {
    final ignoresLifecycle = _activeSuppressions.values.contains(AppLockSuppressionMode.ignoreLifecycle);

    if (ignoresLifecycle) return;

    final ignoreBackgroundResumeLock =
        isScreenExempt && exemptionLifecyclePolicy == AppLockExemptionLifecyclePolicy.ignoreBackgroundResumeLock;

    if (ignoreBackgroundResumeLock) {
      _wasBackgrounded = false;
      return;
    }

    if (state == AppLifecycleState.hidden || state == AppLifecycleState.paused) {
      _wasBackgrounded = true;
      _cancelIdleTimer();
      return;
    }

    if (state == AppLifecycleState.resumed) {
      _applyPendingLockIfNeeded();
    }
  }

  /// Apply the security lock after a background transition.
  void _applyPendingLockIfNeeded() {
    if (!_wasBackgrounded) return;

    _wasBackgrounded = false;
    _lockForBackgroundResume();
  }

  /// Registers a temporary screen exemption and returns a handle to release it.
  AppLockScreenExemption exemptScreen() {
    final id = _nextScreenExemptionId++;
    final wasExempt = isScreenExempt;

    _activeScreenExemptions.add(id);
    _resetIdleTimer();

    if (!wasExempt) {
      _screenExemptionStreamController.add(true);
    }

    return AppLockScreenExemption(
      onRelease: () {
        final wasExempt = isScreenExempt;
        final removed = _activeScreenExemptions.remove(id);

        if (!removed) return;

        if (wasExempt != isScreenExempt) {
          _screenExemptionStreamController.add(isScreenExempt);
        }

        _resetIdleTimer();
      },
    );
  }

  /// Configures the inactivity [timeout] duration, or disables it when `null`.
  void configureIdleTimeout(Duration? timeout) {
    if (timeout != null && timeout <= Duration.zero) {
      throw ArgumentError.value(timeout, 'timeout', 'Must be positive');
    }

    _idleTimeout = timeout;
    _resetIdleTimer();
  }

  /// Resets the inactivity timer in response to user interaction.
  void notifyUserActivity() {
    _resetIdleTimer();
  }

  void _cancelIdleTimer() {
    _idleTimer?.cancel();
    _lockedByBackgroundResume = false;
    _idleTimer = null;
  }

  void _resetIdleTimer() {
    _cancelIdleTimer();

    if (_idleTimeout == null || !_state.isEnabled || _state.isLocked || isScreenExempt || _activeSuppressions.isNotEmpty) {
      return;
    }

    _idleTimer = Timer(_idleTimeout!, _lockForIdleTimeout);
  }

  // Apply automatic locking after inactivity.
  void _lockForIdleTimeout() {
    _idleTimer = null;
    _lockedByBackgroundResume = false;

    if (!_state.isEnabled || _state.isLocked || isScreenExempt || _activeSuppressions.isNotEmpty) {
      return;
    }

    _emit(_state.copyWith(isLocked: true));
  }

  /// Cancels timers, stops lifecycle observation, and closes internal streams.
  Future<void> dispose() async {
    _cancelIdleTimer();
    _lifecycleObserver.dispose();

    _activeSuppressions.clear();
    _activeScreenExemptions.clear();
    _wasBackgrounded = false;

    await _stateStreamController.close();
    await _screenExemptionStreamController.close();
  }
}

/// A lightweight, developer-controlled AppLock package for Flutter.
///
/// Provides centralized lock state management, inactivity timeouts,
/// background-resume locking, task-based lock suppression, and
/// screen-level exemptions with zero third-party dependencies.
library;

export 'src/app_lock_state.dart';
export 'src/app_lock_controller.dart';
export 'src/app_lock_suppression.dart';
export 'src/app_lock_suppression_mode.dart';
export 'src/app_lock_gate.dart';
export 'src/app_lock_screen_exemption.dart';
export 'src/app_lock_exempt_scope.dart';
export 'src/app_lock_exemption_lifecycle_policy.dart';
export 'src/app_lock_controller_scope.dart';

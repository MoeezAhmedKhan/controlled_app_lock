enum AppLockSuppressionMode {
  deferLock, // Delays locking until the task finishes.
  ignoreLifecycle,

  /// Ignores lifecycle events during external UI flows.
}

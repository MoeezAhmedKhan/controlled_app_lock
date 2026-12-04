enum AppLockExemptionLifecyclePolicy {
  /// Do not lock when resuming from background on an exempt screen.
  ignoreBackgroundResumeLock,

  /// Lock when resuming from background on an exempt screen.
  lockOnBackgroundResume,
}

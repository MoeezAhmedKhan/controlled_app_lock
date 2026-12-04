class AppLockState {
  final bool isEnabled;
  final bool isLocked;

  AppLockState({this.isEnabled = false, bool isLocked = false})
    : isLocked = isEnabled && isLocked;

  AppLockState copyWith({bool? isEnabled, bool? isLocked}) {
    return AppLockState(
      isEnabled: isEnabled ?? this.isEnabled,
      isLocked: isLocked ?? this.isLocked,
    );
  }
}

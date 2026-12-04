class AppLockScreenExemption {
  final void Function() _onRelease;
  bool _isReleased = false;

  AppLockScreenExemption({required void Function() onRelease})
    : _onRelease = onRelease;

  void release() {
    if (_isReleased) return;

    _isReleased = true;
    _onRelease();
  }
}

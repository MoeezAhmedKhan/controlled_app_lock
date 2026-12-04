import 'package:controlled_app_lock/src/app_lock_suppression_mode.dart';

class AppLockSuppression {
  final AppLockSuppressionMode mode;
  final void Function() _onRelease;
  bool _isReleased = false;

  AppLockSuppression({required this.mode, required void Function() onRelease})
    : _onRelease = onRelease;

  void release() {
    if (_isReleased) return;
    _isReleased = true;
    _onRelease();
  }
}

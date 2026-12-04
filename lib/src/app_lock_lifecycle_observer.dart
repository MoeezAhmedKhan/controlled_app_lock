import 'package:flutter/widgets.dart';

class AppLockLifecycleObserver with WidgetsBindingObserver {
  final void Function(AppLifecycleState state) onStateChanged;
  bool _isObserving = false;

  AppLockLifecycleObserver({required this.onStateChanged});

  void start() {
    if (_isObserving) return;

    WidgetsBinding.instance.addObserver(this);
    _isObserving = true;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    onStateChanged(state);
  }

  void dispose() {
    if (!_isObserving) return;

    WidgetsBinding.instance.removeObserver(this);
    _isObserving = false;
  }
}

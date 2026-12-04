import 'package:flutter/widgets.dart';

import 'package:controlled_app_lock/src/app_lock_controller.dart';

class AppLockControllerScope extends InheritedWidget {
  const AppLockControllerScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final AppLockController controller;

  static AppLockController of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<AppLockControllerScope>();

    assert(
      scope != null,
      'No AppLockControllerScope found in the widget tree.',
    );

    return scope!.controller;
  }

  static AppLockController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<AppLockControllerScope>()
        ?.controller;
  }

  @override
  bool updateShouldNotify(AppLockControllerScope oldWidget) {
    return controller != oldWidget.controller;
  }
}

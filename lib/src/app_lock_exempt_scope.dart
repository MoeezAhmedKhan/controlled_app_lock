import 'package:flutter/widgets.dart';

import 'package:controlled_app_lock/src/app_lock_controller.dart';
import 'package:controlled_app_lock/src/app_lock_controller_scope.dart';
import 'package:controlled_app_lock/src/app_lock_screen_exemption.dart';

class AppLockExemptScope extends StatefulWidget {
  const AppLockExemptScope({super.key, this.controller, required this.child});

  final AppLockController? controller;
  final Widget child;

  @override
  State<AppLockExemptScope> createState() => _AppLockExemptScopeState();
}

class _AppLockExemptScopeState extends State<AppLockExemptScope> {
  AppLockController? _controller;
  AppLockScreenExemption? _exemption;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateExemption();
  }

  void _updateExemption() {
    // Use the explicitly supplied controller or the inherited one.
    final controller = widget.controller ?? AppLockControllerScope.of(context);

    // Release the previous exemption if the controller changes.
    if (_controller != controller) {
      _releaseExemption();
      _controller = controller;
    }

    final route = ModalRoute.of(context);
    final isCurrentRoute = route?.isCurrent ?? true;

    if (isCurrentRoute) {
      _exemption ??= controller.exemptScreen();
    } else {
      _releaseExemption();
    }
  }

  void _releaseExemption() {
    _exemption?.release();
    _exemption = null;
  }

  @override
  void didUpdateWidget(covariant AppLockExemptScope oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.controller != widget.controller) {
      _updateExemption();
    }
  }

  @override
  void dispose() {
    _releaseExemption();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}

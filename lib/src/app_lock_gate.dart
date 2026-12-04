import 'package:controlled_app_lock/controlled_app_lock.dart';
import 'package:flutter/widgets.dart';

typedef AppLockScreenBuilder =
    Widget Function(BuildContext context, AppLockController controller);

class AppLockGate extends StatefulWidget {
  const AppLockGate({
    super.key,
    required this.controller,
    required this.child,
    required this.lockBuilder,
  });

  final AppLockController controller;
  final Widget child;
  final AppLockScreenBuilder lockBuilder;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> {
  @override
  void initState() {
    super.initState();
    widget.controller.startLifecycleObservation();
  }

  @override
  void didUpdateWidget(covariant AppLockGate oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.stopLifecycleObservation();
      widget.controller.startLifecycleObservation();
    }
  }

  @override
  void dispose() {
    widget.controller.stopLifecycleObservation();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppLockControllerScope(
      controller: widget.controller,
      child: StreamBuilder<AppLockState>(
        stream: widget.controller.stateStream,
        initialData: widget.controller.state,
        builder: (context, snapshot) {
          final state = snapshot.data ?? widget.controller.state;

          return StreamBuilder<bool>(
            stream: widget.controller.screenExemptionStream,
            initialData: widget.controller.isScreenExempt,
            builder: (context, exemptionSnapshot) {
              final isScreenExempt =
                  exemptionSnapshot.data ?? widget.controller.isScreenExempt;

              final isAppLocked =
                  state.isEnabled &&
                  state.isLocked &&
                  (!isScreenExempt ||
                      widget.controller.shouldShowLockOnExemptScreen);

              return Stack(
                fit: StackFit.expand,
                children: [
                  Positioned.fill(
                    child: Listener(
                      behavior: HitTestBehavior.translucent,
                      onPointerDown: (_) {
                        widget.controller.notifyUserActivity();
                      },
                      onPointerMove: (_) {
                        widget.controller.notifyUserActivity();
                      },
                      onPointerSignal: (_) {
                        widget.controller.notifyUserActivity();
                      },
                      child: AbsorbPointer(
                        absorbing: isAppLocked,
                        child: widget.child,
                      ),
                    ),
                  ),
                  if (isAppLocked)
                    Positioned.fill(
                      child: widget.lockBuilder(context, widget.controller),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

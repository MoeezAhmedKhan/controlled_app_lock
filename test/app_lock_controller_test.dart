import 'package:flutter_test/flutter_test.dart';
import 'package:controlled_app_lock/controlled_app_lock.dart';
import 'package:flutter/widgets.dart';

void main() {
  test('enable() enables AppLock without locking', () {
    final controller = AppLockController();
    expect(controller.state.isEnabled, false);
    expect(controller.state.isLocked, false);
    controller.enable();
    expect(controller.state.isEnabled, true);
    expect(controller.state.isLocked, false);
  });

  test('disable() disables AppLock and unlocks the app', () {
    final controller = AppLockController();

    expect(controller.state.isEnabled, false);
    expect(controller.state.isLocked, false);
    controller.enable();
    expect(controller.state.isEnabled, true);
    expect(controller.state.isLocked, false);
    controller.disable();
    expect(controller.state.isEnabled, false);
    expect(controller.state.isLocked, false);
  });

  test('lock() locks the app only when AppLock is enabled', () {
    final controller = AppLockController();

    expect(controller.state.isEnabled, false);
    expect(controller.state.isLocked, false);
    controller.lock();
    expect(controller.state.isEnabled, false);
    expect(controller.state.isLocked, false);
    controller.enable();
    expect(controller.state.isEnabled, true);
    expect(controller.state.isLocked, false);
    controller.lock();
    expect(controller.state.isEnabled, true);
    expect(controller.state.isLocked, true);
  });

  test('unlock() unlocks the app while keeping AppLock enabled', () {
    final controller = AppLockController();

    expect(controller.state.isEnabled, false);
    expect(controller.state.isLocked, false);
    controller.lock();
    expect(controller.state.isEnabled, false);
    expect(controller.state.isLocked, false);
    controller.enable();
    expect(controller.state.isEnabled, true);
    expect(controller.state.isLocked, false);
    controller.lock();
    expect(controller.state.isEnabled, true);
    expect(controller.state.isLocked, true);
    controller.unlock();
    expect(controller.state.isEnabled, true);
    expect(controller.state.isLocked, false);
  });

  test('disable() unlocks the app after it has been locked', () {
    final controller = AppLockController();

    expect(controller.state.isEnabled, false);
    expect(controller.state.isLocked, false);
    controller.enable();
    expect(controller.state.isEnabled, true);
    expect(controller.state.isLocked, false);
    controller.lock();
    expect(controller.state.isEnabled, true);
    expect(controller.state.isLocked, true);
    controller.disable();
    expect(controller.state.isEnabled, false);
    expect(controller.state.isLocked, false);
  });

  test('dispose() closes the state stream', () async {
    final controller = AppLockController();
    bool isDone = false;
    final subscription = controller.stateStream.listen(
      (_) {},
      onDone: () {
        isDone = true;
      },
    );
    await controller.dispose();
    expect(isDone, isTrue);
    await subscription.cancel();
  });

  testWidgets('AAppLock locks the app when it resumes from the background', (
    tester,
  ) async {
    final controller = AppLockController();

    // Enable AppLock and start lifecycle observation.
    controller.enable();
    controller.startLifecycleObservation();

    // AppLock should initially be unlocked.
    expect(controller.state.isEnabled, isTrue);
    expect(controller.state.isLocked, isFalse);

    // Simulate the app going into the background.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);

    // AppLock should not lock immediately.
    expect(controller.state.isLocked, isFalse);

    // Simulate the app returning to the foreground.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

    // AppLock should now be locked.
    expect(controller.state.isEnabled, isTrue);
    expect(controller.state.isLocked, isTrue);

    // Clean up the controller and its observer.
    await controller.dispose();
  });

  testWidgets('AppLock locks the app when it resumes from the hidden state', (
    tester,
  ) async {
    final controller = AppLockController();

    controller.enable();
    controller.startLifecycleObservation();

    // Simulate the app becoming hidden.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);

    // AppLock should not lock immediately.
    expect(controller.state.isLocked, isFalse);

    // Simulate the app returning to the foreground.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

    // AppLock should now be locked.
    expect(controller.state.isEnabled, isTrue);
    expect(controller.state.isLocked, isTrue);

    await controller.dispose();
  });

  testWidgets('AppLock remains disabled and unlocked after app resume', (
    tester,
  ) async {
    final controller = AppLockController();

    controller.startLifecycleObservation();

    // Simulate the app going into the background.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);

    // Simulate the app returning to the foreground.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

    // AppLock should remain disabled and unlocked.
    expect(controller.state.isEnabled, isFalse);
    expect(controller.state.isLocked, isFalse);

    await controller.dispose();
  });

  test('Manual locking works during task suppression', () async {
    final controller = AppLockController();
    controller.enable();

    await controller.runWithSuppression(
      AppLockSuppressionMode.deferLock,
      () async {
        controller.lock();

        expect(controller.state.isLocked, isTrue);
      },
    );

    await controller.dispose();
  });

  testWidgets(
    'Suppression modes handle lifecycle events according to their policies',
    (tester) async {
      final controller = AppLockController();

      controller.enable();
      controller.startLifecycleObservation();

      // Image picker: ignore its lifecycle events.
      final pickerSuppression = controller.suppress(
        AppLockSuppressionMode.ignoreLifecycle,
      );

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

      expect(controller.state.isLocked, isFalse);

      pickerSuppression.release();

      // Critical task: background-resume locking must still work.
      final taskSuppression = controller.suppress(
        AppLockSuppressionMode.deferLock,
      );

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

      expect(controller.state.isLocked, isTrue);

      taskSuppression.release();
      await controller.dispose();
    },
  );
}

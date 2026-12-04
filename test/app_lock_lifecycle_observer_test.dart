import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:controlled_app_lock/src/app_lock_lifecycle_observer.dart';

void main() {
  // Test that the observer forwards lifecycle events to the callback.
  test(
    'AppLockLifecycleObserver forwards lifecycle state changes to the callback',
    () {
      // Store the received lifecycle state.
      late AppLifecycleState? receivedState;

      // Create the observer and save the received state in the callback.
      AppLockLifecycleObserver observer = AppLockLifecycleObserver(
        onStateChanged: (AppLifecycleState state) {
          receivedState = state;
        },
      );

      // Simulate the paused state directly on the observer.
      observer.didChangeAppLifecycleState(AppLifecycleState.paused);

      // Check that the callback received the paused state.
      expect(receivedState, AppLifecycleState.paused);
    },
  );

  // Test that start registers the observer and dispose unregisters it.
  testWidgets('start() registers the observer and dispose() unregisters it', (
    tester,
  ) async {
    // Store the received lifecycle state.
    AppLifecycleState? receivedState;

    // Create the observer and save lifecycle events received by the callback.
    final observer = AppLockLifecycleObserver(
      onStateChanged: (state) {
        receivedState = state;
      },
    );

    // Register the observer with Flutter.
    observer.start();

    // Simulate the paused event through the Flutter test binding.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);

    // Check that the observer received the paused event.
    expect(receivedState, AppLifecycleState.paused);

    // Unregister the observer.
    observer.dispose();

    // Clear the previous state before testing again.
    receivedState = null;

    // Simulate the resumed event after unregistering the observer.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

    // Check that the unregistered observer did not receive the new event.
    expect(receivedState, isNull);
  });

  testWidgets(
    'AppLockLifecycleObserver prevents duplicate registration and disposal',
    (tester) async {
      int eventCount = 0;

      final observer = AppLockLifecycleObserver(
        onStateChanged: (state) {
          eventCount++;
        },
      );

      observer.start();
      observer.start();

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);

      expect(eventCount, 1);

      observer.dispose();
      observer.dispose();

      observer.start();

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

      expect(eventCount, 2);
      observer.dispose();
    },
  );
}

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:controlled_app_lock/controlled_app_lock.dart';

void main() {
  testWidgets(
    'AppLockGate displays the lock screen when the app is locked and hides it when unlocked',
    (tester) async {
      final controller = AppLockController();

      controller.enable();
      controller.lock();

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: AppLockGate(
            controller: controller,
            child: const Text('Home Screen'),
            lockBuilder: (context, controller) {
              return const Text('Lock Screen');
            },
          ),
        ),
      );

      // Both the home screen and lock screen should be present.
      expect(find.text('Home Screen'), findsOneWidget);
      expect(find.text('Lock Screen'), findsOneWidget);

      // Unlock the app.
      controller.unlock();

      // Confirm the controller state changed.
      expect(controller.state.isLocked, isFalse);

      // Wait for the StreamBuilder to rebuild.
      await tester.pumpAndSettle();

      // The lock screen should disappear.
      expect(find.text('Home Screen'), findsOneWidget);
      expect(find.text('Lock Screen'), findsNothing);

      // Clean up.
      await tester.pumpWidget(const SizedBox.shrink());
      await controller.dispose();
    },
  );

  testWidgets(
    'Screen exemption hides the lock screen until the exemption is released',
    (tester) async {
      final controller = AppLockController();

      controller.enable();
      controller.lock();

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: AppLockGate(
            controller: controller,
            child: const Text('Home Screen'),
            lockBuilder: (context, controller) {
              return const Text('Lock Screen');
            },
          ),
        ),
      );

      // Lock screen should initially be visible.
      expect(find.text('Lock Screen'), findsOneWidget);

      // Temporarily exempt the current screen.
      final exemption = controller.exemptScreen();

      expect(controller.isScreenExempt, isTrue);

      await tester.pumpAndSettle();

      expect(find.text('Lock Screen'), findsNothing);
      expect(find.text('Home Screen'), findsOneWidget);

      // Release the exemption.
      exemption.release();

      expect(controller.isScreenExempt, isFalse);

      await tester.pumpAndSettle();

      // Lock screen should appear again.
      expect(find.text('Lock Screen'), findsOneWidget);

      // Clean up.
      await tester.pumpWidget(const SizedBox.shrink());
      await controller.dispose();
    },
  );

  testWidgets(
    'User interaction resets the idle timeout before AppLock locks the app',
    (tester) async {
      final controller = AppLockController();

      controller.enable();
      controller.configureIdleTimeout(const Duration(seconds: 5));

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: AppLockGate(
            controller: controller,
            child: const Text('Home Screen'),
            lockBuilder: (context, controller) {
              return const Text('Lock Screen');
            },
          ),
        ),
      );

      // Wait for four seconds without interaction.
      await tester.pump(const Duration(seconds: 4));
      expect(controller.state.isLocked, isFalse);

      // User interaction should reset the timer.
      await tester.tap(find.text('Home Screen'));
      await tester.pump(const Duration(seconds: 4));

      // The app should still be unlocked.
      expect(controller.state.isLocked, isFalse);

      // The full timeout has now elapsed since the interaction.
      await tester.pump(const Duration(seconds: 1));
      expect(controller.state.isLocked, isTrue);

      // Clean up.
      await tester.pumpWidget(const SizedBox.shrink());
      await controller.dispose();
    },
  );
}

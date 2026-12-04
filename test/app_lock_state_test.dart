import 'package:flutter_test/flutter_test.dart';
import 'package:controlled_app_lock/controlled_app_lock.dart';

void main() {
  test('Default AppLockState is disabled and unlocked', () {
    final state = AppLockState();

    expect(state.isEnabled, isFalse);
    expect(state.isLocked, isFalse);
  });

  test('AppLockState cannot be locked when AppLock is disabled', () {
    final state = AppLockState(isLocked: true);

    expect(state.isEnabled, isFalse);
    expect(state.isLocked, isFalse);
  });

  test('AppLockState can be enabled and locked simultaneously', () {
    final state = AppLockState(isLocked: true, isEnabled: true);

    expect(state.isEnabled, isTrue);
    expect(state.isLocked, isTrue);
  });

  test('copyWith disables AppLock and unlocks the updated state', () {
    final state = AppLockState(isLocked: true, isEnabled: true);
    final updatedState = state.copyWith(isEnabled: false);

    expect(state.isEnabled, isTrue);
    expect(state.isLocked, isTrue);

    expect(updatedState.isEnabled, isFalse);
    expect(updatedState.isLocked, isFalse);
  });

  test('copyWith locks the app while keeping AppLock enabled', () {
    final state = AppLockState(isEnabled: true);
    final updatedState = state.copyWith(isLocked: true);

    expect(state.isEnabled, isTrue);
    expect(state.isLocked, isFalse);

    expect(updatedState.isEnabled, isTrue);
    expect(updatedState.isLocked, isTrue);
  });
}

# Controlled App Lock 🔐

[![pub package](https://img.shields.io/pub/v/controlled_app_lock.svg)](https://pub.dev/packages/controlled_app_lock)
[![validate](https://github.com/MoeezAhmedKhan/controlled_app_lock/actions/workflows/ci.yml/badge.svg)](https://github.com/MoeezAhmedKhan/controlled_app_lock/actions/workflows/ci.yml)
[![likes](https://img.shields.io/pub/likes/controlled_app_lock)](https://pub.dev/packages/controlled_app_lock/score)
[![pub points](https://img.shields.io/pub/points/controlled_app_lock)](https://pub.dev/packages/controlled_app_lock/score)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

A lightweight, developer-controlled **AppLock** package for Flutter. Manage inactivity timeouts, background-resume locking, custom lock screens, task-based lock suppression, and screen-level exemptions with **zero third-party dependencies**.

---

## 📦 Pub.dev Package

View and install this package directly from [pub.dev/packages/controlled_app_lock](https://pub.dev/packages/controlled_app_lock).

---

## Preview 🎬
![controlled_app_lock Demo](https://raw.githubusercontent.com/MoeezAhmedKhan/controlled_app_lock/main/assets/demo.gif)

## ✨ Features

- **Centralized Control:** Programmatically `enable()`, `disable()`, `lock()`, and `unlock()`.
- **Lifecycle & Idle Locking:** Auto-lock on background resume and after a configurable inactivity timeout.
- **Smart Suppression:** Temporarily defer idle locks during API calls (`deferLock`) or ignore lifecycle events during external flows like Image Picker (`ignoreLifecycle`).
- **Screen Exemptions:** Exempt specific screens from lock overlays via `AppLockExemptScope` without manually passing the controller.
- **Reactive State:** Observe lock state changes via `stateStream` or `AppLockControllerScope.of(context)`.

## 📋 Requirements

- Flutter `>=3.32.0`
- Dart `>=3.8.0`

## ⚙️ Installation

```bash
flutter pub add controlled_app_lock
```

## 🚀 Quick Start

Initialize `AppLockController` once at your app's root widget and wrap your app inside `AppLockGate`:

```dart
import 'dart:async';
import 'package:controlled_app_lock/controlled_app_lock.dart';
import 'package:flutter/material.dart';

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final AppLockController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AppLockController(
      // Ensures the app still locks when resumed from the background,
      // even if the user was on an exempt screen.
      exemptionLifecyclePolicy:
      AppLockExemptionLifecyclePolicy.lockOnBackgroundResume,
    );
    _controller.configureIdleTimeout(const Duration(seconds: 30));
    _controller.enable();
  }

  @override
  void dispose() {
    // State.dispose() is synchronous while controller.dispose() returns a Future.
    unawaited(_controller.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      builder: (context, child) {
        return AppLockGate(
          controller: _controller,
          lockBuilder: (context, controller) => MyLockScreen(controller: controller),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const HomeScreen(),
    );
  }
}
```

> **Global Scope Tip:** Enabling the controller once at root protects all screens automatically. Do not call `enable()` again on child screens, and do not call `disable()` inside a child screen's `dispose()`.

## 🛡️ Suppression Modes

Use `runWithSuppression` to prevent unwanted locks during foreground operations or external system UI flows:

| Mode | Behavior | Best Use Case |
| :--- | :--- | :--- |
| `deferLock` | Delays idle locking until the async task finishes. | Long API requests, file uploads, checkout flows |
| `ignoreLifecycle` | Ignores app pause/resume events while external UI is open. | Image Picker, Camera, File Chooser, Share Sheet |

```dart
// 1. Defer idle lock during an API call
await controller.runWithSuppression(
AppLockSuppressionMode.deferLock,
() async => await apiService.fetchData(),
);

// 2. Ignore background lifecycle during Image Picker
final image = await controller.runWithSuppression(
AppLockSuppressionMode.ignoreLifecycle,
() => ImagePicker().pickImage(source: ImageSource.gallery),
);
```

## 🔓 Screen Exemptions & Controller Access

### 1. Automatic Screen Exemption (`AppLockExemptScope`)
Wrap any route in `AppLockExemptScope` to hide the lock overlay on that screen. Passing `controller` is optional because `AppLockGate` provides it automatically down the widget tree via `InheritedWidget`. It automatically registers the exemption when mounted and releases it when disposed:

```dart
Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => const AppLockExemptScope(
      child: ExemptScreen(),
    ),
  ),
);
```

### 2. Accessing Controller & Manual Token Exemption (`AppLockControllerScope`)
You can access the global `AppLockController` from any descendant widget using `AppLockControllerScope.of(context)` without passing it through constructors.

If you need manual control over when an exemption starts and ends (for example, during a custom flow or stateful screen lifecycle), call `exemptScreen()` to get a token and call `release()` when done:

```dart
class PaymentQrScreen extends StatefulWidget {
  const PaymentQrScreen({super.key});

  @override
  State<PaymentQrScreen> createState() => _PaymentQrScreenState();
}

class _PaymentQrScreenState extends State<PaymentQrScreen> {
  AppLockScreenExemption? _exemption;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Access controller via InheritedWidget and start screen exemption
    _exemption ??= AppLockControllerScope.of(context).exemptScreen();
  }

  @override
  void dispose() {
    // Always release the token so normal locking resumes
    _exemption?.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Text('Scan QR Code')));
  }
}
```

## 🎛️ Manual Controls & State Observation

```dart
// Manual actions
controller.lock();
controller.unlock(); // Call only after verifying PIN/biometrics in your app
controller.enable();
controller.disable();

// Disable idle timeout
controller.configureIdleTimeout(null);

// Read or listen to state
print(controller.state.isLocked);
final sub = controller.stateStream.listen((state) {
print('Enabled: ${state.isEnabled}, Locked: ${state.isLocked}');
});
```

## 🔒 Security Notes

- `AppLockGate` blocks pointer interaction (`AbsorbPointer`) while locked, but your app must handle actual authentication (PIN, password, biometrics) before calling `controller.unlock()`.
- Always protect sensitive backend endpoints and business logic independently.

## 📄 License

See the [LICENSE](LICENSE) file for details.
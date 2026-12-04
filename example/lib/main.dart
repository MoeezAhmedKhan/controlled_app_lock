import 'dart:async';
import 'dart:io';

import 'package:controlled_app_lock/controlled_app_lock.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  runApp(const ControlledAppLockTestApp());
}

class AppColors {
  static const background = Color(0xFFF6F8FC);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceLight = Color(0xFFEEF2F9);
  static const primary = Color(0xFF4F62F0);
  static const success = Color(0xFF16A36E);
  static const danger = Color(0xFFE53945);
  static const textPrimary = Color(0xFF14192B);
  static const textSecondary = Color(0xFF64708A);
  static const border = Color(0xFFE2E8F2);
}

class ControlledAppLockTestApp extends StatefulWidget {
  const ControlledAppLockTestApp({super.key});

  @override
  State<ControlledAppLockTestApp> createState() => _ControlledAppLockTestAppState();
}

class _ControlledAppLockTestAppState extends State<ControlledAppLockTestApp> {
  // Controller that manages all app lock states and rules.
  late final AppLockController _controller;

  @override
  void initState() {
    super.initState();

    // Initialize controller: locks app when returning from background.
    _controller = AppLockController(exemptionLifecyclePolicy: AppLockExemptionLifecyclePolicy.lockOnBackgroundResume);

    // Automatically lock the app after 20 seconds of user inactivity.
    _controller.configureIdleTimeout(const Duration(seconds: 20));

    // Turn on app lock protection at startup.
    _controller.enable();
  }

  @override
  void dispose() {
    // Clean up controller resources when the app closes.
    unawaited(_controller.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Controlled AppLock',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: const ColorScheme.light(primary: AppColors.primary, surface: AppColors.surface, onSurface: AppColors.textPrimary),
        useMaterial3: true,
      ),
      // Wraps the entire app to show LockScreen whenever the app is locked.
      builder: (context, child) {
        return AppLockGate(
          controller: _controller,
          lockBuilder: (context, controller) {
            return LockScreen(controller: controller);
          },
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: HomeScreen(controller: _controller),
    );
  }
}

// ============================================================
// HOME SCREEN
// ============================================================

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller});

  final AppLockController controller;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ImagePicker _picker = ImagePicker();

  File? _selectedImage;
  bool _isApiRunning = false;

  // Opens device gallery without triggering background lock.
  Future<void> _pickImage() async {
    // Temporarily ignores app background/resume lifecycle events.
    await widget.controller.runWithSuppression(AppLockSuppressionMode.ignoreLifecycle, () async {
      final image = await _picker.pickImage(source: ImageSource.gallery);

      if (image == null || !mounted) return;

      // Save selected image path and refresh UI.
      setState(() {
        _selectedImage = File(image.path);
      });
    });
  }

  // Simulates a long 25-second task while delaying the 20-second idle lock.
  Future<void> _simulateApiRequest() async {
    if (_isApiRunning) return;

    setState(() => _isApiRunning = true);

    try {
      // Defers (delays) locking until this async task finishes.
      await widget.controller.runWithSuppression(AppLockSuppressionMode.deferLock, () async {
        await Future<void>.delayed(const Duration(seconds: 25));
      });

      if (!mounted) return;

      // Show confirmation message once API task completes.
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('API simulation completed successfully.')));
    } finally {
      // Reset loading state whether task succeeds or fails.
      if (mounted) {
        setState(() => _isApiRunning = false);
      }
    }
  }

  // Navigates to a screen wrapped in AppLockExemptScope (no lock overlay).
  void _openExemptScreen() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) {
          // Exempts this screen from lock overlays. Passing 'controller' is optional
          // because AppLockGate provides it via InheritedWidget.
          // If needed manually, you can access it using: AppLockControllerScope.of(context)
          return const AppLockExemptScope(child: ExemptTestScreen());
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        // Listens to real-time lock/enable state changes and rebuilds UI.
        child: StreamBuilder<AppLockState>(
          stream: widget.controller.stateStream,
          initialData: widget.controller.state,
          builder: (context, snapshot) {
            final state = snapshot.data ?? widget.controller.state;

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              children: [
                _buildHeader(),

                const SizedBox(height: 28),

                // Displays current status: Protected, Locked, or Disabled.
                _buildStatusCard(state),

                const SizedBox(height: 16),

                _buildMetrics(),

                const SizedBox(height: 32),

                _buildSectionTitle('AppLock Controls', 'Manage your application protection.'),

                const SizedBox(height: 16),

                // Manual buttons to Lock, Unlock, Enable, or Disable protection.
                _buildManualControls(state),

                const SizedBox(height: 32),

                _buildSectionTitle('Integration Tests', 'Explore AppLock capabilities.'),

                const SizedBox(height: 16),

                _buildImagePickerCard(),

                const SizedBox(height: 12),

                _buildApiCard(),

                const SizedBox(height: 12),

                _buildExemptionCard(),

                const SizedBox(height: 32),

                _buildLifecycleCard(),

                const SizedBox(height: 24),

                const Center(
                  child: Text(
                    'POWERED BY CONTROLLED_APP_LOCK',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          height: 48,
          width: 48,
          decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(15)),
          child: const Icon(Icons.shield_rounded, color: AppColors.primary, size: 27),
        ),

        const SizedBox(width: 14),

        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'AppLock',
                style: TextStyle(color: AppColors.textPrimary, fontSize: 23, fontWeight: FontWeight.bold, letterSpacing: -0.5),
              ),
              SizedBox(height: 3),
              Text('CONTROLLED APP LOCK DEMO', style: TextStyle(color: AppColors.textSecondary, fontSize: 9, letterSpacing: 1.5)),
            ],
          ),
        ),

        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
          child: const Row(
            children: [
              Icon(Icons.circle, color: AppColors.success, size: 8),
              SizedBox(width: 7),
              Text(
                'DEMO',
                style: TextStyle(color: AppColors.success, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Updates card color, icon, and text dynamically based on AppLockState.
  Widget _buildStatusCard(AppLockState state) {
    final locked = state.isLocked;

    final statusColor = !state.isEnabled
        ? AppColors.danger
        : locked
        ? AppColors.primary
        : AppColors.success;

    final statusText = !state.isEnabled
        ? 'Disabled'
        : locked
        ? 'Locked'
        : 'Protected';

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFFFF), Color(0xFFEDF2FF)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
        boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.06), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'PROTECTION STATUS',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.w600),
              ),
              Icon(Icons.verified_user_rounded, color: statusColor, size: 24),
            ],
          ),

          const SizedBox(height: 20),

          Row(
            children: [
              Container(
                height: 58,
                width: 58,
                decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(18)),
                child: Icon(locked ? Icons.lock_rounded : Icons.shield_rounded, color: statusColor, size: 30),
              ),

              const SizedBox(width: 16),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      statusText,
                      style: const TextStyle(color: AppColors.textPrimary, fontSize: 25, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      locked
                          ? 'Application access is restricted.'
                          : state.isEnabled
                          ? 'Your application is protected.'
                          : 'AppLock protection is turned off.',
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          const Divider(color: AppColors.border),

          const SizedBox(height: 12),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _statusInfo('ENABLED', state.isEnabled ? 'Yes' : 'No'),
              _statusInfo('LOCKED', state.isLocked ? 'Yes' : 'No'),
              _statusInfo('TIMEOUT', '20 Seconds'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statusInfo(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 9, letterSpacing: 1)),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Widget _buildMetrics() {
    return Row(
      children: [
        Expanded(child: _metricCard(Icons.timer_outlined, '20 Seconds', 'Idle Timeout')),
        const SizedBox(width: 12),
        Expanded(child: _metricCard(Icons.security_rounded, 'Active', 'Security')),
      ],
    );
  }

  Widget _metricCard(IconData icon, String value, String label) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 22),
          const SizedBox(height: 13),
          Text(
            value,
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(color: AppColors.textPrimary, fontSize: 19, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 5),
        Text(subtitle, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
      ],
    );
  }

  // Controls to manually trigger controller actions (lock, unlock, enable, disable).
  Widget _buildManualControls(AppLockState state) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _controlButton(
                  'Lock Now',
                  Icons.lock_rounded,
                  AppColors.primary,
                  widget.controller.lock,
                  // Disabled if protection is off or already locked.
                  disabled: !state.isEnabled || state.isLocked,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _controlButton(
                  'Unlock',
                  Icons.lock_open_rounded,
                  AppColors.success,
                  widget.controller.unlock,
                  // Disabled if protection is off or already unlocked.
                  disabled: !state.isEnabled || !state.isLocked,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  // Turns off app lock protection completely.
                  onPressed: state.isEnabled ? widget.controller.disable : null,
                  style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.border)),
                  child: const Text('Disable'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  // Turns app lock protection back on.
                  onPressed: state.isEnabled ? null : widget.controller.enable,
                  style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.border)),
                  child: const Text('Enable'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _controlButton(String label, IconData icon, Color color, VoidCallback action, {bool disabled = false}) {
    return FilledButton(
      onPressed: disabled ? null : action,
      style: FilledButton.styleFrom(
        backgroundColor: color.withValues(alpha: 0.12),
        foregroundColor: color,
        disabledBackgroundColor: AppColors.surfaceLight,
        disabledForegroundColor: AppColors.textSecondary,
        padding: const EdgeInsets.symmetric(vertical: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 17),
          const SizedBox(width: 7),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildImagePickerCard() {
    return _integrationCard(
      icon: Icons.photo_library_outlined,
      title: 'Image Picker',
      subtitle: 'External UI & lifecycle suppression',
      description: 'Open gallery without triggering background/resume locking.',
      buttonText: 'Open Gallery',
      onPressed: _pickImage,
      // Displays selected gallery image preview if available.
      child: _selectedImage == null
          ? null
          : ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(_selectedImage!, height: 170, width: double.infinity, fit: BoxFit.cover),
            ),
    );
  }

  Widget _buildApiCard() {
    return _integrationCard(
      icon: Icons.cloud_sync_outlined,
      title: 'API Simulation',
      subtitle: 'deferLock demonstration',
      description: 'Simulate a 25-second foreground operation while idle locking is deferred.',
      buttonText: 'Simulate API Request',
      onPressed: _simulateApiRequest,
      loading: _isApiRunning,
      // Shows progress bar while the 25-second API simulation runs.
      child: _isApiRunning
          ? const Padding(
              padding: EdgeInsets.only(top: 12),
              child: LinearProgressIndicator(color: AppColors.primary),
            )
          : null,
    );
  }

  Widget _buildExemptionCard() {
    return _integrationCard(
      icon: Icons.visibility_off_outlined,
      title: 'Screen Exemption',
      subtitle: 'AppLockExemptScope',
      description: 'Navigate to a screen exempt from the normal AppLock overlay.',
      buttonText: 'Open Exempt Screen',
      onPressed: _openExemptScreen,
    );
  }

  // Reusable card layout for all integration test items.
  Widget _integrationCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required String description,
    required String buttonText,
    required VoidCallback onPressed,
    Widget? child,
    bool loading = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 43,
                width: 43,
                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(13)),
                child: Icon(icon, color: AppColors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(subtitle, style: const TextStyle(color: AppColors.textSecondary, fontSize: 10)),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded, color: AppColors.textSecondary, size: 14),
            ],
          ),

          const SizedBox(height: 14),

          Text(description, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12, height: 1.5)),

          if (child != null) ...[const SizedBox(height: 14), child],

          const SizedBox(height: 14),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: loading ? null : onPressed,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: BorderSide(color: AppColors.primary.withValues(alpha: 0.35)),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (loading) ...[
                    const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                    const SizedBox(width: 9),
                  ],
                  Text(loading ? 'Request Running...' : buttonText, style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLifecycleCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.phonelink_lock_rounded, color: AppColors.primary, size: 25),
          SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Lifecycle Protection',
                  style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 6),
                Text(
                  'Background/resume security locking is enabled. '
                  'Return to the app after backgrounding it to test.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 11, height: 1.5),
                ),
                SizedBox(height: 8),
                Text(
                  'Policy: lockOnBackgroundResume',
                  style: TextStyle(color: AppColors.primary, fontSize: 10, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// LOCK SCREEN
// ============================================================

class LockScreen extends StatefulWidget {
  const LockScreen({super.key, required this.controller});

  final AppLockController controller;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  // Tracks horizontal position of the swipe knob.
  double _dragPosition = 0;

  // Updates knob position smoothly as the user drags horizontally.
  void _onDragUpdate(DragUpdateDetails details, double maxDrag) {
    setState(() {
      _dragPosition = (_dragPosition + details.delta.dx).clamp(0.0, maxDrag);
    });
  }

  // Unlocks the app if dragged at least 80% across; otherwise resets knob.
  void _onDragEnd(double maxDrag) {
    if (_dragPosition >= maxDrag * 0.8) {
      widget.controller.unlock();
    }

    setState(() => _dragPosition = 0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: Column(
            children: [
              const Spacer(),

              Container(
                height: 120,
                width: 120,
                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.12), shape: BoxShape.circle),
                child: const Icon(Icons.lock_rounded, size: 55, color: AppColors.primary),
              ),

              const SizedBox(height: 32),

              const Text(
                'App Locked',
                style: TextStyle(color: AppColors.textPrimary, fontSize: 30, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              const Text(
                'Your application is currently protected.\n'
                'Swipe to unlock and continue.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14, height: 1.7),
              ),

              const SizedBox(height: 48),

              // Calculates available width to make the swipe slider responsive.
              LayoutBuilder(
                builder: (context, constraints) {
                  final trackWidth = constraints.maxWidth;
                  const knobSize = 56.0;
                  final maxDrag = trackWidth - knobSize - 8;

                  return Container(
                    height: 64,
                    width: trackWidth,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(36),
                      border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4))],
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Fades out helper text while the user drags the knob.
                        AnimatedOpacity(
                          duration: const Duration(milliseconds: 150),
                          opacity: _dragPosition > 10 ? 0.2 : 1,
                          child: const Text(
                            'SWIPE TO UNLOCK',
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 1.5),
                          ),
                        ),

                        // Draggable circular knob used to unlock the screen.
                        Positioned(
                          left: _dragPosition,
                          top: 0,
                          bottom: 0,
                          child: GestureDetector(
                            onHorizontalDragUpdate: (details) {
                              _onDragUpdate(details, maxDrag);
                            },
                            onHorizontalDragEnd: (_) {
                              _onDragEnd(maxDrag);
                            },
                            child: Container(
                              width: knobSize,
                              height: knobSize,
                              decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(30)),
                              child: const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 28),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),

              const SizedBox(height: 16),

              const Text('Slide the control to the right', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),

              const Spacer(),

              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.shield_outlined, size: 16, color: AppColors.success),
                  SizedBox(width: 8),
                  Text('Your app is protected', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// EXEMPT SCREEN
// ============================================================

// Screen exempt from idle lock overlay, though background lock still applies.
class ExemptTestScreen extends StatelessWidget {
  const ExemptTestScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        title: const Text('Exemption Test'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),

              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.12), shape: BoxShape.circle),
                child: const Icon(Icons.lock_open_rounded, size: 56, color: AppColors.success),
              ),

              const SizedBox(height: 28),

              Text(
                'AppLock Exemption',
                style: theme.textTheme.headlineSmall?.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 12),

              const Text(
                'This screen is exempt from the AppLock overlay. '
                'The configured exemption lifecycle policy '
                'still applies.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14, height: 1.7),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 20),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Column(
                  children: [
                    Text('GLOBAL EXEMPTION POLICY', style: TextStyle(color: AppColors.textSecondary, fontSize: 10, letterSpacing: 1)),
                    SizedBox(height: 8),
                    Text(
                      'lockOnBackgroundResume',
                      style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),

              const Spacer(),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  // Navigates back to the Home Screen.
                  onPressed: () => Navigator.of(context).pop(),
                  style: FilledButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: const Text('Return to Home'),
                ),
              ),

              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}

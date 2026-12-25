import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';
import '../../presentation/language/language_picker_dialog.dart';
import '../../presentation/shell/main_shell.dart';
import '../startup_sequence.dart';

/// App entry point: the main shell. Adding a soldier happens from the home
/// screen's empty state (no separate onboarding flow).
///
/// The animated splash has already played by the time this is built: it
/// runs from main.dart while the app is prepared. Coming up is therefore
/// what releases the startup consent prompts, which raised any earlier would
/// cover the splash. See [runStartupSequence]. On a fresh install the
/// language picker comes first, so those prompts and the ad SDK (which
/// depends on the language) follow the user's choice.
class RootGate extends ConsumerStatefulWidget {
  const RootGate({super.key});

  @override
  ConsumerState<RootGate> createState() => _RootGateState();
}

class _RootGateState extends ConsumerState<RootGate> {
  @override
  void initState() {
    super.initState();
    // After the first frame, so the picker has a Navigator to open on.
    WidgetsBinding.instance.addPostFrameCallback((_) => _afterSplash());
  }

  Future<void> _afterSplash() async {
    if (!mounted) return;
    if (ref.read(languageChoicePendingProvider)) {
      await showLanguagePicker(context);
      if (!mounted) return;
    }
    // Not awaited: the shell is already on screen and nothing it shows waits
    // on the outcome.
    runStartupSequence(ref);
  }

  @override
  Widget build(BuildContext context) => const MainShell();
}

/// Shared-axis style fade+slide route used for pushed screens.
Route<T> appPageRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 350),
    reverseTransitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (_, _, _) => page,
    transitionsBuilder: (_, animation, _, child) {
      final curved =
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.04),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

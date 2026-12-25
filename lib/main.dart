import "package:flutter/material.dart";

import "src/design.dart";
import "src/shell.dart";
import "src/store.dart";

/// Startup order is load-bearing (Mm Lang Exam v0.3.0 black-screen lesson):
/// binding first, runApp immediately with a visible splash, then load
/// content + saved state asynchronously behind it. Any failure lands on a
/// readable message, never a black screen.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  runApp(MmKidsCodeApp(state: state));
  WidgetsBinding.instance.addPostFrameCallback((_) => state.load());
}

class MmKidsCodeApp extends StatelessWidget {
  final AppState state;
  const MmKidsCodeApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Mm Kids Code",
      debugShowCheckedModeBanner: false,
      theme: kidsTheme(Brightness.light),
      darkTheme: kidsTheme(Brightness.dark),
      themeMode: ThemeMode.system,
      home: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          if (!state.loaded) return const _Splash();
          return Shell(state: state);
        },
      ),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                color: scheme.primary,
                borderRadius: BorderRadius.circular(26),
              ),
              child: const Icon(
                Icons.extension,
                color: Colors.white,
                size: 54,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              "Mm Kids Code",
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            const Text("ဘလောက်တွေ ဆက်ပြီး ကုဒ်ရေးကြစို့!"),
            const SizedBox(height: 24),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}

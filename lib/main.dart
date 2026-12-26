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
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        return MaterialApp(
          title: "Mm Kids Code",
          debugShowCheckedModeBanner: false,
          theme: kidsTheme(Brightness.light),
          darkTheme: kidsTheme(Brightness.dark),
          themeMode: switch (state.themeChoice) {
            "light" => ThemeMode.light,
            "dark" => ThemeMode.dark,
            _ => ThemeMode.system,
          },
          home: !state.loaded ? const _Splash() : Shell(state: state),
        );
      },
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Brand.indigo, Brand.primary],
                ),
                borderRadius: BorderRadius.circular(28),
                boxShadow: const [
                  BoxShadow(color: Brand.primaryDeep, offset: Offset(0, 5)),
                ],
              ),
              child: const Icon(
                Icons.extension_rounded,
                color: Colors.white,
                size: 56,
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
            const Text("ဘလောက်တွေ နှိပ်ထည့်ပြီး ကုဒ်ရေးကြစို့!"),
            const SizedBox(height: 24),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}

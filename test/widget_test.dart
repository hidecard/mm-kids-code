import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:mm_kids_code/src/design.dart";
import "package:mm_kids_code/src/models.dart";
import "package:mm_kids_code/src/screens.dart";
import "package:mm_kids_code/src/shell.dart";
import "package:mm_kids_code/src/stage.dart";
import "package:mm_kids_code/src/store.dart";

/// Smoke tests that need no bundled content assets and no platform
/// channels: state is seeded by hand and load() is never called.
void main() {
  AppState seededState() {
    final state = AppState();
    state.loaded = true;
    state.deviceCode = "TEST-DEVICE-CODE";
    state.chapters = const [
      Chapter(
        id: "move",
        titleMy: "ရွေ့လျားမှု",
        titleEn: "Move",
        free: true,
        lessonIds: ["move-1"],
      ),
      Chapter(
        id: "loop",
        titleMy: "ထပ်ခါ",
        titleEn: "Loops",
        free: false,
        lessonIds: [],
      ),
    ];
    state.lessons = const [
      Lesson(
        id: "move-1",
        chapter: "move",
        titleMy: "ရှေ့သို့",
        titleEn: "Go forward",
        goalMy: "",
        goalEn: "Move the cat",
        stepsMy: [],
        stepsEn: ["Add a move block"],
        starter: [],
        challenge: null,
        checkpoint: [],
      ),
    ];
    return state;
  }

  testWidgets("home shows chapters, badges and ecosystem card", (
    tester,
  ) async {
    // Tall viewport so the lazy ListView builds the ecosystem card too.
    tester.view.physicalSize = const Size(900, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = seededState();
    await tester.pumpWidget(
      MaterialApp(
        theme: kidsTheme(Brightness.light),
        home: Scaffold(
          body: HomeScreen(state: state, onOpenLifetime: () {}),
        ),
      ),
    );
    expect(find.text("Mm Kids Code"), findsOneWidget);
    expect(find.text("ဆက်လေ့လာရန်"), findsOneWidget);
    expect(find.text("ဒီအပတ် ပန်းတိုင်"), findsOneWidget);
    expect(find.text("ရွေ့လျားမှု"), findsOneWidget);
    expect(find.text("Part of the AtuThin Ecosystem"), findsOneWidget);
    expect(find.text("atuthin.com"), findsOneWidget);
  });

  testWidgets("stage paints sprite with say bubble without error", (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Stage(
            view: StageView(x: 40, y: 20, sayText: "Hello!", beepNote: 3),
          ),
        ),
      ),
    );
    expect(find.byType(Stage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets("settings language toggle switches strings", (tester) async {
    final state = seededState();
    await tester.pumpWidget(
      MaterialApp(
        theme: kidsTheme(Brightness.light),
        home: Scaffold(
          body: ListenableBuilder(
            listenable: state,
            builder: (context, _) => SettingsScreen(state: state),
          ),
        ),
      ),
    );
    expect(find.text("ဘာသာစကား"), findsOneWidget);
    await tester.tap(find.text("English"));
    await tester.pump();
    expect(find.text("Language"), findsOneWidget);
  });

  testWidgets("theme sheet switches theme choice", (tester) async {
    tester.view.physicalSize = const Size(900, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = seededState();
    await tester.pumpWidget(
      MaterialApp(
        theme: kidsTheme(Brightness.light),
        home: Scaffold(
          body: ListenableBuilder(
            listenable: state,
            builder: (context, _) => SettingsScreen(state: state),
          ),
        ),
      ),
    );
    await tester.tap(find.text("အရောင်"));
    await tester.pumpAndSettle();
    expect(find.text("အမှောင် ပုံစံ"), findsOneWidget);
    await tester.tap(find.text("အမှောင် ပုံစံ"));
    await tester.pumpAndSettle();
    expect(state.themeChoice, "dark");
  });

  testWidgets("shell shows floating pill navigation", (tester) async {
    final state = seededState();
    await tester.pumpWidget(
      MaterialApp(
        theme: kidsTheme(Brightness.light),
        home: Shell(state: state),
      ),
    );
    expect(find.byType(FloatingNav), findsOneWidget);
    expect(find.text("ပင်မ"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

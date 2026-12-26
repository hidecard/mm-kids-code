import "dart:math" show Random;

import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:mm_kids_code/src/design.dart";
import "package:mm_kids_code/src/models.dart";
import "package:mm_kids_code/src/parent_report.dart";
import "package:mm_kids_code/src/screens.dart";
import "package:mm_kids_code/src/store.dart";

Chapter chapter(String id, List<String> lessonIds) => Chapter(
  id: id,
  titleMy: id,
  titleEn: id,
  free: true,
  lessonIds: lessonIds,
);

AppState seededState() {
  final state = AppState();
  state.loaded = true;
  state.deviceCode = "TEST-DEVICE-CODE";
  state.childName = "မောင်မောင်";
  state.chapters = [
    chapter("move", ["move-1", "move-2"]),
    chapter("loop", ["loop-1", "loop-2"]),
  ];
  state.completedLessons.addAll(["move-1", "move-2", "loop-1"]);
  state.doneCheckpoints.addAll(["move-1", "move-2"]);
  return state;
}

void main() {
  group("concept status", () {
    test("passed needs every lesson AND every checkpoint", () {
      final reports = conceptReports(seededState());
      expect(reports[0].status, ConceptStatus.passed);
      expect(reports[0].certificateReady, isTrue);
      expect(reports[0].checkpointPercent, 100);
      // loop: 1/2 lessons, 0/2 checkpoints -> practice needed, no cert.
      expect(reports[1].status, ConceptStatus.practiceNeeded);
      expect(reports[1].certificateReady, isFalse);
      expect(reports[1].lessonsLeft, 1);
      expect(reports[1].checkpointsLeft, 2);
      expect(finalCertificateReady(reports), isFalse);
    });

    test("untouched chapter is not started; empty is never passed", () {
      final untouched = conceptReportFor(
        chapter("draw", ["draw-1"]),
        0,
        const {},
        const {},
      );
      expect(untouched.status, ConceptStatus.notStarted);
      final empty = conceptReportFor(chapter("x", []), 0, const {}, const {});
      expect(empty.certificateReady, isFalse);
      expect(finalCertificateReady(const []), isFalse);
    });

    test("final certificate needs all chapters passed", () {
      final state = seededState();
      state.completedLessons.add("loop-2");
      state.doneCheckpoints.addAll(["loop-1", "loop-2"]);
      expect(finalCertificateReady(conceptReports(state)), isTrue);
    });
  });

  group("arithmetic parent gate", () {
    test("generated questions are two-digit with a sane answer", () {
      final random = Random(42);
      for (var i = 0; i < 200; i++) {
        final q = generateParentGateQuestion(random);
        expect(q.a, inInclusiveRange(23, 89));
        expect(q.b, greaterThanOrEqualTo(11));
        expect(q.answer, greaterThan(0));
        if (q.subtract) expect(q.b, lessThan(q.a));
        expect(checkParentGateAnswer(q, "${q.answer}"), isTrue);
        expect(checkParentGateAnswer(q, "${q.answer + 1}"), isFalse);
      }
    });

    test("Myanmar digits and spaces are accepted", () {
      const q = ParentGateQuestion(47, 38); // 85
      expect(checkParentGateAnswer(q, "၈၅"), isTrue);
      expect(checkParentGateAnswer(q, " 85 "), isTrue);
      expect(checkParentGateAnswer(q, ""), isFalse);
      expect(checkParentGateAnswer(q, "abc"), isFalse);
    });
  });

  group("certificate and report text", () {
    test("certificate names the child, scope and date, no other claim", () {
      final text = certificateText(
        my: true,
        childName: "မောင်မောင်",
        scopeTitle: "ရွေ့လျားခြင်း",
        lessonCount: 16,
        date: DateTime(2026, 12, 26),
      );
      expect(text, contains("မောင်မောင်"));
      expect(text, contains("ရွေ့လျားခြင်း"));
      expect(text, contains("၁၆"));
      expect(text, contains("၂၀၂၆"));
      expect(text, contains("Mm Kids Code"));
    });

    test("report text lists every chapter with checkpoint percent", () {
      final state = seededState();
      final text = parentReportText(
        my: false,
        childName: state.childName,
        reports: conceptReports(state),
        date: DateTime(2026, 12, 26),
      );
      expect(text, contains("3 / 4"));
      expect(text, contains("move: Passed"));
      expect(text, contains("checkpoint 100%"));
      expect(text, contains("loop: Practice needed"));
    });
  });

  testWidgets("settings entry opens the grown-up gate, not the report", (
    tester,
  ) async {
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
    expect(find.text("မိဘများအတွက် အစီရင်ခံစာ"), findsOneWidget);
    await tester.tap(find.text("မိဘများအတွက် အစီရင်ခံစာ"));
    await tester.pumpAndSettle();
    expect(find.text("လူကြီးများအတွက်သာ"), findsOneWidget);
    // Report itself must not be reachable without answering.
    expect(find.text("အခန်းအလိုက် တိုးတက်မှု"), findsNothing);
  });

  testWidgets("report shows concept status and certificate entry", (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = seededState();
    await tester.pumpWidget(
      MaterialApp(
        theme: kidsTheme(Brightness.light),
        home: ParentReportScreen(state: state),
      ),
    );
    expect(find.text("အောင်မြင်ပြီး"), findsOneWidget);
    expect(find.text("ထပ်လေ့ကျင့်ရန်"), findsOneWidget);
    expect(find.text("လက်မှတ် ကြည့်ရန်"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets("certificate screen renders name and export actions", (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = seededState();
    final report = conceptReports(state).first;
    await tester.pumpWidget(
      MaterialApp(
        theme: kidsTheme(Brightness.light),
        home: CertificateScreen(state: state, report: report),
      ),
    );
    expect(find.text("မောင်မောင်"), findsOneWidget);
    expect(find.text("လက်မှတ်ပုံ သိမ်းရန် (PNG)"), findsOneWidget);
    expect(find.text("လက်မှတ်စာသား ကူးရန်"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

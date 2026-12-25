import "package:flutter_test/flutter_test.dart";
import "package:mm_kids_code/src/engine.dart";

Block b(
  String type, {
  double? a,
  double? b,
  double? c,
  String? text,
  List<Block>? children,
  List<Block>? elseChildren,
}) => Block(
  type,
  a: a,
  b: b,
  c: c,
  text: text,
  children: children,
  elseChildren: elseChildren,
);

void main() {
  group("movement", () {
    test("move goes right from heading 90", () {
      final run = runProgram([b("move", a: 100)]);
      expect(run.finalX, closeTo(100, 0.001));
      expect(run.finalY, closeTo(0, 0.001));
      expect(run.capped, isFalse);
    });

    test("turn then move goes up", () {
      final run = runProgram([b("turn_left", a: 90), b("move", a: 50)]);
      expect(run.finalX, closeTo(0, 0.001));
      expect(run.finalY, closeTo(50, 0.001));
    });

    test("position clamps to the stage", () {
      final run = runProgram([b("move", a: 1000)]);
      expect(run.finalX, kStageMaxX);
      expect(run.touchedEdge, isTrue);
    });

    test("goto/set_x/set_y/glide land on target", () {
      final run = runProgram([
        b("goto_xy", a: 10, b: 20),
        b("set_x", a: -30),
        b("set_y", a: 40),
        b("glide", a: 1, b: 120, c: -60),
      ]);
      expect(run.finalX, closeTo(120, 0.001));
      expect(run.finalY, closeTo(-60, 0.001));
    });

    test("bounce_if_edge reflects heading at the wall", () {
      final run = runProgram([
        b("move", a: 300),
        b("bounce_if_edge"),
        b("move", a: 40),
      ]);
      expect(run.finalHeading, closeTo(270, 0.001));
      expect(run.finalX, lessThan(kStageMaxX));
    });
  });

  group("pen", () {
    test("repeat draws a square and returns near start", () {
      final run = runProgram([
        b("pen_down"),
        b(
          "repeat",
          a: 4,
          children: [b("move", a: 100), b("turn_right", a: 90)],
        ),
      ]);
      expect(run.segments.length, 4);
      expect(run.finalX, closeTo(0, 0.001));
      expect(run.finalY, closeTo(0, 0.001));
    });

    test("pen_up stops drawing; clear wipes segments", () {
      final run = runProgram([
        b("pen_down"),
        b("move", a: 50),
        b("pen_up"),
        b("move", a: 50),
      ]);
      expect(run.segments.length, 1);

      final cleared = runProgram([
        b("pen_down"),
        b("move", a: 50),
        b("clear"),
      ]);
      expect(cleared.segments, isEmpty);
      expect(cleared.trace.last.clearedStage, isTrue);
    });

    test("pen color and size are recorded on segments", () {
      final run = runProgram([
        b("pen_color", text: "#ff0000"),
        b("pen_size", a: 8),
        b("pen_down"),
        b("move", a: 10),
      ]);
      expect(run.segments.single.colorHex, "#FF0000");
      expect(run.segments.single.size, 8);
      expect(run.penColorsUsed, contains("#FF0000"));
    });
  });

  group("control", () {
    test("if_touch_edge runs children at edge, else otherwise", () {
      final atEdge = runProgram([
        b("goto_xy", a: 240, b: 0),
        b(
          "if_touch_edge",
          children: [b("say", text: "edge")],
          elseChildren: [b("say", text: "middle")],
        ),
      ]);
      expect(atEdge.sayTexts, ["edge"]);

      final middle = runProgram([
        b(
          "if_touch_edge",
          children: [b("say", text: "edge")],
          elseChildren: [b("say", text: "middle")],
        ),
      ]);
      expect(middle.sayTexts, ["middle"]);
    });

    test("if_x_gt branches on x", () {
      final run = runProgram([
        b("move", a: 150),
        b(
          "if_x_gt",
          a: 100,
          children: [b("say", text: "far")],
          elseChildren: [b("say", text: "near")],
        ),
      ]);
      expect(run.sayTexts, ["far"]);
    });

    test("forever stops honestly at the execution cap", () {
      final run = runProgram([
        b("forever", children: [b("turn_right", a: 1)]),
      ]);
      expect(run.capped, isTrue);
      expect(run.executedBlocks, kMaxExecutedBlocks);
    });

    test("empty forever also terminates at the cap", () {
      final run = runProgram([b("forever")]);
      expect(run.capped, isTrue);
    });
  });

  group("variables and looks", () {
    test("set_var and change_var accumulate", () {
      final run = runProgram([
        b("set_var", text: "score", a: 5),
        b(
          "repeat",
          a: 3,
          children: [b("change_var", text: "score", a: 2)],
        ),
      ]);
      expect(run.vars["score"], 11);
    });

    test("say, costume, size, visibility, beep land in trace", () {
      final run = runProgram([
        b("say", text: "Hello!", a: 1),
        b("next_costume"),
        b("set_size", a: 150),
        b("hide"),
        b("beep", a: 3),
      ]);
      expect(run.sayTexts, ["Hello!"]);
      expect(run.finalCostume, 1);
      expect(run.finalSizePercent, 150);
      expect(run.finalVisible, isFalse);
      expect(run.trace.last.beepNote, 3);
      // Say snapshot carries the bubble text; later steps clear it.
      expect(run.trace.first.sayText, "Hello!");
      expect(run.trace[1].sayText, isNull);
    });

    test("unknown block types are skipped, not fatal", () {
      final run = runProgram([b("mystery_block"), b("move", a: 10)]);
      expect(run.finalX, closeTo(10, 0.001));
    });
  });

  group("challenge checks", () {
    List<CheckResult> check(
      List<Map<String, dynamic>> checks,
      List<Block> program,
    ) => evaluateChecks(
      [for (final c in checks) ChallengeCheck.fromJson(c)],
      program,
      runProgram(program),
    );

    test("passing program passes every check type", () {
      final program = [
        b("pen_color", text: "#FF0000"),
        b("pen_down"),
        b(
          "repeat",
          a: 4,
          children: [b("move", a: 100), b("turn_right", a: 90)],
        ),
        b("goto_xy", a: 150, b: 0),
        b("say", text: "I did it!"),
        b("set_var", text: "score", a: 10),
      ];
      final results = check([
        {"type": "min_blocks", "block": "move", "count": 1},
        {"type": "max_blocks", "count": 12},
        {"type": "sprite_moved", "minDist": 300},
        {"type": "sprite_x_gt", "value": 100},
        {"type": "sprite_x_lt", "value": 200},
        {"type": "sprite_y_gt", "value": -10},
        {"type": "sprite_y_lt", "value": 10},
        {"type": "drew", "minSegments": 4},
        {"type": "said", "contains": "did"},
        {"type": "used_loop"},
        {"type": "var_equals", "name": "score", "value": 10},
        {"type": "reached", "x": 150, "y": 0, "radius": 40},
        {"type": "pen_color_used", "color": "#ff0000"},
      ], program);
      expect(results.every((r) => r.passed), isTrue, reason: "$results");
    });

    test("weak program fails checks honestly", () {
      final program = [b("move", a: 10)];
      final results = check([
        {"type": "min_blocks", "block": "move", "count": 3},
        {"type": "max_blocks", "count": 0},
        {"type": "sprite_moved", "minDist": 100},
        {"type": "sprite_x_gt", "value": 100},
        {"type": "sprite_x_lt", "value": 5},
        {"type": "sprite_y_gt", "value": 50},
        {"type": "sprite_y_lt", "value": -50},
        {"type": "drew", "minSegments": 4},
        {"type": "said", "contains": "hello"},
        {"type": "used_loop"},
        {"type": "var_equals", "name": "score", "value": 10},
        {"type": "reached", "x": 200, "y": 100, "radius": 20},
        {"type": "pen_color_used", "color": "#FF0000"},
        {"type": "not_a_real_check"},
      ], program);
      expect(results.every((r) => !r.passed), isTrue);
    });
  });

  group("block JSON", () {
    test("round-trips nested blocks with else branch", () {
      final original = b(
        "if_x_gt",
        a: 50,
        children: [b("move", a: 10)],
        elseChildren: [b("say", text: "hi", a: 2)],
      );
      final restored = Block.fromJson(original.toJson());
      expect(restored.type, "if_x_gt");
      expect(restored.a, 50);
      expect(restored.children.single.type, "move");
      expect(restored.elseChildren.single.text, "hi");
      expect(countBlocks([restored]), 3);
    });

    test("cloneFresh gives new ids", () {
      final original = defaultBlock("repeat");
      final clone = original.cloneFresh();
      expect(clone.id, isNot(original.id));
      expect(clone.children.single.id, isNot(original.children.single.id));
    });

    test("every palette type has a default block", () {
      for (final type in kBlockTypes) {
        expect(defaultBlock(type).type, type);
      }
      expect(kBlockTypes.length, 26);
    });
  });
}

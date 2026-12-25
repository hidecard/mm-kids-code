/// Pure-Dart block interpreter for Mm Kids Code.
///
/// No Flutter imports here: the engine is unit-testable on its own and the
/// UI only animates the [RunResult] trace it produces.
///
/// Stage coordinates are Scratch-like: x in -240..240, y in -180..180,
/// sprite starts at (0, 0) heading 90 (pointing right; 0 = up).
library;

import "dart:math" as math;

const double kStageMinX = -240;
const double kStageMaxX = 240;
const double kStageMinY = -180;
const double kStageMaxY = 180;

/// Hard cap on total executed blocks so `forever` always terminates.
const int kMaxExecutedBlocks = 10000;

/// Number of sprite costumes (cat, rocket, star, fish).
const int kCostumeCount = 4;

/// All 26 locked block types (see SPEC.md).
const List<String> kBlockTypes = [
  "move",
  "turn_right",
  "turn_left",
  "goto_xy",
  "set_x",
  "set_y",
  "glide",
  "bounce_if_edge",
  "say",
  "wait",
  "show",
  "hide",
  "set_size",
  "next_costume",
  "beep",
  "pen_down",
  "pen_up",
  "pen_color",
  "pen_size",
  "clear",
  "repeat",
  "forever",
  "if_touch_edge",
  "if_x_gt",
  "set_var",
  "change_var",
];

bool isContainerType(String type) =>
    type == "repeat" ||
    type == "forever" ||
    type == "if_touch_edge" ||
    type == "if_x_gt";

bool hasElseBranch(String type) =>
    type == "if_touch_edge" || type == "if_x_gt";

int _idCounter = 0;
String newBlockId() => "b${++_idCounter}";

/// One block instance. JSON shape is locked by SPEC.md:
/// {"type": "...", "a": num?, "b": num?, "c": num?, "text": "..."?,
///  "children": [Block]?, "else": [Block]?}
/// Editor instances also carry a unique [id] for run highlighting; ids are
/// kept in exported JSON and regenerated on import when missing/duplicated.
class Block {
  String id;
  String type;
  double? a;
  double? b;
  double? c;
  String? text;
  List<Block> children;
  List<Block> elseChildren;

  Block(
    this.type, {
    String? id,
    this.a,
    this.b,
    this.c,
    this.text,
    List<Block>? children,
    List<Block>? elseChildren,
  }) : id = id ?? newBlockId(),
       children = children ?? <Block>[],
       elseChildren = elseChildren ?? <Block>[];

  factory Block.fromJson(Map<String, dynamic> json) {
    List<Block> parseList(Object? raw) {
      if (raw is! List) return <Block>[];
      return [
        for (final item in raw)
          if (item is Map) Block.fromJson(Map<String, dynamic>.from(item)),
      ];
    }

    double? parseNum(Object? raw) => raw is num ? raw.toDouble() : null;
    final rawId = json["id"];
    return Block(
      (json["type"] ?? "").toString(),
      id: rawId is String && rawId.isNotEmpty ? rawId : null,
      a: parseNum(json["a"]),
      b: parseNum(json["b"]),
      c: parseNum(json["c"]),
      text: json["text"]?.toString(),
      children: parseList(json["children"]),
      elseChildren: parseList(json["else"]),
    );
  }

  Map<String, dynamic> toJson() => {
    "id": id,
    "type": type,
    if (a != null) "a": a,
    if (b != null) "b": b,
    if (c != null) "c": c,
    if (text != null) "text": text,
    if (children.isNotEmpty)
      "children": [for (final child in children) child.toJson()],
    if (elseChildren.isNotEmpty)
      "else": [for (final child in elseChildren) child.toJson()],
  };

  /// Deep copy with fresh ids (used when loading starter/project blocks so
  /// highlighting ids never collide with an existing program).
  Block cloneFresh() => Block(
    type,
    a: a,
    b: b,
    c: c,
    text: text,
    children: [for (final child in children) child.cloneFresh()],
    elseChildren: [for (final child in elseChildren) child.cloneFresh()],
  );
}

List<Block> cloneProgram(List<Block> program) => [
  for (final block in program) block.cloneFresh(),
];

/// Total blocks in the tree, counting nested children and else branches.
int countBlocks(List<Block> program) {
  var total = 0;
  for (final block in program) {
    total += 1 + countBlocks(block.children) + countBlocks(block.elseChildren);
  }
  return total;
}

int countBlocksOfType(List<Block> program, String type) {
  var total = 0;
  for (final block in program) {
    if (block.type == type) total++;
    total += countBlocksOfType(block.children, type);
    total += countBlocksOfType(block.elseChildren, type);
  }
  return total;
}

bool programUsesLoop(List<Block> program) =>
    countBlocksOfType(program, "repeat") > 0 ||
    countBlocksOfType(program, "forever") > 0;

/// A default instance of [type] as added from the palette.
Block defaultBlock(String type) {
  switch (type) {
    case "move":
      return Block(type, a: 50);
    case "turn_right":
    case "turn_left":
      return Block(type, a: 15);
    case "goto_xy":
      return Block(type, a: 0, b: 0);
    case "set_x":
    case "set_y":
      return Block(type, a: 0);
    case "glide":
      return Block(type, a: 1, b: 100, c: 0);
    case "say":
      return Block(type, text: "Hello!", a: 2);
    case "wait":
      return Block(type, a: 1);
    case "set_size":
      return Block(type, a: 100);
    case "beep":
      return Block(type, a: 1);
    case "pen_color":
      return Block(type, text: "#FF0000");
    case "pen_size":
      return Block(type, a: 3);
    case "repeat":
      return Block(type, a: 4, children: [defaultBlock("move")]);
    case "forever":
      return Block(type, children: [defaultBlock("move")]);
    case "if_touch_edge":
      return Block(type, children: [Block("bounce_if_edge")]);
    case "if_x_gt":
      return Block(type, a: 100, children: [defaultBlock("say")]);
    case "set_var":
      return Block(type, text: "score", a: 0);
    case "change_var":
      return Block(type, text: "score", a: 1);
    default:
      return Block(type);
  }
}

/// One pen line segment in stage coordinates.
class PenSegment {
  final double x1, y1, x2, y2;
  final String colorHex;
  final double size;
  const PenSegment(this.x1, this.y1, this.x2, this.y2, this.colorHex, this.size);
}

/// Immutable sprite snapshot after one executed block (or glide sub-step).
class TraceStep {
  final String blockId;
  final String blockType;
  final double x;
  final double y;
  final double heading;
  final bool visible;
  final double sizePercent;
  final int costume;
  final String? sayText;
  final int? beepNote;
  final List<PenSegment> segmentsAdded;
  final bool clearedStage;
  final Map<String, double> vars;
  final int delayMs;

  const TraceStep({
    required this.blockId,
    required this.blockType,
    required this.x,
    required this.y,
    required this.heading,
    required this.visible,
    required this.sizePercent,
    required this.costume,
    required this.sayText,
    required this.beepNote,
    required this.segmentsAdded,
    required this.clearedStage,
    required this.vars,
    required this.delayMs,
  });
}

class RunResult {
  final List<TraceStep> trace;
  final List<PenSegment> segments;
  final double finalX;
  final double finalY;
  final double finalHeading;
  final bool finalVisible;
  final double finalSizePercent;
  final int finalCostume;
  final Map<String, double> vars;
  final List<String> sayTexts;
  final Set<String> penColorsUsed;
  final double totalDistance;
  final int executedBlocks;

  /// True when execution stopped at [kMaxExecutedBlocks] (e.g. `forever`).
  final bool capped;

  /// Every position the sprite occupied, for the `reached` check.
  final List<(double, double)> visited;

  const RunResult({
    required this.trace,
    required this.segments,
    required this.finalX,
    required this.finalY,
    required this.finalHeading,
    required this.finalVisible,
    required this.finalSizePercent,
    required this.finalCostume,
    required this.vars,
    required this.sayTexts,
    required this.penColorsUsed,
    required this.totalDistance,
    required this.executedBlocks,
    required this.capped,
    required this.visited,
  });

  bool get touchedEdge =>
      visited.any(
        (p) =>
            p.$1 <= kStageMinX ||
            p.$1 >= kStageMaxX ||
            p.$2 <= kStageMinY ||
            p.$2 >= kStageMaxY,
      );
}

String normalizeColorHex(String raw) {
  var value = raw.trim().toUpperCase();
  if (!value.startsWith("#")) value = "#$value";
  return value;
}

/// Runs [program] and returns the full trace. Never throws on odd input:
/// unknown block types are skipped, missing params fall back to defaults.
RunResult runProgram(List<Block> program) {
  final runner = _Runner();
  runner.runList(program);
  return runner.result();
}

class _Runner {
  double x = 0;
  double y = 0;
  double heading = 90;
  bool visible = true;
  double sizePercent = 100;
  int costume = 0;
  bool penDown = false;
  String penColor = "#7C3AED";
  double penSize = 3;
  String? sayText;
  final Map<String, double> vars = {};
  final List<TraceStep> trace = [];
  final List<PenSegment> segments = [];
  final List<String> sayTexts = [];
  final Set<String> penColorsUsed = {};
  final List<(double, double)> visited = [(0, 0)];
  double totalDistance = 0;
  int executed = 0;
  bool capped = false;

  RunResult result() => RunResult(
    trace: trace,
    segments: segments,
    finalX: x,
    finalY: y,
    finalHeading: heading,
    finalVisible: visible,
    finalSizePercent: sizePercent,
    finalCostume: costume,
    vars: Map.of(vars),
    sayTexts: sayTexts,
    penColorsUsed: penColorsUsed,
    totalDistance: totalDistance,
    executedBlocks: executed,
    capped: capped,
    visited: visited,
  );

  bool get _atCap => executed >= kMaxExecutedBlocks;

  /// Counts one executed block. Returns false when the cap is hit, in
  /// which case callers must stop executing further blocks.
  bool _tick() {
    if (_atCap) {
      capped = true;
      return false;
    }
    executed++;
    return true;
  }

  void _snapshot(
    Block block, {
    List<PenSegment> added = const [],
    bool cleared = false,
    int? beepNote,
    int delayMs = 160,
  }) {
    trace.add(
      TraceStep(
        blockId: block.id,
        blockType: block.type,
        x: x,
        y: y,
        heading: heading,
        visible: visible,
        sizePercent: sizePercent,
        costume: costume,
        sayText: sayText,
        beepNote: beepNote,
        segmentsAdded: added,
        clearedStage: cleared,
        vars: Map.of(vars),
        delayMs: delayMs,
      ),
    );
  }

  /// Moves the sprite to a clamped position, recording pen + distance.
  /// Returns segments added by this move.
  List<PenSegment> _moveTo(double newX, double newY) {
    final clampedX = newX.clamp(kStageMinX, kStageMaxX).toDouble();
    final clampedY = newY.clamp(kStageMinY, kStageMaxY).toDouble();
    final dx = clampedX - x;
    final dy = clampedY - y;
    totalDistance += math.sqrt(dx * dx + dy * dy);
    final added = <PenSegment>[];
    if (penDown && (dx != 0 || dy != 0)) {
      final segment = PenSegment(x, y, clampedX, clampedY, penColor, penSize);
      segments.add(segment);
      added.add(segment);
    }
    x = clampedX;
    y = clampedY;
    visited.add((x, y));
    return added;
  }

  bool get _touchingEdge =>
      x <= kStageMinX || x >= kStageMaxX || y <= kStageMinY || y >= kStageMaxY;

  double _normalizeHeading(double value) {
    var result = value % 360;
    if (result < 0) result += 360;
    return result;
  }

  void runList(List<Block> blocks) {
    for (final block in blocks) {
      if (capped) return;
      runBlock(block);
    }
  }

  void runBlock(Block block) {
    if (!_tick()) return;
    final a = block.a ?? 0;
    switch (block.type) {
      case "move":
        final rad = heading * math.pi / 180;
        final added = _moveTo(x + a * math.sin(rad), y + a * math.cos(rad));
        _snapshot(block, added: added);
      case "turn_right":
        heading = _normalizeHeading(heading + a);
        _snapshot(block);
      case "turn_left":
        heading = _normalizeHeading(heading - a);
        _snapshot(block);
      case "goto_xy":
        final added = _moveTo(a, block.b ?? 0);
        _snapshot(block, added: added);
      case "set_x":
        final added = _moveTo(a, y);
        _snapshot(block, added: added);
      case "set_y":
        final added = _moveTo(x, a);
        _snapshot(block, added: added);
      case "glide":
        _glide(block);
      case "bounce_if_edge":
        if (_touchingEdge) {
          // Reflect heading off the touched wall(s), Scratch-style.
          if (x <= kStageMinX || x >= kStageMaxX) {
            heading = _normalizeHeading(360 - heading);
          }
          if (y <= kStageMinY || y >= kStageMaxY) {
            heading = _normalizeHeading(180 - heading);
          }
          // Nudge inward so the next move leaves the edge.
          x = x.clamp(kStageMinX + 1, kStageMaxX - 1).toDouble();
          y = y.clamp(kStageMinY + 1, kStageMaxY - 1).toDouble();
          visited.add((x, y));
        }
        _snapshot(block);
      case "say":
        sayText = block.text ?? "";
        if (sayText!.isNotEmpty) sayTexts.add(sayText!);
        final seconds = block.a ?? 2;
        _snapshot(
          block,
          delayMs: (seconds.clamp(0.2, 10) * 1000).round(),
        );
        sayText = null;
      case "wait":
        _snapshot(block, delayMs: (a.clamp(0, 10) * 1000).round());
      case "show":
        visible = true;
        _snapshot(block);
      case "hide":
        visible = false;
        _snapshot(block);
      case "set_size":
        sizePercent = a.clamp(10, 300).toDouble();
        _snapshot(block);
      case "next_costume":
        costume = (costume + 1) % kCostumeCount;
        _snapshot(block);
      case "beep":
        final note = a.round().clamp(1, 8);
        _snapshot(block, beepNote: note, delayMs: 350);
      case "pen_down":
        penDown = true;
        _snapshot(block, delayMs: 60);
      case "pen_up":
        penDown = false;
        _snapshot(block, delayMs: 60);
      case "pen_color":
        penColor = normalizeColorHex(block.text ?? "#000000");
        penColorsUsed.add(penColor);
        _snapshot(block, delayMs: 60);
      case "pen_size":
        penSize = a.clamp(1, 30).toDouble();
        _snapshot(block, delayMs: 60);
      case "clear":
        segments.clear();
        _snapshot(block, cleared: true, delayMs: 60);
      case "repeat":
        _snapshot(block, delayMs: 60);
        final count = a.round().clamp(0, kMaxExecutedBlocks);
        for (var i = 0; i < count && !capped; i++) {
          // Tick per iteration so even an empty repeat terminates honestly.
          if (i > 0 && !_tick()) break;
          runList(block.children);
        }
      case "forever":
        _snapshot(block, delayMs: 60);
        var first = true;
        while (!capped) {
          if (!first && !_tick()) break;
          first = false;
          runList(block.children);
        }
      case "if_touch_edge":
        _snapshot(block, delayMs: 60);
        runList(_touchingEdge ? block.children : block.elseChildren);
      case "if_x_gt":
        _snapshot(block, delayMs: 60);
        runList(x > a ? block.children : block.elseChildren);
      case "set_var":
        vars[block.text ?? "score"] = a;
        _snapshot(block, delayMs: 80);
      case "change_var":
        final name = block.text ?? "score";
        vars[name] = (vars[name] ?? 0) + a;
        _snapshot(block, delayMs: 80);
      default:
        // Unknown block type: skip honestly, keep running the rest.
        _snapshot(block, delayMs: 0);
    }
  }

  void _glide(Block block) {
    final seconds = (block.a ?? 1).clamp(0, 10).toDouble();
    final targetX = block.b ?? 0;
    final targetY = block.c ?? 0;
    final startX = x;
    final startY = y;
    final steps = math.max(1, math.min(50, (seconds * 10).round()));
    for (var i = 1; i <= steps; i++) {
      final t = i / steps;
      final added = _moveTo(
        startX + (targetX - startX) * t,
        startY + (targetY - startY) * t,
      );
      _snapshot(
        block,
        added: added,
        delayMs: math.max(16, (seconds * 1000 / steps).round()),
      );
    }
  }
}

/// One challenge check as declared in content JSON.
class ChallengeCheck {
  final String type;
  final Map<String, dynamic> params;
  const ChallengeCheck(this.type, this.params);

  factory ChallengeCheck.fromJson(Map<String, dynamic> json) =>
      ChallengeCheck((json["type"] ?? "").toString(), json);

  double paramNum(String key, [double fallback = 0]) {
    final raw = params[key];
    return raw is num ? raw.toDouble() : fallback;
  }

  String paramText(String key, [String fallback = ""]) =>
      params[key]?.toString() ?? fallback;
}

class CheckResult {
  final ChallengeCheck check;
  final bool passed;

  /// Short factual detail, e.g. "move blocks: 2 / 3". Language-neutral
  /// numbers so the UI can show it under either language.
  final String detail;
  const CheckResult(this.check, this.passed, this.detail);
}

/// Evaluates every check against the program and its run, honestly:
/// a check only passes when the program/run really satisfies it.
List<CheckResult> evaluateChecks(
  List<ChallengeCheck> checks,
  List<Block> program,
  RunResult run,
) {
  return [for (final check in checks) _evaluateOne(check, program, run)];
}

CheckResult _evaluateOne(
  ChallengeCheck check,
  List<Block> program,
  RunResult run,
) {
  switch (check.type) {
    case "min_blocks":
      final blockType = check.paramText("block");
      final need = check.paramNum("count").round();
      final have = countBlocksOfType(program, blockType);
      return CheckResult(check, have >= need, "$blockType: $have / $need");
    case "max_blocks":
      final need = check.paramNum("count").round();
      final have = countBlocks(program);
      return CheckResult(check, have <= need, "blocks: $have / $need");
    case "sprite_moved":
      final need = check.paramNum("minDist");
      return CheckResult(
        check,
        run.totalDistance >= need,
        "distance: ${run.totalDistance.round()} / ${need.round()}",
      );
    case "sprite_x_gt":
      final value = check.paramNum("value");
      return CheckResult(
        check,
        run.finalX > value,
        "x: ${run.finalX.round()} > ${value.round()}",
      );
    case "sprite_x_lt":
      final value = check.paramNum("value");
      return CheckResult(
        check,
        run.finalX < value,
        "x: ${run.finalX.round()} < ${value.round()}",
      );
    case "sprite_y_gt":
      final value = check.paramNum("value");
      return CheckResult(
        check,
        run.finalY > value,
        "y: ${run.finalY.round()} > ${value.round()}",
      );
    case "sprite_y_lt":
      final value = check.paramNum("value");
      return CheckResult(
        check,
        run.finalY < value,
        "y: ${run.finalY.round()} < ${value.round()}",
      );
    case "drew":
      final need = check.paramNum("minSegments").round();
      return CheckResult(
        check,
        run.segments.length >= need,
        "lines: ${run.segments.length} / $need",
      );
    case "said":
      final needle = check.paramText("contains").toLowerCase();
      final found = run.sayTexts.any(
        (text) => text.toLowerCase().contains(needle),
      );
      return CheckResult(check, found, "say contains: $needle");
    case "used_loop":
      final used = programUsesLoop(program);
      return CheckResult(check, used, "loop used: $used");
    case "var_equals":
      final name = check.paramText("name", "score");
      final value = check.paramNum("value");
      final actual = run.vars[name];
      final passed = actual != null && (actual - value).abs() < 1e-9;
      return CheckResult(
        check,
        passed,
        "$name: ${actual ?? "-"} / $value",
      );
    case "reached":
      final targetX = check.paramNum("x");
      final targetY = check.paramNum("y");
      final radius = check.paramNum("radius", 40);
      var best = double.infinity;
      for (final point in run.visited) {
        final dx = point.$1 - targetX;
        final dy = point.$2 - targetY;
        best = math.min(best, math.sqrt(dx * dx + dy * dy));
      }
      return CheckResult(
        check,
        best <= radius,
        "closest: ${best.round()} / ${radius.round()}",
      );
    case "pen_color_used":
      final color = normalizeColorHex(check.paramText("color"));
      final used = run.penColorsUsed.contains(color);
      return CheckResult(check, used, "pen color $color used: $used");
    default:
      // Unknown check type never passes silently.
      return CheckResult(check, false, "unknown check: ${check.type}");
  }
}

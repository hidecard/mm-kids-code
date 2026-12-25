/// Content models: chapters, lessons, challenges, checkpoints.
///
/// Parsing is defensive: missing/wrong-typed fields fall back to empty
/// values instead of throwing, so a content typo degrades one lesson
/// rather than black-screening the app.
library;

import "dart:convert";

import "engine.dart";

String _text(Map<String, dynamic> json, String key) =>
    json[key]?.toString() ?? "";

List<String> _textList(Map<String, dynamic> json, String key) {
  final raw = json[key];
  if (raw is! List) return const [];
  return [for (final item in raw) item.toString()];
}

List<Block> _blockList(Object? raw) {
  if (raw is! List) return const [];
  return [
    for (final item in raw)
      if (item is Map) Block.fromJson(Map<String, dynamic>.from(item)),
  ];
}

class Chapter {
  final String id;
  final String titleMy;
  final String titleEn;
  final bool free;
  final List<String> lessonIds;

  const Chapter({
    required this.id,
    required this.titleMy,
    required this.titleEn,
    required this.free,
    required this.lessonIds,
  });

  factory Chapter.fromJson(Map<String, dynamic> json) => Chapter(
    id: _text(json, "id"),
    titleMy: _text(json, "title_my"),
    titleEn: _text(json, "title_en"),
    free: json["free"] == true,
    lessonIds: _textList(json, "lessonIds"),
  );

  String title(bool my) => my && titleMy.isNotEmpty ? titleMy : titleEn;
}

class CheckpointQuestion {
  final String qMy;
  final String qEn;
  final List<String> optionsMy;
  final List<String> optionsEn;
  final int answer;

  const CheckpointQuestion({
    required this.qMy,
    required this.qEn,
    required this.optionsMy,
    required this.optionsEn,
    required this.answer,
  });

  factory CheckpointQuestion.fromJson(Map<String, dynamic> json) =>
      CheckpointQuestion(
        qMy: _text(json, "q_my"),
        qEn: _text(json, "q_en"),
        optionsMy: _textList(json, "options_my"),
        optionsEn: _textList(json, "options_en"),
        answer: json["answer"] is num ? (json["answer"] as num).toInt() : 0,
      );

  String question(bool my) => my && qMy.isNotEmpty ? qMy : qEn;

  List<String> options(bool my) =>
      my && optionsMy.isNotEmpty ? optionsMy : optionsEn;
}

class Challenge {
  final String descMy;
  final String descEn;
  final List<ChallengeCheck> checks;

  const Challenge({
    required this.descMy,
    required this.descEn,
    required this.checks,
  });

  factory Challenge.fromJson(Map<String, dynamic> json) {
    final rawChecks = json["checks"];
    return Challenge(
      descMy: _text(json, "desc_my"),
      descEn: _text(json, "desc_en"),
      checks: [
        if (rawChecks is List)
          for (final item in rawChecks)
            if (item is Map)
              ChallengeCheck.fromJson(Map<String, dynamic>.from(item)),
      ],
    );
  }

  String desc(bool my) => my && descMy.isNotEmpty ? descMy : descEn;
}

class Lesson {
  final String id;
  final String chapter;
  final String titleMy;
  final String titleEn;
  final String goalMy;
  final String goalEn;
  final List<String> stepsMy;
  final List<String> stepsEn;
  final List<Block> starter;
  final Challenge? challenge;
  final List<CheckpointQuestion> checkpoint;

  const Lesson({
    required this.id,
    required this.chapter,
    required this.titleMy,
    required this.titleEn,
    required this.goalMy,
    required this.goalEn,
    required this.stepsMy,
    required this.stepsEn,
    required this.starter,
    required this.challenge,
    required this.checkpoint,
  });

  factory Lesson.fromJson(Map<String, dynamic> json) {
    final rawChallenge = json["challenge"];
    final rawCheckpoint = json["checkpoint"];
    return Lesson(
      id: _text(json, "id"),
      chapter: _text(json, "chapter"),
      titleMy: _text(json, "title_my"),
      titleEn: _text(json, "title_en"),
      goalMy: _text(json, "goal_my"),
      goalEn: _text(json, "goal_en"),
      stepsMy: _textList(json, "steps_my"),
      stepsEn: _textList(json, "steps_en"),
      starter: _blockList(json["starter"]),
      challenge: rawChallenge is Map
          ? Challenge.fromJson(Map<String, dynamic>.from(rawChallenge))
          : null,
      checkpoint: [
        if (rawCheckpoint is List)
          for (final item in rawCheckpoint)
            if (item is Map)
              CheckpointQuestion.fromJson(Map<String, dynamic>.from(item)),
      ],
    );
  }

  String title(bool my) => my && titleMy.isNotEmpty ? titleMy : titleEn;
  String goal(bool my) => my && goalMy.isNotEmpty ? goalMy : goalEn;
  List<String> steps(bool my) => my && stepsMy.isNotEmpty ? stepsMy : stepsEn;
}

/// A saved kid project (name + program).
class Project {
  final String id;
  String name;
  List<Block> blocks;
  final DateTime updatedAt;

  Project({
    required this.id,
    required this.name,
    required this.blocks,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
    "id": id,
    "name": name,
    "blocks": [for (final block in blocks) block.toJson()],
    "updatedAt": updatedAt.toIso8601String(),
  };

  factory Project.fromJson(Map<String, dynamic> json) => Project(
    id: _text(json, "id").isEmpty
        ? DateTime.now().microsecondsSinceEpoch.toString()
        : _text(json, "id"),
    name: _text(json, "name"),
    blocks: _blockList(json["blocks"]),
    updatedAt:
        DateTime.tryParse(_text(json, "updatedAt")) ?? DateTime.now(),
  );

  /// Export text a kid/parent can copy and share.
  String exportJson() => jsonEncode({
    "app": "mm-kids-code",
    "name": name,
    "blocks": [for (final block in blocks) block.toJson()],
  });

  /// Parses exported JSON (also accepts a bare block list). Returns null
  /// when the text is not a recognisable project.
  static Project? importJson(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        final blocks = _blockList(decoded);
        if (blocks.isEmpty) return null;
        return Project(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          name: "Imported",
          blocks: cloneProgram(blocks),
          updatedAt: DateTime.now(),
        );
      }
      if (decoded is Map) {
        final map = Map<String, dynamic>.from(decoded);
        final blocks = _blockList(map["blocks"]);
        if (blocks.isEmpty) return null;
        final name = _text(map, "name");
        return Project(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          name: name.isEmpty ? "Imported" : name,
          blocks: cloneProgram(blocks),
          updatedAt: DateTime.now(),
        );
      }
    } catch (_) {
      return null;
    }
    return null;
  }
}

List<Chapter> parseChapters(String raw) {
  final decoded = jsonDecode(raw);
  if (decoded is! List) return const [];
  return [
    for (final item in decoded)
      if (item is Map) Chapter.fromJson(Map<String, dynamic>.from(item)),
  ];
}

List<Lesson> parseLessons(String raw) {
  final decoded = jsonDecode(raw);
  if (decoded is! List) return const [];
  return [
    for (final item in decoded)
      if (item is Map) Lesson.fromJson(Map<String, dynamic>.from(item)),
  ];
}

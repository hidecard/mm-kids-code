import "package:flutter_test/flutter_test.dart";
import "package:mm_kids_code/src/engine.dart";
import "package:mm_kids_code/src/models.dart";

const chaptersFixture = """
[
  {"id":"move","title_my":"ရွေ့လျားမှု","title_en":"Move","free":true,
   "lessonIds":["move-1","move-2"]},
  {"id":"loop","title_my":"ထပ်ခါ","title_en":"Loops","free":false,
   "lessonIds":["loop-1"]}
]
""";

const lessonsFixture = """
[
  {"id":"move-1","chapter":"move","title_my":"ရှေ့သို့","title_en":"Go forward",
   "goal_my":"ရွေ့ပါ","goal_en":"Move the cat",
   "steps_my":["ဘလောက်ထည့်ပါ"],"steps_en":["Add a move block"],
   "starter":[{"type":"move","a":50}],
   "challenge":{"desc_my":"၁၀၀ ရွေ့ပါ","desc_en":"Move 100 steps",
     "checks":[{"type":"sprite_moved","minDist":100}]},
   "checkpoint":[{"q_my":"မေးခွန်း","q_en":"Which block moves?",
     "options_my":["က","ခ","ဂ","ဃ"],
     "options_en":["Move","Say","Wait","Hide"],"answer":0}]}
]
""";

void main() {
  test("parses chapters fixture", () {
    final chapters = parseChapters(chaptersFixture);
    expect(chapters.length, 2);
    expect(chapters.first.free, isTrue);
    expect(chapters.last.free, isFalse);
    expect(chapters.first.lessonIds, ["move-1", "move-2"]);
    expect(chapters.first.title(true), "ရွေ့လျားမှု");
    expect(chapters.first.title(false), "Move");
  });

  test("parses lessons fixture with starter, challenge, checkpoint", () {
    final lessons = parseLessons(lessonsFixture);
    final lesson = lessons.single;
    expect(lesson.id, "move-1");
    expect(lesson.starter.single.type, "move");
    expect(lesson.starter.single.a, 50);
    expect(lesson.challenge!.checks.single.type, "sprite_moved");
    expect(lesson.checkpoint.single.answer, 0);
    expect(lesson.checkpoint.single.options(false).length, 4);
    expect(lesson.steps(true), ["ဘလောက်ထည့်ပါ"]);
  });

  test("malformed entries degrade instead of throwing", () {
    final lessons = parseLessons('[{"id":"x"}, 42, null]');
    expect(lessons.length, 1);
    expect(lessons.single.titleEn, "");
    expect(lessons.single.challenge, isNull);
    expect(parseChapters("{}"), isEmpty);
  });

  test("project export/import round-trips, with and without ids", () {
    final project = Project(
      id: "p1",
      name: "Square",
      blocks: [
        Block("pen_down"),
        Block(
          "repeat",
          a: 4,
          children: [Block("move", a: 80), Block("turn_right", a: 90)],
        ),
      ],
      updatedAt: DateTime(2026, 12, 25),
    );
    final imported = Project.importJson(project.exportJson());
    expect(imported, isNotNull);
    expect(imported!.name, "Square");
    expect(countBlocks(imported.blocks), 4);

    final bare = Project.importJson('[{"type":"move","a":10}]');
    expect(bare, isNotNull);
    expect(bare!.blocks.single.a, 10);

    expect(Project.importJson("not json"), isNull);
    expect(Project.importJson('{"name":"empty","blocks":[]}'), isNull);
  });
}

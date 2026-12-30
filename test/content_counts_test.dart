import "dart:convert";

import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";

/// Guards the numbers quoted in README/release notes: 8 chapters,
/// 128 lessons. Update README.md and this test together when content
/// grows.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test("bundled content counts match README (8 chapters, 128 lessons)",
      () async {
    final chaptersRaw =
        await rootBundle.loadString("assets/content/chapters.json");
    final lessonsRaw =
        await rootBundle.loadString("assets/content/lessons.json");
    final chapters = jsonDecode(chaptersRaw) as List;
    final lessons = jsonDecode(lessonsRaw) as List;
    expect(chapters.length, 8);
    expect(lessons.length, 128);
  });
}

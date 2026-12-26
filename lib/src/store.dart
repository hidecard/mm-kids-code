/// App state + single-JSON-file persistence (path_provider app docs).
///
/// Startup rule (learned from Mm Lang Exam v0.3.0 black screen): runApp
/// first with a visible splash, then load asynchronously. Every load step
/// is guarded; a failure shows an honest message, never a black screen.
/// No account, no ads, no network.
library;

import "dart:convert";
import "dart:io" show Directory, File;

import "package:flutter/foundation.dart";
import "package:flutter/services.dart" show rootBundle;
import "package:path_provider/path_provider.dart";

import "engine.dart";
import "licence.dart";
import "models.dart";
import "strings.dart";

class AppState extends ChangeNotifier {
  bool loaded = false;
  String? loadError;

  bool my = true;

  /// "system" (default) | "light" | "dark" — Mm Exam theme sheet choice.
  String themeChoice = "system";
  List<Chapter> chapters = const [];
  List<Lesson> lessons = const [];
  final Set<String> completedLessons = {};
  final Set<String> doneCheckpoints = {};
  List<Project> projects = [];
  String deviceCode = "";
  String licenceKey = "";

  /// Optional child name for the parent report / certificates. Stored only
  /// in this device's JSON state; never sent anywhere (offline app).
  String childName = "";
  int streakDays = 0;
  String lastOpenDay = "";

  Strings get s => Strings(my);
  Map<String, Lesson> get _lessonById => {for (final l in lessons) l.id: l};

  Lesson? lessonById(String id) => _lessonById[id];

  List<Lesson> lessonsOf(Chapter chapter) => [
    for (final id in chapter.lessonIds)
      if (_lessonById[id] != null) _lessonById[id]!,
  ];

  LicenceScope get licenceScope => licenceKey.isEmpty || deviceCode.isEmpty
      ? LicenceScope.none
      : verifyLicenceKey(licenceKey, deviceCode: deviceCode);

  bool get isPro => licenceScope == LicenceScope.pro;

  bool chapterUnlocked(Chapter chapter) => chapter.free || isPro;

  double chapterProgress(Chapter chapter) {
    final ids = chapter.lessonIds;
    if (ids.isEmpty) return 0;
    final done = ids.where(completedLessons.contains).length;
    return done / ids.length;
  }

  /// First unfinished lesson in an unlocked chapter (Home continue card).
  Lesson? get nextLesson {
    for (final chapter in chapters) {
      if (!chapterUnlocked(chapter)) continue;
      for (final lesson in lessonsOf(chapter)) {
        if (!completedLessons.contains(lesson.id)) return lesson;
      }
    }
    return null;
  }

  int get totalLessons => lessons.length;
  int get totalCompleted =>
      lessons.where((l) => completedLessons.contains(l.id)).length;

  Future<File?> _stateFile() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      return File("${dir.path}/mm_kids_code.json");
    } catch (_) {
      return null;
    }
  }

  Future<Directory?> documentsDir() async {
    try {
      return await getApplicationDocumentsDirectory();
    } catch (_) {
      return null;
    }
  }

  Future<void> load() async {
    // Content first (bundled assets), then saved state. Each guarded so
    // one failure cannot take down the whole app.
    try {
      final chaptersRaw = await rootBundle.loadString(
        "assets/content/chapters.json",
      );
      chapters = parseChapters(chaptersRaw);
    } catch (e) {
      loadError = "chapters: $e";
    }
    try {
      final lessonsRaw = await rootBundle.loadString(
        "assets/content/lessons.json",
      );
      lessons = parseLessons(lessonsRaw);
    } catch (e) {
      loadError = "${loadError ?? ""} lessons: $e".trim();
    }
    try {
      final file = await _stateFile();
      if (file != null && await file.exists()) {
        final decoded = jsonDecode(await file.readAsString());
        if (decoded is Map) {
          final json = Map<String, dynamic>.from(decoded);
          my = json["my"] != false;
          final rawTheme = json["themeChoice"]?.toString() ?? "system";
          themeChoice =
              const {"system", "light", "dark"}.contains(rawTheme)
                  ? rawTheme
                  : "system";
          deviceCode = json["deviceCode"]?.toString() ?? "";
          licenceKey = json["licenceKey"]?.toString() ?? "";
          childName = json["childName"]?.toString() ?? "";
          streakDays =
              json["streakDays"] is num ? (json["streakDays"] as num).toInt() : 0;
          lastOpenDay = json["lastOpenDay"]?.toString() ?? "";
          void readSet(String key, Set<String> target) {
            final raw = json[key];
            if (raw is List) {
              target.addAll(raw.map((e) => e.toString()));
            }
          }

          readSet("completedLessons", completedLessons);
          readSet("doneCheckpoints", doneCheckpoints);
          final rawProjects = json["projects"];
          if (rawProjects is List) {
            projects = [
              for (final item in rawProjects)
                if (item is Map)
                  Project.fromJson(Map<String, dynamic>.from(item)),
            ];
          }
        }
      }
    } catch (e) {
      loadError = "${loadError ?? ""} state: $e".trim();
    }
    if (deviceCode.isEmpty || !isValidDeviceCode(deviceCode)) {
      deviceCode = generateDeviceCode();
    }
    _touchStreak();
    loaded = true;
    notifyListeners();
    await save();
  }

  void _touchStreak() {
    final now = DateTime.now();
    final today =
        "${now.year}-${now.month.toString().padLeft(2, "0")}-${now.day.toString().padLeft(2, "0")}";
    if (lastOpenDay == today) return;
    final yesterday = now.subtract(const Duration(days: 1));
    final yesterdayKey =
        "${yesterday.year}-${yesterday.month.toString().padLeft(2, "0")}-${yesterday.day.toString().padLeft(2, "0")}";
    streakDays = lastOpenDay == yesterdayKey ? streakDays + 1 : 1;
    lastOpenDay = today;
  }

  Future<void> save() async {
    try {
      final file = await _stateFile();
      if (file == null) return;
      await file.writeAsString(
        jsonEncode({
          "my": my,
          "themeChoice": themeChoice,
          "deviceCode": deviceCode,
          "licenceKey": licenceKey,
          "childName": childName,
          "streakDays": streakDays,
          "lastOpenDay": lastOpenDay,
          "completedLessons": completedLessons.toList(),
          "doneCheckpoints": doneCheckpoints.toList(),
          "projects": [for (final p in projects) p.toJson()],
        }),
      );
    } catch (_) {
      // Persistence failure must never crash the kid's session.
    }
  }

  void setThemeChoice(String choice) {
    if (!const {"system", "light", "dark"}.contains(choice)) return;
    themeChoice = choice;
    notifyListeners();
    save();
  }

  void setChildName(String name) {
    final trimmed = name.trim();
    if (trimmed == childName) return;
    childName = trimmed;
    notifyListeners();
    save();
  }

  void setLanguage(bool myLanguage) {
    my = myLanguage;
    notifyListeners();
    save();
  }

  void markLessonCompleted(String lessonId) {
    if (completedLessons.add(lessonId)) {
      notifyListeners();
      save();
    }
  }

  void markCheckpointDone(String lessonId) {
    if (doneCheckpoints.add(lessonId)) {
      notifyListeners();
      save();
    }
  }

  Project saveProject(String name, List<Block> blocks) {
    final project = Project(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name.trim().isEmpty ? "My Project" : name.trim(),
      blocks: cloneProgram(blocks),
      updatedAt: DateTime.now(),
    );
    projects = [project, ...projects];
    notifyListeners();
    save();
    return project;
  }

  void addImportedProject(Project project) {
    projects = [project, ...projects];
    notifyListeners();
    save();
  }

  void deleteProject(String id) {
    projects = projects.where((p) => p.id != id).toList();
    notifyListeners();
    save();
  }

  /// Returns the check so the UI can show valid / invalid / wrong-device.
  LicenceCheck activateLicence(String key) {
    final check = checkLicenceKey(key.trim(), deviceCode: deviceCode);
    if (check.scope == LicenceScope.pro) {
      licenceKey = key.trim();
      notifyListeners();
      save();
    }
    return check;
  }
}

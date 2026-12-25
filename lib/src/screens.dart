/// Home, chapter lessons, lesson detail, projects, lifetime, settings.
library;

import "dart:io" show File;

import "package:flutter/material.dart";
import "package:flutter/services.dart";

import "design.dart";
import "editor.dart";
import "engine.dart";
import "licence.dart";
import "models.dart";
import "store.dart";

Future<void> _copyText(BuildContext context, AppState state, String text) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(state.s.copied)));
  }
}

class HomeScreen extends StatelessWidget {
  final AppState state;
  final VoidCallback onOpenLifetime;
  const HomeScreen({
    super.key,
    required this.state,
    required this.onOpenLifetime,
  });

  @override
  Widget build(BuildContext context) {
    final s = state.s;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          s.appName,
          style: Theme.of(
            context,
          ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 4),
        Text(s.tagline, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Chip(
              avatar: const Icon(Icons.local_fire_department, size: 18),
              label: Text("${state.streakDays} ${s.streakDays}"),
            ),
            Chip(
              avatar: const Icon(Icons.school_outlined, size: 18),
              label: Text(
                "${state.totalCompleted} / ${state.totalLessons} ${s.lessons}",
              ),
            ),
            if (state.isPro)
              const Chip(
                avatar: Icon(Icons.workspace_premium, size: 18),
                label: Text("PRO"),
              ),
          ],
        ),
        const SizedBox(height: 18),
        if (state.chapters.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Text(s.contentEmpty),
            ),
          ),
        for (var i = 0; i < state.chapters.length; i++)
          _chapterCard(context, state.chapters[i], i),
        const SizedBox(height: 8),
        _ecosystemCard(context),
      ],
    );
  }

  Widget _chapterCard(BuildContext context, Chapter chapter, int index) {
    final s = state.s;
    final unlocked = state.chapterUnlocked(chapter);
    final lessons = state.lessonsOf(chapter);
    final done = chapter.lessonIds
        .where(state.completedLessons.contains)
        .length;
    final color = chapterColor(index);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            if (unlocked) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      ChapterScreen(state: state, chapter: chapter),
                ),
              );
            } else {
              _showLocked(context);
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    unlocked ? Icons.extension : Icons.lock,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        chapter.title(state.my),
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        "${lessons.length} ${s.lessons} · $done ${s.completed}",
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: state.chapterProgress(chapter),
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(999),
                        color: color,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Chip(
                  label: Text(chapter.free ? s.free : s.pro),
                  backgroundColor: chapter.free
                      ? const Color(0xFF059669).withValues(alpha: 0.16)
                      : const Color(0xFFF59E0B).withValues(alpha: 0.2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showLocked(BuildContext context) {
    final s = state.s;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.lock_outline, size: 40),
        content: Text(s.lockedChapter),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              onOpenLifetime();
            },
            child: Text(s.openLifetime),
          ),
        ],
      ),
    );
  }

  Widget _ecosystemCard(BuildContext context) {
    final s = state.s;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.hub_outlined),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s.ecosystemTitle,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(s.ecosystemBody),
            const SizedBox(height: 4),
            const Text(
              "atuthin.com",
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () =>
                  _copyText(context, state, "https://www.atuthin.com/"),
              icon: const Icon(Icons.copy),
              label: Text(s.copyLink),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(48, 48),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ChapterScreen extends StatelessWidget {
  final AppState state;
  final Chapter chapter;
  const ChapterScreen({super.key, required this.state, required this.chapter});

  @override
  Widget build(BuildContext context) {
    final lessons = state.lessonsOf(chapter);
    return Scaffold(
      appBar: AppBar(title: Text(chapter.title(state.my))),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) => ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: lessons.length,
          itemBuilder: (context, index) {
            final lesson = lessons[index];
            final done = state.completedLessons.contains(lesson.id);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  minTileHeight: 64,
                  leading: CircleAvatar(
                    backgroundColor: done
                        ? const Color(0xFF059669)
                        : Theme.of(context).colorScheme.primaryContainer,
                    foregroundColor: done
                        ? Colors.white
                        : Theme.of(context).colorScheme.onPrimaryContainer,
                    child: done
                        ? const Icon(Icons.check)
                        : Text("${index + 1}"),
                  ),
                  title: Text(
                    lesson.title(state.my),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: lesson.goal(state.my).isEmpty
                      ? null
                      : Text(
                          lesson.goal(state.my),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          LessonScreen(state: state, lesson: lesson),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class LessonScreen extends StatefulWidget {
  final AppState state;
  final Lesson lesson;
  const LessonScreen({super.key, required this.state, required this.lesson});

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  /// question index -> chosen option index
  final Map<int, int> _answers = {};

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final lesson = widget.lesson;
    final s = state.s;
    final steps = lesson.steps(state.my);
    return Scaffold(
      appBar: AppBar(title: Text(lesson.title(state.my))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (lesson.goal(state.my).isNotEmpty) ...[
            _sectionTitle(context, Icons.flag_outlined, s.goal),
            Text(
              lesson.goal(state.my),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 18),
          ],
          if (steps.isNotEmpty) ...[
            _sectionTitle(context, Icons.format_list_numbered, s.steps),
            for (var i = 0; i < steps.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(radius: 15, child: Text("${i + 1}")),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        steps[i],
                        style: const TextStyle(fontSize: 16, height: 1.45),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
          ],
          if (lesson.starter.isNotEmpty) ...[
            _sectionTitle(context, Icons.extension_outlined, s.starterBlocks),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final block in lesson.starter)
                  Chip(
                    backgroundColor: categoryColor(categoryOfBlock(block.type))
                        .withValues(alpha: 0.16),
                    label: Text(s.blockLabel(block.type)),
                  ),
              ],
            ),
            const SizedBox(height: 18),
          ],
          if (lesson.challenge != null) ...[
            _sectionTitle(context, Icons.emoji_events_outlined, s.challenge),
            Text(
              lesson.challenge!.desc(state.my),
              style: const TextStyle(fontSize: 16, height: 1.45),
            ),
            const SizedBox(height: 18),
          ],
          FilledButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => EditorScreen(
                  state: state,
                  title: lesson.title(state.my),
                  initialBlocks: lesson.starter,
                  challenge: lesson.challenge,
                  lessonId: lesson.id,
                ),
              ),
            ),
            icon: const Icon(Icons.play_circle_outline),
            label: Text(s.openInEditor),
          ),
          if (lesson.checkpoint.isNotEmpty) ...[
            const SizedBox(height: 26),
            _sectionTitle(context, Icons.quiz_outlined, s.checkpoint),
            if (state.doneCheckpoints.contains(lesson.id))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Chip(
                  avatar: const Icon(Icons.check_circle, size: 18),
                  label: Text(s.checkpointDone),
                ),
              ),
            for (var q = 0; q < lesson.checkpoint.length; q++)
              _checkpointCard(context, lesson.checkpoint[q], q),
          ],
        ],
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon),
          const SizedBox(width: 8),
          Text(
            text,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }

  Widget _checkpointCard(
    BuildContext context,
    CheckpointQuestion question,
    int qIndex,
  ) {
    final state = widget.state;
    final s = state.s;
    final options = question.options(state.my);
    final chosen = _answers[qIndex];
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                question.question(state.my),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < options.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 52),
                      alignment: Alignment.centerLeft,
                      backgroundColor: chosen == null
                          ? null
                          : i == question.answer && chosen == i
                          ? const Color(0xFF059669).withValues(alpha: 0.18)
                          : chosen == i
                          ? const Color(0xFFDC2626).withValues(alpha: 0.14)
                          : null,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () {
                      setState(() => _answers[qIndex] = i);
                      final lesson = widget.lesson;
                      final allAnswered = lesson.checkpoint.asMap().entries
                          .every(
                            (entry) =>
                                (entry.key == qIndex
                                    ? i
                                    : _answers[entry.key]) ==
                                entry.value.answer,
                          );
                      if (allAnswered) {
                        state.markCheckpointDone(lesson.id);
                      }
                    },
                    child: Text(options[i]),
                  ),
                ),
              if (chosen != null)
                Text(
                  chosen == question.answer ? s.correct : s.tryAgain,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: chosen == question.answer
                        ? const Color(0xFF059669)
                        : const Color(0xFFDC2626),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProjectsScreen extends StatelessWidget {
  final AppState state;
  const ProjectsScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final s = state.s;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                s.projects,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            FilledButton.icon(
              onPressed: () => _import(context),
              icon: const Icon(Icons.file_upload_outlined),
              label: Text(s.importJson),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (state.projects.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Text(s.noProjects),
            ),
          ),
        for (final project in state.projects)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.folder_outlined),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            project.name,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                        Text("${countBlocks(project.blocks)}"),
                        const SizedBox(width: 4),
                        const Icon(Icons.extension, size: 18),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => EditorScreen(
                                state: state,
                                title: project.name,
                                initialBlocks: project.blocks,
                              ),
                            ),
                          ),
                          icon: const Icon(Icons.play_arrow),
                          label: Text(s.open),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _export(context, project),
                          icon: const Icon(Icons.file_download_outlined),
                          label: Text(s.exportJson),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(48, 52),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _confirmDelete(context, project),
                          icon: const Icon(Icons.delete_outline),
                          label: Text(s.delete),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(48, 52),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _export(BuildContext context, Project project) async {
    final json = project.exportJson();
    await Clipboard.setData(ClipboardData(text: json));
    var message = state.s.copied;
    final dir = await state.documentsDir();
    if (dir != null) {
      try {
        final safeName = project.name.replaceAll(
          RegExp(r"[^A-Za-z0-9_-]+"),
          "_",
        );
        final file = File("${dir.path}/$safeName.mm-kids.json");
        await file.writeAsString(json);
        message = "${state.s.exportedTo}: ${file.path}";
      } catch (_) {
        // Clipboard copy already succeeded; file is a bonus.
      }
    }
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _import(BuildContext context) async {
    final s = state.s;
    final controller = TextEditingController();
    final raw = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(s.importJson),
        content: TextField(
          controller: controller,
          maxLines: 6,
          decoration: InputDecoration(hintText: s.importHint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: Text(s.importJson),
          ),
        ],
      ),
    );
    if (raw == null || !context.mounted) return;
    final project = Project.importJson(raw);
    if (project == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(s.importFailed)));
      return;
    }
    state.addImportedProject(project);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(s.projectSaved)));
  }

  Future<void> _confirmDelete(BuildContext context, Project project) async {
    final s = state.s;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(project.name),
        content: Text("${s.delete}?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(s.delete),
          ),
        ],
      ),
    );
    if (confirmed == true) state.deleteProject(project.id);
  }
}

class LifetimeScreen extends StatefulWidget {
  final AppState state;
  const LifetimeScreen({super.key, required this.state});

  @override
  State<LifetimeScreen> createState() => _LifetimeScreenState();
}

class _LifetimeScreenState extends State<LifetimeScreen> {
  final TextEditingController _keyController = TextEditingController();
  String? _message;
  bool _messageOk = false;

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final s = state.s;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            const Icon(Icons.workspace_premium, size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                s.lifetimeTitle,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(s.lifetimeBody, style: const TextStyle(fontSize: 16)),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  "${s.price}: ${formatMmk(kPriceProMmk)} MMK",
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(s.oneDeviceNote),
                Text(s.reinstallNote),
                const SizedBox(height: 14),
                Text(
                  s.deviceCode,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: SelectableText(
                        state.deviceCode,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy),
                      constraints: const BoxConstraints(
                        minWidth: 52,
                        minHeight: 52,
                      ),
                      onPressed: () =>
                          _copyText(context, state, state.deviceCode),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: () => _copyText(
                    context,
                    state,
                    licenceBuyMessage(state.deviceCode),
                  ),
                  icon: const Icon(Icons.send_outlined),
                  label: Text("$kLicenceBuyTelegram · ${s.buyViaTelegram}"),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (state.isPro)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle,
                    color: Color(0xFF059669),
                    size: 30,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      s.proActive,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _keyController,
                    decoration: InputDecoration(
                      labelText: s.licenceKey,
                      hintText: "MMKIDS-PRO-...",
                      border: const OutlineInputBorder(),
                    ),
                    autocorrect: false,
                    enableSuggestions: false,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _activate,
                    icon: const Icon(Icons.key_outlined),
                    label: Text(s.activate),
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _message!,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _messageOk
                            ? const Color(0xFF059669)
                            : const Color(0xFFDC2626),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }

  void _activate() {
    final state = widget.state;
    final s = state.s;
    final check = state.activateLicence(_keyController.text);
    setState(() {
      switch (check.verdict) {
        case LicenceVerdict.valid:
          _message = s.proActive;
          _messageOk = true;
        case LicenceVerdict.wrongDevice:
          _message = s.keyWrongDevice;
          _messageOk = false;
        case LicenceVerdict.invalid:
          _message = s.keyInvalid;
          _messageOk = false;
      }
    });
  }
}

class SettingsScreen extends StatelessWidget {
  final AppState state;
  const SettingsScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final s = state.s;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          s.settings,
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.language,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text("မြန်မာ")),
                    ButtonSegment(value: false, label: Text("English")),
                  ],
                  selected: {state.my},
                  onSelectionChanged: (selection) =>
                      state.setLanguage(selection.first),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.about,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(s.aboutBody),
                const SizedBox(height: 8),
                Text(s.offlineNote),
                const SizedBox(height: 14),
                Text(
                  s.ecosystemTitle,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(s.ecosystemBody),
                const SizedBox(height: 4),
                const Text(
                  "atuthin.com",
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () =>
                      _copyText(context, state, "https://www.atuthin.com/"),
                  icon: const Icon(Icons.copy),
                  label: Text(s.copyLink),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

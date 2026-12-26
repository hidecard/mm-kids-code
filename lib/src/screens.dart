/// Home dashboard, chapter lesson path, lesson detail, projects, lifetime,
/// settings — Mm Exam (G12/GED) structure with a kid layer: gradient
/// continue hero + progress ring, weekly goal card, per-chapter colour
/// grid, lesson-path nodes, feedback panels, 14px card gaps throughout.
library;

import "dart:io" show File;

import "package:flutter/material.dart";
import "package:flutter/services.dart";

import "design.dart";
import "editor.dart";
import "engine.dart";
import "licence.dart";
import "models.dart";
import "parent_report.dart";
import "store.dart";

Future<void> _copyText(BuildContext context, AppState state, String text) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(state.s.copied)));
  }
}

/// Centred page column: full width on phone, capped on desktop so cards
/// do not stretch edge to edge (Mm Exam desktop rhythm).
Widget _page(BuildContext context, List<Widget> children) {
  return ListView(
    padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
    children: [
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    ],
  );
}

class HomeScreen extends StatelessWidget {
  final AppState state;
  final VoidCallback onOpenLifetime;
  final VoidCallback? onOpenPlayground;
  const HomeScreen({
    super.key,
    required this.state,
    required this.onOpenLifetime,
    this.onOpenPlayground,
  });

  @override
  Widget build(BuildContext context) {
    final s = state.s;
    final theme = Theme.of(context);
    return _page(context, [
      Row(
        children: [
          const Medallion(
            icon: Icons.extension_rounded,
            color: Brand.primary,
            size: 46,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              s.appName,
              style: theme.textTheme.headlineSmall,
            ),
          ),
          if (state.isPro)
            const HudChip(
              icon: Icons.workspace_premium_rounded,
              value: "PRO",
              color: Brand.xp,
            ),
        ],
      ),
      const SizedBox(height: 18),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          HudChip(
            icon: Icons.local_fire_department_rounded,
            value: "${state.streakDays} ${s.streakDays}",
            color: Brand.streak,
          ),
          HudChip(
            icon: Icons.bolt_rounded,
            value: "${state.totalCompleted} / ${state.totalLessons}",
            color: Brand.xp,
          ),
        ],
      ),
      const SizedBox(height: 14),
      Text(s.greeting, style: theme.textTheme.headlineMedium),
      const SizedBox(height: 6),
      Text(s.tagline, style: theme.textTheme.titleMedium),
      const SizedBox(height: Space.listGap + 4),
      _continueHero(context),
      const SizedBox(height: Space.listGap),
      _weeklyGoal(context),
      const SizedBox(height: Space.listGap),
      Row(
        children: [
          Expanded(
            child: ChunkyButton(
              onPressed: onOpenPlayground,
              label: s.playground,
              icon: Icons.extension_rounded,
              color: Brand.indigo,
              expand: true,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ChunkyButton(
              onPressed: onOpenLifetime,
              label: s.lifetime,
              icon: Icons.workspace_premium_rounded,
              color: Brand.green,
              expand: true,
            ),
          ),
        ],
      ),
      const SizedBox(height: 26),
      SectionHeader(
        title: s.chaptersTitle,
        subtitle: "${state.chapters.length} · ${state.totalLessons} ${s.lessons}",
      ),
      const SizedBox(height: Space.listGap),
      if (state.chapters.isEmpty)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Text(s.contentEmpty),
          ),
        )
      else
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 760 ? 3 : 2;
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: Space.listGap,
                mainAxisSpacing: Space.listGap,
                mainAxisExtent: 232,
              ),
              itemCount: state.chapters.length,
              itemBuilder: (context, i) =>
                  _chapterCard(context, state.chapters[i], i),
            );
          },
        ),
      const SizedBox(height: Space.listGap),
      _ecosystemCard(context),
    ]);
  }

  Widget _continueHero(BuildContext context) {
    final s = state.s;
    final next = state.nextLesson;
    final total = state.totalLessons;
    final fraction = total == 0 ? 0.0 : state.totalCompleted / total;
    final percent = (fraction * 100).round();
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Brand.green, Brand.indigo],
        ),
        borderRadius: BorderRadius.circular(Radii.hero),
        boxShadow: const [
          BoxShadow(color: Brand.indigoDeep, offset: Offset(0, 5)),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.continueLearning,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  next == null
                      ? s.allDone
                      : "${state.totalCompleted} / $total ${s.lessons} · ${next.title(state.my)}",
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 16),
                ChunkyButton(
                  onPressed: next == null
                      ? onOpenPlayground
                      : () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                LessonScreen(state: state, lesson: next),
                          ),
                        ),
                  label: s.startLesson,
                  icon: Icons.play_arrow_rounded,
                  color: Colors.white,
                  foreground: Brand.primaryDeep,
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          ProgressRing(
            value: fraction,
            size: 96,
            child: Text(
              "$percent%",
              style: const TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _weeklyGoal(BuildContext context) {
    final s = state.s;
    final days = state.streakDays.clamp(0, 7);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            ProgressRing(
              value: days / 7,
              size: 78,
              color: Brand.streak,
              trackColor: Theme.of(context).colorScheme.surfaceContainerHigh,
              child: Text(
                "$days/7",
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.weeklyGoal,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: [
                      for (var i = 0; i < 7; i++)
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i < days
                                ? Brand.streak
                                : Theme.of(
                                    context,
                                  ).colorScheme.surfaceContainerHigh,
                            boxShadow: i < days
                                ? [
                                    BoxShadow(
                                      color: deepOf(Brand.streak),
                                      offset: const Offset(0, 3),
                                    ),
                                  ]
                                : null,
                          ),
                          child: i < days
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 20,
                                )
                              : null,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chapterCard(BuildContext context, Chapter chapter, int index) {
    final s = state.s;
    final unlocked = state.chapterUnlocked(chapter);
    final lessons = state.lessonsOf(chapter);
    final done = chapter.lessonIds
        .where(state.completedLessons.contains)
        .length;
    final color = chapterColorOf(chapter.id, index);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.card),
        onTap: () {
          if (unlocked) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    ChapterScreen(state: state, chapter: chapter, index: index),
              ),
            );
          } else {
            _showLocked(context);
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Medallion(
                    icon: unlocked
                        ? chapterIcon(chapter.id)
                        : Icons.lock_rounded,
                    color: color,
                    size: 56,
                  ),
                  const Spacer(),
                  TierPill(
                    free: chapter.free,
                    label: chapter.free ? s.free : s.pro,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                chapter.title(state.my),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                "${lessons.length} ${s.lessons} · $done ${s.completed}",
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const Spacer(),
              ThickBar(value: state.chapterProgress(chapter), color: color),
            ],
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
        icon: const Medallion(
          icon: Icons.lock_rounded,
          color: Brand.xp,
          size: 62,
        ),
        content: Text(s.lockedChapter, textAlign: TextAlign.center),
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
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Medallion(
              icon: Icons.hub_rounded,
              color: Brand.indigo,
              size: 54,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.ecosystemTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(s.ecosystemBody),
                  const SizedBox(height: 4),
                  const Text(
                    "atuthin.com",
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () =>
                        _copyText(context, state, "https://www.atuthin.com/"),
                    icon: const Icon(Icons.copy_rounded),
                    label: Text(s.copyLink),
                  ),
                ],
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
  final int index;
  const ChapterScreen({
    super.key,
    required this.state,
    required this.chapter,
    this.index = 0,
  });

  @override
  Widget build(BuildContext context) {
    final s = state.s;
    final color = chapterColorOf(chapter.id, index);
    return Scaffold(
      appBar: AppBar(title: Text(chapter.title(state.my))),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final lessons = state.lessonsOf(chapter);
          final done = chapter.lessonIds
              .where(state.completedLessons.contains)
              .length;
          String? currentId;
          for (final lesson in lessons) {
            if (!state.completedLessons.contains(lesson.id)) {
              currentId = lesson.id;
              break;
            }
          }
          return _page(context, [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [color, deepOf(color)],
                ),
                borderRadius: BorderRadius.circular(Radii.hero),
                boxShadow: [
                  BoxShadow(color: deepOf(color), offset: const Offset(0, 5)),
                ],
              ),
              child: Row(
                children: [
                  Medallion(
                    icon: chapterIcon(chapter.id),
                    color: color,
                    size: 62,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          chapter.title(state.my),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 23,
                            fontWeight: FontWeight.w900,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "${lessons.length} ${s.lessons} · $done ${s.completed}",
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ThickBar(
                          value: state.chapterProgress(chapter),
                          color: Brand.gold,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            for (var i = 0; i < lessons.length; i++)
              _pathRow(
                context,
                lessons[i],
                i,
                color,
                isCurrent: lessons[i].id == currentId,
                isLast: i == lessons.length - 1,
              ),
          ]);
        },
      ),
    );
  }

  Widget _pathRow(
    BuildContext context,
    Lesson lesson,
    int index,
    Color color, {
    required bool isCurrent,
    required bool isLast,
  }) {
    final done = state.completedLessons.contains(lesson.id);
    final nodeColor = done
        ? Brand.green
        : isCurrent
        ? color
        : Theme.of(context).colorScheme.surfaceContainerHigh;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 58,
            child: Column(
              children: [
                Container(
                  width: isCurrent ? 56 : 50,
                  height: isCurrent ? 56 : 50,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: nodeColor,
                    border: isCurrent
                        ? Border.all(color: Brand.gold, width: 3.5)
                        : null,
                    boxShadow: done || isCurrent
                        ? [
                            BoxShadow(
                              color: deepOf(nodeColor),
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: done
                        ? const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 28,
                          )
                        : isCurrent
                        ? const Icon(
                            Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 30,
                          )
                        : Text(
                            "${index + 1}",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                          ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 5,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: done
                            ? Brand.green
                            : Theme.of(
                                context,
                              ).colorScheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(Radii.pill),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: Space.listGap),
              child: Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Radii.card),
                  side: BorderSide(
                    color: isCurrent
                        ? color
                        : Theme.of(context).colorScheme.outline,
                    width: isCurrent ? 2.5 : 1.5,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(Radii.card),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          LessonScreen(state: state, lesson: lesson),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                lesson.title(state.my),
                                style: Theme.of(
                                  context,
                                ).textTheme.titleMedium,
                              ),
                              if (lesson.goal(state.my).isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  lesson.goal(state.my),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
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
  final Map<int, int> _answers = {};

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final lesson = widget.lesson;
    final s = state.s;
    final steps = lesson.steps(state.my);
    final done = state.completedLessons.contains(lesson.id);
    return Scaffold(
      appBar: AppBar(title: Text(lesson.title(state.my))),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) => _page(context, [
          if (lesson.goal(state.my).isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Brand.primary, Brand.indigo],
                ),
                borderRadius: BorderRadius.circular(Radii.hero),
                boxShadow: const [
                  BoxShadow(color: Brand.primaryDeep, offset: Offset(0, 5)),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Medallion(
                    icon: Icons.flag_rounded,
                    color: Brand.xp,
                    size: 54,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.goal,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          lesson.goal(state.my),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            height: 1.45,
                          ),
                        ),
                        if (done) ...[
                          const SizedBox(height: 10),
                          const HudChip(
                            icon: Icons.check_circle_rounded,
                            value: "OK",
                            color: Brand.green,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Space.listGap),
          ],
          if (steps.isNotEmpty) ...[
            _sectionCard(
              context,
              Icons.format_list_numbered_rounded,
              Brand.indigo,
              s.steps,
              Column(
                children: [
                  for (var i = 0; i < steps.length; i++)
                    Padding(
                      padding: EdgeInsets.only(
                        bottom: i == steps.length - 1 ? 0 : 14,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Brand.indigo,
                              boxShadow: [
                                BoxShadow(
                                  color: Brand.indigoDeep,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                "${i + 1}",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 5),
                              child: Text(
                                steps[i],
                                style: const TextStyle(
                                  fontSize: 16.5,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: Space.listGap),
          ],
          if (lesson.starter.isNotEmpty) ...[
            _sectionCard(
              context,
              Icons.extension_rounded,
              Brand.primary,
              s.starterBlocks,
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final block in lesson.starter)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: categoryColor(categoryOfBlock(block.type)),
                        borderRadius: BorderRadius.circular(Radii.tile),
                        boxShadow: [
                          BoxShadow(
                            color: deepOf(
                              categoryColor(categoryOfBlock(block.type)),
                            ),
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Text(
                        s.blockLabel(block.type),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: Space.listGap),
          ],
          if (lesson.challenge != null) ...[
            _sectionCard(
              context,
              Icons.emoji_events_rounded,
              Brand.xp,
              s.challenge,
              Text(
                lesson.challenge!.desc(state.my),
                style: const TextStyle(fontSize: 16.5, height: 1.5),
              ),
            ),
            const SizedBox(height: Space.listGap),
          ],
          ChunkyButton(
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
            label: s.openInEditor,
            icon: Icons.play_circle_rounded,
            color: Brand.green,
            expand: true,
          ),
          if (lesson.checkpoint.isNotEmpty) ...[
            const SizedBox(height: 26),
            SectionHeader(title: s.checkpoint),
            if (state.doneCheckpoints.contains(lesson.id)) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: HudChip(
                  icon: Icons.check_circle_rounded,
                  value: s.checkpointDone,
                  color: Brand.green,
                ),
              ),
            ],
            const SizedBox(height: Space.listGap),
            for (var q = 0; q < lesson.checkpoint.length; q++) ...[
              _checkpointCard(context, lesson.checkpoint[q], q),
              const SizedBox(height: Space.listGap),
            ],
          ],
        ]),
      ),
    );
  }

  Widget _sectionCard(
    BuildContext context,
    IconData icon,
    Color color,
    String title,
    Widget child,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Medallion(icon: icon, color: color, size: 46),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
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
    final correct = chosen != null && chosen == question.answer;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Medallion(
                  icon: Icons.quiz_rounded,
                  color: Brand.indigo,
                  size: 44,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      question.question(state.my),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < options.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 56),
                    alignment: Alignment.centerLeft,
                    backgroundColor: chosen == null
                        ? null
                        : i == question.answer && chosen == i
                        ? Brand.green.withValues(alpha: 0.16)
                        : chosen == i
                        ? Brand.danger.withValues(alpha: 0.12)
                        : null,
                    side: BorderSide(
                      color: chosen != null && chosen == i
                          ? (correct ? Brand.green : Brand.danger)
                          : Theme.of(context).colorScheme.outline,
                      width: chosen != null && chosen == i ? 2.5 : 2,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(Radii.tile),
                    ),
                  ),
                  onPressed: () {
                    setState(() => _answers[qIndex] = i);
                    final lesson = widget.lesson;
                    final allAnswered = lesson.checkpoint.asMap().entries.every(
                      (entry) =>
                          (entry.key == qIndex ? i : _answers[entry.key]) ==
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
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: (correct ? Brand.green : Brand.danger).withValues(
                    alpha: 0.14,
                  ),
                  borderRadius: BorderRadius.circular(Radii.tile),
                  border: Border.all(
                    color: correct ? Brand.green : Brand.danger,
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      correct
                          ? Icons.celebration_rounded
                          : Icons.lightbulb_rounded,
                      color: correct ? Brand.greenDeep : Brand.danger,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        correct ? s.correct : s.tryAgain,
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w900,
                          color: correct ? Brand.greenDeep : Brand.danger,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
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
    return _page(context, [
      Row(
        children: [
          const Medallion(
            icon: Icons.folder_rounded,
            color: Brand.indigo,
            size: 50,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              s.projects,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
        ],
      ),
      const SizedBox(height: Space.listGap),
      ChunkyButton(
        onPressed: () => _import(context),
        label: s.importJson,
        icon: Icons.file_upload_rounded,
        color: Brand.indigo,
        expand: true,
      ),
      const SizedBox(height: Space.listGap),
      if (state.projects.isEmpty)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(26),
            child: Column(
              children: [
                const Medallion(
                  icon: Icons.extension_rounded,
                  color: Brand.primary,
                  size: 68,
                ),
                const SizedBox(height: 16),
                Text(
                  s.noProjects,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
          ),
        ),
      for (var i = 0; i < state.projects.length; i++) ...[
        _projectCard(context, state.projects[i], i),
        const SizedBox(height: Space.listGap),
      ],
    ]);
  }

  Widget _projectCard(BuildContext context, Project project, int index) {
    final s = state.s;
    final color = chapterColor(index);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Medallion(
                  icon: Icons.folder_rounded,
                  color: color,
                  size: 54,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        project.name,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        "${countBlocks(project.blocks)} ${s.palette}",
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ChunkyButton(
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
              label: s.open,
              icon: Icons.play_arrow_rounded,
              color: Brand.green,
              expand: true,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _export(context, project),
                    icon: const Icon(Icons.file_download_rounded),
                    label: Text(s.exportJson),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _confirmDelete(context, project),
                    icon: const Icon(Icons.delete_rounded),
                    label: Text(s.delete),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Brand.danger,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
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
        icon: const Medallion(
          icon: Icons.delete_rounded,
          color: Brand.danger,
          size: 58,
        ),
        title: Text(project.name, textAlign: TextAlign.center),
        content: Text("${s.delete}?", textAlign: TextAlign.center),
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
    return _page(context, [
      Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Brand.primary, Brand.indigo],
          ),
          borderRadius: BorderRadius.circular(Radii.hero),
          boxShadow: const [
            BoxShadow(color: Brand.primaryDeep, offset: Offset(0, 5)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Medallion(
                  icon: Icons.workspace_premium_rounded,
                  color: Brand.xp,
                  size: 60,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    s.lifetimeTitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                if (state.isPro)
                  const HudChip(
                    icon: Icons.check_circle_rounded,
                    value: "PRO",
                    color: Brand.green,
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              s.lifetimeBody,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16.5,
                height: 1.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              "${formatMmk(kPriceProMmk)} MMK",
              style: const TextStyle(
                color: Colors.white,
                fontSize: 34,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              s.price,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: Space.listGap),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _featureRow(context, Icons.lock_open_rounded, s.lockedChapter),
              const SizedBox(height: 12),
              _featureRow(context, Icons.smartphone_rounded, s.oneDeviceNote),
              const SizedBox(height: 12),
              _featureRow(context, Icons.restart_alt_rounded, s.reinstallNote),
            ],
          ),
        ),
      ),
      const SizedBox(height: Space.listGap),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Medallion(
                    icon: Icons.smartphone_rounded,
                    color: Brand.indigo,
                    size: 48,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    s.deviceCode,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(Radii.tile),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outline,
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: SelectableText(
                        state.deviceCode,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy_rounded),
                      constraints: const BoxConstraints(
                        minWidth: 52,
                        minHeight: 52,
                      ),
                      onPressed: () =>
                          _copyText(context, state, state.deviceCode),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ChunkyButton(
                onPressed: () => _copyText(
                  context,
                  state,
                  licenceBuyMessage(state.deviceCode),
                ),
                label: "$kLicenceBuyTelegram · ${s.buyViaTelegram}",
                icon: Icons.send_rounded,
                color: Brand.indigo,
                expand: true,
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: Space.listGap),
      if (state.isPro)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                const Medallion(
                  icon: Icons.check_circle_rounded,
                  color: Brand.green,
                  size: 56,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    s.proActive,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
          ),
        )
      else
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _keyController,
                  decoration: InputDecoration(
                    labelText: s.licenceKey,
                    hintText: "MMKIDS-PRO-...",
                    prefixIcon: const Icon(Icons.key_rounded),
                  ),
                  autocorrect: false,
                  enableSuggestions: false,
                ),
                const SizedBox(height: 16),
                ChunkyButton(
                  onPressed: _activate,
                  label: s.activate,
                  icon: Icons.key_rounded,
                  color: Brand.green,
                  expand: true,
                ),
                if (_message != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: (_messageOk ? Brand.green : Brand.danger)
                          .withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(Radii.tile),
                      border: Border.all(
                        color: _messageOk ? Brand.green : Brand.danger,
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _messageOk
                              ? Icons.celebration_rounded
                              : Icons.error_rounded,
                          color: _messageOk ? Brand.greenDeep : Brand.danger,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _message!,
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: _messageOk
                                  ? Brand.greenDeep
                                  : Brand.danger,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
    ]);
  }

  Widget _featureRow(BuildContext context, IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Brand.green, size: 26),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              text,
              style: const TextStyle(fontSize: 16, height: 1.45),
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
    final themeLabel = switch (state.themeChoice) {
      "light" => s.themeLight,
      "dark" => s.themeDark,
      _ => s.themeSystem,
    };
    return _page(context, [
      Row(
        children: [
          const Medallion(
            icon: Icons.settings_rounded,
            color: Brand.primary,
            size: 50,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              s.settings,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
        ],
      ),
      const SizedBox(height: Space.listGap),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Medallion(
                    icon: Icons.translate_rounded,
                    color: Brand.indigo,
                    size: 48,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    s.language,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text("မြန်မာ")),
                  ButtonSegment(value: false, label: Text("English")),
                ],
                selected: {state.my},
                onSelectionChanged: (selection) =>
                    state.setLanguage(selection.first),
                style: SegmentedButton.styleFrom(
                  minimumSize: const Size(64, 54),
                  textStyle: const TextStyle(
                    fontFamily: "NotoSansMyanmar",
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: Space.listGap),
      Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.card),
          onTap: () => showThemeSheet(
            context,
            current: state.themeChoice,
            title: s.theme,
            systemLabel: s.themeSystem,
            lightLabel: s.themeLight,
            darkLabel: s.themeDark,
            onSelected: state.setThemeChoice,
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                const Medallion(
                  icon: Icons.brightness_auto_rounded,
                  color: Brand.xp,
                  size: 48,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.theme,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        themeLabel,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(height: Space.listGap),
      Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.card),
          // Adult arithmetic gate first; report + certificate export live
          // behind it (parent_report.dart). No PIN is stored.
          onTap: () => openParentReport(context, state),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                const Medallion(
                  icon: Icons.family_restroom_rounded,
                  color: Brand.primary,
                  size: 48,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        parentReportTitle(state.my),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        parentReportSubtitle(state.my),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.lock_rounded,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(height: Space.listGap),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Medallion(
                    icon: Icons.info_rounded,
                    color: Brand.green,
                    size: 48,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    s.about,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(s.aboutBody, style: const TextStyle(height: 1.55)),
              const SizedBox(height: 8),
              Text(s.offlineNote, style: const TextStyle(height: 1.55)),
            ],
          ),
        ),
      ),
      const SizedBox(height: Space.listGap),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Medallion(
                icon: Icons.hub_rounded,
                color: Brand.indigo,
                size: 54,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.ecosystemTitle,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(s.ecosystemBody),
                    const SizedBox(height: 4),
                    const Text(
                      "atuthin.com",
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () =>
                          _copyText(context, state, "https://www.atuthin.com/"),
                      icon: const Icon(Icons.copy_rounded),
                      label: Text(s.copyLink),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ]);
  }
}

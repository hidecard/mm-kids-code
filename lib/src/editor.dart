/// Block editor / playground: stage, tap-to-add palette, program list with
/// reorder/edit/delete, nested containers, Run/Stop trace animation with
/// executing-block highlight, and honest challenge checking.
library;

import "dart:async";

import "package:flutter/material.dart";
import "package:flutter/services.dart";

import "design.dart";
import "engine.dart";
import "models.dart";
import "stage.dart";
import "store.dart";
import "strings.dart";

class EditorScreen extends StatefulWidget {
  final AppState state;
  final String title;
  final List<Block> initialBlocks;

  /// When opened from a lesson, its challenge + id for progress marking.
  final Challenge? challenge;
  final String? lessonId;

  const EditorScreen({
    super.key,
    required this.state,
    required this.title,
    required this.initialBlocks,
    this.challenge,
    this.lessonId,
  });

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  late List<Block> _program;
  StageView _stage = const StageView();
  Map<String, double> _vars = const {};
  String? _executingId;
  bool _running = false;
  bool _capped = false;
  Timer? _timer;
  List<CheckResult>? _checkResults;

  /// Where palette taps insert: null = top level; otherwise block id +
  /// whether the else branch is the target.
  String? _insertTargetId;
  bool _insertIntoElse = false;

  Strings get s => widget.state.s;

  @override
  void initState() {
    super.initState();
    _program = cloneProgram(widget.initialBlocks);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // ---- program tree helpers ----

  /// Finds the list containing [id]; returns (list, index) or null.
  (List<Block>, int)? _locate(List<Block> list, String id) {
    for (var i = 0; i < list.length; i++) {
      if (list[i].id == id) return (list, i);
      final inChildren = _locate(list[i].children, id);
      if (inChildren != null) return inChildren;
      final inElse = _locate(list[i].elseChildren, id);
      if (inElse != null) return inElse;
    }
    return null;
  }

  Block? _findById(List<Block> list, String id) {
    for (final block in list) {
      if (block.id == id) return block;
      final found = _findById(block.children, id) ??
          _findById(block.elseChildren, id);
      if (found != null) return found;
    }
    return null;
  }

  void _addBlock(String type) {
    final block = defaultBlock(type);
    setState(() {
      final targetId = _insertTargetId;
      if (targetId == null) {
        _program.add(block);
      } else {
        final target = _findById(_program, targetId);
        if (target == null) {
          _program.add(block);
          _insertTargetId = null;
        } else if (_insertIntoElse) {
          target.elseChildren.add(block);
        } else {
          target.children.add(block);
        }
      }
      _checkResults = null;
    });
  }

  void _moveBlock(String id, int delta) {
    final located = _locate(_program, id);
    if (located == null) return;
    final (list, index) = located;
    final newIndex = index + delta;
    if (newIndex < 0 || newIndex >= list.length) return;
    setState(() {
      final block = list.removeAt(index);
      list.insert(newIndex, block);
    });
  }

  void _deleteBlock(String id) {
    final located = _locate(_program, id);
    if (located == null) return;
    setState(() {
      located.$1.removeAt(located.$2);
      if (_insertTargetId == id) _insertTargetId = null;
      _checkResults = null;
    });
  }

  // ---- run / stop ----

  void _run() {
    _timer?.cancel();
    final result = runProgram(_program);
    final segments = <PenSegment>[];
    var index = 0;
    setState(() {
      _running = true;
      _capped = result.capped;
      _stage = const StageView();
      _vars = const {};
      _executingId = null;
    });
    void step() {
      if (!mounted) return;
      if (index >= result.trace.length) {
        setState(() {
          _running = false;
          _executingId = null;
        });
        return;
      }
      final traceStep = result.trace[index++];
      if (traceStep.clearedStage) segments.clear();
      segments.addAll(traceStep.segmentsAdded);
      setState(() {
        _stage = StageView.fromStep(traceStep, List.of(segments));
        _vars = traceStep.vars;
        _executingId = traceStep.blockId;
      });
      if (traceStep.beepNote != null) {
        SystemSound.play(SystemSoundType.click);
      }
      _timer = Timer(
        Duration(milliseconds: traceStep.delayMs.clamp(16, 3000)),
        step,
      );
    }

    if (result.trace.isEmpty) {
      setState(() => _running = false);
      return;
    }
    step();
  }

  void _stop() {
    _timer?.cancel();
    setState(() {
      _running = false;
      _executingId = null;
    });
  }

  void _clearStage() {
    _stop();
    setState(() {
      _stage = const StageView();
      _vars = const {};
      _capped = false;
    });
  }

  void _checkChallenge() {
    final challenge = widget.challenge;
    if (challenge == null) return;
    final result = runProgram(_program);
    final results = evaluateChecks(challenge.checks, _program, result);
    setState(() {
      _checkResults = results;
      _capped = result.capped;
      _stage = StageView(
        x: result.finalX,
        y: result.finalY,
        heading: result.finalHeading,
        visible: result.finalVisible,
        sizePercent: result.finalSizePercent,
        costume: result.finalCostume,
        segments: result.segments,
      );
      _vars = result.vars;
    });
    if (results.isNotEmpty && results.every((r) => r.passed)) {
      final lessonId = widget.lessonId;
      if (lessonId != null) widget.state.markLessonCompleted(lessonId);
    }
  }

  Future<void> _saveProject() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(s.saveProject),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(labelText: s.projectName),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: Text(s.save),
          ),
        ],
      ),
    );
    if (name == null || !mounted) return;
    widget.state.saveProject(name, _program);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(s.projectSaved)));
  }

  // ---- build ----

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.save_rounded),
            tooltip: s.saveProject,
            onPressed: _saveProject,
          ),
          IconButton(
            icon: const Icon(Icons.delete_sweep_rounded),
            tooltip: s.clearProgram,
            onPressed: () => setState(() {
              _program = [];
              _insertTargetId = null;
              _checkResults = null;
            }),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 900;
          final stagePane = _buildStagePane();
          final blocksPane = _buildBlocksPane();
          if (wide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 5,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(18,18,9,28),
                    child: stagePane,
                  ),
                ),
                Expanded(
                  flex: 6,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(9,18,18,28),
                    child: blocksPane,
                  ),
                ),
              ],
            );
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18,18,18,28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [stagePane, const SizedBox(height: 22), blocksPane],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStagePane() {
    final challenge = widget.challenge;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(Radii.hero),
            border: Border.all(color: scheme.outline, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.10),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Stage(view: _stage),
        ),
        const SizedBox(height: Space.listGap),
        Row(
          children: [
            Expanded(
              child: ChunkyButton(
                onPressed: _running ? _stop : _run,
                label: _running ? s.stop : s.run,
                icon: _running ? Icons.stop_rounded : Icons.play_arrow_rounded,
                color: _running ? Brand.danger : Brand.green,
                expand: true,
              ),
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              onPressed: _clearStage,
              icon: const Icon(Icons.restart_alt_rounded),
              label: Text(s.clearStage),
            ),
          ],
        ),
        if (_capped) ...[
          const SizedBox(height: Space.listGap),
          _notice(Icons.info_rounded, s.cappedMessage),
        ],
        if (_vars.isNotEmpty) ...[
          const SizedBox(height: Space.listGap),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              HudChip(
                icon: Icons.data_object_rounded,
                value: s.variables,
                color: Brand.streak,
              ),
              for (final entry in _vars.entries)
                HudChip(
                  icon: Icons.stars_rounded,
                  value: "${entry.key} = ${_fmtNum(entry.value)}",
                  color: Brand.xp,
                ),
            ],
          ),
        ],
        if (challenge != null) ...[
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
                        icon: Icons.emoji_events_rounded,
                        color: Brand.xp,
                        size: 48,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        s.challenge,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    challenge.desc(widget.state.my),
                    style: const TextStyle(fontSize: 16.5, height: 1.5),
                  ),
                  const SizedBox(height: 16),
                  ChunkyButton(
                    onPressed: _checkChallenge,
                    label: s.check,
                    icon: Icons.fact_check_rounded,
                    color: Brand.indigo,
                    expand: true,
                  ),
                  if (_checkResults != null) ...[
                    const SizedBox(height: Space.listGap),
                    _feedbackPanel(),
                    const SizedBox(height: 6),
                    for (final result in _checkResults!)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          result.passed
                              ? Icons.check_circle_rounded
                              : Icons.cancel_rounded,
                          color: result.passed ? Brand.green : Brand.danger,
                          size: 28,
                        ),
                        title: Text(
                          s.checkLabel(result.check),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(result.detail),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _feedbackPanel() {
    final passed = _checkResults!.every((r) => r.passed);
    final color = passed ? Brand.green : Brand.xp;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(Radii.tile),
        border: Border.all(color: color, width: 1.8),
      ),
      child: Row(
        children: [
          Medallion(
            icon: passed
                ? Icons.celebration_rounded
                : Icons.lightbulb_rounded,
            color: color,
            size: 50,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              passed ? s.checkPassed : s.checkFailed,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                height: 1.45,
                color: passed ? Brand.greenDeep : const Color(0xFF92600A),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _notice(IconData icon, String text) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(Radii.tile),
        border: Border.all(color: scheme.outline, width: 1.2),
      ),
      child: Row(
        children: [
          Icon(icon, color: scheme.onSecondaryContainer, size: 26),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: scheme.onSecondaryContainer,
                fontSize: 16,
                fontWeight: FontWeight.w600,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBlocksPane() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: s.program),
        const SizedBox(height: Space.listGap),
        if (_program.isEmpty)
          _notice(Icons.touch_app_rounded, s.emptyProgram)
        else
          for (final block in _program) _blockRow(block, 0),
        if (_insertTargetId != null) ...[
          const SizedBox(height: 10),
          _notice(
            Icons.add_circle_rounded,
            _insertIntoElse ? s.addElse : s.addInside,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => setState(() => _insertTargetId = null),
              child: Text(s.cancel),
            ),
          ),
        ],
        const SizedBox(height: 22),
        SectionHeader(title: s.palette),
        const SizedBox(height: Space.listGap),
        for (final entry in kPalette.entries) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Medallion(
                        icon: categoryIcon(entry.key),
                        color: categoryColor(entry.key),
                        size: 42,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        s.categoryLabel(entry.key),
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(color: categoryColor(entry.key)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 9,
                    runSpacing: 12,
                    children: [
                      for (final type in entry.value)
                        _paletteButton(type, entry.key),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Space.listGap),
        ],
      ],
    );
  }

  Widget _paletteButton(String type, String category) {
    final color = categoryColor(category);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.tile),
        boxShadow: [BoxShadow(color: deepOf(color), offset: const Offset(0, 4))],
      ),
      child: Material(
      color: color,
      borderRadius: BorderRadius.circular(Radii.tile),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.tile),
        onTap: () => _addBlock(type),
        child: Container(
          constraints: const BoxConstraints(minHeight: 54, minWidth: 54),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.add, color: Colors.white, size: 20),
              const SizedBox(width: 6),
              Text(
                s.blockLabel(type),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget _blockRow(Block block, int depth) {
    final color = categoryColor(categoryOfBlock(block.type));
    final executing = block.id == _executingId;
    final isTarget = block.id == _insertTargetId;
    return Padding(
      padding: EdgeInsets.only(left: depth * 22.0, bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: BoxDecoration(
              color: color.withValues(alpha: executing ? 1 : 0.95),
              borderRadius: BorderRadius.circular(Radii.tile),
              boxShadow: [
                BoxShadow(color: deepOf(color), offset: const Offset(0, 4)),
              ],
              border: Border.all(
                color: executing
                    ? const Color(0xFFFACC15)
                    : isTarget
                    ? Colors.white
                    : Colors.transparent,
                width: executing || isTarget ? 3.4 : 0,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: _hasParams(block.type)
                        ? () => _editBlock(block)
                        : null,
                    borderRadius: BorderRadius.circular(Radii.tile),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 56),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _blockSummary(block),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
                _rowIcon(Icons.arrow_upward, () => _moveBlock(block.id, -1)),
                _rowIcon(Icons.arrow_downward, () => _moveBlock(block.id, 1)),
                if (isContainerType(block.type))
                  _rowIcon(Icons.playlist_add, () {
                    setState(() {
                      _insertTargetId = block.id;
                      _insertIntoElse = false;
                    });
                  }),
                _rowIcon(Icons.close, () => _deleteBlock(block.id)),
              ],
            ),
          ),
          for (final child in block.children) _blockRow(child, depth + 1),
          if (hasElseBranch(block.type)) ...[
            Padding(
              padding: EdgeInsets.only(left: (depth + 1) * 22.0, bottom: 6),
              child: Row(
                children: [
                  Chip(
                    label: Text(s.elseLabel),
                    visualDensity: VisualDensity.compact,
                  ),
                  IconButton(
                    icon: const Icon(Icons.playlist_add),
                    tooltip: s.addElse,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    onPressed: () => setState(() {
                      _insertTargetId = block.id;
                      _insertIntoElse = true;
                    }),
                  ),
                ],
              ),
            ),
            for (final child in block.elseChildren)
              _blockRow(child, depth + 1),
          ],
        ],
      ),
    );
  }

  Widget _rowIcon(IconData icon, VoidCallback onPressed) {
    return IconButton(
      icon: Icon(icon, color: Colors.white, size: 22),
      onPressed: onPressed,
      constraints: const BoxConstraints(minWidth: 48, minHeight: 56),
      padding: EdgeInsets.zero,
    );
  }

  String _fmtNum(double value) =>
      value == value.roundToDouble() ? value.round().toString() : "$value";

  String _blockSummary(Block block) {
    final label = s.blockLabel(block.type);
    switch (block.type) {
      case "move":
      case "turn_right":
      case "turn_left":
      case "set_x":
      case "set_y":
      case "wait":
      case "set_size":
      case "beep":
      case "pen_size":
      case "repeat":
      case "if_x_gt":
        return "$label  ${_fmtNum(block.a ?? 0)}";
      case "goto_xy":
        return "$label  (${_fmtNum(block.a ?? 0)}, ${_fmtNum(block.b ?? 0)})";
      case "glide":
        return "$label  ${_fmtNum(block.a ?? 0)}s (${_fmtNum(block.b ?? 0)}, ${_fmtNum(block.c ?? 0)})";
      case "say":
        return "$label  \"${block.text ?? ""}\"";
      case "pen_color":
        return "$label  ${block.text ?? ""}";
      case "set_var":
      case "change_var":
        return "$label  ${block.text ?? "score"} = ${_fmtNum(block.a ?? 0)}";
      default:
        return label;
    }
  }

  bool _hasParams(String type) => const {
    "move",
    "turn_right",
    "turn_left",
    "goto_xy",
    "set_x",
    "set_y",
    "glide",
    "say",
    "wait",
    "set_size",
    "beep",
    "pen_color",
    "pen_size",
    "repeat",
    "if_x_gt",
    "set_var",
    "change_var",
  }.contains(type);

  Future<void> _editBlock(Block block) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => _EditBlockDialog(
        block: block,
        strings: s,
        onChanged: () => setState(() => _checkResults = null),
      ),
    );
    if (mounted) setState(() {});
  }
}

/// Param editor: big steppers for numbers, text field / color swatches
/// where the block needs them. Edits apply live to the block.
class _EditBlockDialog extends StatefulWidget {
  final Block block;
  final Strings strings;
  final VoidCallback onChanged;
  const _EditBlockDialog({
    required this.block,
    required this.strings,
    required this.onChanged,
  });

  @override
  State<_EditBlockDialog> createState() => _EditBlockDialogState();
}

class _EditBlockDialogState extends State<_EditBlockDialog> {
  late final TextEditingController _textController;

  Block get block => widget.block;
  Strings get s => widget.strings;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: block.text ?? "");
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  String _fmt(double value) =>
      value == value.roundToDouble() ? value.round().toString() : "$value";

  Widget _stepper({
    required String label,
    required double value,
    required double step,
    required double min,
    required double max,
    required ValueChanged<double> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          IconButton.filledTonal(
            icon: const Icon(Icons.remove),
            constraints: const BoxConstraints(minWidth: 52, minHeight: 52),
            onPressed: () {
              onChanged((value - step).clamp(min, max).toDouble());
              widget.onChanged();
              setState(() {});
            },
          ),
          SizedBox(
            width: 72,
            child: Text(
              _fmt(value),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          IconButton.filledTonal(
            icon: const Icon(Icons.add),
            constraints: const BoxConstraints(minWidth: 52, minHeight: 52),
            onPressed: () {
              onChanged((value + step).clamp(min, max).toDouble());
              widget.onChanged();
              setState(() {});
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final type = block.type;
    final children = <Widget>[];

    void numField(
      String label,
      double Function() get,
      void Function(double) set, {
      double step = 10,
      double min = -500,
      double max = 500,
    }) {
      children.add(
        _stepper(
          label: label,
          value: get(),
          step: step,
          min: min,
          max: max,
          onChanged: set,
        ),
      );
    }

    switch (type) {
      case "move":
        numField(s.value, () => block.a ?? 0, (v) => block.a = v,
            min: -480, max: 480);
      case "turn_right":
      case "turn_left":
        numField(s.value, () => block.a ?? 0, (v) => block.a = v,
            step: 15, min: 0, max: 360);
      case "goto_xy":
        numField("x", () => block.a ?? 0, (v) => block.a = v,
            min: kStageMinX, max: kStageMaxX);
        numField("y", () => block.b ?? 0, (v) => block.b = v,
            min: kStageMinY, max: kStageMaxY);
      case "set_x":
        numField("x", () => block.a ?? 0, (v) => block.a = v,
            min: kStageMinX, max: kStageMaxX);
      case "set_y":
        numField("y", () => block.a ?? 0, (v) => block.a = v,
            min: kStageMinY, max: kStageMaxY);
      case "glide":
        numField(s.pick("ကြာချိန် (စက္ကန့်)", "Seconds"),
            () => block.a ?? 1, (v) => block.a = v,
            step: 0.5, min: 0, max: 10);
        numField("x", () => block.b ?? 0, (v) => block.b = v,
            min: kStageMinX, max: kStageMaxX);
        numField("y", () => block.c ?? 0, (v) => block.c = v,
            min: kStageMinY, max: kStageMaxY);
      case "say":
        children.add(
          TextField(
            controller: _textController,
            decoration: InputDecoration(labelText: s.text),
            onChanged: (value) {
              block.text = value;
              widget.onChanged();
            },
          ),
        );
        numField(s.pick("ကြာချိန် (စက္ကန့်)", "Seconds"),
            () => block.a ?? 2, (v) => block.a = v,
            step: 0.5, min: 0.5, max: 10);
      case "wait":
        numField(s.pick("ကြာချိန် (စက္ကန့်)", "Seconds"),
            () => block.a ?? 1, (v) => block.a = v,
            step: 0.5, min: 0, max: 10);
      case "set_size":
        numField("%", () => block.a ?? 100, (v) => block.a = v,
            step: 10, min: 10, max: 300);
      case "beep":
        numField(s.pick("နံပါတ် ၁–၈", "Note 1-8"),
            () => block.a ?? 1, (v) => block.a = v,
            step: 1, min: 1, max: 8);
      case "pen_size":
        numField(s.value, () => block.a ?? 3, (v) => block.a = v,
            step: 1, min: 1, max: 30);
      case "repeat":
        numField(s.pick("အကြိမ်ရေ", "Times"),
            () => block.a ?? 4, (v) => block.a = v,
            step: 1, min: 0, max: 100);
      case "if_x_gt":
        numField("x >", () => block.a ?? 0, (v) => block.a = v,
            min: kStageMinX, max: kStageMaxX);
      case "set_var":
      case "change_var":
        children.add(
          TextField(
            controller: _textController,
            decoration: InputDecoration(labelText: s.variableName),
            onChanged: (value) {
              block.text = value.trim().isEmpty ? "score" : value.trim();
              widget.onChanged();
            },
          ),
        );
        numField(s.value, () => block.a ?? 0, (v) => block.a = v,
            step: 1, min: -1000, max: 1000);
      case "pen_color":
        const colors = [
          "#FF0000",
          "#FF7F00",
          "#FFD400",
          "#00B050",
          "#0070C0",
          "#7030A0",
          "#FF00A8",
          "#000000",
        ];
        children.add(
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final hex in colors)
                InkWell(
                  onTap: () {
                    block.text = hex;
                    widget.onChanged();
                    setState(() {});
                  },
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: parseHexColor(hex),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: (block.text ?? "").toUpperCase() == hex
                            ? const Color(0xFFFACC15)
                            : Colors.grey,
                        width: (block.text ?? "").toUpperCase() == hex ? 4 : 1.4,
                      ),
                    ),
                    child: (block.text ?? "").toUpperCase() == hex
                        ? const Icon(Icons.check, color: Colors.white)
                        : null,
                  ),
                ),
            ],
          ),
        );
      default:
        children.add(Text(s.blockLabel(type)));
    }

    return AlertDialog(
      title: Text("${s.editBlock}: ${s.blockLabel(type)}"),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: Text(s.save),
        ),
      ],
    );
  }
}

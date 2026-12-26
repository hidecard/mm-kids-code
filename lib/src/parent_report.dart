/// Parent area: arithmetic parent gate, per-concept progress report and
/// offline completion certificates (per chapter + final 128-lesson).
///
/// Everything here is on-device: the report is computed from the progress
/// already stored by [AppState] (`completedLessons` + `doneCheckpoints`),
/// the child name is stored only in the app's own JSON state, and exports
/// are a PNG file in the app documents folder plus copy-to-clipboard text.
/// No account, no network, no PIN is stored anywhere — the gate is a
/// fresh two-digit arithmetic question each time, meant as adult friction
/// (like other kids' apps), not as security.
///
/// Status rule (honest, from real data only): a concept is "passed" only
/// when every lesson in the chapter is completed AND every lesson's
/// checkpoint quiz is done (a checkpoint counts as done only when all of
/// its questions were answered correctly — see screens.dart). Started but
/// not passed = "practice needed"; untouched = "not started".
/// Certificates unlock on the same "passed" rule, so the report and the
/// certificate can never disagree.
library;

import "dart:io" show File;
import "dart:math" show Random;
import "dart:ui" as ui;

import "package:flutter/material.dart";
import "package:flutter/rendering.dart" show RenderRepaintBoundary;
import "package:flutter/services.dart" show Clipboard, ClipboardData;

import "design.dart";
import "models.dart";
import "store.dart";

String _t(bool my, String myText, String enText) => my ? myText : enText;

/// Entry-point labels for Settings (kept here so screens.dart stays thin).
String parentReportTitle(bool my) =>
    _t(my, "မိဘများအတွက် အစီရင်ခံစာ", "Parent report");
String parentReportSubtitle(bool my) => _t(
  my,
  "အခန်းအလိုက် တိုးတက်မှု + ပြီးမြောက်ကြောင်း လက်မှတ် (လူကြီး စစ်ဆေးမှု လိုသည်)",
  "Progress by chapter + completion certificates (adult check required)",
);

// ---------------------------------------------------------------------------
// Pure report logic (unit-tested in test/parent_report_test.dart)
// ---------------------------------------------------------------------------

enum ConceptStatus { passed, practiceNeeded, notStarted }

class ConceptReport {
  final Chapter chapter;
  final int index;
  final int total;
  final int lessonsDone;
  final int checkpointsDone;

  const ConceptReport({
    required this.chapter,
    required this.index,
    required this.total,
    required this.lessonsDone,
    required this.checkpointsDone,
  });

  double get lessonFraction => total == 0 ? 0 : lessonsDone / total;
  double get checkpointFraction => total == 0 ? 0 : checkpointsDone / total;
  int get checkpointPercent => (checkpointFraction * 100).round();

  ConceptStatus get status {
    if (total > 0 && lessonsDone >= total && checkpointsDone >= total) {
      return ConceptStatus.passed;
    }
    if (lessonsDone > 0 || checkpointsDone > 0) {
      return ConceptStatus.practiceNeeded;
    }
    return ConceptStatus.notStarted;
  }

  bool get certificateReady => status == ConceptStatus.passed;

  /// Lessons/checkpoints still missing before the certificate unlocks.
  int get lessonsLeft => total - lessonsDone;
  int get checkpointsLeft => total - checkpointsDone;
}

ConceptReport conceptReportFor(
  Chapter chapter,
  int index,
  Set<String> completedLessons,
  Set<String> doneCheckpoints,
) {
  final ids = chapter.lessonIds;
  return ConceptReport(
    chapter: chapter,
    index: index,
    total: ids.length,
    lessonsDone: ids.where(completedLessons.contains).length,
    checkpointsDone: ids.where(doneCheckpoints.contains).length,
  );
}

List<ConceptReport> conceptReports(AppState state) => [
  for (var i = 0; i < state.chapters.length; i++)
    conceptReportFor(
      state.chapters[i],
      i,
      state.completedLessons,
      state.doneCheckpoints,
    ),
];

bool finalCertificateReady(List<ConceptReport> reports) =>
    reports.isNotEmpty && reports.every((r) => r.certificateReady);

// ---------------------------------------------------------------------------
// Arithmetic parent gate (no PIN stored)
// ---------------------------------------------------------------------------

class ParentGateQuestion {
  final int a;
  final int b;
  final bool subtract;
  const ParentGateQuestion(this.a, this.b, {this.subtract = false});

  int get answer => subtract ? a - b : a + b;
  String get prompt => "$a ${subtract ? "−" : "+"} $b = ?";
}

/// Two-digit addition/subtraction: easy for an adult, friction for a
/// 7–12 year old tapping through. A fresh question every open, and a new
/// one after every wrong answer.
ParentGateQuestion generateParentGateQuestion([Random? random]) {
  final r = random ?? Random();
  final subtract = r.nextBool();
  final a = 23 + r.nextInt(67); // 23..89
  final b = subtract ? 11 + r.nextInt(a - 20) : 17 + r.nextInt(63); // < a
  return ParentGateQuestion(a, b, subtract: subtract);
}

/// Accepts Latin or Myanmar digits (၀–၉), ignores spaces.
bool checkParentGateAnswer(ParentGateQuestion question, String input) {
  const myanmarDigits = "၀၁၂၃၄၅၆၇၈၉";
  final buffer = StringBuffer();
  for (final rune in input.trim().runes) {
    final ch = String.fromCharCode(rune);
    final myIndex = myanmarDigits.indexOf(ch);
    if (myIndex >= 0) {
      buffer.write(myIndex);
    } else if (ch != " " && ch != ",") {
      buffer.write(ch);
    }
  }
  return int.tryParse(buffer.toString()) == question.answer;
}

/// Shows the gate; resolves true only when the adult answers correctly.
Future<bool> showParentGate(BuildContext context, AppState state) async {
  final passed = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ParentGateDialog(my: state.my),
  );
  return passed == true;
}

/// Settings entry point: gate first, then the report. Certificate export
/// lives inside the report, so sharing is always behind the gate.
Future<void> openParentReport(BuildContext context, AppState state) async {
  final passed = await showParentGate(context, state);
  if (!passed || !context.mounted) return;
  await Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => ParentReportScreen(state: state)),
  );
}

class _ParentGateDialog extends StatefulWidget {
  final bool my;
  const _ParentGateDialog({required this.my});

  @override
  State<_ParentGateDialog> createState() => _ParentGateDialogState();
}

class _ParentGateDialogState extends State<_ParentGateDialog> {
  ParentGateQuestion _question = generateParentGateQuestion();
  final _controller = TextEditingController();
  bool _wrong = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (checkParentGateAnswer(_question, _controller.text)) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _wrong = true;
      _question = generateParentGateQuestion();
      _controller.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final my = widget.my;
    return AlertDialog(
      icon: const Medallion(
        icon: Icons.family_restroom_rounded,
        color: Brand.primary,
        size: 58,
      ),
      title: Text(
        _t(my, "လူကြီးများအတွက်သာ", "Grown-ups only"),
        textAlign: TextAlign.center,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _t(
              my,
              "မိဘအစီရင်ခံစာ ကြည့်ရန် ဒီပုစ္ဆာကို ဖြေပါ။",
              "Answer this to open the parent report.",
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            _question.prompt,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              hintText: _t(my, "အဖြေ", "Answer"),
              errorText: _wrong
                  ? _t(my, "မမှန်ပါ။ ပုစ္ဆာအသစ် ဖြေကြည့်ပါ။", "Not quite — try the new question.")
                  : null,
            ),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(_t(my, "မလုပ်တော့ပါ", "Cancel")),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(_t(my, "ဖွင့်ရန်", "Open")),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Certificate / report text (pure, shared by clipboard export + tests)
// ---------------------------------------------------------------------------

String toMyanmarDigits(String input) {
  const digits = ["၀", "၁", "၂", "၃", "၄", "၅", "၆", "၇", "၈", "၉"];
  return input.replaceAllMapped(
    RegExp(r"[0-9]"),
    (m) => digits[int.parse(m.group(0)!)],
  );
}

String certificateDate(DateTime date, bool my) {
  const monthsEn = [
    "January", "February", "March", "April", "May", "June",
    "July", "August", "September", "October", "November", "December",
  ];
  const monthsMy = [
    "ဇန်နဝါရီ", "ဖေဖော်ဝါရီ", "မတ်", "ဧပြီ", "မေ", "ဇွန်",
    "ဇူလိုင်", "ဩဂုတ်", "စက်တင်ဘာ", "အောက်တိုဘာ", "နိုဝင်ဘာ", "ဒီဇင်ဘာ",
  ];
  if (!my) return "${date.day} ${monthsEn[date.month - 1]} ${date.year}";
  return toMyanmarDigits(
    "${date.year} ခုနှစ် ${monthsMy[date.month - 1]} ${date.day} ရက်",
  );
}

/// Plain-text certificate a parent can paste anywhere. Wording is only
/// "completed in Mm Kids Code" — no accredited/qualification claim.
String certificateText({
  required bool my,
  required String childName,
  required String scopeTitle,
  required int lessonCount,
  required DateTime date,
}) {
  final name = childName.trim().isEmpty
      ? _t(my, "(ကလေး အမည်)", "(child's name)")
      : childName.trim();
  if (my) {
    return "Mm Kids Code ပြီးမြောက်ကြောင်း လက်မှတ်\n"
        "$name သည် Mm Kids Code တွင် \"$scopeTitle\" "
        "သင်ခန်းစာ ${toMyanmarDigits("$lessonCount")} ခုကို "
        "ပြီးမြောက်အောင် သင်ယူပြီးပါပြီ။\n"
        "ရက်စွဲ: ${certificateDate(date, true)}\n"
        "(ဤလက်မှတ်သည် Mm Kids Code အတွင်း ပြီးမြောက်မှုကိုသာ "
        "ဖော်ပြခြင်း ဖြစ်ပါတယ်။)";
  }
  return "Mm Kids Code completion certificate\n"
      "$name has completed \"$scopeTitle\" "
      "($lessonCount lessons) in Mm Kids Code.\n"
      "Date: ${certificateDate(date, false)}\n"
      "(This certificate only records completion inside Mm Kids Code.)";
}

String _statusLabel(bool my, ConceptStatus status) => switch (status) {
  ConceptStatus.passed => _t(my, "အောင်မြင်ပြီး", "Passed"),
  ConceptStatus.practiceNeeded =>
    _t(my, "ထပ်လေ့ကျင့်ရန်", "Practice needed"),
  ConceptStatus.notStarted => _t(my, "မစရသေး", "Not started"),
};

/// Plain-text progress summary for clipboard sharing by the parent.
String parentReportText({
  required bool my,
  required String childName,
  required List<ConceptReport> reports,
  required DateTime date,
}) {
  final name = childName.trim().isEmpty
      ? _t(my, "ကလေး", "Child")
      : childName.trim();
  final total = reports.fold(0, (sum, r) => sum + r.total);
  final done = reports.fold(0, (sum, r) => sum + r.lessonsDone);
  final lines = <String>[
    _t(my, "Mm Kids Code မိဘအစီရင်ခံစာ", "Mm Kids Code parent report"),
    _t(my, "အမည်: $name", "Name: $name"),
    _t(my, "ရက်စွဲ: ${certificateDate(date, true)}",
        "Date: ${certificateDate(date, false)}"),
    _t(my, "သင်ခန်းစာ ပြီးပြီး: $done / $total",
        "Lessons completed: $done / $total"),
    "",
    for (final r in reports)
      "- ${r.chapter.title(my)}: ${_statusLabel(my, r.status)} "
          "(${r.lessonsDone}/${r.total}, "
          "${_t(my, "စစ်ဆေးမေးခွန်း", "checkpoint")} ${r.checkpointPercent}%)",
  ];
  return lines.join("\n");
}

// ---------------------------------------------------------------------------
// Report screen
// ---------------------------------------------------------------------------

class ParentReportScreen extends StatefulWidget {
  final AppState state;
  const ParentReportScreen({super.key, required this.state});

  @override
  State<ParentReportScreen> createState() => _ParentReportScreenState();
}

class _ParentReportScreenState extends State<ParentReportScreen> {
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.state.childName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _saveName({bool announce = true}) {
    widget.state.setChildName(_nameController.text);
    if (announce && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _t(widget.state.my, "အမည် သိမ်းပြီးပါပြီ", "Name saved"),
          ),
        ),
      );
    }
  }

  Future<void> _copyReport(List<ConceptReport> reports) async {
    _saveName(announce: false);
    await Clipboard.setData(
      ClipboardData(
        text: parentReportText(
          my: widget.state.my,
          childName: widget.state.childName,
          reports: reports,
          date: DateTime.now(),
        ),
      ),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.state.s.copied)),
      );
    }
  }

  void _openCertificate(ConceptReport? report) {
    _saveName(announce: false);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CertificateScreen(state: widget.state, report: report),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final state = widget.state;
        final my = state.my;
        final reports = conceptReports(state);
        final total = reports.fold(0, (sum, r) => sum + r.total);
        final done = reports.fold(0, (sum, r) => sum + r.lessonsDone);
        final passedCount =
            reports.where((r) => r.status == ConceptStatus.passed).length;
        return Scaffold(
          appBar: AppBar(title: Text(parentReportTitle(my))),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 980),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  const Medallion(
                                    icon: Icons.family_restroom_rounded,
                                    color: Brand.primary,
                                    size: 50,
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Text(
                                      _t(
                                        my,
                                        "သင်ခန်းစာ $done / $total ပြီးပြီး · "
                                            "အခန်း $passedCount / ${reports.length} အောင်မြင်ပြီး",
                                        "$done / $total lessons done · "
                                            "$passedCount / ${reports.length} chapters passed",
                                      ),
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleLarge,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              TextField(
                                controller: _nameController,
                                decoration: InputDecoration(
                                  labelText: _t(
                                    my,
                                    "ကလေး အမည် (လက်မှတ်တွင် ပါမည်)",
                                    "Child's name (shown on certificates)",
                                  ),
                                  hintText: _t(
                                    my,
                                    "ဥပမာ - မောင်မောင်",
                                    "e.g. Maung Maung",
                                  ),
                                ),
                                onSubmitted: (_) => _saveName(),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: ChunkyButton(
                                      onPressed: _saveName,
                                      label: state.s.save,
                                      icon: Icons.save_rounded,
                                      color: Brand.primary,
                                      expand: true,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: ChunkyButton(
                                      onPressed: () => _copyReport(reports),
                                      label: _t(
                                        my,
                                        "အစီရင်ခံစာ ကူးရန်",
                                        "Copy report",
                                      ),
                                      icon: Icons.copy_rounded,
                                      color: Brand.indigo,
                                      expand: true,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: Space.listGap),
                      SectionHeader(
                        title: _t(my, "အခန်းအလိုက် တိုးတက်မှု", "Progress by chapter"),
                        subtitle: _t(
                          my,
                          "အောင်မြင်ပြီး = သင်ခန်းစာအားလုံး + စစ်ဆေးမေးခွန်းအားလုံး ပြီးပြီး",
                          "Passed = every lesson + every checkpoint quiz done",
                        ),
                      ),
                      const SizedBox(height: Space.listGap),
                      for (final report in reports) ...[
                        _conceptCard(context, report),
                        const SizedBox(height: Space.listGap),
                      ],
                      _finalCard(context, reports, total),
                      const SizedBox(height: Space.listGap),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Text(
                            _t(
                              my,
                              "မှတ်ချက်: စစ်ဆေးမေးခွန်း % ဆိုသည်မှာ မေးခွန်းအားလုံး "
                                  "မှန်အောင် ဖြေပြီးသော သင်ခန်းစာ အချိုးဖြစ်ပါတယ်။ "
                                  "အချက်အလက်အားလုံး ဒီစက်ထဲမှာပဲ ရှိပြီး "
                                  "ကီးတစ်ခုက စက်တစ်ခုအတွက်သာ ဖြစ်ပါတယ် — "
                                  "မောင်နှမများ တူတဲ့စက်မှာ အတူ သုံးနိုင်ပါတယ်၊ "
                                  "စက်မတူလျှင် ကီး သီးခြား လိုပါတယ်။",
                              "Note: checkpoint % is the share of lessons whose "
                                  "quiz was answered fully correctly. Everything "
                                  "stays on this device. One key works on one "
                                  "device — siblings can share the same device; "
                                  "a different device needs its own key.",
                            ),
                            style: const TextStyle(height: 1.55),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _conceptCard(BuildContext context, ConceptReport report) {
    final state = widget.state;
    final my = state.my;
    final color = chapterColorOf(report.chapter.id, report.index);
    final statusColor = switch (report.status) {
      ConceptStatus.passed => Brand.green,
      ConceptStatus.practiceNeeded => Brand.xp,
      ConceptStatus.notStarted => Theme.of(context).colorScheme.outline,
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Medallion(
                  icon: chapterIcon(report.chapter.id),
                  color: color,
                  size: 48,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    report.chapter.title(my),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                HudChip(
                  icon: report.status == ConceptStatus.passed
                      ? Icons.check_circle_rounded
                      : Icons.school_rounded,
                  value: _statusLabel(my, report.status),
                  color: statusColor,
                ),
              ],
            ),
            const SizedBox(height: 14),
            ThickBar(value: report.lessonFraction, color: color),
            const SizedBox(height: 10),
            Text(
              _t(
                my,
                "သင်ခန်းစာ ${report.lessonsDone} / ${report.total} · "
                    "စစ်ဆေးမေးခွန်း ${report.checkpointPercent}% "
                    "(${report.checkpointsDone} / ${report.total})",
                "Lessons ${report.lessonsDone} / ${report.total} · "
                    "checkpoint ${report.checkpointPercent}% "
                    "(${report.checkpointsDone} / ${report.total})",
              ),
            ),
            const SizedBox(height: 12),
            if (report.certificateReady)
              ChunkyButton(
                onPressed: () => _openCertificate(report),
                label: _t(my, "လက်မှတ် ကြည့်ရန်", "View certificate"),
                icon: Icons.workspace_premium_rounded,
                color: Brand.green,
                expand: true,
              )
            else
              Text(
                _t(
                  my,
                  "လက်မှတ်အတွက် ကျန်သေးသည်: သင်ခန်းစာ ${report.lessonsLeft} ခု၊ "
                      "စစ်ဆေးမေးခွန်း ${report.checkpointsLeft} ခု",
                  "For the certificate: ${report.lessonsLeft} lessons and "
                      "${report.checkpointsLeft} checkpoint quizzes left",
                ),
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
      ),
    );
  }

  Widget _finalCard(
    BuildContext context,
    List<ConceptReport> reports,
    int total,
  ) {
    final my = widget.state.my;
    final ready = finalCertificateReady(reports);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Medallion(
                  icon: Icons.emoji_events_rounded,
                  color: Brand.gold,
                  size: 50,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    _t(
                      my,
                      "နောက်ဆုံး လက်မှတ် (သင်ခန်းစာ $total ခုလုံး)",
                      "Final certificate (all $total lessons)",
                    ),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (ready)
              ChunkyButton(
                onPressed: () => _openCertificate(null),
                label: _t(my, "နောက်ဆုံး လက်မှတ် ကြည့်ရန်", "View final certificate"),
                icon: Icons.workspace_premium_rounded,
                color: Brand.primary,
                expand: true,
              )
            else
              Text(
                _t(
                  my,
                  "အခန်း ${reports.length} ခုလုံး အောင်မြင်ပြီးမှ ပွင့်ပါမည်။",
                  "Unlocks when all ${reports.length} chapters are passed.",
                ),
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Certificate screen (offline PNG file export + clipboard text)
// ---------------------------------------------------------------------------

class CertificateScreen extends StatefulWidget {
  final AppState state;

  /// Null = final certificate for every chapter.
  final ConceptReport? report;
  const CertificateScreen({super.key, required this.state, this.report});

  @override
  State<CertificateScreen> createState() => _CertificateScreenState();
}

class _CertificateScreenState extends State<CertificateScreen> {
  final _boundaryKey = GlobalKey();
  bool _saving = false;

  String get _scopeTitle {
    final report = widget.report;
    if (report != null) return report.chapter.title(widget.state.my);
    return _t(
      widget.state.my,
      "အခန်းအားလုံး (Mm Kids Code အပြည့်)",
      "All chapters (full Mm Kids Code)",
    );
  }

  int get _lessonCount =>
      widget.report?.total ?? widget.state.totalLessons;

  String get _fileName =>
      "mm-kids-certificate-${widget.report?.chapter.id ?? "final"}.png";

  Future<void> _copyText() async {
    await Clipboard.setData(
      ClipboardData(
        text: certificateText(
          my: widget.state.my,
          childName: widget.state.childName,
          scopeTitle: _scopeTitle,
          lessonCount: _lessonCount,
          date: DateTime.now(),
        ),
      ),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.state.s.copied)),
      );
    }
  }

  /// Renders the certificate card to a PNG in the app documents folder —
  /// the same offline file-export pattern as project export. There is no
  /// share-sheet plugin in this app, so the parent shares the copied text
  /// or the saved file themselves; nothing is uploaded anywhere.
  Future<void> _saveImage() async {
    if (_saving) return;
    setState(() => _saving = true);
    var message = _t(
      widget.state.my,
      "ပုံ သိမ်းမရပါ။ စာသား ကူးပြီး မျှဝေပါ။",
      "Could not save the image. Copy the text to share instead.",
    );
    try {
      final boundary = _boundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      final dir = await widget.state.documentsDir();
      if (boundary != null && dir != null) {
        final image = await boundary.toImage(pixelRatio: 3);
        final byteData = await image.toByteData(
          format: ui.ImageByteFormat.png,
        );
        if (byteData != null) {
          final file = File("${dir.path}/$_fileName");
          await file.writeAsBytes(byteData.buffer.asUint8List());
          message = "${widget.state.s.exportedTo}: ${file.path}";
        }
      }
    } catch (_) {
      // Keep the honest fallback message above; clipboard text still works.
    }
    if (mounted) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final my = state.my;
    final name = state.childName.trim();
    final accent = widget.report == null
        ? Brand.primary
        : chapterColorOf(widget.report!.chapter.id, widget.report!.index);
    return Scaffold(
      appBar: AppBar(
        title: Text(_t(my, "ပြီးမြောက်ကြောင်း လက်မှတ်", "Completion certificate")),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  RepaintBoundary(
                    key: _boundaryKey,
                    child: Container(
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        // Always light: the exported PNG must read the same
                        // in light and dark mode.
                        color: Brand.lightSurface,
                        borderRadius: BorderRadius.circular(Radii.hero),
                        border: Border.all(color: accent, width: 3),
                      ),
                      child: Column(
                        children: [
                          Medallion(
                            icon: Icons.workspace_premium_rounded,
                            color: accent,
                            size: 72,
                          ),
                          const SizedBox(height: 18),
                          Text(
                            _t(
                              my,
                              "Mm Kids Code ပြီးမြောက်ကြောင်း လက်မှတ်",
                              "Mm Kids Code Completion Certificate",
                            ),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: "NotoSansMyanmar",
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              color: Brand.lightInk,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            name.isEmpty
                                ? "........................"
                                : name,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: "NotoSansMyanmar",
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                              color: accent,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            _t(
                              my,
                              "\"$_scopeTitle\" သင်ခန်းစာ "
                                  "${toMyanmarDigits("$_lessonCount")} ခုကို "
                                  "ပြီးမြောက်အောင် သင်ယူပြီးပါပြီ။",
                              "has completed \"$_scopeTitle\" "
                                  "($_lessonCount lessons) in Mm Kids Code.",
                            ),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: "NotoSansMyanmar",
                              fontSize: 17,
                              height: 1.6,
                              color: Brand.lightInk,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            certificateDate(DateTime.now(), my),
                            style: const TextStyle(
                              fontFamily: "NotoSansMyanmar",
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Brand.lightMuted,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _t(
                              my,
                              "ဤလက်မှတ်သည် Mm Kids Code အတွင်း ပြီးမြောက်မှုကိုသာ "
                                  "ဖော်ပြခြင်း ဖြစ်ပါတယ်။",
                              "This certificate only records completion "
                                  "inside Mm Kids Code.",
                            ),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: "NotoSansMyanmar",
                              fontSize: 12.5,
                              color: Brand.lightMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.listGap),
                  ChunkyButton(
                    onPressed: _saving ? null : _saveImage,
                    label: _t(my, "လက်မှတ်ပုံ သိမ်းရန် (PNG)", "Save certificate image (PNG)"),
                    icon: Icons.image_rounded,
                    color: Brand.primary,
                    expand: true,
                  ),
                  const SizedBox(height: 12),
                  ChunkyButton(
                    onPressed: _copyText,
                    label: _t(my, "လက်မှတ်စာသား ကူးရန်", "Copy certificate text"),
                    icon: Icons.copy_rounded,
                    color: Brand.indigo,
                    expand: true,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _t(
                      my,
                      "မျှဝေလိုလျှင် ကူးထားသော စာသားကို ပို့ပါ၊ သို့မဟုတ် "
                          "သိမ်းထားသော PNG ဖိုင်ကို ကိုယ်တိုင် မျှဝေပါ။ "
                          "App က ဘာမှ အင်တာနက်ပေါ် မတင်ပါ။",
                      "To share, send the copied text or share the saved "
                          "PNG file yourself. The app uploads nothing.",
                    ),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

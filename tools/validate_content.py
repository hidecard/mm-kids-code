#!/usr/bin/env python3
"""Validate Mm Kids Code content JSON and simulate every starter program.

Stdlib only. Usage:
    python3 tools/validate_content.py [content_dir]
Default content_dir is ../assets/content relative to this script.

Simulation semantics (mirrors SPEC.md):
  stage x -240..240, y -180..180; sprite starts (0,0), heading 90 (right).
  Heading: 0=up, 90=right, 180=down, -90=left; move dx=sin(h), dy=cos(h).
  turn_right adds degrees, turn_left subtracts. Positions clamp to stage.
  Pen down + position change records a segment; clear erases segments.
  bounce_if_edge reflects heading at a touched wall.
  Execution capped at 10000 blocks (forever stops at the cap).
Check semantics:
  min_blocks/max_blocks count blocks in the program tree (recursive);
  sprite_moved = total distance travelled; drew = segments currently on
  stage (after clear); reached/sprite_x_*/sprite_y_*/var_equals use the
  final state; said/pen_color_used consider executed blocks only.
Exit code 0 only if schema is valid AND every starter passes its checks.
"""
import json
import math
import os
import re
import sys

EXPECTED_CHAPTERS = ["move", "draw", "loop", "if", "variable",
                     "animation", "game", "art_music"]
FREE_CHAPTERS = {"move", "draw"}
BLOCK_TYPES = {
    "move", "turn_right", "turn_left", "goto_xy", "set_x", "set_y", "say",
    "pen_down", "pen_up", "pen_color", "pen_size", "clear", "wait",
    "repeat", "forever", "if_touch_edge", "if_x_gt", "set_var",
    "change_var", "show", "hide", "set_size", "next_costume", "beep",
    "bounce_if_edge", "glide",
}
CHECK_TYPES = {
    "min_blocks", "max_blocks", "sprite_moved", "sprite_x_gt",
    "sprite_x_lt", "sprite_y_gt", "sprite_y_lt", "drew", "said",
    "used_loop", "var_equals", "reached", "pen_color_used",
}
HEX_RE = re.compile(r"^#[0-9A-Fa-f]{6}$")
MAX_EXEC = 10000


def is_num(v):
    return isinstance(v, (int, float)) and not isinstance(v, bool)


class Errors:
    def __init__(self):
        self.items = []

    def add(self, msg):
        self.items.append(msg)

    def __bool__(self):
        return bool(self.items)


def validate_block(b, where, err):
    if not isinstance(b, dict):
        err.add(f"{where}: block is not an object")
        return
    extra = set(b) - {"type", "a", "b", "c", "text", "children", "else"}
    if extra:
        err.add(f"{where}: unknown block keys {sorted(extra)}")
    t = b.get("type")
    if t not in BLOCK_TYPES:
        err.add(f"{where}: unknown block type {t!r}")
        return

    def need_num(key):
        if not is_num(b.get(key)):
            err.add(f"{where}: {t} needs numeric '{key}'")

    def need_text():
        if not isinstance(b.get("text"), str) or not b["text"]:
            err.add(f"{where}: {t} needs non-empty 'text'")

    def children(key="children", required=True):
        ch = b.get(key)
        if ch is None:
            if required:
                err.add(f"{where}: {t} needs '{key}'")
            return
        if not isinstance(ch, list) or (required and not ch):
            err.add(f"{where}: {t} '{key}' must be a non-empty list")
            return
        for i, c in enumerate(ch):
            validate_block(c, f"{where}.{key}[{i}]", err)

    if t in ("move", "turn_right", "turn_left", "set_x", "set_y"):
        need_num("a")
        if t == "set_x" and is_num(b.get("a")) and not -240 <= b["a"] <= 240:
            err.add(f"{where}: set_x out of stage")
        if t == "set_y" and is_num(b.get("a")) and not -180 <= b["a"] <= 180:
            err.add(f"{where}: set_y out of stage")
    elif t == "goto_xy":
        need_num("a"); need_num("b")
        if is_num(b.get("a")) and not -240 <= b["a"] <= 240:
            err.add(f"{where}: goto_xy x out of stage")
        if is_num(b.get("b")) and not -180 <= b["b"] <= 180:
            err.add(f"{where}: goto_xy y out of stage")
    elif t == "say":
        need_text(); need_num("a")
        if is_num(b.get("a")) and b["a"] < 0:
            err.add(f"{where}: say seconds negative")
    elif t == "pen_color":
        if not (isinstance(b.get("text"), str) and HEX_RE.match(b["text"])):
            err.add(f"{where}: pen_color text must be #RRGGBB")
    elif t in ("pen_size", "set_size"):
        need_num("a")
        if is_num(b.get("a")) and b["a"] <= 0:
            err.add(f"{where}: {t} must be positive")
    elif t == "wait":
        need_num("a")
        if is_num(b.get("a")) and b["a"] < 0:
            err.add(f"{where}: wait negative")
    elif t == "repeat":
        if not (isinstance(b.get("a"), int) and b["a"] >= 1):
            err.add(f"{where}: repeat count must be int >= 1")
        children()
    elif t == "forever":
        children()
    elif t == "if_touch_edge":
        children(); children("else", required=False)
    elif t == "if_x_gt":
        need_num("a"); children(); children("else", required=False)
    elif t in ("set_var", "change_var"):
        need_text(); need_num("a")
    elif t == "beep":
        if not (isinstance(b.get("a"), int) and 1 <= b["a"] <= 8):
            err.add(f"{where}: beep note must be int 1-8")
    elif t == "glide":
        need_num("a"); need_num("b"); need_num("c")
        if is_num(b.get("a")) and b["a"] < 0:
            err.add(f"{where}: glide seconds negative")
        if is_num(b.get("b")) and not -240 <= b["b"] <= 240:
            err.add(f"{where}: glide x out of stage")
        if is_num(b.get("c")) and not -180 <= b["c"] <= 180:
            err.add(f"{where}: glide y out of stage")
    # pen_down/pen_up/clear/show/hide/next_costume/bounce_if_edge: no params


def validate_check(c, where, err):
    if not isinstance(c, dict):
        err.add(f"{where}: check is not an object")
        return
    t = c.get("type")
    if t not in CHECK_TYPES:
        err.add(f"{where}: unknown check type {t!r}")
        return
    if t == "min_blocks":
        if c.get("block") not in BLOCK_TYPES:
            err.add(f"{where}: min_blocks block invalid")
        if not (isinstance(c.get("count"), int) and c["count"] >= 1):
            err.add(f"{where}: min_blocks count must be int >= 1")
    elif t == "max_blocks":
        if not (isinstance(c.get("count"), int) and c["count"] >= 1):
            err.add(f"{where}: max_blocks count must be int >= 1")
    elif t == "sprite_moved":
        if not (is_num(c.get("minDist")) and c["minDist"] > 0):
            err.add(f"{where}: sprite_moved needs minDist > 0")
    elif t in ("sprite_x_gt", "sprite_x_lt", "sprite_y_gt", "sprite_y_lt"):
        if not is_num(c.get("value")):
            err.add(f"{where}: {t} needs numeric value")
    elif t == "drew":
        if not (isinstance(c.get("minSegments"), int) and c["minSegments"] >= 1):
            err.add(f"{where}: drew needs minSegments int >= 1")
    elif t == "said":
        if not (isinstance(c.get("contains"), str) and c["contains"]):
            err.add(f"{where}: said needs non-empty contains")
    elif t == "var_equals":
        if not (isinstance(c.get("name"), str) and c["name"]):
            err.add(f"{where}: var_equals needs name")
        if not is_num(c.get("value")):
            err.add(f"{where}: var_equals needs numeric value")
    elif t == "reached":
        for k in ("x", "y", "radius"):
            if not is_num(c.get(k)):
                err.add(f"{where}: reached needs numeric {k}")
        if is_num(c.get("radius")) and c["radius"] <= 0:
            err.add(f"{where}: reached radius must be positive")
    elif t == "pen_color_used":
        if not (isinstance(c.get("color"), str) and HEX_RE.match(c["color"])):
            err.add(f"{where}: pen_color_used color must be #RRGGBB")


# ---------------- simulation ----------------
class Sim:
    def __init__(self):
        self.x = self.y = 0.0
        self.heading = 90.0
        self.pen_down = False
        self.pen_color = "#000000"
        self.pen_size = 1
        self.segments = []
        self.said = []
        self.beeps = []
        self.vars = {}
        self.colors_used = set()
        self.distance = 0.0
        self.executed = 0
        self.capped = False
        self.visible = True
        self.size = 100
        self.costume = 0

    def _clamp(self):
        self.x = max(-240.0, min(240.0, self.x))
        self.y = max(-180.0, min(180.0, self.y))

    def _go(self, nx, ny):
        ox, oy = self.x, self.y
        self.x, self.y = float(nx), float(ny)
        self._clamp()
        d = math.hypot(self.x - ox, self.y - oy)
        self.distance += d
        if self.pen_down and d > 1e-9:
            self.segments.append((ox, oy, self.x, self.y,
                                  self.pen_color, self.pen_size))

    def touching_edge(self):
        return abs(self.x) >= 240 - 1e-9 or abs(self.y) >= 180 - 1e-9

    def run(self, blocks):
        for b in blocks:
            if self.capped:
                return
            self._exec(b)

    def _exec(self, b):
        if self.executed >= MAX_EXEC:
            self.capped = True
            return
        self.executed += 1
        t = b["type"]
        a = b.get("a")
        if t == "move":
            r = math.radians(self.heading)
            self._go(self.x + a * math.sin(r), self.y + a * math.cos(r))
        elif t == "turn_right":
            self.heading = (self.heading + a + 180) % 360 - 180
        elif t == "turn_left":
            self.heading = (self.heading - a + 180) % 360 - 180
        elif t == "goto_xy":
            self._go(a, b["b"])
        elif t == "set_x":
            self._go(a, self.y)
        elif t == "set_y":
            self._go(self.x, a)
        elif t == "say":
            self.said.append(b["text"])
        elif t == "pen_down":
            self.pen_down = True
        elif t == "pen_up":
            self.pen_down = False
        elif t == "pen_color":
            self.pen_color = b["text"].upper()
            self.colors_used.add(self.pen_color)
        elif t == "pen_size":
            self.pen_size = a
        elif t == "clear":
            self.segments = []
        elif t == "wait":
            pass
        elif t == "repeat":
            for _ in range(int(a)):
                self.run(b["children"])
                if self.capped:
                    return
        elif t == "forever":
            while not self.capped:
                self.run(b["children"])
        elif t == "if_touch_edge":
            self.run(b["children"] if self.touching_edge()
                     else b.get("else", []))
        elif t == "if_x_gt":
            self.run(b["children"] if self.x > a else b.get("else", []))
        elif t == "set_var":
            self.vars[b["text"]] = a
        elif t == "change_var":
            self.vars[b["text"]] = self.vars.get(b["text"], 0) + a
        elif t == "show":
            self.visible = True
        elif t == "hide":
            self.visible = False
        elif t == "set_size":
            self.size = a
        elif t == "next_costume":
            self.costume += 1
        elif t == "beep":
            self.beeps.append(a)
        elif t == "bounce_if_edge":
            if abs(self.x) >= 240 - 1e-9:
                self.heading = -self.heading
            if abs(self.y) >= 180 - 1e-9:
                self.heading = 180 - self.heading
            self.heading = (self.heading + 180) % 360 - 180
        elif t == "glide":
            self._go(b["b"], b["c"])


def count_blocks(blocks, only=None):
    n = 0
    for b in blocks:
        if only is None or b["type"] == only:
            n += 1
        n += count_blocks(b.get("children", []), only)
        n += count_blocks(b.get("else", []), only)
    return n


def has_loop(blocks):
    return any(b["type"] in ("repeat", "forever") or
               has_loop(b.get("children", [])) or
               has_loop(b.get("else", [])) for b in blocks)


def check_passes(check, starter, sim):
    t = check["type"]
    if t == "min_blocks":
        return count_blocks(starter, check["block"]) >= check["count"]
    if t == "max_blocks":
        return count_blocks(starter) <= check["count"]
    if t == "sprite_moved":
        return sim.distance >= check["minDist"]
    if t == "sprite_x_gt":
        return sim.x > check["value"]
    if t == "sprite_x_lt":
        return sim.x < check["value"]
    if t == "sprite_y_gt":
        return sim.y > check["value"]
    if t == "sprite_y_lt":
        return sim.y < check["value"]
    if t == "drew":
        return len(sim.segments) >= check["minSegments"]
    if t == "said":
        return any(check["contains"].lower() in s.lower() for s in sim.said)
    if t == "used_loop":
        return has_loop(starter)
    if t == "var_equals":
        return sim.vars.get(check["name"]) == check["value"]
    if t == "reached":
        return math.hypot(sim.x - check["x"], sim.y - check["y"]) <= check["radius"]
    if t == "pen_color_used":
        return check["color"].upper() in sim.colors_used
    return False


def main():
    here = os.path.dirname(os.path.abspath(__file__))
    content = sys.argv[1] if len(sys.argv) > 1 else os.path.join(
        here, "..", "assets", "content")
    with open(os.path.join(content, "chapters.json"), encoding="utf-8") as f:
        chapters = json.load(f)
    with open(os.path.join(content, "lessons.json"), encoding="utf-8") as f:
        lessons = json.load(f)

    err = Errors()
    if [c.get("id") for c in chapters] != EXPECTED_CHAPTERS:
        err.add(f"chapter ids/order != {EXPECTED_CHAPTERS}")
    for c in chapters:
        for k in ("title_my", "title_en"):
            if not (isinstance(c.get(k), str) and c[k].strip()):
                err.add(f"chapter {c.get('id')}: missing {k}")
        if c.get("free") is not (c.get("id") in FREE_CHAPTERS):
            err.add(f"chapter {c.get('id')}: free must be "
                    f"{c.get('id') in FREE_CHAPTERS} (free = move+draw only)")
        if not isinstance(c.get("lessonIds"), list) or not c["lessonIds"]:
            err.add(f"chapter {c.get('id')}: lessonIds empty")

    ids = [l.get("id") for l in lessons]
    if len(ids) != len(set(ids)):
        err.add("duplicate lesson ids")
    by_id = {l.get("id"): l for l in lessons}
    for c in chapters:
        want = [l["id"] for l in lessons if l.get("chapter") == c["id"]]
        if c.get("lessonIds") != want:
            err.add(f"chapter {c['id']}: lessonIds do not match lessons "
                    f"in that chapter (order included)")

    total_checks = total_questions = 0
    sim_failures = []
    capped = []
    for l in lessons:
        lid = l.get("id", "?")
        if l.get("chapter") not in EXPECTED_CHAPTERS:
            err.add(f"{lid}: unknown chapter {l.get('chapter')!r}")
        for k in ("title_my", "title_en", "goal_my", "goal_en"):
            if not (isinstance(l.get(k), str) and l[k].strip()):
                err.add(f"{lid}: missing/empty {k}")
        for k in ("steps_my", "steps_en"):
            steps = l.get(k)
            if not (isinstance(steps, list) and 4 <= len(steps) <= 7
                    and all(isinstance(s, str) and s.strip() for s in steps)):
                err.add(f"{lid}: {k} must be 4-7 non-empty steps")
        if isinstance(l.get("steps_my"), list) and isinstance(l.get("steps_en"), list) \
                and len(l["steps_my"]) != len(l["steps_en"]):
            err.add(f"{lid}: steps_my/steps_en length mismatch")
        starter = l.get("starter")
        if not (isinstance(starter, list) and starter):
            err.add(f"{lid}: starter must be a non-empty block list")
            starter = []
        for i, b in enumerate(starter):
            validate_block(b, f"{lid}.starter[{i}]", err)
        chal = l.get("challenge") or {}
        for k in ("desc_my", "desc_en"):
            if not (isinstance(chal.get(k), str) and chal[k].strip()):
                err.add(f"{lid}: challenge missing {k}")
        checks = chal.get("checks")
        if not (isinstance(checks, list) and checks):
            err.add(f"{lid}: challenge needs at least one check")
            checks = []
        for i, c in enumerate(checks):
            validate_check(c, f"{lid}.checks[{i}]", err)
        total_checks += len(checks)
        cp = l.get("checkpoint")
        if not (isinstance(cp, list) and len(cp) == 2):
            err.add(f"{lid}: checkpoint must have exactly 2 questions")
            cp = cp if isinstance(cp, list) else []
        for i, q in enumerate(cp):
            total_questions += 1
            for k in ("q_my", "q_en"):
                if not (isinstance(q.get(k), str) and q[k].strip()):
                    err.add(f"{lid}.checkpoint[{i}]: missing {k}")
            for k in ("options_my", "options_en"):
                opts = q.get(k)
                if not (isinstance(opts, list) and len(opts) == 4
                        and all(isinstance(o, str) and o.strip() for o in opts)):
                    err.add(f"{lid}.checkpoint[{i}]: {k} must be 4 options")
                elif len(set(opts)) != 4:
                    err.add(f"{lid}.checkpoint[{i}]: {k} has duplicates")
            if not (isinstance(q.get("answer"), int) and 0 <= q["answer"] <= 3):
                err.add(f"{lid}.checkpoint[{i}]: answer out of range 0-3")

        # simulate starter, verify its own challenge checks pass
        sim = Sim()
        try:
            sim.run(starter)
        except Exception as e:  # malformed block already reported above
            err.add(f"{lid}: simulation crashed: {e}")
            continue
        if sim.capped:
            capped.append(lid)
        for c in checks:
            if c.get("type") in CHECK_TYPES and not check_passes(c, starter, sim):
                sim_failures.append(
                    f"{lid}: starter FAILS check {c} "
                    f"(final x={sim.x:.0f} y={sim.y:.0f} dist={sim.distance:.0f} "
                    f"segments={len(sim.segments)} vars={sim.vars} said={sim.said})")

    print("== Mm Kids Code content validation ==")
    for c in chapters:
        n = len(c.get("lessonIds", []))
        print(f"  {c['id']:<10} {n:>3} lessons  {'free' if c.get('free') else 'pro'}")
    print(f"  TOTAL      {len(lessons):>3} lessons, {len(chapters)} chapters, "
          f"{total_checks} challenge checks, {total_questions} checkpoint questions")
    titles = [l.get("title_en") for l in lessons]
    print(f"  unique English titles: {len(set(titles))}/{len(titles)}")
    if capped:
        print(f"  starters hitting {MAX_EXEC}-block cap (forever): {capped}")
    if err:
        print(f"\nSCHEMA ERRORS ({len(err.items)}):")
        for e in err.items:
            print("  -", e)
    if sim_failures:
        print(f"\nSTARTER CHECK FAILURES ({len(sim_failures)}):")
        for e in sim_failures:
            print("  -", e)
    if not err and not sim_failures:
        print("\nOK: schema valid; every starter passes its own challenge checks.")
        return 0
    return 1


if __name__ == "__main__":
    sys.exit(main())

#!/usr/bin/env python3
"""Compiles the scripts of the scenes, tools/story/*.txt, into data/story.json.

    python tools/story/build.py [--voices FILE]      FILE gets every line somebody speaks, for tools/voice

A script looks like this. Everything after # is a remark.

    === id | Name | icon | start: signs | rest: 40 | side | weight: 2 | cloth: BELIEVE
    --- Title | size: 2 | when: signs | by: fans 3, form .1 | stake: text; now; of | id: won | quiet
    What the book says about this chapter.
    @office you coach | music: tension | dark          place (place/up for people who stand), cast
    * A line under the picture that nobody speaks.
    coach(calm,over): Sit down.                         mood and shot, see world/stage.gd and world/director.gd
    ! shake you coach                                   two people do something together
    ? What do you say?
    - An answer => What happens then. [fans 3, trust -1]  {if: rich}
    > Kicker | Headline | Lead | Body | scenes | extras | SHOUT     a story for the news

A storyline has chapters and at least one with an id, which ends it. `=== day:id` is a scene of one
chapter for ordinary weeks. `=== match:id | on: arrival` belongs to a match (arrival, talk, half, after).
`=== manager:id` is a scene of one chapter for Manager Career.
"""
import json, re, sys
from pathlib import Path

HERE = Path(__file__).parent; ROOT = HERE.parent.parent; errors = []; flags = set()
stage = (ROOT / "world/stage.gd").read_text(); cast = (ROOT / "world/cast.gd").read_text(); director = (ROOT / "world/director.gd").read_text(); film = (ROOT / "world/film_set.gd").read_text()
MOODS = set(re.findall(r'"(\w*)":\["\w+","\w+"', stage)); PEOPLE = set(re.findall(r'\n\t"(\w+)":\{"label"', cast)) | {"you", "family"}; SHOTS = set(re.findall(r'"(\w+)":\d+\.\d', director.split("const Kinds")[1].split("}")[0]))
PLACES = {p.stem for p in (ROOT / "art/sets").glob("*.bin")} - {"loose"} | set(re.findall(r'\n\t"(\w+)":\{', film.split("const OUTDOORS")[1])) | {"papers", "phone", "presses", "square_fans", "mural", "parade", "studio", "kids"}
ICONS = set(re.findall(r'\n\t\t"(\w+)"(?:,"\w+")*:\n', (ROOT / "ui/style.gd").read_text()))
WORDS = set("fans mates press trust form fitness money xp family agent board rep".split())


def number(x): v = float(x); return int(v) if v == int(v) else v
def effects(text, where):
    out = {}
    for part in filter(None, (p.strip() for p in text.split(","))):
        if part[0] == "+": out.setdefault("flags", []).append(part[1:]); flags.add(part[1:]); continue
        try: k, v = part.rsplit(" ", 1); out[k] = number(v)
        except ValueError: errors.append(f"{where}: effect {part!r}"); continue
        if k not in WORDS: errors.append(f"{where}: effect on {k!r}")
    return out


def fields(line):
    head, more = [], {}
    for part in (p.strip() for p in line.split("|")):
        m = re.match(r"^([a-z]+): ?(.*)$", part)
        if m and head: more[m[1]] = m[2]
        elif part in ("side", "quiet", "dark", "once", "alone", "minor"): more[part] = True
        else: head.append(part)
    return head, more


def beat(line, where, scene):
    m = re.match(r"^(\w+)(?:\(([^)]*)\))?: ?(.*)$", line)
    if not m: errors.append(f"{where}: {line[:60]!r}"); return None
    who, do, words = m[1], [w.strip() for w in (m[2] or "").split(",") if w.strip()], m[3].strip()
    if who not in PEOPLE: errors.append(f"{where}: nobody is called {who!r}")
    elif who not in scene["ids"]: errors.append(f"{where}: {who} is not in the cast of {scene['at']}")
    to = next((w[3:] for w in do if w.startswith("to ")), ""); do = [w for w in do if not w.startswith("to ")]
    for w in do:
        if w not in MOODS and w not in SHOTS: errors.append(f"{where}: mood {w!r}")
    if len(words) > 150: errors.append(f"{where}: a long line ({len(words)}): {words[:50]}")
    return {"who": who, "line": words, **({"do": ",".join(do)} if do else {}), **({"to": to} if to else {})}


def compile_file(path, out, spoken):
    arc = plan = scene = None; kind = ""
    for n, raw in enumerate(path.read_text().split("\n"), 1):
        line = re.sub(r"\s+#.*$", "", raw).strip(); where = f"{path.name}:{n}"
        if not line or line.startswith("#"): continue
        if line.startswith("==="):
            head, more = fields(line[3:].strip()); name = head[0]; kind, _, ident = name.partition(":") if ":" in name else ("arc", "", name); scene = None
            arc = {"id": ident if kind != "arc" else name, "name": head[1] if len(head) > 1 else "", "icon": head[2] if len(head) > 2 else "star", "start": more.get("start", more.get("when", "")), "rest": int(more.get("rest", 60 if kind == "arc" else 999)), "steps": [], "ends": []}
            for k in ("side", "once", "alone", "minor"):
                if more.get(k): arc[k] = True
            for k in ("cloth", "on"):
                if k in more: arc[k] = more[k]
            if kind == "arc" and "football" not in path.name: arc["slow"] = True
            if "weight" in more: arc["weight"] = number(more["weight"])
            if arc["icon"] not in ICONS: errors.append(f"{where}: no icon {arc['icon']!r}")
            if any(a["id"] == arc["id"] for a in out[kind]): errors.append(f"{where}: {arc['id']} exists twice")
            out[kind].append(arc)
            if kind != "arc": plan = {"title": arc["name"], "text": "", "size": 2, "show": []} | ({"by": effects(more["by"], where)} if "by" in more else {}); arc["steps"].append(plan)
        elif line.startswith("---"):
            head, more = fields(line[3:].strip()); plan = {"title": head[0], "text": "", "size": int(more.get("size", 2))}; scene = None
            if "when" in more: plan["when"] = more["when"]
            if "by" in more: plan["by"] = effects(more["by"], where)
            if "stake" in more: t, a, b = (x.strip() for x in more["stake"].split(";")); plan["stake"] = {"text": t, "now": a, "of": number(b) if re.match(r"^-?[\d.]+$", b) else b}
            if more.get("quiet"): plan["quiet"] = True
            if "id" in more: plan["id"] = more["id"]; arc["ends"].append(plan)
            else: arc["steps"].append(plan)
        elif plan is None: errors.append(f"{where}: before any chapter: {line[:40]!r}")
        elif line.startswith("@"):
            head, more = fields(line[1:].strip()); words = head[0].split(); at = words[0]; ids = [w.split("@")[0].split(":")[0] for w in words[1:]]; scene = {"at": at, "ids": ids}; first = True
            if at.split("/")[0] not in PLACES: errors.append(f"{where}: no place {at!r}")
            for i in ids:
                if i not in PEOPLE: errors.append(f"{where}: nobody is called {i!r}")
            base = {"at": at, **({"cast": " ".join(words[1:])} if len(words) > 1 else {})}
            for k in ("music", "walk", "long"):
                if k in more: base[k] = number(more[k]) if k != "music" else more[k]
            for k in ("dark", "alone"):
                if more.get(k): base["dark" if k == "dark" else "extras"] = k == "dark"
            plan.setdefault("show", [])
            if at in ("papers", "phone", "presses", "parade"): plan["show"].append({k: v for k, v in base.items() if k != "cast"} | ({"tone": more["tone"]} if "tone" in more else {}))
        elif line.startswith(("*", "?", "!")) or re.match(r"^\w+(\([^)]*\))?: ", line) and scene:
            if scene is None: errors.append(f"{where}: no place yet: {line[:40]!r}"); continue
            shot = dict(base)
            if plan["show"] and first is False:
                for k in ("music", "long"): shot.pop(k, None)
            first = False
            if line[0] == "*":
                m = re.match(r"^\*(?:\(([^)]*)\))? ?(.*)$", line); shot["line"] = m[2]; do = [w.strip() for w in (m[1] or "").split(",") if w.strip()]
                for w in do:
                    if w.startswith("on "): shot["on"] = w[3:]
                    elif w not in SHOTS: errors.append(f"{where}: shot {w!r}")
                if any(w in SHOTS for w in do): shot["do"] = next(w for w in do if w in SHOTS)
                if plan["show"] and plan["show"][-1].get("at") in ("papers", "phone", "presses", "parade") and "line" not in plan["show"][-1] and plan["show"][-1]["at"] == scene["at"]: plan["show"][-1]["line"] = m[2]; continue
            elif line[0] == "!": shot["act"] = line[1:].strip(); shot["long"] = 2.6
            elif line[0] == "?": shot["ask"] = line[1:].strip(); shot["options"] = []
            else:
                b = beat(line, where, scene)
                if not b: continue
                shot |= b
                if b["who"] != "you" and "{" not in b["line"]: spoken.append((b["who"], b.get("do", ""), b["line"], f"{arc['id']}"))
            plan["show"].append(shot)
        elif line.startswith("- "):
            m = re.match(r"^- (.*?) => (.*?)(?: \[(.*?)\])?(?: \{(.*?)\})?$", line)
            if not m or "ask" not in plan["show"][-1]: errors.append(f"{where}: answer {line[:50]!r}"); continue
            if len(m[1]) > 66: errors.append(f"{where}: a long answer ({len(m[1])})")
            plan["show"][-1]["options"].append({"say": m[1], "out": m[2], "by": effects(m[3] or "", where), **({"if": m[4].split(":", 1)[1].strip()} if m[4] else {})})
        elif line.startswith("> "):
            p = [x.strip() for x in line[2:].split("|")]
            if len(p) != 7: errors.append(f"{where}: news needs seven parts, it has {len(p)}"); continue
            plan["news"] = {"kicker": p[0], "title": p[1].split(" // "), "lead": [p[2]], "body": [[x] for x in p[3].split(" // ")], "scene": p[4].split(";"), "extra": p[5].split(";"), "shout": [p[6]]}
        else: plan["text"] = (plan["text"] + " " + line).strip()


out = {"arc": [], "day": [], "match": [], "manager": []}; spoken = []
for path in sorted(HERE.glob("*.txt")): compile_file(path, out, spoken)
scenes = shots = answers = 0
for kind, rows in out.items():
    for a in rows:
        if kind == "arc" and not a["ends"]: errors.append(f"{a['id']}: a storyline without an end")
        if kind != "arc" and len(a["steps"]) != 1: errors.append(f"{a['id']}: one chapter, not {len(a['steps'])}")
        for p in a["steps"] + a["ends"]:
            if p.get("show"): scenes += 1; shots += len(p["show"]); answers += sum(len(s.get("options", [])) for s in p["show"])
            if kind != "match" and not p["text"]: errors.append(f"{a['id']}: {p['title']!r} has no words for the book")
            if not p.get("show"): p["size"] = min(1, p["size"])
            for s in p.get("show", []):
                if "ask" in s and len(s["options"]) not in (2, 3, 4): errors.append(f"{a['id']}: a question with {len(s['options'])} answers")
text = json.dumps(out)
for word in set(re.findall(r"\bis_(\w+)", text)) - flags: errors.append(f"nobody ever sets the flag {word!r}")
if errors: print("\n".join(errors[:60])); print(len(errors), "errors"); sys.exit(1)
data = {"note": "Scenes and storylines, compiled from tools/story by build.py. Everybody who speaks is invented.", "arcs": out["arc"], "days": out["day"], "matches": out["match"], "manager": out["manager"]}
(ROOT / "data/story.json").write_text(json.dumps(data, ensure_ascii=False, separators=(",", ":")))
if "--voices" in sys.argv: Path(sys.argv[sys.argv.index("--voices") + 1]).write_text(json.dumps(spoken, ensure_ascii=False, indent=0))
print(f"{len(out['arc'])} storylines, {len(out['day'])} days, {len(out['match'])} match scenes, {len(out['manager'])} for managers: {scenes} scenes, {shots} shots, {answers} answers, {len(spoken)} spoken lines, {sum(len(x[2]) for x in spoken)} letters")

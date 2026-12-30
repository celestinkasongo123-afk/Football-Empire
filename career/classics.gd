extends RefCounted
## Great Matches: famous games from the minute in which they were decided, from either side,
## with three goals each. The facts are in data/classics.json, see tools/classics. The order
## of a line-up is that of career.ROLES. Also matches of one's own making.

const Career := preload("res://career/career.gd")
const Development := preload("res://career/development.gd")
const Storage := preload("res://career/storage.gd")
const U := preload("res://career/universe.gd")
const Grounds := preload("res://world/grounds.gd")
const GROUPS := ["World Cup","Europe","World","Clubs"]
const FILE := "user://great_matches.save"
static var matches := []
static var people := {}
static var book := {}	# what has been reached, by key

static func all() -> Array:
	if matches.is_empty():
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/classics.json"))
		people = data.people
		matches = data.matches
		for m in matches:
			m.minute = int(m.minute)
			m.year = int(m.date.left(4))
			for key in ["score","carry"]: if m.has(key): m[key] = m[key].map(func(n): return int(n))
			for side in m.goals: for goal in side: if goal.size() > 1: goal[1] = int(goal[1])
			m.teams[0].star_at = _slot(m.teams[0])
			m.teams[1].star_at = _slot(m.teams[1])
	return matches

static func _slot(team: Dictionary) -> int: return team.players.find_custom(func(p): return p.name == team.star)
static func find(key: String) -> Dictionary:
	var n := all().find_custom(func(m): return m.key == key)
	return matches[n] if n >= 0 else {}

# ---- teams ----

## Complete players of one side.
static func side(m: Dictionary, which: int) -> Array:
	all()
	var team: Dictionary = m.teams[which]
	var out := []
	for i in 11:
		var row: Dictionary = team.players[i]
		var p := {"name":row.name,"position":Career.ROLES[i],"rating":int(row.r),"age":27}
		if row.name == "Pelé" and m.year == 1958: p.age = 17
		Development.initialize(p,71000000+posmod(hash(row.name),8000000),false)
		p.nation = row.get("nation",team.nation)
		p.number = int(row.n)
		p.shirt = int(row.n)
		if people.has(row.name):
			for key in people[row.name]:
				var v = people[row.name][key]
				p[key] = int(v) if v is float and is_equal_approx(v,roundf(v)) and key not in ["brows","recede"] else v
			p.skin = preload("res://world/athlete_look.gd").SHADE_TONES[p.shade]
		if m.year < 1996: p.merge({"boot_style":1,"boot_tone":0,"boot_accent":1},true)	# leather, black with white
		if not p.has("cut"): p.cut = _cut(m.year,row.name)
		if not p.has("beard"): p.beard = 0 if m.year < 1970 else [0,0,0,2,0,0,4][posmod(hash(row.name+"b"),7)] if m.year < 1995 else [0,4,0,4,3,0][posmod(hash(row.name+"b"),6)]
		out.append(p)
	return out

## Hair of the time for those who have no look of their own.
static func _cut(year: int, name: String) -> int:
	var pool: Array = [0,20,21,18] if year < 1970 else [26,28,2,5,21] if year < 1990 else [0,21,4,5,26] if year < 2008 else [0,4,9,10,21]
	return pool[posmod(hash(name),pool.size())]

static func gone(m: Dictionary, which: int) -> Array:
	return range(11).filter(func(i): return m.teams[which].players[i].get("off",false))

static func kit(m: Dictionary, which: int) -> Dictionary:
	var team: Dictionary = m.teams[which]
	var c: Array = team.kit
	var out := {"shirt":Color(c[0]),"trim":Color(c[1]),"shorts":Color(c[2]),"socks":Color(c[3]),"pattern":c[4] if c.size() > 4 else "clean","cut":0,
		"names":m.year >= 1994,"chest":m.year >= 1994 and not team.has("club"),"bare":m.year < 1976}
	if team.has("club"): out.badge_id = U.keys.find(team.club)
	elif Kits.FLAGS.has(team.nation) and team.name != "Soviet Union": out.country = team.nation
	return out

const Kits := preload("res://game/kits.gd")
static func kits(m: Dictionary, which: int) -> Array: return Kits.keepers(kit(m,which),kit(m,1-which))

static func badge(m: Dictionary, which: int) -> Dictionary:
	var team: Dictionary = m.teams[which]
	if team.has("club") and team.club in U.keys: return {"id":U.keys.find(team.club)}
	if team.has("club"): return {"text":team.name.left(3).to_upper(),"tone":Color(team.kit[0]),"ink":Color(team.kit[1])}	# not in the leagues of the game
	if team.name == "Soviet Union": return {"text":"USSR","tone":Color("c8202c"),"ink":Color("f7d42b")}
	return {"nation":team.nation}

static func ground(m: Dictionary) -> Dictionary:
	var out: Dictionary = Grounds.profile("",m.ground)
	out.name = m.ground
	out.style = 4	# they were all full to the last place
	return out

## Seconds for a minute of the match. The shorter the rest, the more time it gets.
static func pace(m: Dictionary) -> float:
	var left: float = (90.0 if m.minute < 90 else 120.0)-m.minute+2.0
	return clampf(clampf(left*5.5,130,430)/left,2.0,16.0)

# ---- goals ----

static func words(goal: Array, star := "") -> String:
	var n: int = goal[1] if goal.size() > 1 else 0
	match goal[0]:
		"win": return "Win"
		"draw": return "Do not lose"
		"margin": return "Win by %d"%n if n > 1 else "Win" if n == 1 else "Do not lose" if n == 0 else "Do not lose by more than %d"%-n
		"score": return "Score %s more"%["a goal","one","two","three","four","five","six"][clampi(n,0,6)]
		"star": return "%s scores"%star if n == 1 else "%s scores %s"%[star,["","","twice","three times","four times"][clampi(n,0,4)]]
		"assist": return "%s sets up a goal"%star
		"clean": return "Concede nothing more"
		"nopens": return "Win without penalties"
		"early": return "Lead by minute %d"%n
		"level": return "Level by minute %d"%n
		"back": return "A defender scores"
		"header": return "Score with a header"
		"long": return "Score from %d metres"%n
		"dribbles": return "Beat %d opponents"%n
	return goal[0]

## How far a goal is: 1 reached, 0 open, -1 out of reach. x is what happened so far, see now().
static func state(goal: Array, x: Dictionary) -> int:
	var n: int = goal[1] if goal.size() > 1 else 0
	var mine: Array = x.log.filter(func(e): return e.side == 0)
	var gap: int = x.score[0]-x.score[1]
	match goal[0]:
		"win": return (1 if x.won else -1) if x.over else 0
		"nopens": return (1 if x.won and not x.pens else -1) if x.over else 0
		"draw": return (1 if gap >= 0 else -1) if x.over else 0
		"margin": return (1 if gap >= n else -1) if x.over else 0
		"clean": return -1 if x.log.any(func(e): return e.side == 1) else 1 if x.over else 0
		"score": return 1 if mine.size() >= n else -1 if x.over else 0
		"star": return 1 if mine.filter(func(e): return e.name == x.star).size() >= n else -1 if x.over else 0
		"assist": return 1 if x.assists >= n else -1 if x.over else 0
		"back": return 1 if mine.any(func(e): return e.i in [1,2,3,4]) else -1 if x.over else 0
		"header": return 1 if mine.any(func(e): return e.kind == "header") else -1 if x.over else 0
		"long": return 1 if mine.any(func(e): return e.from >= n) else -1 if x.over else 0
		"dribbles": return 1 if x.dribbles >= n else -1 if x.over else 0
		"early","level":
			var need := 1 if goal[0] == "early" else 0
			if mine.any(func(e): return e.minute <= n and e.score[0]-e.score[1] >= need): return 1
			return -1 if x.over or x.minute > n else 0
	return 0

static func now(g, f: Dictionary, over := false) -> Dictionary:
	var star := -1
	for i in 11: if g.lineup[i].name == f.star_name: star = i
	return {"log":f.log,"score":[g.home,g.away],"minute":g.minute,"over":over,"won":f.get("won",false),"pens":f.get("shot_out",false),"star":f.star_name,
		"assists":g.stats[star].assists if star >= 0 else 0,"dribbles":range(11).reduce(func(sum,i): return sum+g.stats[i].dribbles,0)}

## Stars for three goals. Nothing counts without the first one.
static func stars(goals: Array, x: Dictionary) -> int:
	if goals.is_empty() or state(goals[0],x) != 1: return 0
	return goals.filter(func(goal): return state(goal,x) == 1).size()

# ---- what has been reached ----

static func _book() -> Dictionary:
	if book.is_empty():
		book = Storage.read(FILE)
		if not book.get("done") is Dictionary: book = {"version":3,"done":{},"own":[]}
	return book

static func got(key: String, which := -1) -> int:
	var row: Dictionary = _book().done.get(key,{})
	return row.get(which,[0,0])[0] if which >= 0 else row.get(0,[0,0])[0]+row.get(1,[0,0])[0]

static func total() -> int: return all().reduce(func(sum,m): return sum+got(m.key),0)
static func seen(key: String) -> bool: return _book().done.has(key)

static func reach(key: String, which: int, count: int, level: int) -> void:
	var row: Dictionary = _book().done.get_or_add(key,{})
	var old: Array = row.get(which,[0,0])
	row[which] = [maxi(old[0],count),maxi(old[1],level) if count >= old[0] and count > 0 else old[1]]
	Storage.write(FILE,book,true)

const RANKS := [[0,"Ball boy"],[12,"Fan in the stand"],[30,"Collector"],[60,"Historian"],[100,"Expert"],[150,"Keeper of the museum"],[210,"Legend of the archive"],[280,"Wrote history again"],[312,"Knows every minute"]]
static func rank(count: int) -> String:
	var out := ""
	for row in RANKS: if count >= row[0]: out = row[1]
	return out
static func next_rank(count: int) -> int:
	for row in RANKS: if row[0] > count: return row[0]
	return 0

## Matches of one's own making, latest first.
static func own() -> Array: return _book().own
static func remember(spec: Dictionary) -> void:
	var list: Array = _book().own
	var plain := spec.duplicate(true)
	list = list.filter(func(s): return hash(s) != hash(plain))
	list.push_front(plain)
	book.own = list.slice(0,6)
	Storage.write(FILE,book,true)

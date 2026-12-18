extends RefCounted

const CLUBS := ["Northport FC", "Eastmere City", "Westbay United", "Redgate", "Kingston Vale",
	"Hillford", "Haven Athletic", "Stonemill", "Ashfield Town", "Oakbridge", "Riverside", "Crest Albion"]
const FIRST := ["Andre", "Elias", "Tyler", "Lucas", "Nico", "Mateo", "Rui", "Dan", "Victor",
	"Marcel", "Idris", "Ash", "Kai", "Musa", "Marco", "Sami", "Luis", "Noah", "Joel"]
const LAST := ["Reed", "Ortiz", "Silva", "Werner", "Mensah", "Kim", "Diop", "Leal", "Frost",
	"Yamada", "Okeke", "Mills", "Barros", "Vega", "Berg", "Dube", "Costa", "Chen", "Abbas", "Rossi",
	"Scott", "Ruiz", "Petrov"]
const ROLES := ["GK","RB","LB","CB","CB","DM","RW","CM","ST","AM","LW","GK","CB","RB","CM","DM","ST","LW"]
const ROUNDS := 22
const FIELDS := ["mode","season","week","skill","tactic","history","goals","assists","trained",
	"records","results","rosters","table","seed_state","archive"]

var club: String = CLUBS[0]
var mode := ""
var season := 1
var week := 1
var skill := 67.0
var tactic := 0
var history: Array = []
var goals := 0
var assists := 0
var trained := false
var records: Array = []
var results: Array = []
var save_error := false
var rosters: Array = []
var table: Array = []
var seed_state := 0
var archive: Array = []
var rng := RandomNumberGenerator.new()

func begin(kind: String) -> void:
	assert(kind in ["manager","player"])
	mode = kind
	season = 1
	week = 1
	tactic = 0
	goals = 0
	assists = 0
	trained = false
	history = []
	records = []
	archive = []
	results = []
	rosters = []
	rng.seed = 481516
	for i in CLUBS.size():
		var roster := []
		var base := rng.randi_range(63, 78)
		for j in ROLES.size():
			var id := i * ROLES.size() + j
			roster.append({
				"name": FIRST[id % FIRST.size()] + " " + LAST[(id * 9) % LAST.size()],
				"number": j + 1, "age": rng.randi_range(18, 33), "position": ROLES[j],
				"rating": base + rng.randi_range(-6, 7)
			})
		rosters.append(roster)
	skill = 67.0 if mode == "player" else _strength(0)
	if mode == "player":
		squad()[9].rating = int(skill)
		squad()[9].age = 18
	_reset_table()
	_save()

func _reset_table() -> void:
	table = []
	for team in CLUBS:
		table.append({"name":team, "played":0, "gd":0, "pts":0, "wins":0, "draws":0,
			"losses":0, "gf":0, "ga":0})

func squad() -> Array:
	return rosters[0]

func standings() -> Array:
	var rows := table.duplicate(true)
	rows.sort_custom(func(a, b):
		for key in ["pts", "gd", "gf"]:
			if a[key] != b[key]:
				return a[key] > b[key]
		return a.name < b.name)
	return rows

# Rotate all clubs except Northport. Reverse venue on the return leg.
func fixtures() -> Array:
	var wheel := range(CLUBS.size())
	for turn in (week - 1) % (CLUBS.size() - 1):
		wheel.insert(1, wheel.pop_back())
	var games := []
	for i in range(CLUBS.size() >> 1):
		var pair := [wheel[i], wheel[-i - 1]]
		if (((week - 1) % (CLUBS.size() - 1) + i) % 2 == 1) != (week >= CLUBS.size()):
			pair.reverse()
		games.append(pair)
	return games

func opponent() -> String:
	var pair: Array = fixtures()[0]
	return CLUBS[pair[0] + pair[1]]

func set_tactic(value: int) -> void:
	tactic = clampi(value, -1, 1)
	_save()

func train() -> void:
	if trained:
		return
	trained = true
	_improve(0.32 if mode == "player" else 0.22)
	_save()

func _improve(gain: float) -> void:
	skill = minf(99, skill + gain * clampf((100 - skill) / 30, 0.15, 1.0))
	if mode == "player":
		squad()[9].rating = roundi(skill)

func _strength(team: int) -> float:
	var sum := 0
	for i in 11:
		sum += int(rosters[team][i].rating)
	return sum / 11.0

func _score(team: int, rival: int, at_home: bool) -> int:
	var chance := 0.15 if at_home else 0.13
	chance += (_strength(team) - _strength(rival)) * 0.004
	if team == 0 or rival == 0:
		chance += tactic * 0.024
		if mode == "manager":
			chance += (skill - 70.0) * (0.002 if team == 0 else -0.002)
	var count := 0
	for attempt in 10:
		if rng.randf() < clampf(chance, 0.04, 0.33):
			count += 1
	return count

func simulate() -> void:
	var pair: Array = fixtures()[0]
	var other: int = pair[0] + pair[1]
	var scored := _score(0, other, pair[0] == 0)
	var conceded := _score(other, 0, pair[1] == 0)
	var personal := 0
	var created := 0
	if mode == "player":
		for i in scored:
			var roll := rng.randf()
			if roll < skill / 350:
				personal += 1
			elif roll < skill / 175:
				created += 1
	advance(scored, conceded, personal, created)

func advance(home: int, away: int, personal: int, created: int) -> void:
	results = []
	history.append("S%d W%02d   %s   %d – %d   %s" % [season, week, club, home, away, opponent()])
	for pair in fixtures():
		var a: int = pair[0]
		var b: int = pair[1]
		var left := home if a == 0 else (away if b == 0 else _score(a,b,true))
		var right := home if b == 0 else (away if a == 0 else _score(b,a,false))
		_record(a, left, right)
		_record(b, right, left)
		results.append("%s   %d – %d   %s" % [CLUBS[a], left, right, CLUBS[b]])
		archive.append([season, week, a, b, left, right])
	if mode == "player":
		goals += personal
		assists += created
		_improve(0.06 + 0.14 * personal + 0.12 * created)
	else:
		_improve(0.26 if home > away else 0.08)
	trained = false
	week += 1
	if week > ROUNDS:
		_rollover()
	_save()

func _record(index: int, scored: int, conceded: int) -> void:
	var row: Dictionary = table[index]
	row.played += 1
	row.gf += scored
	row.ga += conceded
	row.gd += scored - conceded
	if scored > conceded:
		row.wins += 1
		row.pts += 3
	elif scored == conceded:
		row.draws += 1
		row.pts += 1
	else:
		row.losses += 1

func _rollover() -> void:
	var rows := standings()
	var rank := rows.find(table[0]) + 1
	records.append("S%d   Champions  %s   •   Finished #%d   •   %d pts" % [
		season, rows[0].name, rank, table[0].pts])
	for roster in rosters:
		for p in roster:
			p.age += 1
			if mode == "player" and roster == rosters[0] and p.number == 10:
				continue
			if p.age > 36:
				p.age = 18
				p.name = FIRST[rng.randi() % FIRST.size()] + " " + LAST[rng.randi() % LAST.size()]
				p.rating = rng.randi_range(60, 72)
			else:
				p.rating = clampi(p.rating + rng.randi_range(-1, 2) - int(p.age > 29) * 2, 50, 94)
	season += 1
	week = 1
	_reset_table()

func _save() -> void:
	var path := "user://" + mode + ".career"
	save_error = true
	seed_state = rng.state
	var data := {"version":1}
	for key in FIELDS:
		data[key] = get(key)
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if not file:
		return
	file.store_var(data)
	file.flush()
	var error := file.get_error()
	file.close()
	if error == OK:
		save_error = DirAccess.rename_absolute(path + ".tmp", path) != OK

func resume(kind: String) -> bool:
	if kind not in ["player", "manager"]:
		return false
	var file := FileAccess.open("user://" + kind + ".career", FileAccess.READ)
	if not file:
		return false
	var data = file.get_var(false)
	if not data is Dictionary or data.get("version") != 1 or data.get("mode") != kind:
		return false
	for key in FIELDS:
		if typeof(data.get(key)) != typeof(get(key)):
			return false
	if data.table.size() != CLUBS.size() or data.rosters.size() != CLUBS.size():
		return false
	for key in FIELDS:
		set(key, data[key])
	rng.seed = 481516
	rng.state = seed_state
	save_error = false
	return true

# Numbers identify formation slots, so the replacement inherits the shirt.
func select_starter(slot:int, reserve:int) -> bool:
	if mode != "manager" or slot < 0 or slot >= 11 or reserve < 11 or reserve >= 18:
		return false
	if (slot == 0) != (reserve == 11):
		return false
	var lineup = squad()
	var old = lineup[slot]
	lineup[slot] = lineup[reserve]
	lineup[reserve] = old
	lineup[slot].number = slot+1
	lineup[reserve].number = reserve+1
	_save()
	return true

func match_squads() -> Array:
	var pair = fixtures()[0]
	return squad().slice(0,11)+rosters[pair[0]+pair[1]].slice(0,11)

func rename_player(value:String):
	var clean = value.strip_edges().left(18)
	if mode=="player" and not clean.is_empty():
		squad()[9].name = clean
		_save()

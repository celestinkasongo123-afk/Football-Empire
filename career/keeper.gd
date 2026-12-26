extends RefCounted
## The career of a goalkeeper.
##
## The created player has squad place nine in every career, whatever they play. A goalkeeper
## trades with the outfield player of that number: place nine then is the goalkeeper of the
## club and place zero its number ten. `flip()` does that to a squad. The match wants the
## goalkeeper first, so `board()` and `ledger()` turn line-ups and figures round at its door.
##
## The six abilities are stored under the names that everybody has. LABELS says what they mean
## between the posts.

const LABELS := {"pace":"Speed","finishing":"Diving","passing":"Kicking","control":"Handling","defending":"Reflexes","stamina":"Positioning"}
const STYLES := [["Distributor","Long and exact kicks, and team mates who are found early"],["Shot stopper","Sharper reflexes on the line"],["Sweeper","Faster off the line, for balls behind the defence"]]
const FIELDS := ["apps","clean","conceded","saves","pens","smothers","claims"]
const MARKS := {"clean":[1,10,25,50,75,100,150,200],"pens":[1,5,10,20,30],"saves":[100,250,500,1000,1500,2000]}

static func is_keeper(p: Dictionary) -> bool: return p.get("position","") == "GK"

static func mine(c) -> bool: return c.mode == "player" and not c.rosters.is_empty() and is_keeper(c.squad()[9])

## What a place of the own club stands for.
static func role(c, slot: int) -> String: return "AM" if slot == 0 and mine(c) else c.ROLES[slot]

static func label(p: Dictionary, trait_name: String) -> String: return LABELS[trait_name] if is_keeper(p) else trait_name.capitalize()

## The figure under that name. What is known about the other goalkeepers was written down for
## outfield players, so diving, handling, reflexes and positioning are an estimate around
## their overall, the same one every time.
static func shown(p: Dictionary, trait_name: String) -> int:
	if not is_keeper(p) or p.get("id",0) == 10: return int(p[trait_name])
	match trait_name:
		"passing": return clampi(int(p.passing)+3,20,99)
		"pace": return int(p.pace)
	return clampi(int(p.rating)+posmod(hash([p.id,trait_name]),7)-3,20,99)

## The two figures that a page shows about somebody: name, column title, short and value.
## Goals and assists for everybody else.
static func two(p: Dictionary, row := {}) -> Array:
	if is_keeper(p): return [["Clean sheets","CLEAN","CS",int(row.get("clean",0))],["Saves","SAVES","SV",int(row.get("saves",0))]]
	return [["Goals","GOALS","G",int(row.get("goals",0))],["Assists","ASSISTS","A",int(row.get("assists",0))]]

## The same as two columns or tiles of a.stats().
static func tiles(p: Dictionary, row := {}) -> Array: return two(p,row).map(func(f): return [f[0],f[3]])

## And as words: "3 clean sheets   •   21 saves".
static func line(p: Dictionary, row := {}, gap := "   •   ") -> String:
	var f := two(p,row)
	var one := ["clean sheet","save"] if is_keeper(p) else ["goal","assist"]
	return "%d %s%s%s%d %s%s"%[f[0][3],one[0],"" if f[0][3] == 1 else "s",gap,f[1][3],one[1],"" if f[1][3] == 1 else "s"]

## The sum of two figures over many matches.
static func sum(p: Dictionary, rows: Array) -> Dictionary:
	var out := {"goals":0,"assists":0,"clean":0,"saves":0}
	for r in rows: for field in out: out[field] += int(r.get(field,0))
	return out

# ---- squads ----

static func flip(roster: Array) -> void:
	var ten = roster[0]
	roster[0] = roster[9]
	roster[9] = ten
	roster[0].number = 1
	roster[9].number = 10

## Before and after the created player changes clubs: the new one lines up for a goalkeeper,
## the old one for itself again.
static func arrive(pro: Dictionary, roster: Array) -> void: if is_keeper(pro): flip(roster)
static func depart(pro: Dictionary, roster: Array) -> void: if is_keeper(pro): flip(roster)

## Who has the shirt at another club that the created player would want.
static func incumbent(c, roster: Array) -> Dictionary: return roster[0] if mine(c) and roster[9].id != 10 else roster[9]

## A new career in goal. The number one of the club becomes the one to beat, and somebody
## takes the free place in midfield.
static func enlist(c) -> void:
	var team: Array = c.squad()
	var first: Dictionary = team[0]
	if first.position != "GK": return
	var ten := _ten(c)
	team[11] = first
	first.number = 12
	if int(first.get("shirt",1)) == 1: first.shirt = 13
	team[0] = ten
	ten.number = 1

static func _ten(c) -> Dictionary:
	var team: Array = c.squad()
	var level: float = team.slice(1,9).reduce(func(sum,p): return sum+p.rating,0)/8.0
	var made := {"position":"AM","number":1,"age":23+c.kit_id(c.club_id)%6,"rating":clampi(roundi(level)-1,48,86),
		"name":c.FIRST[(c.kit_id(c.club_id)*5+3)%c.FIRST.size()]+" "+c.LAST[(c.kit_id(c.club_id)*7+4)%c.LAST.size()]}
	c.Development.initialize(made,c.next_id,false)
	c.next_id += 1
	preload("res://career/names.gd").settle(made,c.competition_key)
	# Somebody on the bench who can play there comes first.
	var pick := -1
	for i in range(12,team.size()):
		if team[i].position not in ["AM","CM","LW"]: continue
		if pick < 0 or team[i].rating > team[pick].rating: pick = i
	if pick < 0 or team[pick].rating < made.rating-3: return made
	var up: Dictionary = team[pick]
	made.position = up.position
	made.number = pick+1
	made.rating = clampi(made.rating-7,45,80)
	c.Development.attributes(made)
	team[pick] = made
	up.position = "AM"
	return up

## A side made up for one match, for which the created player takes the place of its goalkeeper.
static func seat(c, side: Array) -> void: if mine(c): side[0] = side[9]

# ---- the door to the pitch ----

static func board(game) -> void:
	if game.mode != "player" or game.lineup.size() != 22 or not is_keeper(game.lineup[9]) or game.lineup[9].id != 10: return
	var one: Dictionary = game.lineup[9]
	game.lineup[9] = game.lineup[0]
	game.lineup[0] = one
	game.lineup[9].number = 10
	one.number = 1
	game.STAR = 0
	game.controlled = 0
	game.role_slot = 0
	game.camera_name = "Keeper"

## The figures of a match in the order of the squad.
static func ledger(game) -> Array:
	if game.STAR != 0: return game.stats
	var out: Array = game.stats.duplicate()
	out[0] = game.stats[9]
	out[9] = game.stats[0]
	return out

# ---- who plays ----

## There is one goalkeeper, and nobody comes on for the last half an hour. Whoever is second
## gets one of three rounds for sure and sometimes one more, plays in the domestic cups, and
## trains. A real number two would wait for months, but this is a game.
static func pick(c, decision: Dictionary, score: float) -> Dictionary:
	var p: Dictionary = c.squad()[9]
	var rival: Dictionary = c.squad()[decision.reserve]
	if score >= 0 and c.fitness >= 66:
		decision.reason = "Preferred over %s   •   form %.1f"%[rival.name,c.form]
		return decision
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(["first choice",c.season,c.week,c.club_id,rival.id])
	var turn: bool = (c.week-1)%3 == posmod(hash(["turn",c.season,(c.week-1)/3,c.club_id]),3)
	if c.fitness >= 60 and c.trust >= 25 and (turn or luck.randf() < .14):
		decision.reason = "%s %s   •   you start"%[rival.name,"is rested" if luck.randf() < .5 else "has a knock"]
		return decision
	decision.role = "Substitute"
	decision.minutes = 0
	if decision.status in ["Regular starter","Important player","Star player"]: decision.status = "Rotation"
	decision.reason = "Bench   •   low fitness" if c.fitness < 60 else "%s is the number one   •   +%d trust would turn it"%[rival.name,maxi(1,ceili(-score/.25))]
	return decision

## The second goalkeeper has the domestic cups.
static func cup_night(c, abroad: bool) -> bool:
	if not mine(c) or abroad or c.match_plan().minutes > 0: return false
	var p: Dictionary = c.squad()[9]
	return not c.Contract.unattached(c) and not c.Medical.injured(p) and not preload("res://career/academy.gd").active(c) and c.fitness >= 55 and c.trust >= 20 and p.get("suspension",0) == 0

# ---- what a match was worth ----

## Figures of a simulated match. The same seed always gives the same ones.
static func guess(seed_value: int, scored: int, conceded: int, skill: float, minutes := 90) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["hands",seed_value])
	var saves := 0
	for n in 7: saves += int(rng.randf() < .36+(skill-70)*.003)
	saves = roundi((saves+int(conceded >= 3))*minutes/90.0)
	var pens := int(rng.randf() < .028+(skill-70)*.0006)
	var rating := 6.15+saves*.17-conceded*.36+(.72 if conceded == 0 else 0.0)+signi(scored-conceded)*.18+(skill-70)*.012+pens*.6+rng.randf_range(-.35,.35)
	return {"saves":saves,"pen_saves":pens,"conceded":conceded,"smothers":int(rng.randf() < .3),"claims":rng.randi_range(0,3),"rating":clampf(rating,3.5,9.7),"minutes":minutes}

## What the news, the fans and the reporters get to know about it.
static func words(line: Dictionary) -> Dictionary:
	if line.is_empty(): return {}
	return {"keeper":true,"clean":int(line.get("conceded",1)) == 0 and int(line.get("minutes",90)) >= 60,"saves":int(line.get("saves",0)),"pen_saves":int(line.get("pen_saves",0)),"conceded":int(line.get("conceded",0))}

static func seed_of(c) -> int: return c.season*100000+c.week*100+c.club_id

## What it teaches. The counterpart of Development.lesson().
static func lesson(line: Dictionary) -> float:
	var minutes: int = line.get("minutes",90)
	if minutes <= 0: return 0.0
	var clean := float(int(line.get("conceded",1)) == 0 and minutes >= 60)
	return .07*minutes/90.0+.22*clean+.03*minf(7,line.get("saves",0))+.16*minf(2,line.get("pen_saves",0))+.07*maxf(0,float(line.get("rating",6.5))-6.5)

## Experience for new abilities, instead of goals and assists.
static func deeds(line: Dictionary) -> float:
	return 24.0*float(int(line.get("conceded",1)) == 0 and int(line.get("minutes",90)) >= 60)+4.0*minf(8,line.get("saves",0))+18.0*minf(2,line.get("pen_saves",0))

## 0 to 2, what goals and assists are for the others in youth football.
static func points(line: Dictionary) -> int:
	var conceded: int = line.get("conceded",1)
	return 2 if conceded == 0 else 1 if conceded == 1 or int(line.get("saves",0)) >= 4 else 0

static func _none() -> Dictionary:
	var out := {}
	for field in FIELDS: out[field] = 0
	return out

## All figures of the career: this season in the league, this season, ever.
static func book(c) -> Dictionary:
	var p: Dictionary = c.squad()[9]
	if not p.get("keeping") is Dictionary: p.keeping = {"season":c.season,"league":_none(),"year":_none(),"all":_none()}
	var k: Dictionary = p.keeping
	if k.season != c.season:
		k.season = c.season
		k.league = _none()
		k.year = _none()
	return k

static func enter(c, line: Dictionary, league := false) -> void:
	if int(line.get("minutes",90)) <= 0: return
	var k := book(c)
	var add := _none()
	add.apps = 1
	add.clean = int(int(line.get("conceded",1)) == 0 and int(line.get("minutes",90)) >= 60)
	add.conceded = int(line.get("conceded",0))
	add.saves = int(line.get("saves",0))
	add.pens = int(line.get("pen_saves",0))
	add.smothers = int(line.get("smothers",0))
	add.claims = int(line.get("claims",0))
	for part in ["league","year","all"] if league else ["year","all"]: for field in FIELDS: k[part][field] = int(k[part].get(field,0))+add[field]
	for field in MARKS: for mark in MARKS[field]:
		if k.all[field] >= mark and k.all[field]-add[field] < mark:
			var word: String = {"clean":"clean sheet","pens":"penalty saved","saves":"saves"}[field]
			c.Pathway.milestone(c,"First "+word if mark == 1 else "%d %s"%[mark,{"clean":"clean sheets","pens":"penalties saved","saves":"saves"}[field]])

## Kicks saved when a match was decided from the spot.
static func shot_out(c, n: int) -> void:
	var k := book(c)
	var before: int = k.all.get("kicks",0)
	k.all.kicks = before+n
	for mark in [1,5,10,25]: if before < mark and k.all.kicks >= mark: c.Pathway.milestone(c,"First save in a shoot-out" if mark == 1 else "%d saves in shoot-outs"%mark)
	c._save()

## Share of the shots on target that did not go in.
static func share(k: Dictionary) -> int: return roundi(100.0*k.saves/maxf(1,k.saves+k.conceded))

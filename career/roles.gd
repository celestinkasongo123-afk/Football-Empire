extends RefCounted
## More than one position. `position` on a player stays the main one, everything here is
## about the others.
##
## On the created player: `roles` holds how well somebody knows other positions, from 0 to
## 100, `learning` the one that is trained, `wish` where he or she wants to play, `places`
## what happened in each position. Nothing of it has to exist: neighbours of the main
## position are half known to everybody, and real players bring the other positions that
## data/positions.json names.
##
## Goalkeepers stay goalkeepers, and nobody becomes one, see keeper.gd.

const LIST := ["RB","CB","LB","DM","CM","AM","RW","ST","LW"]
const NAMES := {"GK":"goalkeeper","RB":"right back","CB":"centre-back","LB":"left back","DM":"defensive midfielder","CM":"central midfielder","AM":"attacking midfielder","RW":"right winger","ST":"striker","LW":"left winger"}
# What somebody knows about the job next door without having learned it.
const KIN := {
	"RB":{"LB":42,"CB":32,"RW":34,"DM":20},"LB":{"RB":42,"CB":32,"LW":34,"DM":20},"CB":{"DM":38,"RB":30,"LB":30},
	"DM":{"CM":44,"CB":34,"AM":20,"RB":16,"LB":16},"CM":{"DM":44,"AM":44,"RW":16,"LW":16},"AM":{"CM":44,"ST":32,"LW":36,"RW":36,"DM":16},
	"RW":{"LW":44,"AM":36,"ST":32,"RB":20},"LW":{"RW":44,"AM":36,"ST":32,"LB":20},"ST":{"LW":34,"RW":34,"AM":36}}
const STRANGE := 6.0
# What counts in each position: pace, finishing, passing, control, defending, stamina.
const WEIGHTS := {
	"ST":[.18,.42,.08,.22,.0,.10],"LW":[.28,.20,.15,.27,.0,.10],"RW":[.28,.20,.15,.27,.0,.10],"AM":[.10,.20,.32,.28,.0,.10],"CM":[.06,.10,.34,.22,.13,.15],
	"DM":[.05,.02,.22,.14,.42,.15],"CB":[.14,.0,.10,.08,.58,.10],"LB":[.24,.02,.16,.14,.30,.14],"RB":[.24,.02,.16,.14,.30,.14]}
# The usual profile of a position, as in development.gd. A usual player is as good as the overall says.
const USUAL := {"CB":[-4,-20,0,-6,6,4],"DM":[-4,-20,0,-6,6,4],"LB":[7,-18,2,0,2,7],"RB":[7,-18,2,0,2,7],"ST":[2,7,-8,2,-24,-3],"LW":[8,1,0,5,-22,1],"RW":[8,1,0,5,-22,1],"AM":[0,-3,5,3,-9,4],"CM":[0,-3,5,3,-9,4]}
const TRAITS := ["pace","finishing","passing","control","defending","stamina"]
const SHAPE := 1.2	# how much abilities that do not fit count
const DOUBT := .09	# overall lost for each point that is missing to 100
const USEFUL := 50.0	# the coach can use you there
const ASK := 35.0	# you may ask for it
const HOME := 75.0
const TOP := 90.0	# training ends here, the rest only comes in matches
const STEPS := [["New to it",0.0],["Basics",25.0],["Useful",50.0],["At home",75.0],["Natural",100.0]]
const SESSION := [.6,1.1,1.6,2.2]	# a played session: no medal, bronze, silver, gold
const QUIET := .9	# the same without playing it
const ROUND := .5	# training with the team, every round
const MATCH := 2.6	# ninety minutes of an average match in the position
# The drills that belong to a position, next to the one about positions.
const CRAFT := {"RB":"crossing","LB":"crossing","CB":"defending","DM":"defending","CM":"passing","AM":"attack","RW":"crossing","LW":"control","ST":"heading"}

static var known_for := {}	# uid to the other positions of real players

static func _load() -> void:
	if known_for.is_empty(): known_for = JSON.parse_string(FileAccess.get_file_as_string("res://data/positions.json")).players

static func active(c) -> bool: return c.mode == "player" and not c.background and not c.rosters.is_empty() and c.squad()[9].position != "GK"

static func words(role: String) -> String: return NAMES.get(role,role)
static func a_word(role: String) -> String: return ("an " if role == "AM" else "a ")+words(role)

## Other positions a real player is known for, best first. Nothing for everybody else.
static func others(p: Dictionary) -> Array:
	if not p.has("uid"): return []
	_load()
	return Array(known_for.get(p.uid,"").split(",",false)).filter(func(r): return r != p.position)

# ---- how well somebody knows a position ----

static func base(p: Dictionary, role: String) -> float:
	var at := others(p).find(role)
	if at >= 0: return [86.0,78.0,72.0][mini(at,2)]
	var own := float(KIN.get(p.position,{}).get(role,STRANGE))
	# The outside foot helps on the wing and at full-back.
	if role in ["LB","LW"] and p.get("foot","Right") != "Left" or role == "RB" and p.get("foot","Right") == "Left": own -= 4
	return maxf(STRANGE,own)

static func know(p: Dictionary, role: String) -> float:
	if role == p.position: return 100.0
	if role == "GK" or p.position == "GK": return 0.0
	var learned = p.get("roles")
	return maxf(base(p,role),float(learned.get(role,0.0))) if learned is Dictionary else base(p,role)

static func step(much: float) -> int:
	var out := 0
	for i in STEPS.size(): if much >= STEPS[i][1]: out = i
	return out

static func title(much: float) -> String: return STEPS[step(much)][0]

static func _fit(p: Dictionary, role: String) -> float:
	var sum := 0.0
	for i in TRAITS.size(): sum += WEIGHTS[role][i]*(float(p[TRAITS[i]])-USUAL[role][i])
	return sum

## The overall in another position: do the abilities fit, and is the job known?
static func rating(p: Dictionary, role: String) -> int:
	if role == p.position or not WEIGHTS.has(role) or not WEIGHTS.has(p.position): return p.rating
	return clampi(roundi(suited(p,role)-(100.0-know(p,role))*DOUBT),20,99)

## The same for somebody who knows the job inside out.
static func suited(p: Dictionary, role: String) -> float:
	if role == p.position or not WEIGHTS.has(role) or not WEIGHTS.has(p.position): return p.rating
	return p.rating+clampf((_fit(p,role)-_fit(p,p.position))*SHAPE,-30.0,10.0)

## Everything the player can be used for, the main position first.
static func list(p: Dictionary, least := USEFUL) -> Array:
	var out: Array = LIST.filter(func(r): return r != p.position and know(p,r) >= least)
	out.sort_custom(func(a,b): return know(p,a) > know(p,b) if know(p,a) != know(p,b) else rating(p,a) > rating(p,b))
	return [p.position]+out

# ---- what the created player wants ----

static func learning(c) -> String:
	var role: String = c.squad()[9].get("learning","")
	return role if active(c) and role in LIST and role != c.squad()[9].position else ""

## Which positions make sense to learn, the one that would bring most first.
static func worth_it(p: Dictionary) -> Array:
	var out: Array = LIST.filter(func(r): return r != p.position and know(p,r) < 100.0)
	out.sort_custom(func(a,b): return suited(p,a)+know(p,a)*.05 > suited(p,b)+know(p,b)*.05)
	return out

static func learn(c, role: String, keep := true) -> void:
	var p: Dictionary = c.squad()[9]
	if not active(c) or role != "" and (role not in LIST or role == p.position): return
	if role == "": p.erase("learning")
	else:
		p.learning = role
		if not p.get("roles") is Dictionary: p.roles = {}
		p.roles[role] = know(p,role)
		if not p.get("tried") is Array: p.tried = []
		if role not in p.tried:
			p.tried.append(role)
			c.Pathway.milestone(c,"Starts to learn the position of "+a_word(role))
	if keep: c._save()

static func wish(c) -> String: return c.squad()[9].get("wish","")

## "" leaves it to the coach, the main position means staying there.
static func ask(c, role: String) -> String:
	var why := refusal(c,role) if role != "" else ""
	if why != "": return why
	if role == "": c.squad()[9].erase("wish")
	else: c.squad()[9].wish = role
	c._save()
	return ""

## Why the coach does not want to hear about it, or nothing.
static func refusal(c, role: String) -> String:
	var p: Dictionary = c.squad()[9]
	if role == p.position: return ""
	if not active(c) or role not in LIST: return "Not possible"
	# Academies like to try people in other places.
	var young: bool = preload("res://career/academy.gd").active(c)
	var least := 20.0 if young else ASK
	if know(p,role) < least: return "Learn it first. The coach listens from %d %%"%int(least)
	if young: return ""
	if c.Contract.unattached(c): return "Without a club"
	if c.trust < 40: return "Trust of 40 needed for that"
	if rating(p,role) < p.rating-12: return "The coach does not see you there yet"
	return ""

# ---- where it is played ----

## The position of the next match, see selection.gd.
static func today(c) -> String:
	if c.rosters.is_empty(): return ""
	var p: Dictionary = c.squad()[9]
	if not active(c): return p.position
	if preload("res://career/academy.gd").active(c): return wish(c) if wish(c) != "" and refusal(c,wish(c)) == "" else p.position
	return c.match_plan().position

## The squad place whose owner has to make room, see Development.place.
static func home(c, role: String) -> int:
	if role == "CB": return 3 if c.Medical.out(c.squad()[3]) and not c.Medical.out(c.squad()[4]) else 4
	return {"RB":1,"LB":2,"DM":5,"RW":6,"CM":7,"ST":8,"AM":9,"LW":10}.get(role,9)

## The own eleven, with the created player in the position of the day.
static func eleven(c) -> Array:
	var side: Array = c.Medical.arranged(c,c.club_id).slice(0,11)
	return dressed(c,side,today(c)) if active(c) else side

## A line-up in which the created player has another position. The squad itself keeps its own.
static func dressed(c, side: Array, role: String) -> Array:
	if role != "" and side[9].id == 10 and side[9].position != role: side[9] = {}.merged(side[9]).merged(on_pitch(side[9],role),true)
	return side

## How a player is on the pitch away from the main position: the abilities stay, but head
## and feet are a little slower until it has become a habit.
static func on_pitch(p: Dictionary, role: String) -> Dictionary:
	var out := {"position":role,"home_position":p.position}
	var less := roundi((100.0-know(p,role))*.07)
	for id in ["passing","control","defending"]: out[id] = clampi(int(p[id])-less,20,99)
	return out

# ---- learning ----

## A point here is less than a point there: strange jobs take longer, the young learn faster.
static func add(c, role: String, much: float, played := false) -> float:
	var p: Dictionary = c.squad()[9]
	if not active(c) or role not in LIST or role == p.position: return 0.0
	var now := know(p,role)
	much *= c.Development.pace/1.3*(1.25 if p.age <= 21 else 1.0 if p.age <= 29 else .8)*(1.0 if base(p,role) >= 30 else .8)*(1.2 if teacher(c,role) != "" else 1.0)
	if now >= HOME: much *= .65
	var next := minf(100.0 if played else maxf(now,TOP),now+much)
	if not p.get("roles") is Dictionary: p.roles = {}
	p.roles[role] = snappedf(next,.01)
	_reached(c,p,role,now,next)
	return next-now

## Somebody close to the player who has this job helps.
static func teacher(c, role: String) -> String:
	if not c.Story.active(c): return ""
	var s: Dictionary = c.Story.of(c)
	for who in ["mentor","friend"]:
		if not s.has(who): continue
		var mate: Dictionary = c.Story._by_id(c,s[who])
		if not mate.is_empty() and mate.position == role: return mate.name
	return ""

static func _reached(c, p: Dictionary, role: String, before: float, now: float) -> void:
	for i in [2,3,4]:
		var line: float = STEPS[i][1]
		if before >= line or now < line: continue
		var name := words(role)
		c.Pathway.milestone(c,["","","Useful as ","At home as ","A natural "][i]+(a_word(role) if i < 4 else name))
		var letter: Array = {2:["The coach has a new option","You can now play as %s. If the team needs somebody there, it can be you, and you can ask for it."%a_word(role)],
			3:["Two jobs, one player","You feel at home as %s. From %d %% on only matches in the position take you further."%[a_word(role),int(TOP)]],
			4:["As if you had never done anything else","You are a natural %s now. If you like, make it your main position."%name]}[i]
		c.Inbox.send(c,"role %s %d"%[role,i],letter[0],letter[1],"Position")
		c.Skills.gain(c,[0,0,20,35,60][i])
		if i > 2 and not preload("res://career/academy.gd").active(c):
			preload("res://career/newsroom.gd").file(c,"new_position",("%s is at home in a second position: %s." if i == 3 else "%s has become a complete %s.")%[p.name,name],
				{"p":p.name,"who":p.id,"c":c.club,"t":name,"u":words(p.position),"n":places(p,role).get("apps",0),"d":"It began with a few extra sessions after training."})
		if role == p.get("learning","") and i == 4: p.erase("learning")

## Training with the team, every round.
static func round_over(c) -> void:
	if not active(c): return
	var p: Dictionary = c.squad()[9]
	if not p.has("role_idea") and not p.has("tried") and c.week >= 4 and not c.Contract.unattached(c):
		# Once in a career somebody mentions it.
		var pick := worth_it(p)
		p.role_idea = true
		if pick.size(): c.Inbox.send(c,"role idea","More than one position?","%s thinks you could also become %s. Whoever knows two jobs plays more often. My career, Positions shows what fits you."%["Your youth coach" if preload("res://career/academy.gd").active(c) else "The coach",a_word(pick[0])],"Position")
	if learning(c) == "" or c.squad()[9].has("hurt") or c.Contract.unattached(c): return
	add(c,learning(c),ROUND)

## The drill of a session in the week: positions on even days, the craft of the job on odd ones.
static func drill(c, before: int) -> String: return CRAFT.get(learning(c),"shape") if before%2 else "shape"

static func session(c, medal := -1) -> float: return add(c,learning(c),QUIET if medal < 0 else SESSION[medal])

## What a match brings. `line.places` says how many minutes were played where.
static func played(c, line: Dictionary) -> void:
	if not active(c): return
	var p: Dictionary = c.squad()[9]
	var minutes: float = line.get("minutes",90)
	var spots: Dictionary = line.get("places",{})
	if spots.is_empty(): spots = {p.position:minutes}
	var sum: float = maxf(1.0,spots.values().reduce(func(a,b): return a+b,0.0))
	var most: String = spots.keys().reduce(func(a,b): return a if spots[a] >= spots[b] else b)
	if not p.get("places") is Dictionary: p.places = {}
	var row: Dictionary = p.places.get_or_add(most,{"apps":0,"goals":0,"assists":0,"sum":0.0})
	row.apps += 1
	row.goals += int(line.get("goals",0))
	row.assists += int(line.get("assists",0))
	row.sum += float(line.get("rating",6.5))
	if row.apps == 1 and most != p.position: c.Pathway.milestone(c,"First match as "+a_word(most))
	for role in spots:
		if role == p.position: continue
		var part: float = minutes*spots[role]/sum/90.0
		add(c,role,MATCH*part*clampf(1.0+(float(line.get("rating",6.5))-6.5)*.35,.5,1.7),true)

static func places(p: Dictionary, role: String) -> Dictionary:
	var all = p.get("places")
	return all.get(role,{}) if all is Dictionary else {}

# ---- a new main position ----

static func why_not(c, role: String) -> String:
	var p: Dictionary = c.squad()[9]
	if role == p.position: return "It is your main position"
	if know(p,role) < TOP: return "From %d %%"%int(TOP)
	if p.get("moved_role",0) == c.season: return "Once a season"
	return ""

## The overall after the change, so that nobody is surprised.
static func after_change(p: Dictionary, role: String) -> int: return clampi(roundi(suited(p,role)),40,99)

static func adopt(c, role: String) -> bool:
	if not active(c) or why_not(c,role) != "": return false
	var p: Dictionary = c.squad()[9]
	var old: String = p.position
	var delta := after_change(p,role)-int(p.rating)
	if not p.get("roles") is Dictionary: p.roles = {}
	p.roles[old] = 100.0
	p.roles.erase(role)
	# The target of this season was set for the old position.
	p.aim = {"season":c.season,"role":old}
	p.position = role
	p.moved_role = c.season
	p.rating = clampi(p.rating+delta,40,99)
	c.skill = clampf(c.skill+delta,40.0,99.0)
	p.potential = clampi(p.potential+delta,p.rating,99)
	p.erase("learning")
	p.erase("wish")
	c.Pathway.milestone(c,"New main position: "+words(role))
	c.Inbox.send(c,"role main","%s, from now on"%words(role).capitalize(),"Clubs, coaches and the national team now see you as %s. You can still play as %s."%[a_word(role),a_word(old)],"Position")
	if not preload("res://career/academy.gd").active(c):
		preload("res://career/newsroom.gd").file(c,"position_change","%s changes position and is %s now."%[p.name,a_word(role)],{"p":p.name,"who":p.id,"c":c.club,"t":words(role),"u":words(old),"n":places(p,role).get("apps",0),"d":""})
	c._save()
	return true

## The position that the target of the season was made for.
static func aim(c) -> String:
	var p: Dictionary = c.squad()[9]
	var old = p.get("aim")
	return old.role if old is Dictionary and old.get("season",0) == c.season else p.position

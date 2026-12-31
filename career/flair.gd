extends RefCounted
## Who can do what with a ball: stars for skill moves and for the weaker foot, one to five.
##
## Real players bring the published stars from data/flair.json. Everybody else gets what is
## usual for the position and the overall. The created player earns them: on the player lie
## `flair` = {stars, weak, xp, foot, slots, book}, so they go with every move.

const Moves := preload("res://world/moves.gd")
# Average stars at overalls 52, 59, 66, 73, 80 and 87, taken from the published table.
const USUAL := {"CB":[2.0,2.0,2.0,2.1,2.2,2.3],"LB":[2.05,2.2,2.45,2.8,3.1,3.3],"RB":[2.05,2.2,2.45,2.8,3.1,3.3],"DM":[2.0,2.1,2.35,2.65,3.0,3.1],"CM":[2.1,2.4,2.7,3.1,3.4,3.75],
	"AM":[2.4,3.0,3.2,3.5,3.8,4.2],"LW":[2.3,3.0,3.3,3.6,3.95,4.2],"RW":[2.3,3.0,3.3,3.6,3.95,4.2],"ST":[2.1,2.4,2.7,3.0,3.25,3.7]}
const FOOT := [2.8,2.9,3.05,3.2,3.4,3.6]
## Points from one star to the next, for the moves and for the weaker foot.
const NEEDS := [0,40,70,150,280]
const FOOT_NEEDS := [0,40,80,150,240]
const MOST := 26.0	# points that one match can bring
## Four favourites of a few players who are known for them. A choice for this game, no source.
const KNOWN := {"Cristiano Ronaldo":["stepover","stopgo","chop","double"],"Lionel Messi":["croqueta","nutmeg","cruyff","feint"],"Neymar":["elastico","roulette","mcgeady","rainbow"],
	"Kylian Mbappé":["stepover","stopgo","chop","elastico"],"Vinícius Júnior":["elastico","heels","chop","nutmeg"],"Lamine Yamal":["croqueta","stopgo","cruyff","nutmeg"],
	"Ousmane Dembélé":["double","stopgo","chop","reverse"],"Khvicha Kvaratskhelia":["elastico","roulette","chop","nutmeg"],"Jamal Musiala":["croqueta","roulette","drag","nutmeg"],
	"Rayan Cherki":["reverse","heels","cruyff","sombrero"],"Riyad Mahrez":["croqueta","stopgo","cruyff","feint"],"Eden Hazard":["croqueta","roulette","drag","nutmeg"]}

static var _table := {}

static func _published(uid: String) -> String:
	if _table.is_empty():
		var groups: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/flair.json")).players
		for code in groups: for id in groups[code].split(" "): _table[id] = code
	return _table.get(uid,"")

static func _luck(p: Dictionary, salt: String) -> float:
	return float(hash("%s%s%s"%[p.get("uid",p.get("id",0)),p.get("name",""),salt])%1000)/1000.0

static func _at(rows: Array, overall: float) -> float:
	var x := clampf((overall-52.0)/7.0,0,rows.size()-1)
	return lerpf(rows[int(x)],rows[mini(int(x)+1,rows.size()-1)],x-int(x))

static func _overall(p: Dictionary) -> float: return float(p.get("rating",p.get("skill",66)))

static func stars(p: Dictionary) -> int:
	if p.get("position","") == "GK": return 1
	if p.get("flair") is Dictionary: return clampi(int(p.flair.get("stars",2)),1,5)
	var code := _published(str(p.uid)) if p.has("uid") else ""
	if code != "": return int(code[0])
	return clampi(floori(_at(USUAL.get(p.get("position","CM"),USUAL.CM),_overall(p))+_luck(p,"moves")),2,5)

static func weak(p: Dictionary) -> int:
	if p.get("flair") is Dictionary: return clampi(int(p.flair.get("weak",3)),1,5)
	var code := _published(str(p.uid)) if p.has("uid") else ""
	if code != "": return int(code[1])
	return clampi(floori(_at(FOOT,_overall(p))+_luck(p,"foot")*1.4-.2),1,5)

static func trickster(p: Dictionary) -> bool: return p.has("uid") and _published(str(p.uid)).contains("T")

## Whether the numbers are published ones or an estimate.
static func sourced(p: Dictionary) -> bool: return p.has("uid") and _published(str(p.uid)) != ""

static func known(level: int) -> Array: return Moves.ORDER.filter(func(id): return Moves.about(id,"stars") <= level)

## The four favourites, for up, right, down and left.
static func loadout(p: Dictionary) -> Array:
	var level := stars(p)
	if p.get("flair") is Dictionary and p.flair.get("slots") is Array and p.flair.slots.size() == 4:
		return p.flair.slots.map(func(id): return id if Moves.LIST.has(id) and Moves.about(id,"stars") <= level else "")
	if KNOWN.has(p.get("name","")) and p.has("uid"): return KNOWN[p.name].map(func(id): return id if Moves.about(id,"stars") <= level else "stepover")
	var out := []
	for kinds in [["side"],["front"],["turn"],["through","over"]]:
		var fit: Array = known(level).filter(func(id): return Moves.about(id,"kind") in kinds and id not in out)
		if fit.is_empty(): fit = known(level).filter(func(id): return id not in out)
		# Mostly the best one, now and then the one before.
		out.append(fit[maxi(0,fit.size()-1-int(_luck(p,str(kinds)) > .6))] if fit.size() else "feint")
	return out

# ---- the created player ----

static func active(c) -> bool: return c.mode == "player" and not c.background and c.squad()[9].position != "GK"

static func mine(c) -> Dictionary:
	var p: Dictionary = c.squad()[9]
	if not p.get("flair") is Dictionary:
		var me := p.merged({"rating":c.skill},true)
		p.flair = {"stars":stars(me),"weak":weak(me),"xp":0.0,"foot":0.0,"slots":loadout(me),"book":{}}
	return p.flair

static func need(level: int, foot := false) -> int: return (FOOT_NEEDS if foot else NEEDS)[clampi(level,1,4)]

## More points. Returns the new number of stars when there is one more, otherwise 0.
static func learn(c, points: float, foot := false) -> int:
	if not active(c) or points <= 0: return 0
	var f := mine(c)
	var key := "foot" if foot else "xp"
	var level := "weak" if foot else "stars"
	if f[level] >= 5: return 0
	f[key] += points
	if f[key] < need(f[level],foot): return 0
	f[key] -= need(f[level],foot)
	f[level] = int(f[level])+1
	var words: String = ["","One star","Two stars","Three stars","Four stars","Five stars"][f[level]]
	if foot: c.Inbox.send(c,"flair","%s for your weaker foot"%words,"Passes and shots with it stray less than before.","Skills")
	else:
		var new := Moves.ORDER.filter(func(id): return Moves.about(id,"stars") == f[level]).map(func(id): return Moves.about(id,"name"))
		c.Inbox.send(c,"flair","%s for skill moves"%words,"New for you: %s. Put your favourites on the buttons."%", ".join(new),"Skills")
	c.Pathway.milestone(c,"%s for %s"%[words,"the weaker foot" if foot else "skill moves"])
	return f[level]

## Every match teaches a little, also one that was only worked out.
static func minutes(c, many: int) -> void:
	learn(c,4.0*many/90.0)
	learn(c,2.5*many/90.0,true)

## What the player did in a match that was played. `row` is the line in the statistics.
static func after(c, row: Dictionary) -> Dictionary:
	if not active(c): return {}
	var f := mine(c)
	for key in ["moves","fooled","floored","megs"]: f.book[key] = int(f.book.get(key,0))+int(row.get(key,0))
	var points := minf(MOST,row.get("moves",0)*.7+row.get("fooled",0)*3.0+row.get("floored",0)*2.0+row.get("megs",0)*4.0)
	var feet := minf(16.0,row.get("weaker",0)*1.2)
	return {"stars":learn(c,points),"weak":learn(c,feet,true),"points":points}

## Once in a career somebody says where all of this is.
static func round_over(c) -> void:
	if not active(c) or c.Contract.unattached(c) or c.week < 2: return
	var f := mine(c)
	if f.get("told",false): return
	f.told = true
	c.Inbox.send(c,"flair start","Four skill moves of your own","You have %d stars for skill moves. Choose four of them for the keys 1 to 4 or the right stick, and see how each one is done. The skill school on the training ground teaches the harder ones."%int(f.stars),"Skills")

## A visit to the skill school. The first of a round counts in full, two more a little.
static func practise(c, medal: int) -> float:
	if not active(c): return 0.0
	var f := mine(c)
	var stamp := str([c.season,c.week])
	if f.get("school","") != stamp: f.visits = 0
	f.school = stamp
	f.visits = int(f.visits)+1
	var points: float = [4.0,9.0,14.0,20.0][medal]*(1.0 if f.visits == 1 else .2 if f.visits < 4 else 0.0)
	learn(c,points)
	return points

static func assign(c, slot: int, id: String) -> bool:
	var f := mine(c)
	if Moves.about(id,"stars") > f.stars: return false
	var was: int = f.slots.find(id)
	# It cannot be in two places, so they change.
	if was >= 0: f.slots[was] = f.slots[slot]
	f.slots[slot] = id
	return true

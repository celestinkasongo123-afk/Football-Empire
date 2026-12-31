extends RefCounted
## Abilities of the player. Matches bring experience, experience brings points, and
## points buy one of three levels. On the pitch `match.gd::perk()` asks for them.
## `skills` and `xp` lie on the player, so they go with every move.

# Name, icon, what it does, and the positions it suits best.
const LIST := {
	"finisher":["Cold finisher","target","Shots from inside the box spread up to 25% less",["ST","LW","RW","AM"]],
	"long":["Long range","speed","Shots from more than 20 metres are harder and up to 20% more exact",["CM","AM","DM","ST"]],
	"header":["Head for goal","ball","Reaches higher balls and heads them more exactly",["ST","CB"]],
	"dead":["Dead ball","whistle","Free kicks, corners and penalties spread up to 30% less",["AM","CM","LW","RW"]],
	"vision":["Vision","globe","Passes spread up to 25% less",["CM","AM","DM"]],
	"cross":["Winger's foot","swap","Crosses and passes from the wing spread up to 30% less",["LW","RW","LB","RB"]],
	"glue":["Ball on a string","forward","Harder to take the ball off, and faster with it",["LW","RW","AM","ST"]],
	"trick":["Box of tricks","star","Skill moves beat opponents more often",["LW","RW","AM"]],
	"rocket":["First metres","clock","Higher top speed",["LW","RW","ST","LB","RB"]],
	"engine":["Two lungs","heart","Sprints cost up to a quarter less",["CM","DM","LB","RB"]],
	"thief":["Clean tackle","shield","Wins more tackles and fouls less",["CB","DM","LB","RB"]],
	"reader":["Reads the game","search","Reaches passes of the other team earlier",["CB","DM","CM"]],
	"cool":["Two good feet","shirt","The weaker foot costs up to 80% less",["ST","AM","CM","LW","RW"]],
	"clutch":["Late hero","medal","From minute 75, when not ahead, everything is up to 20% more exact",["ST","AM"]],
	"leader":["Leader","people","The whole team tires up to 9% less",["CB","DM","CM"]],
	"cat":["Cat","star","Dives reach up to 20 cm further",["GK"]],
	"nerves":["Quick nerves","clock","Time goes slower when a shot comes in, and the ring settles sooner",["GK"]],
	"mitts":["Safe hands","shield","Holds hard shots and crosses that others drop",["GK"]],
	"air":["Lord of the air","ball","Reaches crosses earlier and wins them in a crowd",["GK"]],
	"brave":["Brave","heart","Down at somebody's feet faster, and with fewer fouls",["GK"]],
	"mind":["Mind reader","search","Sees more often where a penalty goes",["GK"]],
	"boss":["Voice from the back","people","The back four stands closer to its opponents",["GK"]]}
const LEVELS := ["–","Bronze","Silver","Gold"]
const FROM := [0,0,68,78]	# overall for each level

static func active(c) -> bool: return c.mode == "player" and not c.background

static func of(c) -> Dictionary:
	var p: Dictionary = c.squad()[9]
	if not p.get("skills") is Dictionary or not p.get("xp") is Dictionary:
		p.skills = {}
		p.xp = {"have":0.0,"earned":0,"free":0}
		var row: Dictionary = c.legacy.get("lifetime",{}).get(p.id,{})
		if p.has("uid"):
			# Real players bring what they are known for.
			var points: int = clampi(roundi((c.skill-64)/2.2),0,14)
			for id in suited(p):
				for level in 3:
					if points > p.skills.get(id,0) and c.skill >= FROM[level+1] and p.skills.get(id,0) == level:
						points -= level+1
						p.skills[id] = level+1
		else: p.xp.free = clampi(roundi((c.skill-58)/4.0),1,8)+mini(12,(row.get("goals",0)+row.get("assists",0))/15)
	return p.skills

## Abilities in the order that makes sense for a position.
static func suited(p: Dictionary) -> Array:
	# Hands for those who may use them, and what helps everybody.
	if p.position == "GK":
		var first := {"cat":p.finishing,"nerves":p.defending,"mitts":p.control,"air":p.control-2,"brave":p.pace+6,"mind":p.stamina,"boss":p.stamina-3}
		var own: Array = first.keys()
		own.sort_custom(func(a,b): return first[a] > first[b])
		return own+["vision","leader","rocket"]
	var ids: Array = LIST.keys().filter(func(id): return LIST[id][3] != ["GK"])
	var strong := {"finisher":p.finishing,"long":p.finishing-3,"header":p.get("height_cm",180)-108,"dead":(p.finishing+p.passing)/2-4,"vision":p.passing,"cross":p.passing-1,"glue":p.control,"trick":p.control-2,"rocket":p.pace,"engine":p.stamina,"thief":p.defending,"reader":p.defending-1,"cool":60,"clutch":64,"leader":55+p.age/2}
	# The second position counts as well, a little less.
	var also: Array = preload("res://career/roles.gd").list(p).slice(1) if p.get("id",0) == 10 else []
	for id in ids: strong[id] += 12 if p.position in LIST[id][3] else 6 if also.any(func(r): return r in LIST[id][3]) else 0
	ids.sort_custom(func(a,b): return strong[a] > strong[b])
	return ids

static func points(c) -> int:
	of(c)
	return c.squad()[9].xp.free

## Experience for the next point.
static func need(earned: int) -> float: return 90.0+12.0*earned

static func level(c, id: String) -> int: return of(c).get(id,0) if active(c) else 0
static func total(c) -> int: return of(c).values().reduce(func(sum,n): return sum+n,0) if active(c) else 0

## Why the next level cannot be bought, or nothing.
static func why(c, id: String) -> String:
	var now := level(c,id)
	if now >= 3: return "Complete"
	if c.skill < FROM[now+1]: return "From overall %d"%FROM[now+1]
	if points(c) < now+1: return "%d point%s"%[now+1,"" if now == 0 else "s"]
	return ""

static func buy(c, id: String) -> bool:
	if not active(c) or not LIST.has(id) or why(c,id) != "": return false
	var p: Dictionary = c.squad()[9]
	p.skills[id] = p.skills.get(id,0)+1
	p.xp.free -= p.skills[id]
	c.Pathway.milestone(c,"%s %s"%[LEVELS[p.skills[id]],LIST[id][0].to_lower()])
	c._save()
	return true

static func gain(c, amount: float) -> void:
	if not active(c): return
	of(c)
	var xp: Dictionary = c.squad()[9].xp
	xp.have += amount
	while xp.have >= need(xp.earned):
		xp.have -= need(xp.earned)
		xp.earned += 1
		xp.free += 1
		c.Inbox.send(c,"ability","A new ability point","Matches make you better. Choose what for.","Story")

## Every match teaches something, good ones more.
static func learn(c, line: Dictionary) -> void:
	var minutes: int = line.get("minutes",90)
	if minutes <= 0: return
	c.Roles.played(c,line)
	c.Flair.minutes(c,minutes)
	gain(c,minutes/90.0*12+minf(4,line.get("goals",0))*20+minf(4,line.get("assists",0))*15+(c.Keeper.deeds(line) if c.Keeper.mine(c) else 0.0)+maxf(0,line.get("rating",6.5)-6.5)*14)

## For the match engine: every level as a third.
static func perks(c) -> Dictionary:
	var out := {}
	if not active(c): return out
	for id in of(c): out[id] = of(c)[id]/3.0
	# What the week has prepared helps in the next match.
	var ready: Dictionary = c.Week.boost(c)
	for id in ready: out[id] = minf(1.25,out.get(id,0.0)+ready[id])
	return out

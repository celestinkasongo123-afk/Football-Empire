extends RefCounted
## What can be trained on the training ground: names, medals, the best marks of the
## created player and how the rest of the squad does. The drills themselves are in
## game/drills.
##
## On the player: `marks` holds best, season best, medal and visits for each drill.

const Tour = preload("res://career/tournaments.gd")
const GAMES := {"finishing":preload("res://game/drills/finishing.gd"),"passing":preload("res://game/drills/passing.gd"),"control":preload("res://game/drills/control.gd"),
	"pace":preload("res://game/drills/pace.gd"),"defending":preload("res://game/drills/defending.gd"),"stamina":preload("res://game/drills/stamina.gd"),"attack":preload("res://game/drills/attack.gd"),"shape":preload("res://game/drills/shape.gd"),"flair":preload("res://game/drills/flair.gd"),"stops":preload("res://game/drills/stops.gd"),"claims":preload("res://game/drills/claims.gd"),"duels":preload("res://game/drills/duels.gd"),"spot":preload("res://game/drills/spot.gd"),"throws":preload("res://game/drills/throws.gd"),"heading":preload("res://game/drills/heading.gd")}
# Title, icon, what it is about, the attribute behind it, marks for bronze, silver and
# gold, unit, and what to do in three lines. A lower mark is better when it is a time.
const LIST := {
	"finishing":["FINISHING","target","Eight balls, one lit corner","finishing",[60,92,118],"points",
		["A goal is 10 points, a shot on target 3.","Hit the lit side of the goal for 5 more.","Shoot with the first touch for another 5."]],
	"passing":["THE LIT MAN","ball","Find him before they find you","passing",[21,36,52],"points",
		["Pass to the team mate in the light: 5 points.","Play it on within a second: 2 more.","Every fifth in a row brings 5 extra. A lost ball costs 3."]],
	"control":["SLALOM","forward","Through the gates, then into the goal","control",[28.0,23.0,20.0],"seconds",
		["Take the ball through every gate, the lit one is next.","A cone that falls costs a second.","The clock stops when the ball is in the net."]],
	"pace":["LIGHTS","speed","Forty seconds, six lamps","pace",[9,12,14],"lights",
		["Run to the lamp that is lit.","As soon as you touch it, another one lights up.","Sprint, but keep something for the end."]],
	"defending":["ONE AGAINST ONE","shield","Six attacks on your goal","defending",[25,42,60],"points",
		["Win the ball: 10 points, 5 more outside the box.","A shot that is not a goal still brings 3.","A foul costs 5. Two against two at the end."]],
	"stamina":["THE BEEP","chart","How long can you keep up?","stamina",[7,10,14],"runs",
		["Reach the lit line before the whistle.","There is less time with every run.","Twice too late and it is over. Save your sprints."]],
	"attack":["FOUR AGAINST THREE","people","Six attacks with your team mates","passing",[28,50,72],"points",
		["A goal is 10 points, whoever scores it.","Your own goal or assist brings 5 more.","Fifteen seconds for every attack."]],
	"shape":["SHADOW PLAY","tactics","Ten scenes, one right place","passing",[45,68,92],"points",
		["The ball moves, and the team moves with it.","Run to where your position belongs: 7 points.","Be there before the ring shows it: 12 points."]],
	"heading":["HEADERS","person","Eight crosses, up you go","finishing",[30,50,70],"points",
		["Get to where the ball comes down.","Hold shoot and aim while it is in the air.","In the air 10 points, along the grass 3, lit side 5 more."]],
	"free":["FREE KICKS","whistle","Bend it over the wall","finishing",[1,2,4],"goals",
		["Eight free kicks around the box.","Aim, hold for power, bend it.","Only goals count."]],
	"penalty":["PENALTIES","ball","You against the goalkeeper","finishing",[4,6,7],"goals",
		["Eight penalties.","Aim, and hold for power.","Too much power goes over the bar."]],
	"corner":["CORNERS","tactics","Find a head in the box","passing",[1,3,5],"chances",
		["Eight corners from both sides.","Choose where the ball comes down.","Every header or shot counts."]],
	"crossing":["CROSSING","tactics","Eight deliveries from the wing","passing",[4,6,8],"crosses",
		["Eight balls from the wing.","Cross when your striker makes the run.","Every ball that arrives counts."]],
	"flair":["SKILL SCHOOL","star","Eight calls, one defender","control",[42,64,84],"points",
		["A move is called: run at him and play it.","From the right distance 6 points, past him another 6.","Moves of the next star are taught here first."]],
	"stops":["SHOT STOPPING","shield","Ten shots, ten places","defending",[40,62,84],"points",
		["Stay on the line between ball and goal.","Hold a direction and dive when the ring appears.","A held ball is 12 points, one pushed away 8."]],
	"claims":["HIGH BALLS","ball","Eight crosses, one pair of gloves","control",[30,50,68],"points",
		["Read where the cross comes down and go early.","Claim it for 10 points, or punch it away for 7.","In a crowd the fist is safer."]],
	"duels":["ONE ON ONE","person","Six strikers, nobody else","finishing",[28,46,62],"points",
		["Run out and make the goal small.","Go down at the feet for 12 points, a save brings 10.","Forced wide still counts 6. A penalty costs 4."]],
	"spot":["ELEVEN METRES","target","Eight penalties against you","stamina",[1,2,4],"saves",
		["Watch where the taker looks.","Take a step along the line if you like.","Pick a side and dive as the ball is struck."]],
	"throws":["THE FIRST PASS","people","Eight balls to the lit man","passing",[50,80,105],"points",
		["Roll it, throw it or kick it to whoever is in the light.","Aim, and hold the button for somebody far away.","10 points, 5 more within two seconds."]]}
## The ones between the posts, and what a goalkeeper trains altogether.
const HANDS := ["stops","claims","duels","spot","throws"]
const ORDER_HANDS := ["stops","claims","duels","spot","throws","pace","stamina"]
const ORDER := ["finishing","passing","control","pace","defending","stamina","attack","shape","heading","free","penalty","corner","crossing","flair"]
const MEDALS := ["No medal","Bronze","Silver","Gold"]
const TONES := [Color("8fa0b8"),Color("d08a52"),Color("cfd8e4"),Color("ffd23c")]
const GOES := 3	# tries for one session of a week

static func quick(kind: String) -> bool: return LIST[kind][5] == "seconds"	# less is better
static func better(kind: String, a: float, b: float) -> bool: return a < b if quick(kind) else a > b

static func medal(kind: String, mark: float) -> int:
	var out := 0
	for need in LIST[kind][4]: if mark == need or better(kind,mark,need): out += 1
	return out

static func words(kind: String, mark: float, unit := true) -> String:
	if quick(kind): return "%.1f"%mark+(" s" if unit else "")
	return str(roundi(mark))+(" "+LIST[kind][5] if unit else "")

## What the next medal asks for, or nothing after gold.
static func next(kind: String, mark: float) -> String:
	var now := medal(kind,mark)
	return "" if now == 3 else "%s at %s"%[MEDALS[now+1],words(kind,LIST[kind][4][now])]

# ---- the created player ----

static func of(c) -> Dictionary:
	var p: Dictionary = c.squad()[9]
	if not p.get("marks") is Dictionary: p.marks = {}
	return p.marks

static func best(c, kind: String) -> Dictionary:
	var m = c.squad()[9].get("marks")
	return m.get(kind,{}) if m is Dictionary else {}

static func order(c) -> Array: return ORDER_HANDS if preload("res://career/keeper.gd").mine(c) else ORDER

static func golds(c) -> int: return order(c).filter(func(k): return best(c,k).get("medal",0) == 3).size()

## Notes a finished drill. Better medals bring experience, once each.
static func record(c, kind: String, mark: float) -> Dictionary:
	var all := of(c)
	var row: Dictionary = all.get(kind,{"visits":0,"medal":0})
	var out := {"medal":medal(kind,mark),"best":not row.has("best") or better(kind,mark,row.best),"xp":0,"before":row.get("best",null)}
	row.visits += 1
	if out.best: row.best = mark
	if row.get("season",-1) != c.season or better(kind,mark,row.top):
		row.season = c.season
		row.top = mark
	if out.medal > row.medal:
		for k in range(row.medal+1,out.medal+1): out.xp += [0,4,8,16][k]
		row.medal = out.medal
		out.fresh = true
	all[kind] = row
	if out.xp and preload("res://career/story.gd").active(c): preload("res://career/story.gd").apply(c,{"xp":out.xp})
	if golds(c) == order(c).size() and not all.has("full"):
		all.full = c.season
		out.full = true
		c.Pathway.milestone(c,"Gold in every drill")
		c.Inbox.send(c,"drills","Gold in every drill","The groundsman has put your name on the shed. Nobody at the club can remember that somebody did this.","Story")
	c._save()
	return out

## The season's list of the squad in a drill, best first. Marks of the others follow
## from their attributes and change with the season; only yours are played.
static func table(c, kind: String) -> Array:
	var need: Array = LIST[kind][4]
	var id: String = LIST[kind][3]
	var out := []
	var list: Array = preload("res://career/academy.gd").side(c,c.club_id) if preload("res://career/academy.gd").active(c) else c.squad()
	var hands: bool = kind in HANDS
	# Goalkeepers measure themselves with the goalkeepers of the league.
	if hands: list = c.rosters.map(func(team): return team[0] if team[0].position == "GK" else team[11])
	for i in list.size():
		var p: Dictionary = list[i]
		if i == 9 and not hands or p.id == 10 or (p.position == "GK") != hands: continue
		var rng := Tour._dice(c,["marks",c.season,kind,p.name])
		# An attribute of 60 is close to bronze, one of 90 beyond gold.
		var level := (float(preload("res://career/keeper.gd").shown(p,id) if hands else p.get(id,p.rating))-64)/9.5+rng.randf_range(-.75,.75)
		var step := clampf(level,-1.2,3.4)
		var low: float = need[0]-(need[1]-need[0])
		var steps := [low,need[0],need[1],need[2],need[2]+(need[2]-need[1])*.8]
		var at := clampf(step+1,0,3.999)
		var mark: float = lerpf(steps[int(at)],steps[int(at)+1],at-int(at))
		if kind in ["free","penalty","corner","crossing","spot"]: mark = clampf(mark,0,8)
		out.append({"name":p.name,"id":p.id,"mark":maxf(0,snappedf(mark,.1) if quick(kind) else roundf(mark)),"player":p})
	var mine := best(c,kind)
	if mine.get("season",-1) == c.season: out.append({"name":c.squad()[9].name,"id":10,"mark":mine.top,"player":c.squad()[9],"you":true})
	out.sort_custom(func(a,b): return a.mark < b.mark if quick(kind) and a.mark != b.mark else a.mark > b.mark if a.mark != b.mark else a.has("you"))
	return out

static func place(c, kind: String) -> int:
	var rows := table(c,kind)
	for i in rows.size(): if rows[i].has("you"): return i+1
	return 0

# ---- sessions of a week ----

## What the coach has planned for a morning with the team.
static func coach(c, before: int) -> String:
	var spot: String = c.squad()[9].position
	var list: Array = HANDS if spot == "GK" else ["defending","attack","passing","stamina","pace"] if spot in ["LB","RB","DM"] else ["defending","heading","attack","passing","stamina"] if spot == "CB" else ["attack","finishing","heading","passing","control","stamina","pace"]+(["flair"] if spot in ["LW","RW","AM","ST"] else [])
	var rng := Tour._dice(c,["coach",c.season,c.week])
	return list[(rng.randi()%list.size()+before)%list.size()]

## People for the pitch: eleven of the team and eleven in bibs, both from one squad.
static func people(list: Array, crew: Array) -> Array:
	var out := list.slice(0,11).duplicate(true)
	var pool := list.slice(11).duplicate()
	for i in 11: if i not in crew: pool.append(list[i])
	var likes := {0:["GK"],1:["LB","RB","CB"],2:["CB","LB","RB","DM"],3:["CB","RB","LB","DM"],4:["RB","LB","CB"],5:["DM","CM","CB"],6:["CM","DM","AM"],7:["CM","AM","DM"],8:["LW","AM","RW","ST"],9:["ST","LW","RW","AM"],10:["RW","AM","LW","ST"]}
	for slot in 11:
		var pick := -1
		if slot+11 in crew:
			for spot in likes[slot]:
				if pick < 0: pick = pool.find_custom(func(p): return p.position == spot)
			if pick < 0: pick = pool.find_custom(func(p): return (p.position == "GK") == (slot == 0))
		if pick < 0: out.append(list[slot].duplicate(true))
		else: out.append(pool.pop_at(pick).duplicate(true))
	return out

## The colour of the bibs: far from the shirt of the team, never white or black.
static func bib(kit: Dictionary) -> Dictionary:
	var tone := Color("ff7a1f")
	var far := -1.0
	for hex in ["ff7a1f","d8f02a","ff4fa0","22c7e8"]:
		var gap: float = preload("res://game/kits.gd").distance(kit.shirt,Color(hex))
		if gap > far+.12:
			far = gap
			tone = Color(hex)
	return {"shirt":tone,"trim":tone.darkened(.3),"shorts":kit.shorts,"socks":kit.socks,"pattern":"clean","club":kit.get("club",0)}

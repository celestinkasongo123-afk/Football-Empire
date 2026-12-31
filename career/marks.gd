extends RefCounted
## What a match rating is made of. One place for played matches, reports, simulated matches
## and growth. Every position has work of its own: a striker is judged by goals, a playmaker
## by chances and passes that open the game, a full-back by crosses and duels, a centre-back
## by duels and by what the team concedes. Six is an ordinary match.

# goal, assist, chance created, dribble, stop, how much creating counts altogether, where a match begins
const ROLES := {
	"ST":[1.06,.72,.14,.10,.09,.90,5.95],"LW":[1.10,.80,.15,.13,.10,.95,5.90],"RW":[1.10,.80,.15,.13,.10,.95,5.90],
	"AM":[1.12,.86,.18,.11,.11,1.18,5.85],"CM":[1.18,.86,.18,.10,.13,1.08,5.85],"DM":[1.22,.86,.17,.09,.16,1.0,5.90],
	"LB":[1.24,.88,.17,.10,.15,1.05,6.05],"RB":[1.24,.88,.17,.10,.15,1.05,6.05],"CB":[1.28,.90,.16,.08,.18,.95,6.10],"GK":[1.30,.90,.16,.05,.0,.90,6.0]}
# What a clean sheet is worth, and what every goal against costs.
const BACK := {"CB":[.50,.17],"LB":[.42,.14],"RB":[.42,.14],"DM":[.22,.07]}
# Counters a match keeps besides the old ones.
const FRESH := {"crosses":0,"crosses_ok":0,"longs":0,"longs_ok":0,"throughs":0,"throughs_ok":0,"progress":0,"box":0,"openers":0,"blocks":0}
const LONG := 27.0	# metres

static func place(slot: int) -> String: return ["GK","LB","CB","CB","RB","DM","AM","CM","LW","ST","RW"][clampi(slot,0,10)]

## [name, how often, points] for everything that counted, the largest first.
static func parts(row: Dictionary, position: String, against := 0, minute := 90.0) -> Array:
	var r: Array = ROLES.get(position,ROLES.CM)
	var n := func(key: String) -> float: return float(row.get(key,0))
	var made: Array = []
	var add := func(name: String, count, value: float): if absf(value) >= .005: made.append([name,count,value])
	add.call("Goals",int(n.call("goals")),n.call("goals")*r[0])
	add.call("Assists",int(n.call("assists")),n.call("assists")*r[1])
	add.call("Shots on target",int(n.call("on_target")),n.call("on_target")*.06)
	# Creating: added up first, and the tenth good pass is worth less than the first.
	var service := [
		["Chances created",n.call("chances"),n.call("chances")*r[2]+n.call("xa")*.50],
		["Passes before the assist",n.call("openers"),n.call("openers")*.15],
		["Through balls",n.call("throughs_ok"),n.call("throughs_ok")*.10],
		["Crosses",n.call("crosses_ok"),n.call("crosses_ok")*.12],
		["Long passes",n.call("longs_ok"),n.call("longs_ok")*.09],
		["Passes into the box",n.call("box"),n.call("box")*.05],
		["Passes forward",n.call("progress"),n.call("progress")*.042],
		["Passes completed",n.call("completed"),minf(.62,n.call("completed")*.026)]]
	var raw := 0.0
	for s in service: raw += s[2]
	var kept: float = 2.5*(1.0-exp(-raw*float(r[5])/2.5))/maxf(.001,raw) if raw > 0 else 0.0
	for s in service: add.call(s[0],int(s[1]),s[2]*kept)
	add.call("Dribbles",int(n.call("dribbles")),minf(.70,n.call("dribbles")*r[3]))
	add.call("Opponents fooled",int(n.call("fooled")),minf(.35,n.call("fooled")*.05+n.call("megs")*.05))
	var stops: float = n.call("tackles")+n.call("interceptions")+n.call("blocks")
	add.call("Tackles and interceptions",int(stops),minf(1.5 if BACK.has(position) else 1.0,(n.call("tackles")*1.1+n.call("interceptions")*.85+n.call("blocks")*1.1)*r[4]))
	add.call("Headers won",int(n.call("aerials")),minf(.45,n.call("aerials")*(.09 if position in ["CB","ST"] else .06)))
	if BACK.has(position):
		if against == 0: add.call("Clean sheet",1,BACK[position][0]*clampf((minute-30.0)/60.0,0,1))
		else: add.call("Goals conceded",against,-minf(1.1,against*BACK[position][1]))
	# Whoever tries the difficult pass is allowed to miss sometimes.
	var missed: float = maxf(0,n.call("passes")-n.call("completed"))
	var daring: float = minf(missed,n.call("crosses")-n.call("crosses_ok")+n.call("longs")-n.call("longs_ok")+n.call("throughs")-n.call("throughs_ok"))
	add.call("Passes gone astray",int(missed),-(missed-daring)*.045-daring*.015)
	add.call("Balls lost",int(n.call("losses")),-n.call("losses")*.055)
	add.call("Chances missed",int(n.call("shots")-n.call("on_target")),-maxf(0,n.call("xg")-n.call("goals"))*.35)
	add.call("Own goals",int(n.call("own_goals")),-n.call("own_goals"))
	add.call("Fouls and cards",int(n.call("fouls")),-n.call("fouls")*.1-n.call("yellows")*.2-n.call("reds")*.7)
	made.sort_custom(func(a,b): return absf(a[2]) > absf(b[2]))
	return made

static func rating(row: Dictionary, position: String, against := 0, minute := 90.0) -> float:
	return clampf(ROLES.get(position,ROLES.CM)[6]+parts(row,position,against,minute).reduce(func(sum,p): return sum+p[2],0.0),1.0,10.0)

## A pass has arrived. Where from and where to decides what it was worth.
static func delivered(row: Dictionary, pass_: Dictionary, to: Vector3, ahead: Vector3) -> void:
	if pass_.is_empty() or pass_.get("thrown",false): return
	var from: Vector3 = pass_.at
	var gain := (to-from).dot(ahead)
	if pass_.cross: row.crosses_ok += 1
	elif pass_.far >= LONG: row.longs_ok += 1
	if pass_.through: row.throughs_ok += 1
	if gain >= 9.0 and to.dot(ahead) > -12.0: row.progress += 1
	if to.dot(ahead) > 36.0 and absf(to.z) < 20.2 and not (from.dot(ahead) > 36.0 and absf(from.z) < 20.2) and not pass_.cross: row.box += 1

# ---- matches nobody has played ----

## What a player does besides goals and assists in a simulated match, always the same for the
## same match. The better somebody is for the level around them, the more of it.
static func guess(seed_value: int, position: String, rating_: int, level: float, minutes: int) -> Dictionary:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([seed_value,position,"marks"])
	var share := minutes/90.0
	var edge := clampf(1.0+(rating_-level)*.045,.45,1.8)*share
	var some := func(mean: float) -> int:
		# Poisson, for small numbers.
		var limit := exp(-maxf(0,mean))
		var k := 0
		var p := dice.randf()
		while p > limit and k < 12:
			k += 1
			p *= dice.randf()
		return k
	var plan: Array = {"ST":[.7,.1,.2,.2,1.0,.6,9],"LW":[1.0,.8,.3,.3,1.5,.8,12],"RW":[1.0,.8,.3,.3,1.5,.8,12],"AM":[1.5,.4,.6,.7,1.0,.9,15],
		"CM":[1.1,.3,1.0,.5,.6,1.8,18],"DM":[.6,.1,1.2,.3,.4,2.8,18],"LB":[.7,.9,.6,.2,.5,2.3,15],"RB":[.7,.9,.6,.2,.5,2.3,15],"CB":[.2,.0,1.1,.1,.1,3.2,17],"GK":[.0,.0,.9,.0,.0,.0,12]}.get(position,[.8,.3,.6,.3,.6,1.4,15])
	var line := FRESH.duplicate()
	line.chances = some.call(plan[0]*edge)
	line.xa = line.chances*.11
	line.crosses_ok = some.call(plan[1]*edge)
	line.crosses = line.crosses_ok+some.call(plan[1]*1.6*share)
	line.longs_ok = some.call(plan[2]*edge)
	line.longs = line.longs_ok+some.call(plan[2]*.6*share)
	line.throughs_ok = some.call(plan[3]*edge)
	line.throughs = line.throughs_ok+some.call(plan[3]*share)
	line.dribbles = some.call(plan[4]*edge)
	var stops: int = some.call(plan[5]*edge)
	line.tackles = stops-stops/2
	line.interceptions = stops/2
	line.completed = maxi(0,roundi((plan[6]+dice.randf_range(-4,4))*share))
	line.passes = line.completed+dice.randi_range(1,5)
	line.progress = some.call(plan[6]*.13*edge)
	line.box = some.call(plan[0]*.9*edge)
	line.losses = some.call(1.6*share)
	return line

## The rating of a simulated match of the created player.
static func simulated(seed_value: int, position: String, skill: int, level: float, minutes: int, goals: int, assists: int, scored: int, conceded: int) -> Dictionary:
	var line := guess(seed_value,position,skill,level,minutes)
	line.goals = goals
	line.assists = assists
	line.chances = maxi(line.chances,assists)
	line.on_target = goals
	line.shots = goals
	line.xg = goals*.4
	line.minutes = minutes
	line.rating = clampf(rating(line,position,conceded,minutes)+signi(scored-conceded)*.25,1.0,10.0)
	return line

## The same for the league match of this round.
static func of_day(c, day: Dictionary, goals: int, assists: int, scored: int, conceded: int) -> Dictionary:
	var roster: Array = c.squad()
	var level := 0.0
	for i in 11: if i != 9: level += roster[i].rating/10.0
	return simulated(c.season*100000+c.week*100+c.club_id,day.position,roster[9].rating,level,day.minutes,goals,assists,scored,conceded)

# ---- the season ----

const KEPT := ["chances","crosses_ok","longs_ok","throughs_ok","progress","box","openers","dribbles","passes","completed"]

## Adds a match to what the created player has done this season: more than goals and assists.
static func book(c, row: Dictionary) -> void:
	if c.mode != "player" or row.is_empty(): return
	var p: Dictionary = c.squad()[9]
	if not p.get("work") is Dictionary or p.work.get("season",-1) != c.season: p.work = {"season":c.season,"apps":0,"stops":0}
	p.work.apps += 1
	p.work.stops += int(row.get("tackles",0))+int(row.get("interceptions",0))+int(row.get("blocks",0))
	for key in KEPT: p.work[key] = int(p.work.get(key,0))+int(row.get(key,0))

static func work(c) -> Dictionary:
	var p: Dictionary = c.squad()[9]
	return p.work if p.get("work") is Dictionary and p.work.get("season",-1) == c.season else {}

## Other ways to the season target for those who do not play up front: [what, so far, needed].
static func aims(c) -> Array:
	var w := work(c)
	var part: float = c.rounds()/38.0
	var out := []
	for row in {"AM":[["chances","chances created",46]],"LW":[["chances","chances created",42]],"RW":[["chances","chances created",42]],"CM":[["chances","chances created",38],["stops","tackles and interceptions",80]],
		"DM":[["stops","tackles and interceptions",95]],"LB":[["stops","tackles and interceptions",82],["chances","chances created",28]],"RB":[["stops","tackles and interceptions",82],["chances","chances created",28]],
		"CB":[["stops","tackles and interceptions",100]]}.get(c.Roles.aim(c),[]): out.append([row[1],int(w.get(row[0],0)),maxi(1,roundi(row[2]*part))])
	return out

## What there is to learn from work without a goal or an assist, on top of the lesson of
## the match. Half a goal for a very good match, whatever the position.
static func craft(row: Dictionary, position: String) -> float:
	var sum := 0.0
	for p in parts(row,position):
		if p[0] in ["Chances created","Passes before the assist","Through balls","Crosses","Long passes","Passes into the box","Passes forward","Tackles and interceptions","Clean sheet","Headers won"]: sum += maxf(0,p[2])
	return .15*(1.0-exp(-maxf(0,sum-.35)/1.1))

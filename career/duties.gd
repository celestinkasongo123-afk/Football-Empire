extends RefCounted
## Who takes penalties, free kicks and corners. A manager names the takers. In
## Player Career the best man for the job has it, until your manager trusts you.

const JOBS := ["penalty","free","corner"]
const NAMES := {"penalty":"Penalties","free":"Free kicks","corner":"Corners"}
const TRUST := 45	# the least a manager asks for
const NUMBERS := [1,5,10,25,50,75,100]

## How good somebody is at a job, from the same attributes as on the pitch.
static func skill(p: Dictionary, job: String) -> float:
	var of := func(key: String) -> float: return float(p.get(key,p.get("rating",60)))
	match job:
		"penalty": return of.call("finishing")*.75+of.call("control")*.25
		"free": return of.call("finishing")*.5+of.call("passing")*.3+of.call("control")*.2
	return of.call("passing")*.75+of.call("control")*.25

static func _eleven(c) -> Array: return c.Medical.arranged(c,c.club_id).slice(1,11)

## The best of a side for a job, without the created player if they may not.
static func best(side: Array, job: String, without := -1) -> Dictionary:
	var out := {}
	var top := -INF
	for p in side:
		if p.id == without or p.position == "GK": continue
		var value := skill(p,job)
		if value > top:
			top = value
			out = p
	return out

static func _star(c) -> Dictionary: return c.squad()[9]

static func mine(c, job: String) -> bool:
	if c.mode != "player" or c.Keeper.mine(c): return false	# they wait at the other end
	var p := _star(c)
	var given: Dictionary = p.get("duties",{})
	if given.get(job,{}).get("club",-1) == c.kit_id(c.club_id): return given[job].on
	# Without a word from the manager the best foot takes it.
	return c.trust >= TRUST and best(_eleven(c),job).get("id",-1) == p.id

## Ids of the takers for the next match, for the match itself.
static func order(c) -> Dictionary:
	var out := {}
	var side := _eleven(c)
	for job in JOBS:
		var who := {}
		if c.mode == "player":
			var p := _star(c)
			who = p if mine(c,job) else best(side,job,p.id)
		else:
			var named: int = c.legacy.get("takers",{}).get(job,-1)
			for p in side: if p.id == named: who = p
			if who.is_empty(): who = best(side,job)
		if not who.is_empty(): out[job] = who.id
	return out

static func pick(c, job: String, id: int) -> void:
	c.Legacy.ready(c).get_or_add("takers",{})[job] = id
	c._save()

static func spoken(c) -> bool: return _star(c).get("talk_round","") == str([c.season,c.week])

## Trust the manager wants to see before handing over a job.
static func price(c, job: String) -> int:
	var p := _star(c)
	var rival := best(_eleven(c),job,p.id)
	if rival.is_empty(): return TRUST
	return clampi(roundi(TRUST+maxf(0,skill(rival,job)-skill(p,job))*4),TRUST,100)

## Ask for a job. One talk with the manager each round, as for minutes.
static func ask(c, job: String) -> bool:
	var p := _star(c)
	if c.mode != "player" or spoken(c) or c.Contract.unattached(c): return false
	p.talk_round = str([c.season,c.week])
	var rival := best(_eleven(c),job,p.id)
	var gap := skill(rival,job)-skill(p,job) if not rival.is_empty() else 0.0
	var yes: bool = c.trust >= price(c,job) and gap <= 12
	if yes:
		p.get_or_add("duties",{})[job] = {"club":c.kit_id(c.club_id),"on":true}
		p.feedback = "%s are yours from now on"%NAMES[job]
	elif gap > 12: p.feedback = "%s is well ahead of you there. Work on it first"%rival.name
	else: p.feedback = "Not yet. I want to see %d trust before you take over from %s"%[price(c,job),rival.name]
	c._save()
	return yes

## After a played match: count the goals, and take the penalties away after two
## misses in a row.
static func settle(c, stats: Array) -> void:
	if c.mode != "player" or stats.size() != 22: return
	var p := _star(c)
	var row: Dictionary = stats[9]
	for key in ["free_goals","pens","pen_goals"]:
		if row.get(key,0) > 0: p[key] = int(p.get(key,0))+int(row[key])
	if row.get("free_goals",0) > 0 and p.free_goals in NUMBERS:
		c.Pathway.milestone(c,"First goal from a free kick" if p.free_goals == 1 else "%d goals from free kicks"%p.free_goals)
	if row.get("pens",0) == 0: return
	if row.get("pen_goals",0) > 0: p.pen_misses = 0
	else:
		p.pen_misses = int(p.get("pen_misses",0))+int(row.pens)
		if p.pen_misses >= 2 and mine(c,"penalty"):
			p.pen_misses = 0
			p.get_or_add("duties",{})["penalty"] = {"club":c.kit_id(c.club_id),"on":false}
			p.feedback = "Somebody else takes the penalties for now"

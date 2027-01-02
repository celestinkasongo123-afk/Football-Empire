extends RefCounted

# Matchday decisions are pure so previews, reloads and simulation agree.
const COVER = {
	"AM":["CM","ST"], "ST":["LW","CM"], "LW":["ST","CM"], "RW":["LW","ST"],
	"CM":["DM","LW"], "DM":["CM","CB"], "CB":["DM","RB"],
	"RB":["CB","DM"], "LB":["RB","CB"]
}

static func _status(c, p: Dictionary) -> String:
	if p.has("unsigned"): return "Free agent"
	if p.age < 18 and p.get("stage",1) == 0: return "Academy"
	if c.trust < 25: return "Reserve"
	if c.trust < 35: return "Fringe"
	if c.trust < 45: return "Substitute"
	if c.trust < 55: return "Rotation"
	if c.trust < 70: return "Regular starter"
	if c.trust < 85: return "Important player"
	if c.trust >= 92 and c.legacy.get("lifetime",{}).get(10,{}).get("apps",0) >= 50:
		return "Captain"
	return "Star player"

## Role, minutes and position of the next match. Somebody with a second position can be
## moved there: because the player asked, because a starter is missing, or because there is
## no way into the eleven otherwise.
static func plan(c) -> Dictionary:
	var roster: Array = c.squad()
	var p: Dictionary = roster[9]
	if c.mode != "player":
		return {"role":"Starter","status":_status(c,p),"minutes":90,"reserve":14,"reason":"First choice","position":p.position}
	var first := _judge(c,p.position)
	var wish: String = p.get("wish","")
	if first.role == "Omitted" or not c.Roles.active(c) or wish == p.position: return first
	if wish != "" and c.Roles.refusal(c,wish) == "":
		var there := _judge(c,wish)
		if there.role == "Starter" or first.role != "Starter": return there
		first.reason = "Needed as %s • %s starts at %s"%[p.position,there.rival,wish]
		return first
	var best := first
	for role in c.Roles.list(p).slice(1):
		var gap: bool = c.Medical.out(roster[c.Roles.home(c,role)])
		if first.role == "Starter" and (not gap or c.trust < 45): continue
		var there := _judge(c,role,gap)
		if there.role != "Starter" or there.minutes < first.minutes: continue
		# Whoever starts anyway is only moved if that is better than the man from the bench.
		if first.role == "Starter" and c.Roles.rating(p,role) < there.level+2: continue
		if best == first or there.score > best.score: best = there
		if gap and best == there: best.reason = "Moves to %s • %s is missing"%[role,roster[c.Roles.home(c,role)].name]
	return best

## Where the created player stands in one position.
static func _judge(c, role: String, gap := false) -> Dictionary:
	var roster: Array = c.squad()
	var p: Dictionary = roster[9]
	var main: bool = role == p.position
	var mine: int = p.rating if main else c.Roles.rating(p,role)
	var decision := {"role":"Starter", "status":_status(c,p), "minutes":90,
		"reserve":14, "reason":"First choice", "position":role, "rival":"", "score":0.0, "level":0.0}
	var best := -INF
	var busy: Array = c.Medical.covers(c,c.club_id,true).values()
	var keeper: bool = p.position == "GK"
	if keeper: decision.reserve = 11
	for i in range(11,roster.size()):
		var rival: Dictionary = roster[i]
		if (rival.position == "GK") != keeper: continue
		if i in busy or c.Medical.out(rival): continue
		var fit := 0 if rival.position == role else 10 if rival.position in COVER.get(role,[]) else 14
		var value: float = rival.rating - fit - (100 - rival.fitness)*0.15
		# The best goalkeeper of a club is not out of reach for ever.
		if keeper: value = minf(value,p.rating+7)
		if value > best:
			best = value
			decision.reserve = i
	decision.rival = roster[decision.reserve].name
	if not main:
		# There the place belongs to one of the eleven. They can move to the middle, so it is a little easier.
		var owner: Dictionary = roster[c.Roles.home(c,role)]
		if not c.Medical.out(owner) and owner.rating-4 > best:
			best = owner.rating-4
			decision.rival = owner.name
	decision.level = best
	var absent := ""
	if decision.status == "Free agent":
		absent = "Without a club"
	elif decision.status == "Academy":
		absent = "Earn a first team offer through Academy or graduate at 18"
	elif p.get("suspension",0) > 0:
		absent = "Serving a suspension"
	elif c.Medical.injured(p):
		absent = "%s • back in %d round%s" % [p.hurt.name,p.hurt.left,"" if p.hurt.left==1 else "s"]
	elif c.Talks.rests(c):
		absent = "Rested, as you asked"
	elif c.fitness < 55:
		absent = "Rest needed • choose recovery"
	elif c.trust < 25:
		absent = "Train to regain the manager’s trust"
	if not absent.is_empty():
		decision.merge({"role":"Omitted","minutes":0,"reason":absent},true)
		return decision

	var opponent: float = c._strength(c.opponent_id())
	var attacking: bool = role in ["AM","ST","LW","RW"]
	var fit: float = c.tactic * (1 if attacking else -1)
	var score: float = mine - best + 1.0 + (c.trust-50)*0.25 + (c.form-6.5)*4
	var agreement=p.get("promise",{})
	if agreement.get("status","")=="Active" and not p.has("loan"):
		score+=3 if agreement.target==360 else 1
	score += fit + (2 if c.trained else 0) - (100-c.fitness)*0.20
	score -= clampf((opponent-70.0)/6.0,-2,2)
	# Established partnerships count most in the run-in. Reduce the
	# workload for regulars with two fixtures inside four days.
	var record: Dictionary = c.legacy.get("current",{}).get(p.id,{})
	var regular: bool = record.get("club","") == c.club and record.get("minutes",0) >= 360
	if regular:
		score += 2 if c.week > c.rounds()-3 else 1
	var congested := false
	if c.week > 1 and record.get("minutes",0) >= 60:
		var rest: int = c.Universe.day(c.league_id,c.week,c.club_id) - c.Universe.day(c.league_id,c.week-1,c.club_id)
		congested = rest in range(0,5)
		if congested:
			score -= 4
	if gap: score += 4
	score += c.Talks.pull(c)	# the coach has given his word
	if main: score += c.Place.pull(c)	# and sees who is ahead in the battle for the place
	decision.score = score
	if keeper: return c.Keeper.pick(c,decision,score+(4 if congested else 0))
	var rival_name: String = decision.rival
	if score < 0 or c.fitness < 70 or c.trust < 40:
		decision.role = "Substitute"
		decision.minutes = clampi(35 + roundi(score*1.6), 8, 40)
		decision.reason = "%s preferred at %s" % [rival_name,role]
		if c.trust >= 45 and c.trust < 70:
			decision.status = "Rotation"
		if congested:
			decision.reason = "Short turnaround • %s starts" % rival_name
		if c.trust < 35:
			decision.minutes = 0
			decision.reason = "Bench cover only • build trust in training"
		elif c.fitness < 70:
			decision.minutes = 15
			decision.reason = "Limited minutes • low fitness"
		elif c.form < 6.0:
			decision.reason = "Recent form • %s starts" % rival_name
	elif c.fitness < 84 or congested:
		decision.minutes = 60 if c.fitness < 77 else 75
		decision.reason = "Start • reduced workload in simulation"
	else:
		decision.reason = "Preferred over %s • form %.1f" % [rival_name,c.form]
	return decision

# Seed the match before the user enters. Only the original XI can contribute
# to this period. Store the outgoing player's own record beside the entrant.
static func enter(c, game, decision: Dictionary, starter := {}, gap = null) -> void:
	if decision.role != "Substitute" or decision.minutes <= 0:
		return
	var elapsed: int = 90 - decision.minutes
	# National teams say who made way and how much better one side is.
	if starter.is_empty(): starter = c.squad()[decision.reserve]
	var rng := RandomNumberGenerator.new()
	rng.seed = c.season*100000 + c.week*100 + c.club_id
	var incoming: Dictionary = game.stats[9].duplicate()
	for i in 22:
		var line: Dictionary = game.stats[i]
		line.passes = rng.randi_range(3,15)*elapsed/90
		line.completed = roundi(line.passes*rng.randf_range(0.6,1))
		line.possession = line.passes*0.65
		game.passes[i/11] += line.passes
		game.time_on_ball[i/11] += line.possession
		if i != 9:
			game.energy[i] = maxf(0.45,game.energy[i] - elapsed*0.003)
	var edge: float = (c._strength(c.club_id) - c._strength(c.opponent_id()) + (starter.rating - c.skill)/11.0 if gap == null else gap)*0.003
	for minute in range(1,elapsed+1):
		if rng.randf() > 0.16:
			continue
		var side := int(rng.randf() > 0.5 + edge)
		var scorer := side*11 + rng.randi_range(5,10)
		var row: Dictionary = game.stats[scorer]
		row.shots += 1
		game.shots[side] += 1
		row.xg += 0.19
		if rng.randf() > 0.48:
			continue
		row.on_target += 1
		if rng.randf() > 0.4:
			game.stats[(1-side)*11].saves += 1
			game.saves[1-side] += 1
			continue
		row.goals += 1
		var creator := side*11 + rng.randi_range(1,10)
		if creator != scorer and game.stats[creator].completed > 0:
			game.stats[creator].assists += 1
			game.stats[creator].chances += 1
			game.stats[creator].xa += 0.19
		game.home += 1-side
		game.away += side
		game.minute = minute
		game.second_half = minute > 45
		game.record_event("goal",scorer)
		if scorer == 9:
			game.incidents.back().name = starter.name
	game.minute = elapsed
	game.second_half = elapsed >= 45
	game.performance(9)
	game.stats[9].minutes = elapsed
	game.stats[9].profile = starter.duplicate()
	incoming.replaced = game.stats[9]
	incoming.reserve = 9
	incoming.outgoing = decision.get("reserve",9)
	incoming.minutes = decision.minutes
	game.stats[9] = incoming
	game.record_event("substitution",9)
	game.incidents.back().name = starter.name+" → "+game.lineup[9].name
	game.turn_ends(game.second_half)
	game.kickoff(rng.randi_range(0,1))
	var objective := "Complete a pass" if decision.minutes <= 15 else "Complete three passes"
	if game.home < game.away and (game.role_slot >= 8 or game.role_slot == 6):
		objective = "Get a shot on target"
	elif game.home > game.away and game.role_slot <= 5:
		objective = "Protect the lead"
	game.say("%d min left • %s" % [decision.minutes,objective], 3.0)

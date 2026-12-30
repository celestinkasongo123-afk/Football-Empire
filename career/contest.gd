extends RefCounted
## Tournament Mode: real and own competitions without a career. A tournament is one
## Dictionary that is saved as a file of its own:
##   name, kind, brand     what it is called, its entry in FORMATS and its colours
##   clubs                 the teams, "n:Brazil" for a country or the key of a club
##   mine                  the teams that the person at the keyboard follows
##   groups, days          keys by group, and matchdays of games [home, away, goals, goals]
##   format, rounds        [name, legs] of every knockout round, and the ties so far
##   done                  steps that are over. A step is a matchday or one leg.
##   scorers, winner       goals by player, and the champion
## All squads come from a world that is started for this purpose and never saved.

const Career := preload("res://career/career.gd")
const Nations := preload("res://career/nations.gd")
const Youth := preload("res://career/youth.gd")
const Tour := preload("res://career/tournaments.gd")
const Storage := preload("res://career/storage.gd")
const Development := preload("res://career/development.gd")
const U := preload("res://career/universe.gd")
const Selection := preload("res://ui/selection.gd")
const FOLDER := "user://tournaments/"
const SLOTS := 8

## through: how many of each group go on, thirds: and how many of the best third ones.
## from: places by region or by league, filled with the strongest.
const FORMATS := {
	"World Cup":{"teams":48,"what":"nations","groups":12,"through":2,"thirds":8,"from":{"Europe":16,"Africa":10,"Asia":9,"South America":6,"North America":6,"Oceania":1},"brand":"World Cup","note":"The format of today: twelve groups and a round of 32"},
	"World Cup, 32 teams":{"teams":32,"what":"nations","groups":8,"through":2,"from":{"Europe":14,"Africa":5,"Asia":4,"South America":5,"North America":3,"Oceania":1},"brand":"World Cup","note":"As it was from 1998 to 2022"},
	"European Championship":{"teams":24,"what":"nations","groups":6,"through":2,"thirds":4,"from":{"Europe":24},"brand":"European Championship","note":"Six groups, and the best thirds go on"},
	"Copa América":{"teams":16,"what":"nations","groups":4,"through":2,"from":{"South America":10,"North America":6},"brand":"Copa América","note":"Ten from the south and six guests"},
	"Africa Cup of Nations":{"teams":24,"what":"nations","groups":6,"through":2,"thirds":4,"from":{"Africa":24},"brand":"Africa Cup of Nations","note":"Six groups, and the best thirds go on"},
	"Asian Cup":{"teams":16,"what":"nations","groups":4,"through":2,"from":{"Asia":16},"brand":"Asian Cup","note":"Four groups of four"},
	"Gold Cup":{"teams":12,"what":"nations","groups":3,"through":2,"thirds":2,"from":{"North America":12},"brand":"Gold Cup","note":"Three groups, eight go on"},
	"Champions League":{"teams":36,"what":"clubs","phase":8,"legs":2,"from":{"en.1":6,"es.1":5,"it.1":5,"de.1":5,"fr.1":4,"nl.1":2,"pt.1":3,"be.1":2,"tr.1":1,"at.1":1,"sco.1":1,"gr.1":1},"brand":"Champions League","note":"One table of 36, then knockout over two legs"},
	"Europa League":{"teams":36,"what":"clubs","phase":8,"legs":2,"skip":true,"from":{"en.1":3,"es.1":3,"it.1":3,"de.1":3,"fr.1":3,"nl.1":3,"pt.1":3,"be.1":3,"tr.1":3,"at.1":3,"sco.1":3,"gr.1":3},"brand":"Europa League","note":"One table of 36, then knockout over two legs"},
	"Copa Libertadores":{"teams":32,"what":"clubs","groups":8,"through":2,"twice":true,"legs":2,"from":{"br.1":13,"ar.1":13,"co.1":6},"brand":"Copa Libertadores","note":"Home and away in the groups, one final"},
	"Club World Cup":{"teams":32,"what":"clubs","groups":8,"through":2,"from":{"en.1":3,"es.1":3,"it.1":2,"de.1":2,"fr.1":1,"pt.1":2,"br.1":5,"ar.1":3,"eg.1":2,"ma.1":1,"dz.1":1,"jp.1":2,"cn.1":2,"mx.1":3},"brand":"World Cup","note":"The best clubs of five continents"},
}
const FORMS := ["Knockout","Groups","League"]
const SIZES := {"Knockout":[4,8,16,32],"Groups":[8,12,16,24,32],"League":[4,6,8,10,12,16,20]}
const POOLS := ["Nations","Clubs","Both"]
const FILLS := ["The strongest","A colourful mix","Close to your team"]
const KNOCK := {2:"Final",4:"Semi-finals",8:"Quarter-finals",16:"Round of 16",32:"Round of 32"}
const SHARE := {"GK":0.0,"CB":.35,"LB":.4,"RB":.4,"DM":.5,"CM":1.0,"AM":1.9,"LW":2.3,"RW":2.3,"ST":3.6}

# ---- teams ----

static var world
static var memo := {}

static func here():
	if world == null:
		world = Career.new()
		world.begin("manager",3,0,false)
		memo = {}
	return world

static func country(key: String) -> bool: return key.begins_with("n:")
static func index(key: String) -> int: return U.keys.find(key)

static func title(key: String) -> String:
	if country(key): return key.substr(2)
	var n := index(key)
	if n < 0: return key
	var league: int = U.locate(n)
	return U.groups[league][n-U.offsets[league]]

## Region of a country, or the first part of the league of a club. Teams of one land
## are kept apart in the draw.
static func land(key: String) -> String: return Youth.region(title(key)) if country(key) else key.get_slice(".",0)

static func strength(key: String) -> float:
	if memo.has(key): return memo[key]
	var now := 0.0
	if country(key): now = Nations.quality(here(),title(key))
	else:
		for p in Selection.new().opening(index(key)).players.slice(0,11): now += p.rating/11.0
	memo[key] = now
	return now

## The eleven for lists and simulated goals, light entries for countries.
static func eleven(key: String) -> Array:
	return Nations.eleven(here(),title(key)) if country(key) else Selection.new().opening(index(key)).players.slice(0,11)

## Complete players for a match, starters first, then the bench.
static func squad(t: Dictionary, key: String) -> Array:
	var out := []
	if country(key):
		var c = here()
		out = Youth.side(c,{"nations":true,"senior":true,"age":99},title(key),false)
		var on := out.map(func(p): return p.id)
		for p in Nations.squad(c,title(key)):
			if p.id in on or out.size() >= 20: continue
			var q: Dictionary = p.duplicate(true)
			if q.has("made"):
				var nation: String = q.nation
				Development.initialize(q,q.id,false)
				q.nation = nation
				if q.has("card"): Nations.complete(q)
			q.number = out.size()+1
			q.erase("shirt")
			out.append(q)
	else: out = Selection.new().opening(index(key)).players.duplicate(true)
	var guest: Dictionary = t.get("guest",{})
	if guest.get("team","") == key:
		# A player from a career takes the place of whoever has the same job.
		var p: Dictionary = guest.p.duplicate(true)
		var at := maxi(0,Career.ROLES.slice(0,11).find(p.position))
		p.number = out[at].number
		out[at] = p
	return out

## Whoever can take part, best first. kind is "nations", "clubs" or the id of a league.
static func pool(kind: String) -> Array:
	var out := []
	if kind == "nations":
		for region in Youth.REGIONS: for nation in Youth.REGIONS[region]: out.append("n:"+nation)
	else:
		for d in range(3,U.groups.size()):
			if kind == "clubs" or U.ids[d] == kind:
				for n in U.groups[d].size(): out.append(U.keys[U.offsets[d]+n])
	out.sort_custom(func(a,b): return strength(a) > strength(b) if strength(a) != strength(b) else a < b)
	return out

# ---- a new tournament ----

static func dice(t: Dictionary, parts: Array) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([t.seed]+parts)
	return rng

## Teams of a real competition around the one that was chosen.
static func field(kind: String, own: String) -> Array:
	var plan: Dictionary = FORMATS[kind]
	var out := []
	for from in plan.from:
		var left: int = plan.from[from]
		var list := []
		if plan.what == "nations":
			for nation in Youth.REGIONS[from]: list.append("n:"+nation)
			list.sort_custom(func(a,b): return strength(a) > strength(b) if strength(a) != strength(b) else a < b)
		else: list = pool(from)
		if plan.get("skip",false):
			# The best of a league play in the other cup.
			var gone: int = FORMATS["Champions League"].from.get(from,0)
			list = list.slice(mini(gone,maxi(0,list.size()-left)))
		if own in pool_of(plan,from) and own not in list.slice(0,left):
			list.erase(own)
			list.push_front(own)
		out.append_array(list.slice(0,left))
	return out

static func pool_of(plan: Dictionary, from: String) -> Array:
	return Youth.REGIONS[from].map(func(nation): return "n:"+nation) if plan.what == "nations" else pool(from)

## Everybody who could be picked for a real competition.
static func choices(kind: String) -> Array:
	var plan: Dictionary = FORMATS[kind]
	var out := []
	for from in plan.from: out.append_array(pool_of(plan,from))
	out.sort_custom(func(a,b): return strength(a) > strength(b) if strength(a) != strength(b) else a < b)
	return out

## Teams for a tournament of one's own.
static func gather(what: String, count: int, fill: int, own: String, salt: int) -> Array:
	var list := []
	if what != "Clubs": list.append_array(pool("nations"))
	if what != "Nations": list.append_array(pool("clubs"))
	list.erase(own)
	var rng := RandomNumberGenerator.new()
	rng.seed = salt
	match fill:
		0:
			if what == "Both":
				# Half of each, so that the clubs do not take all the places.
				var nations := list.filter(country)
				var clubs := list.filter(func(k): return not country(k))
				list = []
				for i in count: list.append_array([clubs[i],nations[i]])
			else: list.sort_custom(func(a,b): return strength(a) > strength(b))
		1:
			list = list.filter(func(k): return strength(k) >= 70 or country(k) and strength(k) >= 66)
			Tour._shuffle(list,rng)
		2: list.sort_custom(func(a,b): return absf(strength(a)-strength(own)) < absf(strength(b)-strength(own)))
	return [own]+list.slice(0,count-1)

## plan: teams, groups, through, thirds, phase, twice, legs, rounds (a league), last (legs of the final)
static func create(name: String, kind: String, brand: String, clubs: Array, plan: Dictionary, mine: Array, salt: int) -> Dictionary:
	var t := {"version":3,"name":name,"kind":kind,"brand":brand,"clubs":clubs.duplicate(),"mine":mine.duplicate(),"seed":salt,"plan":plan.duplicate(true),
		"groups":[],"days":[],"format":[],"rounds":[],"done":0,"scorers":{},"winner":"","control":"team","made":int(Time.get_unix_time_from_system())}
	t.clubs.sort_custom(func(a,b): return strength(a) > strength(b) if strength(a) != strength(b) else a < b)
	var rng := dice(t,["draw"])
	var legs: int = plan.get("legs",1)
	if plan.has("phase"):
		t.days = Tour._league_phase(t.clubs,plan.phase,rng)
		t.format = [["Play-offs",legs],["Round of 16",legs],["Quarter-finals",legs],["Semi-finals",legs],["Final",1]]
	elif plan.get("league",false): t.days = _robin(t.clubs,plan.get("twice",false),rng)
	elif plan.get("groups",0) > 0:
		t.groups = _pots(t.clubs,plan.groups,rng)
		var size: int = t.groups[0].size()
		for day in _pairs(size,plan.get("twice",false)):
			var games := []
			for group in t.groups: for pair in day: games.append([group[pair[0]],group[pair[1]]])
			t.days.append(games)
		_rounds(t,plan.groups*plan.through+plan.get("thirds",0),legs)
	else:
		_rounds(t,t.clubs.size(),legs)
		_next(t,_bracket(t.clubs,rng))
	return t

static func _rounds(t: Dictionary, field: int, legs: int) -> void:
	while field > 1:
		t.format.append([KNOCK[field],1 if field == 2 else legs])
		field /= 2

## Every pair of a group, by matchday.
static func _pairs(size: int, twice: bool) -> Array:
	var out: Array = {4:[[[0,1],[2,3]],[[0,2],[3,1]],[[3,0],[1,2]]],3:[[[0,1]],[[1,2]],[[2,0]]]}.get(size,[])
	if twice: out = out+out.map(func(day): return day.map(func(p): return [p[1],p[0]]))
	return out

## All against all, home and away in turn.
static func _robin(clubs: Array, twice: bool, rng: RandomNumberGenerator) -> Array:
	var seats := clubs.duplicate()
	Tour._shuffle(seats,rng)
	var n := seats.size()
	var out := []
	for d in n-1:
		var games := []
		for i in n/2:
			var a: String = seats[n-1] if i == 0 else seats[posmod(d+i,n-1)]
			var b: String = seats[d] if i == 0 else seats[posmod(d-i,n-1)]
			games.append([a,b] if (d if i == 0 else i)%2 == 0 else [b,a])
		out.append(games)
	if twice: out = out+out.map(func(day): return day.map(func(g): return [g[1],g[0]]))
	return out

## Groups from pots by strength. Teams of one land meet late if it can be helped.
static func _pots(clubs: Array, count: int, rng: RandomNumberGenerator) -> Array:
	var groups := []
	for g in count: groups.append([])
	for pot in clubs.size()/count:
		var row := clubs.slice(pot*count,(pot+1)*count)
		var best := []
		var least := 999
		for attempt in 60:
			Tour._shuffle(row,rng)
			var clash := 0
			for g in count:
				var same: int = groups[g].filter(func(k): return land(k) == land(row[g])).size()
				clash += same*same
			if clash < least:
				least = clash
				best = row.duplicate()
		for g in count: groups[g].append(best[g])
	return groups

## The strong ones meet late: first against last, on two sides of the ladder.
static func _bracket(clubs: Array, rng: RandomNumberGenerator) -> Array:
	var seats := [0]
	while seats.size() < clubs.size()/2:
		var n := seats.size()*2
		var wider := []
		for s in seats: wider.append_array([s,n-1-s])
		seats = wider
	var rest := clubs.slice(clubs.size()/2)
	Tour._shuffle(rest,rng)
	var out := []
	for s in seats: out.append_array([rest[s],clubs[s]])
	return out

# ---- where it stands ----

## [matchday or -1, round, leg]
static func locate(t: Dictionary, step := -1) -> Array:
	if step < 0: step = t.done
	if step < t.days.size(): return [step,-1,0]
	step -= t.days.size()
	for r in t.format.size():
		if step < t.format[r][1]: return [-1,r,step]
		step -= t.format[r][1]
	return [-1,-1,0]

static func steps(t: Dictionary) -> int: return t.days.size()+t.format.reduce(func(sum,f): return sum+f[1],0)

static func stage(t: Dictionary, step := -1) -> String:
	var at := locate(t,step)
	if at[0] >= 0: return "Matchday %d"%(at[0]+1)
	if at[1] < 0: return "Finished"
	var name: String = t.format[at[1]][0]
	return name+("" if t.format[at[1]][1] == 1 else ", first leg" if at[2] == 0 else ", second leg")

## The games of a step: home, away, score ([] while it is open), and the tie in a knockout.
static func games(t: Dictionary, step := -1) -> Array:
	var at := locate(t,step)
	var out := []
	if at[0] >= 0:
		for g in t.days[at[0]]: out.append({"home":g[0],"away":g[1],"score":g.slice(2,4)})
	elif at[1] >= 0 and at[1] < t.rounds.size():
		for tie in t.rounds[at[1]].ties:
			var back: bool = at[2] == 1
			var row := {"home":tie.b if back else tie.a,"away":tie.a if back else tie.b,"score":[],"tie":tie}
			if tie.legs.size() > at[2]:
				row.score = tie.legs[at[2]].duplicate()
				if back: row.score.reverse()
			out.append(row)
	return out

static func table(t: Dictionary, group := -1) -> Array: return Tour.table(t,group)

## Third places from best to worst.
static func thirds(t: Dictionary) -> Array:
	var rows := []
	for g in t.groups.size(): rows.append(table(t,g)[2].merged({"group":g}))
	rows.sort_custom(func(a,b):
		for key in ["pts","gd","gf"]: if a[key] != b[key]: return a[key] > b[key]
		return a.seed < b.seed)
	return rows

static func alive(t: Dictionary, key: String) -> bool:
	if t.winner != "": return t.winner == key
	if t.rounds.is_empty(): return true
	for r in t.rounds.size():
		var last: bool = r == t.rounds.size()-1
		for tie in t.rounds[r].ties:
			if key in [tie.a,tie.b]:
				if last: return tie.get("winner","") in ["",key]
				if tie.winner != key: return false
	return t.rounds.any(func(r): return r.ties.any(func(tie): return key in [tie.a,tie.b])) or t.rounds.size() == 1 and t.plan.has("phase") and _spared(t,key)

## The first eight of a league phase wait for the round of 16.
static func _spared(t: Dictionary, key: String) -> bool: return table(t).slice(0,8).any(func(r): return r.club == key)

static func scorers(t: Dictionary, count := 12) -> Array:
	var rows: Array = t.scorers.values()
	rows.sort_custom(func(a,b): return a[2] > b[2] if a[2] != b[2] else a[0] < b[0])
	return rows.slice(0,count)

## Open games of the own teams in this step.
static func waiting(t: Dictionary) -> Array:
	if t.winner != "": return []
	var list := games(t)
	return range(list.size()).filter(func(i): return list[i].score.is_empty() and (list[i].home in t.mine or list[i].away in t.mine))

# ---- playing ----

## What a match needs to know before it begins. side 0 plays as the home team.
static func fixture(t: Dictionary, n: int, side: int) -> Dictionary:
	var g: Dictionary = games(t)[n]
	var at := locate(t)
	var last: bool = at[1] >= 0 and t.format[at[1]][0] == "Final"
	var f := {"mine":g.home if side == 0 else g.away,"other":g.away if side == 0 else g.home,"side":side,"n":n,"final":last,"carry":[0,0],"decider":false,
		"stage":stage(t),"neutral":last or t.plan.get("what","") == "nations" or at[0] >= 0 and not t.groups.is_empty() and not t.plan.get("twice",false) or at[1] >= 0 and t.format[at[1]][1] == 1 and country(g.home)}
	if at[1] >= 0:
		f.decider = at[2] == t.format[at[1]][1]-1
		if at[2] == 1:
			var first: Array = g.tie.legs[0]	# seen from the team that was at home then
			f.carry = [first[0],first[1]] if g.tie.a == f.mine else [first[1],first[0]]
	return f

## Enters a match that was played. score is from the side of the home team.
static func book(t: Dictionary, n: int, score: Array, pens: Array, goals := [], extra := false) -> void:
	var g: Dictionary = games(t)[n]
	if not g.score.is_empty(): return
	_enter(t,n,score,pens,extra)
	for row in goals: _count(t,row[0],row[1],row[2])
	settle(t)

static func _enter(t: Dictionary, n: int, score: Array, pens: Array, extra: bool) -> void:
	var at := locate(t)
	if at[0] >= 0:
		t.days[at[0]][n].append_array(score)
		return
	var tie: Dictionary = t.rounds[at[1]].ties[n]
	var leg := score.duplicate()
	var kicks := pens.duplicate()
	if at[2] == 1:
		leg.reverse()
		kicks.reverse()
	tie.legs.append(leg)
	if extra: tie.extra = true
	if at[2] < t.format[at[1]][1]-1: return
	var sum := [0,0]
	for l in tie.legs: for k in 2: sum[k] += l[k]
	if not kicks.is_empty():
		tie.pens = kicks
		tie.winner = tie.a if kicks[0] > kicks[1] else tie.b
	else: tie.winner = tie.a if sum[0] > sum[1] else tie.b

static func _count(t: Dictionary, name: String, key: String, id: int) -> void:
	t.scorers.get_or_add(id,[name,key,0])[2] += 1

## One game without anybody at the keyboard.
static func simulate(t: Dictionary, n: int) -> void:
	var g: Dictionary = games(t)[n]
	if not g.score.is_empty(): return
	var f := fixture(t,n,0)
	var rng := dice(t,["game",t.done,n])
	var form := rng.randf_range(-2.2,2.2)	# nobody has the same day twice
	var a := strength(g.home)+form
	var b := strength(g.away)-form
	var score := [Tour._goals(rng,a,b,not f.neutral),Tour._goals(rng,b,a,false)]
	var pens := []
	var extra := false
	if f.decider and score[0]+f.carry[0] == score[1]+f.carry[1]:
		extra = true
		score[0] += Tour._goals(rng,a,b,not f.neutral,.33)
		score[1] += Tour._goals(rng,b,a,false,.33)
		if score[0]+f.carry[0] == score[1]+f.carry[1]:
			var won := rng.randi()%2
			var low := rng.randi_range(2,4)
			pens = [low+1,low] if won == 0 else [low,low+1]
	for side in 2:
		var key: String = [g.home,g.away][side]
		for p in _finishers(key,score[side],rng): _count(t,p.name,key,p.id)
	_enter(t,n,score,pens,extra)

static func _finishers(key: String, goals: int, rng: RandomNumberGenerator) -> Array:
	var list := eleven(key)
	var parts := list.map(func(p): return SHARE.get(p.position,1.0)*exp((p.rating-75)*.05))
	var sum: float = parts.reduce(func(x,y): return x+y,0.0)
	var out := []
	for g in goals:
		var roll := rng.randf()*sum
		for i in list.size():
			roll -= parts[i]
			if roll < 0:
				out.append(list[i])
				break
	return out

## The other games of this step, or all of them.
static func simulate_step(t: Dictionary, with_mine := true) -> void:
	if t.winner != "": return
	var skip := [] if with_mine else waiting(t)
	for i in games(t).size(): if i not in skip: simulate(t,i)
	settle(t)

## On to the next step once everybody has played.
static func settle(t: Dictionary) -> void:
	if t.winner != "" or games(t).any(func(g): return g.score.is_empty()): return
	var at := locate(t)
	t.done += 1
	if at[0] >= 0:
		if at[0] < t.days.size()-1: return
		if t.format.is_empty():
			t.winner = table(t)[0].club
			_end(t)
		else: _next(t,_through(t))
		return
	if at[2] < t.format[at[1]][1]-1: return
	var on: Array = t.rounds[at[1]].ties.map(func(tie): return tie.winner)
	if at[1] == t.format.size()-1:
		t.winner = on[0]
		_end(t)
		return
	if t.format[at[1]][0] == "Play-offs":
		var rows := table(t)
		var order := [0,7,3,4,1,6,2,5]
		var field := []
		for i in 8: field.append_array([on[i],rows[7-order[i]].club])
		on = field
	_next(t,on)

## The teams for the first knockout round, in the order of the ladder.
static func _through(t: Dictionary) -> Array:
	var out := []
	if t.plan.has("phase"):
		var rows := table(t)
		for i in [0,7,3,4,1,6,2,5]: out.append_array([rows[23-i].club,rows[8+i].club])
		return out
	var tables := range(t.groups.size()).map(func(g): return table(t,g))
	var n: int = t.groups.size()
	if t.plan.get("thirds",0) == 0 and n%2 == 0:
		# Winners against the second of the neighbouring group. The two meet again in the final at the earliest.
		for half in 2: for g in range(half,n,2): out.append_array([tables[g^1][1].club,tables[g][0].club])
		return out
	var best := func(rows: Array) -> Array:
		rows.sort_custom(func(a,b):
			for key in ["pts","gd","gf"]: if a[key] != b[key]: return a[key] > b[key]
			return a.seed < b.seed)
		return rows
	var group := {}
	for g in n: for row in tables[g]: group[row.club] = g
	var seeds: Array = best.call(tables.map(func(r): return r[0]))+best.call(tables.map(func(r): return r[1]))+thirds(t).slice(0,t.plan.thirds)
	seeds = seeds.map(func(r): return r.club)
	var half := seeds.size()/2
	var top := seeds.slice(0,half)
	var low := seeds.slice(half)
	low.reverse()
	# Nobody meets a team of their own group straight away.
	for i in half:
		if group[top[i]] != group[low[i]]: continue
		for j in half:
			if group[top[i]] != group[low[j]] and group[top[j]] != group[low[i]]:
				var x = low[i]
				low[i] = low[j]
				low[j] = x
				break
	var seats := [0]
	while seats.size() < half:
		var wide := seats.size()*2
		var wider := []
		for s in seats: wider.append_array([s,wide-1-s])
		seats = wider
	for s in seats: out.append_array([low[s],top[s]])
	return out

static func _next(t: Dictionary, field: Array) -> void:
	var form: Array = t.format[t.rounds.size()]
	var ties := []
	for i in field.size()/2: ties.append({"a":field[i*2],"b":field[i*2+1],"legs":[]})
	t.rounds.append({"name":form[0],"legs":form[1],"ties":ties})

# ---- the end ----

## Prizes for players, and a line in the roll of honour.
static func _end(t: Dictionary) -> void:
	var top := scorers(t,1)
	if not top.is_empty(): t.boot = top[0]
	var runner := ""
	var final := ""
	if not t.rounds.is_empty():
		var tie: Dictionary = t.rounds.back().ties[0]
		runner = tie.b if tie.winner == tie.a else tie.a
		var leg: Array = tie.legs.back().duplicate()
		var kicks: Array = tie.get("pens",[]).duplicate()
		if tie.winner == tie.b:
			leg.reverse()
			kicks.reverse()
		final = "%d–%d"%leg+(" (%d–%d pens)"%kicks if not kicks.is_empty() else " a.e.t." if tie.has("extra") else "")
	elif t.days.size(): runner = table(t)[1].club
	t.runner = runner
	t.final = final
	# The best player of the two that were still there, by goals and ability.
	var best := -INF
	for key in [t.winner,runner]:
		if key == "": continue
		for p in eleven(key):
			var goals: int = t.scorers.get(p.id,["","",0])[2]
			var worth: float = goals*2.2+p.rating*.34+(2.4 if key == t.winner else 0.0)
			if worth > best:
				best = worth
				t.ball = [p.name,key,p.id]
	t.glove = [eleven(t.winner)[0].name,t.winner]

static func honours() -> Array:
	var data := Storage.read(FOLDER+"honours.save")
	return data.get("list",[]) if data.get("list",[]) is Array else []

static func hang(t: Dictionary) -> void:
	if t.winner == "" or t.has("hung"): return
	t.hung = true
	var list := honours()
	list.push_front({"name":t.name,"brand":t.brand,"winner":t.winner,"runner":t.get("runner",""),"final":t.get("final",""),"boot":t.get("boot",[]),"mine":t.mine,"own":t.winner in t.mine,"made":int(Time.get_unix_time_from_system())})
	DirAccess.make_dir_recursive_absolute(FOLDER)
	Storage.write(FOLDER+"honours.save",{"version":3,"list":list.slice(0,100)},true)

# ---- files ----

static func path(slot: int) -> String: return FOLDER+"%02d.save"%slot

static func saves() -> Array:
	return range(1,SLOTS+1).filter(func(n): return FileAccess.file_exists(path(n)) or FileAccess.file_exists(path(n)+".bak"))

## The first free place, or the one that has not been touched for longest and is over.
static func slot() -> int:
	var used := saves()
	for n in range(1,SLOTS+1): if n not in used: return n
	return 0

static func keep(t: Dictionary) -> bool:
	if not t.has("slot"): return false
	DirAccess.make_dir_recursive_absolute(FOLDER)
	return Storage.write(path(t.slot),t,true)

static func open(n: int) -> Dictionary:
	var t := Storage.read(path(n))
	if t.is_empty(): t = Storage.read(path(n)+".bak")
	if not (t.get("clubs") is Array and t.get("days") is Array and t.get("rounds") is Array and t.get("format") is Array and t.get("done") is int): return {}
	t.slot = n
	return t

static func remove(n: int) -> void:
	for file in [path(n),path(n)+".bak"]: if FileAccess.file_exists(file): DirAccess.remove_absolute(file)

# ---- where and how they play ----

static func ground(key: String) -> Dictionary:
	var Grounds = preload("res://world/grounds.gd")
	if not country(key): return Grounds.profile(key,title(key))
	var name: String = Youth.ARENAS.get(title(key),title(key)+" National Stadium")
	var out: Dictionary = Grounds.profile("",name)
	out.name = name
	out.style = 4
	return out

static func style(key: String) -> String:
	var Styles = preload("res://game/styles.gd")
	return Styles.nation(title(key)) if country(key) else Styles.of(key,1,preload("res://game/kits.gd").fame(index(key)))

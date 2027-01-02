extends RefCounted
## Club competitions beside the league. The big ones begin with a league phase or
## groups, all of them end in knockout ties over one or two legs. Clubs qualify
## through the final table of their league and by winning their national cup.
##
## Everything is kept in `legacy.cups` by season. A competition is a Dictionary:
##   key, name, clubs     what it is called and who takes part (club keys)
##   days                 matchdays of the first phase, a game is [home, away] and
##                        gets two numbers once it is over
##   groups               club keys by group, empty for one big table
##   format, rounds       [name, legs] of every knockout round, and the ties so far
##   done                 steps that are over. A step is a matchday or one leg.
##   winner, scorers, lines (what the player of a career did in it)

const EURO := [.10,.15,.20,.25,.31,.37,.52,.57, .63,.67, .72,.76, .82,.85, .90,.93, 1.0]
const FINISH := [["Play-offs",2],["Round of 16",2],["Quarter-finals",2],["Semi-finals",2],["Final",1]]
const PLANS := {
	"Champions League":{"region":"Europe","days":8,"groups":0,"through":24,"weeks":EURO,"format":FINISH,"prize":5,
		"access":{"en.1":5,"es.1":5,"it.1":4,"de.1":4,"fr.1":4,"nl.1":3,"pt.1":3,"be.1":2,"tr.1":2,"at.1":1,"sco.1":1,"gr.1":1}},
	"Europa League":{"region":"Europe","days":8,"groups":0,"through":24,"weeks":EURO,"format":FINISH,"prize":2,
		"access":{"en.1":3,"es.1":3,"it.1":3,"de.1":3,"fr.1":3,"nl.1":3,"pt.1":3,"be.1":3,"tr.1":3,"at.1":3,"sco.1":3,"gr.1":3}},
	"Copa Libertadores":{"region":"South America","days":6,"groups":4,"through":2,"weeks":[.10,.17,.24,.31,.38,.45,.60,.65,.76,.81,.97],
		"format":[["Quarter-finals",2],["Semi-finals",2],["Final",1]],"prize":3,"access":{"br.1":6,"ar.1":6,"co.1":4}},
	"CAF Champions League":{"region":"Africa","days":6,"groups":4,"through":2,"weeks":[.10,.17,.24,.31,.38,.45,.60,.65,.76,.81,.97],
		"format":[["Quarter-finals",2],["Semi-finals",2],["Final",1]],"prize":2,"access":{"eg.1":6,"ma.1":5,"dz.1":5}},
	"AFC Champions League":{"region":"Asia","days":6,"groups":2,"through":2,"weeks":[.10,.18,.26,.34,.42,.50,.68,.74,.97],
		"format":[["Semi-finals",2],["Final",1]],"prize":2,"access":{"jp.1":4,"cn.1":4}}
}
const CUPS := {"en":"FA Cup","es":"Copa del Rey","de":"DFB-Pokal","it":"Coppa Italia","fr":"Coupe de France","nl":"KNVB Cup",
	"pt":"Taça de Portugal","br":"Copa do Brasil","be":"Belgian Cup","sco":"Scottish Cup","at":"ÖFB Cup","gr":"Greek Cup",
	"tr":"Turkish Cup","ar":"Copa Argentina","jp":"Emperor's Cup","co":"Copa Colombia","cn":"Chinese FA Cup","mx":"Copa MX",
	"ma":"Throne Cup","dz":"Algerian Cup","eg":"Egypt Cup"}
const TWO_LEGS := ["es","it"]	# national cups with a return match in the semi-finals
# Grounds of the big finals, by season. The first is where 2027 is really played.
const STAGES := {
	"Champions League":["es.club-atletico-de-madrid","de.fc-bayern-munchen","it.as-roma","en.arsenal-fc","fr.paris-saint-germain-fc","pt.sport-lisboa-e-benfica"],
	"Europa League":["de.borussia-dortmund","tr.galatasaray","sco.celtic-fc","es.fc-barcelona","it.fc-internazionale-milano","en.tottenham-hotspur-fc"],
	"Copa Libertadores":["ar.river-plate","br.cr-flamengo","co.atletico-junior"],
	"CAF Champions League":["eg.al-ahly-sc"],
	"AFC Champions League":["jp.urawa-red-diamonds","jp.yokohama-f-marinos"]
}

# ---- access ----

static func edition(c, season := -1) -> Dictionary:
	return c.legacy.get("cups",{}).get(c.season if season < 0 else season,{})

## The national cup of a league, by the first part of its id.
static func country(league: String) -> String:
	return league if league.begins_with("fiction") else league.get_slice(".",0)

static func title(key: String) -> String: return key if PLANS.has(key) else CUPS.get(key,"National Cup")

static func own(c) -> String:
	return "" if c.Contract.unattached(c) or c.Office.idle(c) else c.registrations[c.club_id]

static func mine(c, _t: Dictionary) -> String: return own(c)

static func real(c) -> bool: return c.league_id >= 3

## Club key -> [league state, place in its lists].
static func places(c) -> Dictionary:
	var out := {}
	for state in [c]+c.world.values():
		for n in state.registrations.size(): out[state.registrations[n]] = [state,n]
	return out

static func club(c, key: String) -> String:
	var n: int = c.Universe.keys.find(key)
	if n < 0: return key
	var league: int = c.Universe.locate(n)
	return c.Universe.groups[league][n-c.Universe.offsets[league]]

static func power(c, at: Array) -> float:
	if at[0] is Object: return c._strength(at[1])
	var sum := 0.0
	for p in at[0].rosters[at[1]].slice(0,11): sum += p.rating
	return sum/11.0

## Club keys of a league from first to last by its latest complete season. That is
## the real one before the career began, as far as its results are on record.
static func order(c, state) -> Array:
	var keys: Array = state.registrations.duplicate()
	var rows := {}
	for key in keys: rows[key] = [0,0,0,0]	# games, points, difference, goals
	var note := func(a, b, x: int, y: int):
		for side in [[a,x,y],[b,y,x]]:
			if not rows.has(side[0]): continue
			var row: Array = rows[side[0]]
			row[0] += 1
			row[1] += 3 if side[1] > side[2] else 1 if side[1] == side[2] else 0
			row[2] += side[1]-side[2]
			row[3] += side[1]
	var last: int = state.season-1
	if last > 0:
		for i in range(state.archive.size()-1,-1,-1):
			var g: Array = state.archive[i]
			if g[0] < last: break
			if g[0] == last: note.call(keys[g[2]],keys[g[3]],g[4],g[5])
	else:
		var games: Array = c.Universe.db.history.get(state.competition_key,[])
		var end := ""
		for g in games: if g[0] > end: end = g[0]
		# A whole season where there is one, otherwise all that is known.
		var from := "2025-07" if end >= "2026-04" else "2024-07" if end >= "2025-07" else "2024-01"
		var to := "2025-07" if from == "2024-07" and end >= "2025-07" else "2027"
		for g in games: if g[0] >= from and g[0] < to: note.call(g[1],g[2],int(g[3]),int(g[4]))
	var strong := {}
	for n in keys.size(): strong[keys[n]] = power(c,[state,n])
	keys.sort_custom(func(a,b):
		var x: Array = rows[a]
		var y: Array = rows[b]
		if (x[0] > 0) != (y[0] > 0): return x[0] > 0
		if x[0] == 0: return strong[a] > strong[b]
		# Some records miss a few games, so points count per game.
		for k in [1,2,3]:
			var p: float = float(x[k])/x[0]
			var q: float = float(y[k])/y[0]
			if not is_equal_approx(p,q): return p > q
		return strong[a] > strong[b])
	return keys

# ---- the draw ----

static func _dice(c, parts: Array) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([c.legacy.get("salt",0)]+parts)
	return rng

## Old careers finish the cups they have drawn before new ones begin.
static func waiting(c) -> bool:
	return c.cups.get(c.season,{}).keys().any(func(k): return k in c.Universe.ids)

static func draw(c) -> void:
	var store: Dictionary = c.Legacy.ready(c)
	if not store.has("salt"): store.salt = hash([c.club,c.season,c.week,c.rng.state])
	var cups: Dictionary = store.get_or_add("cups",{})
	var before: Dictionary = cups.get(c.season-1,{})
	for year in cups:
		for t in cups[year].values():
			_file(c,t)
			if year < c.season-3: shrink(t)
	var now := {}
	var map := places(c)
	var tables := {}
	for state in [c]+c.world.values(): tables[state.competition_key] = order(c,state)
	var taken := {}
	if real(c):
		for key in PLANS:
			var plan: Dictionary = PLANS[key]
			var clubs := []
			for league in plan.access:
				if not tables.has(league): continue
				var left: int = plan.access[league]
				var line: Array = tables[league].duplicate()
				# Cup winners play in the Europa League if the table did not do better.
				var holder: String = before.get(country(league),{}).get("winner","")
				if key == "Europa League" and holder != "" and map.has(holder):
					line.erase(holder)
					line.push_front(holder)
				for name in line:
					if left == 0: break
					if taken.has(name): continue
					taken[name] = key
					clubs.append(name)
					left -= 1
			if key == "Champions League":
				# The last place belongs to the holders, or else to the best of the rest.
				var extra := ""
				for title_of in ["Europa League","Champions League"]:
					var champion: String = before.get(title_of,{}).get("winner","")
					if extra == "" and champion != "" and map.has(champion) and not taken.has(champion): extra = champion
				if extra == "":
					var top := -INF
					for league in plan.access:
						for name in tables[league]:
							if taken.has(name): continue
							if power(c,map[name]) > top:
								top = power(c,map[name])
								extra = name
							break
				taken[extra] = key
				clubs.append(extra)
			now[key] = _open(c,key,clubs,map)
	var nations := {}
	for state in [c]+c.world.values(): nations.get_or_add(country(state.competition_key),[]).append(state.competition_key)
	for code in nations:
		var clubs := []
		var leagues: Array = nations[code]
		leagues.sort()
		for league in leagues: clubs.append_array(tables[league])
		now[code] = _cup(c,code,clubs.slice(0,64))
	cups[c.season] = now
	_announce(c,now)

static func _open(c, key: String, clubs: Array, map: Dictionary) -> Dictionary:
	var plan: Dictionary = PLANS[key]
	var rng := _dice(c,[key,c.season,"draw"])
	var strong := {}
	for name in clubs: strong[name] = power(c,map[name])
	clubs.sort_custom(func(a,b): return strong[a] > strong[b])
	var t := {"key":key,"name":key,"clubs":clubs,"days":[],"groups":[],"format":plan.format.duplicate(true),"rounds":[],"done":0,
		"winner":"","scorers":{},"lines":[]}
	if plan.groups > 0:
		# Pots by strength, and no two clubs of a country in a group if it can be helped.
		for g in plan.groups: t.groups.append([])
		for pot in clubs.size()/plan.groups:
			var row: Array = clubs.slice(pot*plan.groups,(pot+1)*plan.groups)
			var best := []
			var least := 99
			for attempt in 30:
				_shuffle(row,rng)
				var clash := 0
				for g in row.size():
					for other in t.groups[g]: clash += int(country(other) == country(row[g]))
				if clash < least:
					least = clash
					best = row.duplicate()
			for g in best.size(): t.groups[g].append(best[g])
		for day in [[[0,3],[1,2]],[[2,0],[3,1]],[[0,1],[2,3]],[[1,0],[3,2]],[[0,2],[1,3]],[[3,0],[2,1]]]:
			var games := []
			for group in t.groups:
				for pair in day: games.append([group[pair[0]],group[pair[1]]])
			t.days.append(games)
	else: t.days = _league_phase(clubs,plan.days,rng)
	return t

static func _shuffle(list: Array, rng: RandomNumberGenerator) -> void:
	for i in range(list.size()-1,0,-1):
		var k := rng.randi_range(0,i)
		var x = list[i]
		list[i] = list[k]
		list[k] = x

## Everybody meets as many others as there are matchdays, half of them at home,
## nobody from their own country, and about two from each quarter of the field.
static func _league_phase(clubs: Array, days: int, rng: RandomNumberGenerator) -> Array:
	var count := clubs.size()
	var seats := range(count)
	_shuffle(seats,rng)
	var land := clubs.map(country)
	# Rounds of a round robin on a wheel. Seat n-1 stands still.
	var pairs := []
	for d in days:
		var games := []
		for i in count/2:
			games.append([count-1,d] if i == 0 else [posmod(d+i,count-1),posmod(d-i,count-1)])
		pairs.append(games)
	var meets := []	# seats each seat plays against
	for s in count: meets.append([])
	for games in pairs:
		for g in games:
			meets[g[0]].append(g[1])
			meets[g[1]].append(g[0])
	var cost := func(s: int) -> int:
		var sum := 0
		var pots := [0,0,0,0]
		for o in meets[s]:
			if land[seats[s]] == land[seats[o]]: sum += 40
			pots[seats[o]*4/count] += 1
		for n in pots: sum += absi(n*4-days)
		return sum
	var near := func(a: int, b: int) -> int:
		var sum: int = cost.call(a)+cost.call(b)
		for o in meets[a]: if o != b: sum += cost.call(o)
		for o in meets[b]: if o != a and o not in meets[a]: sum += cost.call(o)
		return sum
	for attempt in 700:
		var a := rng.randi_range(0,count-1)
		var b := rng.randi_range(0,count-1)
		if a == b: continue
		var old: int = near.call(a,b)
		var x = seats[a]
		seats[a] = seats[b]
		seats[b] = x
		if near.call(a,b) > old:
			seats[b] = seats[a]
			seats[a] = x
	# Walk closed ways through all games. Whoever is left hosts, whoever is reached travels.
	var open := []
	for s in count: open.append(meets[s].duplicate())
	var hosts := {}
	for s in count:
		var at := s
		while not open[at].is_empty():
			var to: int = open[at].pop_back()
			open[to].erase(at)
			hosts[at*count+to] = true
			at = to
	var out := []
	for games in pairs:
		var row := []
		for g in games:
			row.append([clubs[seats[g[0]]],clubs[seats[g[1]]]] if hosts.has(g[0]*count+g[1]) else [clubs[seats[g[1]]],clubs[seats[g[0]]]])
		out.append(row)
	return out

static func _cup(c, code: String, clubs: Array) -> Dictionary:
	var left := clubs.size()
	var format := []
	var base := 1
	while base*2 < left: base *= 2
	if base*2 != left: format.append(["First round",1])
	else: base = left
	while base > 1:
		format.append([{2:"Final",4:"Semi-finals",8:"Quarter-finals"}.get(base,"Round of %d"%base),2 if base == 4 and code in TWO_LEGS else 1])
		base /= 2
	var t := {"key":code,"name":title(code),"clubs":clubs,"days":[],"groups":[],"format":format,"rounds":[],"done":0,"winner":"","scorers":{},"lines":[]}
	_next_round(c,t,clubs)
	return t

## Ties of the next knockout round from the clubs that are still in it.
static func _next_round(c, t: Dictionary, clubs: Array) -> void:
	var number: int = t.rounds.size()
	var form: Array = t.format[number]
	var rng := _dice(c,[t.key,c.season,"round",number])
	var ties := []
	var rest := []
	if PLANS.has(t.key):
		# Already in the order of the bracket. The first named is the lower seed and
		# starts at home.
		for i in clubs.size()/2: ties.append([clubs[i*2],clubs[i*2+1]])
	else:
		var field := clubs.duplicate()
		if form[0] == "First round":
			# The best of last season come in later.
			var base := 1
			while base*2 < clubs.size(): base *= 2
			var spared := 2*base-clubs.size()
			rest = field.slice(0,spared)
			field = field.slice(spared)
		_shuffle(field,rng)
		for i in field.size()/2: ties.append([field[i*2],field[i*2+1]])
	t.rounds.append({"name":form[0],"legs":form[1],"rest":rest,"ties":ties.map(func(pair): return {"a":pair[0],"b":pair[1],"legs":[],"win":""})})

# ---- calendar ----

static func steps(t: Dictionary) -> int:
	var sum: int = PLANS[t.key].days if PLANS.has(t.key) else 0
	for form in t.format: sum += form[1]
	return sum

## Weeks of the career's league after which each step takes place.
static func weeks(c, t: Dictionary) -> Array:
	if PLANS.has(t.key): return _spread(PLANS[t.key].weeks,c.rounds(),[])
	var busy := []
	var me := own(c)
	var now := edition(c)
	for key in PLANS:
		if me != "" and now.has(key) and me in now[key].clubs: busy = _spread(PLANS[key].weeks,c.rounds(),[])
	var shares := []
	var at := [.95,.80,.68,.55,.40,.27]
	for i in t.format.size():
		var form: Array = t.format[-1-i]
		if form[1] == 2: shares.push_front(at[i]+.05)
		shares.push_front(at[i])
	return _spread(shares,c.rounds(),busy)

static func _spread(shares: Array, rounds: int, busy: Array) -> Array:
	var out := []
	var last := 0
	for f in shares:
		var w := maxi(last+1,roundi(f*rounds))
		while w in busy and w < rounds: w += 1
		out.append(w)
		last = w
	var limit := rounds
	for i in range(out.size()-1,-1,-1):
		out[i] = mini(out[i],limit)
		limit = out[i]-1
	return out

## [matchday or -1, round, leg] of a step.
static func locate(t: Dictionary, step: int) -> Array:
	var days: int = PLANS[t.key].days if PLANS.has(t.key) else 0
	if step < days: return [step,-1,0]
	step -= days
	for r in t.format.size():
		if step < t.format[r][1]: return [-1,r,step]
		step -= t.format[r][1]
	return [-1,-1,0]

static func stage(t: Dictionary, step: int) -> String:
	var at := locate(t,step)
	if at[0] >= 0: return "Matchday %d"%(at[0]+1)
	return {"Quarter-finals":"Quarter-final","Semi-finals":"Semi-final","Play-offs":"Play-off"}.get(t.format[at[1]][0],t.format[at[1]][0])

# ---- tables ----

static func table(t: Dictionary, group := -1) -> Array:
	if t.has("standing"): return t.standing[maxi(0,group)]
	var clubs: Array = t.clubs if group < 0 else t.groups[group]
	var rows := {}
	for i in clubs.size(): rows[clubs[i]] = {"club":clubs[i],"seed":i,"played":0,"wins":0,"draws":0,"losses":0,"gf":0,"ga":0,"gd":0,"pts":0}
	for day in t.days:
		for g in day:
			if g.size() < 4: continue
			for side in 2:
				if not rows.has(g[side]): continue
				var row: Dictionary = rows[g[side]]
				var gap: int = g[2+side]-g[3-side]
				row.played += 1
				row.gf += g[2+side]
				row.ga += g[3-side]
				row.gd += gap
				row.wins += int(gap > 0)
				row.draws += int(gap == 0)
				row.losses += int(gap < 0)
				row.pts += 3 if gap > 0 else 1 if gap == 0 else 0
	var out := rows.values()
	out.sort_custom(func(a,b):
		for key in ["pts","gd","gf","wins"]: if a[key] != b[key]: return a[key] > b[key]
		return a.seed < b.seed)
	return out

static func scorers(t: Dictionary, count := 10) -> Array:
	if t.has("top"): return t.top.slice(0,count)
	var rows := []
	for id in t.scorers: rows.append([id]+t.scorers[id])
	rows.sort_custom(func(a,b): return a[3] > b[3] if a[3] != b[3] else a[0] < b[0])
	return rows.slice(0,count)

# ---- fixtures of the career's club ----

## The game of the club in the current step, as a reference to change.
static func _game(t: Dictionary, me: String):
	var at := locate(t,t.done)
	if at[0] >= 0:
		for g in t.days[at[0]]: if me in [g[0],g[1]]: return g
	elif at[1] >= 0 and at[1] < t.rounds.size():
		for tie in t.rounds[at[1]].ties: if me in [tie.a,tie.b]: return tie
	return null

## The match the club can play this week in a competition, or {}.
static func fixture(c, key: String) -> Dictionary:
	var t: Dictionary = edition(c).get(key,{})
	var me := own(c)
	if t.is_empty() or t.winner != "" or me == "" or me not in t.clubs or not c.match_plan().minutes and not c.Keeper.cup_night(c,PLANS.has(t.key)): return {}
	var due := weeks(c,t)
	if t.done >= due.size() or due[t.done] != c.week: return {}
	return describe(c,t,me)

static func describe(c, t: Dictionary, me: String) -> Dictionary:
	var game = _game(t,me)
	if game == null: return {}
	var at := locate(t,t.done)
	var home := ""
	var away := ""
	var carry := [0,0]
	var legs := 1
	if game is Array:
		if game.size() > 2: return {}
		home = game[0]
		away = game[1]
	else:
		legs = t.format[at[1]][1]
		if game.legs.size() > at[2]: return {}
		home = game.a if at[2] == 0 else game.b
		away = game.b if at[2] == 0 else game.a
		if at[2] == 1: carry = game.legs[0].duplicate() if game.a == me else [game.legs[0][1],game.legs[0][0]]
	var other := away if home == me else home
	var seat: Array = places(c).get(other,[])
	if seat.is_empty(): return {}
	var last: bool = at[1] >= 0 and t.format[at[1]][0] == "Final"
	return {"tour":t.key,"key":t.name,"away":home != me,"opponent":club(c,other),"id":c.Universe.keys.find(other),
		"roster":seat[0].rosters[seat[1]],"stage":stage(t,t.done),"leg":at[2]+1 if legs == 2 else 0,"carry":carry,
		"decider":at[1] >= 0 and at[2] == legs-1,"final":last,"ground":stadium(c,t) if last else ""}

## Every match that waits this week.
static func due(c) -> Array:
	var out := []
	for key in edition(c):
		if own(c) not in edition(c)[key].clubs: continue
		var f := fixture(c,key)
		if not f.is_empty(): out.append(f)
	return out

## What comes next in a competition for the club, with the week, or {}.
static func upcoming(c, t: Dictionary) -> Dictionary:
	var me := own(c)
	if me == "" or t.winner != "" or me not in t.clubs: return {}
	var when := weeks(c,t)
	for step in range(t.done,when.size()):
		var at := locate(t,step)
		if at[0] >= 0:
			for g in t.days[at[0]]:
				if me in [g[0],g[1]] and g.size() == 2: return {"week":when[step],"stage":stage(t,step),"other":g[1] if g[0] == me else g[0],"home":g[0] == me}
		elif at[1] < t.rounds.size():
			for tie in t.rounds[at[1]].ties:
				if me in [tie.a,tie.b] and tie.legs.size() <= at[2]:
					return {"week":when[step],"stage":stage(t,step),"other":tie.b if tie.a == me else tie.a,"home":(tie.a == me) == (at[2] == 0)}
			if me in t.rounds[at[1]].rest: return {"week":when[mini(when.size()-1,step+1)],"stage":t.format[at[1]+1][0],"other":"","home":true}
		elif alive(t,me): return {"week":when[step],"stage":stage(t,step),"other":"","home":true}
		else: return {}
	return {}

## Still in the competition?
static func alive(t: Dictionary, key: String) -> bool:
	if key not in t.clubs: return false
	if t.winner != "": return t.winner == key
	if t.rounds.is_empty(): return true
	var last: Dictionary = t.rounds.back()
	if key in last.rest: return true
	for tie in last.ties: if key in [tie.a,tie.b]: return tie.win in ["",key]
	return false

static func stadium(c, t: Dictionary) -> String:
	if STAGES.has(t.key): return STAGES[t.key][(c.season-1)%STAGES[t.key].size()]
	# National finals are played at the biggest ground of the country, by last season's table.
	var grounds := preload("res://world/grounds.gd")
	for key in t.clubs: if grounds.NAMES.get(key,"") in grounds.LARGE: return key
	return t.clubs[0]

# ---- results ----

static func _goals(rng: RandomNumberGenerator, mine: float, theirs: float, at_home: bool, share := 1.0) -> int:
	var mean := clampf(1.28*exp((mine-theirs)*.045)+(.24 if at_home else 0.0),.15,5.5)*share
	# Knuth's way to draw from a Poisson distribution.
	var limit := exp(-mean)
	var product := rng.randf()
	var n := 0
	while product > limit and n < 9:
		n += 1
		product *= rng.randf()
	return n

## Goals of a simulated side go to those who are likely to score.
static func _credit(t: Dictionary, key: String, seat: Array, goals: int, rng: RandomNumberGenerator, without := -1) -> void:
	const SHARE := {"GK":0.0,"CB":.35,"LB":.4,"RB":.4,"DM":.5,"CM":1.0,"AM":1.9,"LW":2.3,"RW":2.3,"ST":3.6}
	var squad: Array = seat[0].rosters[seat[1]].slice(0,11)
	var sum := 0.0
	var parts := []
	for p in squad:
		var part: float = 0.0 if p.id == without else SHARE.get(p.position,1.0)*exp((p.rating-75)*.05)
		parts.append(part)
		sum += part
	for g in goals:
		var roll := rng.randf()*sum
		for i in squad.size():
			roll -= parts[i]
			if roll < 0:
				_count(t,squad[i].id,squad[i].name,key,1)
				break

static func _count(t: Dictionary, id: int, name: String, key: String, goals: int) -> void:
	if goals <= 0: return
	var row: Array = t.scorers.get_or_add(id,[name,key,0])
	row[1] = key
	row[2] += goals

## All steps up to this week. The club's own match may have been played already.
static func advance(c) -> void:
	if c.background or waiting(c): return
	if edition(c).is_empty(): draw(c)
	var map := places(c)
	for t in edition(c).values():
		var when := weeks(c,t)
		while t.winner == "" and t.done < when.size() and when[t.done] <= c.week: _step(c,t,map)

static func _step(c, t: Dictionary, map: Dictionary) -> void:
	var at := locate(t,t.done)
	var me := own(c)
	if at[0] >= 0:
		for i in t.days[at[0]].size():
			var g: Array = t.days[at[0]][i]
			if g.size() > 2: continue
			var rng := _dice(c,[t.key,c.season,t.done,i])
			var x := power(c,map[g[0]])
			var y := power(c,map[g[1]])
			g.append(_goals(rng,x,y,true))
			g.append(_goals(rng,y,x,false))
			for side in 2: _share(c,t,g[side],g[1-side],g[2+side],g[3-side],map,rng,me)
		t.done += 1
		if at[0]+1 == PLANS[t.key].days: _to_knockout(c,t)
		return
	var round_now: Dictionary = t.rounds[at[1]]
	for i in round_now.ties.size():
		var tie: Dictionary = round_now.ties[i]
		if tie.legs.size() > at[2]: continue
		var rng := _dice(c,[t.key,c.season,t.done,i])
		var x := power(c,map[tie.a])
		var y := power(c,map[tie.b])
		var single: bool = round_now.legs == 1
		var neutral: bool = round_now.name == "Final"
		var leg := [_goals(rng,x,y,at[2] == 0 and not neutral),_goals(rng,y,x,at[2] == 1 and not neutral)]
		tie.legs.append(leg)
		if at[2] == round_now.legs-1 and _level(tie):
			tie.aet = true
			leg[0] += _goals(rng,x,y,false,.33)
			leg[1] += _goals(rng,y,x,false,.33)
			if _level(tie):
				var kicks := [rng.randi_range(3,5),rng.randi_range(2,4)]
				if kicks[0] == kicks[1]: kicks[1] -= 1
				if rng.randf() < .5-(x-y)*.008: kicks.reverse()
				tie.pens = kicks
		if at[2] == round_now.legs-1: _decide(tie)
		_share(c,t,tie.a,tie.b,leg[0],leg[1],map,rng,me,tie)
		_share(c,t,tie.b,tie.a,leg[1],leg[0],map,rng,me,tie)
	t.done += 1
	if at[2] == round_now.legs-1: _close(c,t)

static func _level(tie: Dictionary) -> bool:
	var sum := 0
	for leg in tie.legs: sum += leg[0]-leg[1]
	return sum == 0

static func _decide(tie: Dictionary) -> void:
	var sum := 0
	for leg in tie.legs: sum += leg[0]-leg[1]
	if sum == 0: sum = tie.pens[0]-tie.pens[1]
	tie.win = tie.a if sum > 0 else tie.b

## A simulated result, seen from one side: goals for the scorers, and for the
## created player if this is the club.
static func _share(c, t: Dictionary, key: String, other: String, scored: int, conceded: int, map: Dictionary, rng: RandomNumberGenerator, me: String, tie := {}) -> void:
	if key != me:
		_credit(t,key,map[key],scored,rng)
		return
	if c.mode != "player":
		_credit(t,key,map[key],scored,rng)
		_result(c,t,key,other,scored,conceded,tie,{})
		return
	var p: Dictionary = c.squad()[9]
	var minutes: int = 90 if c.Keeper.cup_night(c,PLANS.has(t.key)) else c.match_plan().minutes
	var line := {"played":false,"appeared":minutes > 0,"goals":0,"assists":0}
	if minutes > 0:
		var part: float = c.Development.goal_share(c.Roles.today(c))*.36*minutes/90.0
		for i in scored:
			var roll := rng.randf()
			if roll < part: line.goals += 1
			elif roll < part+.16*minutes/90.0: line.assists += 1
	if minutes > 0 and c.Keeper.mine(c):
		var hands: Dictionary = c.Keeper.guess(hash([c.season,c.week,t.key,t.done]),scored,conceded,c.skill,minutes)
		line.merge(c.Keeper.words(hands))
		line.rating = hands.rating
	_count(t,p.id,p.name,key,line.goals)
	_credit(t,key,map[key],scored-line.goals,rng,p.id)
	_result(c,t,key,other,scored,conceded,tie,line)

## Book the match the person at the keyboard has played. score is own goals, goals
## against, own goals of the player and assists.
static func book(c, f: Dictionary, score: Array, pens: Array, game = null) -> void:
	var t: Dictionary = edition(c)[f.tour]
	var me := own(c)
	var g = _game(t,me)
	var other := ""
	var tie := {}
	if g is Array:
		other = g[1] if g[0] == me else g[0]
		g.append_array([score[0],score[1]] if g[0] == me else [score[1],score[0]])
	else:
		tie = g
		other = tie.b if tie.a == me else tie.a
		tie.legs.append([score[0],score[1]] if tie.a == me else [score[1],score[0]])
		if game and game.extra_period: tie.aet = true
		if f.decider:
			if not pens.is_empty(): tie.pens = pens.duplicate() if tie.a == me else [pens[1],pens[0]]
			_decide(tie)
	if game and game.lineup.size() == 22:
		for i in 22: _count(t,game.lineup[i].id,game.lineup[i].name,me if i < 11 else other,game.stats[i].goals)
	var line := {"played":true,"appeared":true,"goals":score[2],"assists":score[3]}
	if game:
		var row: Dictionary = game.stats[game.STAR]
		if c.Keeper.mine(c): line.merge(c.Keeper.words(row))
		line.merge({"rating":float(row.rating),"red":row.reds > 0,"missed":row.pens > row.pen_goals,"best":row.get("motm",false)})
	_result(c,t,me,other,score[0],score[1],tie,line if c.mode == "player" else {})

## What a result means for the career: the record, money, trust and the news.
static func _result(c, t: Dictionary, me: String, other: String, scored: int, conceded: int, tie: Dictionary, line: Dictionary) -> void:
	var at := locate(t,t.done)
	var last: bool = at[1] >= 0 and t.format[at[1]][0] == "Final"
	var over: bool = tie.get("win","") != ""
	var gap := signi(scored-conceded)
	var won: bool = tie.win == me if over else gap > 0
	var prize: int = PLANS[t.key].prize if PLANS.has(t.key) else 1
	var cash := 0
	if at[0] >= 0: cash = 60000*prize*(2 if gap > 0 else 1 if gap == 0 else 0)
	elif over and won: cash = 300000*prize*(3 if last else 1)
	c.budgets[c.club_id] = mini(30000000,c.budgets[c.club_id]+cash)
	if over and last: t.trophy = true	# the ceremony belongs to this club or its rival
	if line.is_empty():
		if over: c.Office.cup(c,won,last,t.name)
		if over: _tell(c,t,other,tie,won,last,{})
		return
	var p: Dictionary = c.squad()[9]
	line.merge({"player_id":p.id,"club":c.club,"opponent":club(c,other),"competition":t.name,"season":c.season,"week":c.week,
		"stage":stage(t,t.done),"leg":at[2]+1 if at[1] >= 0 and t.format[at[1]][1] == 2 else 0,"gf":scored,"ga":conceded,
		"won":won,"draw":gap == 0 and not over,"over":over,"title":false})
	if tie.has("pens") and over: line.kicks = tie.pens.duplicate() if tie.a == me else [tie.pens[1],tie.pens[0]]
	t.lines.append(line)
	if line.appeared:
		c.earnings += c.wage+(c.wage/4)*line.goals
		c.trust = clampi(c.trust+(1 if gap > 0 else 0)+mini(2,line.goals)+(c.Keeper.points(line) if line.has("keeper") else 0),0,100)
		if line.has("keeper"): c.Keeper.enter(c,line)
	if last and won:
		# A medal for the final, or for having helped on the way there.
		line.title = line.appeared or t.lines.filter(func(l): return l.appeared).size() >= 3
	if over: _tell(c,t,other,tie,won,last,line)
	if line.appeared:
		c.Chronicle.note(c,"cup",line)
		c._check_objective()
	c.Life.after(c,{"opponent":line.opponent,"gf":scored,"ga":conceded,"goals":line.goals,"assists":line.assists,"minutes":90 if line.appeared else 0,
		"rating":line.get("rating",clampf(6.4+line.goals+line.assists*.7+gap*.3,1,10)),"cup":true,"cup_name":t.name,"stage":line.stage,"leg":line.leg,"over":over,"won":over and won,"won_cup":last and won,"final":last,
		"pens":tie.has("pens"),"red":line.get("red",false),"missed":line.get("missed",false),"best":line.get("best",false),"played":line.played,"europe":PLANS.has(t.key)}.merged({"keeper":true,"clean":line.clean,"saves":line.saves,"pen_saves":line.pen_saves,"conceded":conceded} if line.has("keeper") else {}))

static func _tell(c, t: Dictionary, other: String, tie: Dictionary, won: bool, last: bool, line: Dictionary) -> void:
	var name := club(c,other)
	var how := " on penalties" if tie.has("pens") else " after extra time" if tie.get("aet",false) else ""
	if last:
		if won:
			c.Legacy._story(c,"%s lifts the %s with %s!"%[c.squad()[9].name,t.name,c.club] if line.get("title",false) else "%s wins the %s against %s%s."%[c.club,t.name,name,how])
			if line.get("title",false): c.Pathway.milestone(c,t.name+" winner")
		else: c.Legacy._story(c,"%s lose the %s final to %s%s."%[c.club,t.name,name,how])
		return
	var next: String = t.format[locate(t,t.done)[1]+1][0].to_lower()
	c.Legacy._story(c,"%s knock %s out of the %s%s and reach the %s."%[c.club,name,t.name,how,next] if won else "%s are out of the %s. %s go through%s."%[c.club,t.name,name,how])

static func _to_knockout(c, t: Dictionary) -> void:
	var plan: Dictionary = PLANS[t.key]
	var me := own(c)
	var field := []
	if plan.groups > 0:
		var firsts := []
		var seconds := []
		for g in plan.groups:
			var rows := table(t,g)
			firsts.append(rows[0].club)
			seconds.append(rows[1].club)
		# Winners meet the runners-up of the neighbouring group and are at home last.
		for g in plan.groups: field.append_array([seconds[g^1],firsts[g]])
		if plan.groups == 4: field = field.slice(0,2)+field.slice(4,6)+field.slice(2,4)+field.slice(6,8)
	else:
		var rows := table(t).map(func(r): return r.club)
		# Ninth to sixteenth against seventeenth to twenty-fourth.
		for i in [0,7,3,4,1,6,2,5]: field.append_array([rows[23-i],rows[8+i]])
	if me in t.clubs:
		var spot: int = table(t).find_custom(func(r): return r.club == me)+1 if plan.groups == 0 else 0
		var on: bool = me in field or plan.groups == 0 and spot <= 8
		var words := "%s go through to the knockout rounds of the %s."%[c.club,t.name] if on else "%s are out of the %s after the first phase."%[c.club,t.name]
		if plan.groups == 0 and spot <= 8: words = "%s finish %s in the %s and go straight to the round of 16."%[c.club,_nth(spot),t.name]
		elif plan.groups == 0 and on: words = "%s finish %s in the %s and go into the play-offs."%[c.club,_nth(spot),t.name]
		c.Legacy._story(c,words)
	_next_round(c,t,field)

static func _nth(n: int) -> String:
	return str(n)+("th" if n%100 in [11,12,13] else {1:"st",2:"nd",3:"rd"}.get(n%10,"th"))

## A round is over: the next draw, or the winner.
static func _close(c, t: Dictionary) -> void:
	var now: Dictionary = t.rounds.back()
	var through: Array = now.rest+now.ties.map(func(tie): return tie.win)
	if through.size() == 1:
		t.winner = through[0]
		return
	if t.key in ["Champions League","Europa League"] and now.name == "Play-offs":
		# The first eight of the table wait for the winners, first for sixteenth.
		var rows := table(t).map(func(r): return r.club)
		var field := []
		for i in 8: field.append_array([through[i],rows[[0,7,3,4,1,6,2,5][i]]])
		through = field
	elif PLANS.has(t.key) and through.size() > 2:
		# The better placed club has the second match at home.
		var rank := {}
		for g in maxi(1,t.groups.size()):
			var rows := table(t,g if t.groups.size() else -1)
			for i in rows.size(): rank[rows[i].club] = i*100-rows[i].pts
		for i in through.size()/2:
			if rank[through[i*2]] < rank[through[i*2+1]]:
				var x = through[i*2]
				through[i*2] = through[i*2+1]
				through[i*2+1] = x
	_next_round(c,t,through)

## Past seasons keep their table, the last rounds and the best scorers.
static func _file(_c, t: Dictionary) -> void:
	if t.has("top"): return
	t.top = scorers(t,10)
	t.scorers = {}
	if not t.days.is_empty():
		t.standing = [table(t)] if t.groups.is_empty() else range(t.groups.size()).map(func(g): return table(t,g))
		t.days = []
	if t.lines.is_empty() and not PLANS.has(t.key): t.rounds = t.rounds.slice(maxi(0,t.rounds.size()-3))

## Competitions of long ago that the career had no part in keep the final, the
## winner and the three best scorers.
static func shrink(t: Dictionary) -> void:
	if t.has("small") or not t.lines.is_empty() or t.winner == "": return
	t.small = true
	t.rounds = t.rounds.slice(-1)
	t.clubs = []
	for tie in (t.rounds[0].ties if t.rounds.size() else []): t.clubs.append_array([tie.a,tie.b])
	t.groups = []
	t.top = t.get("top",[]).slice(0,3)
	for field in ["standing","order","qualified","path","safe","finalists"]: t.erase(field)

# ---- news and honours ----

static func _announce(c, now: Dictionary) -> void:
	var me := own(c)
	for key in PLANS:
		if me == "" or not now.has(key) or me not in now[key].clubs: continue
		var t: Dictionary = now[key]
		var rivals := []
		for day in t.days:
			for g in day:
				if me in [g[0],g[1]]:
					var name := club(c,g[1] if g[0] == me else g[0])
					if name not in rivals: rivals.append(name)
		var words: String = ", ".join(rivals.slice(0,-1))+" and "+rivals.back()
		c.Legacy._story(c,"%s will meet %s in the %s."%[c.club,words,key])
		if c.mode == "player": c.Inbox.send(c,"draw "+key,key+" draw","You will meet "+words+".","Cups")

## Everything won so far, newest first: name, kind for the shape of the trophy,
## season, club and a line about the final.
static func honours(c) -> Array:
	var out := []
	var player: bool = c.mode == "player"
	var p: Dictionary = c.squad()[9]
	for season in c.legacy.get("cups",{}):
		for t in c.legacy.cups[season].values():
			if player:
				for line in t.lines:
					if line.title and line.player_id == p.id:
						out.append({"name":t.name,"kind":t.key if PLANS.has(t.key) else "cup","season":season,"club":line.club,
							"note":"%d–%d against %s%s"%[line.gf,line.ga,line.opponent," on penalties" if line.has("kicks") else ""],
							"goals":t.lines.reduce(func(sum,l): return sum+l.goals,0)})
			elif t.winner != "" and t.winner == c.Office.club_in(c,season):
				var tie: Dictionary = t.rounds.back().ties[0]
				var mine := 0 if tie.a == t.winner else 1
				out.append({"name":t.name,"kind":t.key if PLANS.has(t.key) else "cup","season":season,"club":club(c,t.winner),
					"note":"%d–%d against %s%s"%[tie.legs[-1][mine],tie.legs[-1][1-mine],club(c,tie.b if mine == 0 else tie.a)," on penalties" if tie.has("pens") else ""]})
	for year in c.season_log:
		if year.rank == 1: out.append({"name":"League title","kind":"league","season":year.season,"club":year.club,"note":"%d points, %d wins"%[year.pts,year.wins],"goals":year.get("goals",0)})
	for season in c.cups:
		for key in c.cups[season]:
			var cup: Dictionary = c.cups[season][key]
			for line in cup.get("internationals",[]):
				if player and line.title: out.append({"name":key,"kind":"World Cup" if key == "World Cup" else "nations","season":season,"club":line.nation,"note":"Final against "+line.opponent,"goals":line.goals})
			for line in cup.get("club_results",[]):
				if player and line.title and line.player_id == p.id:
					out.append({"name":"Champions League" if key == "Champions League" else title(country(key)),"kind":"Champions League" if key == "Champions League" else "cup","season":season,"club":line.club,
						"note":"%d–%d against %s"%[line.gf,line.ga,line.opponent],"goals":line.goals})
	out.append_array(preload("res://career/youth.gd").honours(c))
	out.sort_custom(func(a,b): return a.season > b.season)
	return out

## The player's matches in all competitions here, newest first.
static func record(c) -> Array:
	var out := []
	for season in c.legacy.get("cups",{}):
		for t in c.legacy.cups[season].values(): out.append_array(t.lines)
	return out

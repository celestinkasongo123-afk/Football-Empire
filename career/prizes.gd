extends RefCounted
## All awards of the football year. data/awards.json lists them with their real rules
## and winners; this script judges them for every season of a career.
##
## League awards are judged when a season ends (`legacy.prizes`, stays with the league),
## everything beyond a league early in the next one (`legacy.crowns`, goes with the
## career). Four evenings hand them over: `legacy.nights[season][show]`. What the player
## has won is kept in `legacy.won`.

const Tour = preload("res://career/tournaments.gd")
const Youth = preload("res://career/youth.gd")
const Nations = preload("res://career/nations.gd")
const Life = preload("res://career/life.gd")
const OWN := 10
## Show, share of the season after which it takes place, where, and a colour theme.
const SHOWS := {
	"league":{"name":"Awards Night","at":0.0,"main":"","cities":[]},
	"uefa":{"name":"UEFA Awards","at":.055,"main":"uefa_player","cities":["Monaco","Nyon","Istanbul","Monaco","Athens"]},
	"ballon":{"name":"Ballon d'Or","at":.16,"main":"ballon","cities":["Paris","London","Paris","Milan","Paris","Madrid"]},
	"best":{"name":"The Best FIFA Awards","at":.42,"main":"best","cities":["Zurich","Doha","London","Paris","Milan","New York"]},
}
const LEAGUE_NIGHTS := {"en.1":["Premier League Awards","London"],"en.2":["EFL Awards","London"],"en.4":["EFL Awards","London"],"es.1":["La Liga Awards","Madrid"],"de.1":["Bundesliga Awards","Berlin"],"it.1":["Serie A Awards","Milan"],"fr.1":["Trophées UNFP","Paris"],
	"nl.1":["Eredivisie Awards","Utrecht"],"pt.1":["Liga Portugal Awards","Porto"],"br.1":["Prêmio Brasileirão","Rio de Janeiro"],"be.1":["Pro League Awards","Brussels"],"sco.1":["PFA Scotland Awards","Glasgow"],"at.1":["Bundesliga Gala","Vienna"],"at.2":["Bundesliga Gala","Vienna"],"gr.1":["PSAPP Awards","Athens"],"tr.1":["Süper Lig Awards","Istanbul"],
	"ar.1":["Liga Profesional Awards","Buenos Aires"],"jp.1":["J.League Awards","Yokohama"],"cn.1":["Super League Awards","Shanghai"],"mx.1":["Balón de Oro Gala","Mexico City"],"co.1":["Premios Primera A","Bogotá"],"ma.1":["Botola Awards","Casablanca"],"dz.1":["Ligue 1 Awards","Algiers"],"eg.1":["Premier League Awards","Cairo"]}
## Awards without an evening are announced after this share of the season.
const NEWS_AT := {"shoe":.03,"asia":.24,"asia_abroad":.24,"golden_foot":.30,"golden_boy":.34,"africa":.37,"concacaf":.46,"samerica":.50}
const HOME := {"ar.1":"South America","br.1":"South America","co.1":"South America","mx.1":"North America","jp.1":"Asia","cn.1":"Asia","ma.1":"Africa","dz.1":"Africa","eg.1":"Africa"}
const COUNTED := ["goals","assists","clean","ratio","shoe","scorer","cup_goals"]
const KEEP := 5	# nominees that are remembered

static var book := []
static var by_id := {}

static func _load() -> void:
	if not book.is_empty(): return
	book = JSON.parse_string(FileAccess.get_file_as_string("res://data/awards.json")).awards
	for a in book: by_id[a.id] = a

static func info(id: String) -> Dictionary:
	_load()
	return by_id.get(id,{})

## The awards of a league. Leagues without a list of their own have common ones.
static func of_league(key: String) -> Array:
	_load()
	var own := book.filter(func(a): return a.where == key)
	return own if own.size() else book.filter(func(a): return a["where"] == "*")

## The awards that go beyond a league.
static func beyond() -> Array:
	_load()
	return book.filter(func(a): return a["where"] in ["world","Europe","Champions League","nations"])

## Needs players from other leagues as well, so it waits for the new season.
static func _late(a: Dictionary) -> bool: return a.has("plus") or a.get("anywhere",false)

static func year(season: int) -> int: return 2026+season
static func span(season: int) -> String: return "%d–%02d"%[2025+season,(2026+season)%100]
static func area(league: String) -> String: return HOME.get(league,"Europe")
static func me(c) -> int: return OWN

# ---- judging ----

static func _slim(row: Dictionary) -> Dictionary:
	var out := {}
	for field in ["id","name","club","nation","position","goals","assists","clean","apps","rating","age","coach","place","votes","value","won","what","photo","against","shirt","stage","europe","club_prize"]:
		if row.has(field): out[field] = row[field]
	return out

static func _short(row: Dictionary) -> Dictionary:
	var out := {}
	for field in ["id","name","club","position","goals","assists","clean","rating","coach","place","votes","value","won","stage","europe"]: if row.has(field): out[field] = row[field]
	if out.has("value"): for field in ["goals","assists","clean","rating"]: out.erase(field)
	if out.has("place"): for field in ["goals","assists","clean","rating","position"]: out.erase(field)
	return out

static func _group(position: String) -> String: return Nations.KIND.get(position,"MID")

## Who can win an award at all.
static func _open_to(a: Dictionary, row: Dictionary) -> bool:
	var group := _group(row.position)
	match a.rule:
		"keeper","ratio","clean","cup_keeper": if group != "GK": return false
		"defender": if group != "DEF": return false
		"midfielder": if group != "MID": return false
		"forward": if group != "FWD": return false
		"young","rookie","cup_young": if row.age > a.age: return false
		"veteran": if row.age < a.age: return false
	if a.rule == "rookie" and row.get("seasons",1) > 1: return false
	if a.has("nation") and row.nation != a.nation: return false
	if a.has("confederation"):
		if Youth.region(row.nation) != a.confederation: return false
		if a.has("home") and (area(row.get("key","")) == a.confederation) != a.home: return false
	return true

## Nominees of one award, the winners first and marked.
static func pick(c, a: Dictionary, season: int, pool: Array, more := {}) -> Array:
	var rng := Tour._dice(c,["prize",a.id,season])
	var rows := []
	for row in pool:
		if not _open_to(a,row): continue
		if a.get("once",false) and _had(c,a,row,season): continue
		var line: Dictionary = row.duplicate()
		var value := 0.0
		match a.rule:
			"goals": value = row.goals
			"assists": value = row.assists
			"clean": value = row.clean
			"shoe": value = row.goals*preload("res://career/awards.gd").SHOE.get(row.get("key",""),0.0)
			"scorer": value = row.goals+row.get("more_goals",0)
			"cup_goals": value = row.get("cup_goals",0)
			"ratio":
				if row.get("kept",0) < maxi(8,int(a.share*more.get("rounds",38))): continue
				value = -float(row.get("conceded",99))/row.kept
			"cup","cup_young","cup_keeper":
				value = row.score*.35+row.get("cup_goals",0)*2.2+row.get("cup_glory",0.0)
				line.stage = row.get("cup_stage","")
				line.europe = row.get("cup_goals",0)
			"veteran": value = row.level*1.4+(row.age-28)*2.6+row.score*.30+rng.randf_range(-4,4)
			_:
				value = row.score+rng.randf_range(-2.6,2.6)
				match a.get("votes",""):
					# Who votes makes a difference.
					"players": value += (row.level-80)*.45
					"fans": value += row.goals*.16+(row.level-80)*.3
					"press": value += 2.5 if row.get("title",false) else 0.0
					"coaches": value += (row.rating-7.0)*7.0
					"data": value += (row.rating-7.0)*16.0
		if a.rule in COUNTED and a.rule != "ratio" and value <= 0: continue
		line.value = value
		rows.append(line)
	rows.sort_custom(func(x,y): return x.value > y.value if not is_equal_approx(x.value,y.value) else x.score > y.score if x.score != y.score else x.id < y.id)
	rows = rows.slice(0,maxi(3,a.get("nominees",KEEP)))
	if rows.is_empty(): return []
	var first: float = rows[0].value
	# Where numbers decide, the same number wins as well.
	for row in rows: if row == rows[0] or a.rule in COUNTED and is_equal_approx(row.value,first): row.won = true
	if a.rule not in COUNTED:
		# Even a great favourite leaves some votes to the others.
		var weigh := func(row): return exp((row.value-first)/17.0) if a.id == "ballon" else exp(maxf(row.value-first,-24.0)/11.0)
		var total := 0.0
		for row in rows: total += weigh.call(row)
		for row in rows:
			var share: float = weigh.call(row)/total
			row.votes = maxi(1,roundi(1980.0*share)) if a.id == "ballon" else maxi(1,roundi(100.0*share))
			row.erase("value")
	elif a.rule == "ratio": for row in rows: row.value = snappedf(-row.value,.01)
	return rows.map(_slim)

static func _had(c, a: Dictionary, row: Dictionary, season: int) -> bool:
	for past in a.get("past",[]): if past[1] == row.name: return true
	for old in c.legacy.get("crowns",{}):
		if old < season and winners(c.legacy.crowns[old].get(a.id,[])).any(func(r): return r.id == row.id): return true
	return false

static func winners(rows: Array) -> Array: return rows.filter(func(r): return r.get("won",false))

## Eleven players, one for each position.
static func _eleven(a: Dictionary, pool: Array) -> Array:
	var Awards = preload("res://career/awards.gd")
	var out := []
	var used := {}
	for place in Awards.ELEVEN:
		for row in pool:
			if row.position in place[1] and not used.has(row.id):
				used[row.id] = true
				out.append(_slim(row.merged({"place":place[0],"won":true})))
				break
	return out

## The best managers of a league: who finished above the strength of the squad.
static func _benches(state, _season: int) -> Array:
	var strength := []
	for i in state.rosters.size():
		var sum := 0.0
		for k in 11: sum += state.rosters[i][k].rating
		strength.append([sum/11.0,i])
	strength.sort_custom(func(a,b): return a[0] > b[0])
	var seat := {}
	for i in strength.size(): seat[state.CLUBS[strength[i][1]]] = i
	var rows := []
	var order: Array = state.standings()
	for i in order.size():
		var team: Dictionary = order[i]
		var games: float = maxf(1,team.wins+team.draws+team.losses)
		var worth: float = (seat[team.name]-i)*1.25+(team.pts/games-1.4)*9.0+(6.0 if i == 0 else 2.0 if i < 4 else 0.0)
		rows.append(_bench(state,team.name,worth))
	rows.sort_custom(func(a,b): return a.score > b.score)
	return rows

static func _bench(state, club: String, worth: float) -> Dictionary:
	var ours: bool = state.mode == "manager" and not state.background and club == state.club and not state.Office.idle(state)
	return {"id":OWN if ours else -1-absi(hash(club))%1000000,"coach":true,"name":(state.manager_name if state.manager_name != "" else "You") if ours else "The manager","club":club,"score":worth,"nation":"","position":"","age":50}

## Turns figures into rows that can be judged. Called at the end of a season, before
## the figures are cleared.
static func season_over(state) -> void:
	var Awards = preload("res://career/awards.gd")
	var store: Dictionary = state.legacy
	var people := {}
	for squad in state.rosters: for p in squad: people[p.id] = p
	var champion: String = state.standings()[0].name
	var strength: float = Awards.level(state.rosters)
	var key: String = state.competition_key
	var pool := []
	for row in store.current.values():
		if row.apps < maxi(5,state.rounds()/5) and not (row.id == OWN and state.mode == "player" and row.apps > 3): continue
		var line: Dictionary = Awards._line(row,people.get(row.id,{}),row.club == champion)
		line.key = key
		line.seasons = store.lifetime.get(row.id,{}).get("seasons",1) if state.season > 1 else (1 if row.age <= 20 else 2)
		line.kept = row.get("kept",0)
		line.conceded = row.get("conceded",0)
		line.shirt = int(people.get(row.id,{}).get("shirt",people.get(row.id,{}).get("number",0)))
		line.score = Awards.worth(line,strength)
		pool.append(line)
	pool.sort_custom(func(a,b): return a.score > b.score if a.score != b.score else a.id < b.id)
	var out := {}
	var benches := _benches(state,state.season)
	var kept := 0
	for line in pool: kept = maxi(kept,line.kept)
	for a in of_league(key):
		if _late(a): continue
		match a.rule:
			"coach":
				var rows := benches.slice(0,3).map(func(r): return _slim(r))
				rows[0].won = true
				out[a.id] = rows
			"eleven": out[a.id] = _eleven(a,_judged(state,a,pool))
			_:
				var rows := pick(state,a,state.season,pool,{"rounds":mini(state.rounds(),int(kept/.70) if kept < state.rounds()*.7 else state.rounds())})
				if rows.size(): out[a.id] = rows
	var all: Dictionary = store.get_or_add("prizes",{})
	# Of older seasons only the winners are remembered.
	for season in all:
		for id in all[season].keys():
			if info(id).rule == "eleven": all[season].erase(id)
			else: all[season][id] = winners(all[season][id]).map(_short)
	# Leagues far away are remembered with fewer words.
	if state.background: for id in out: out[id] = out[id].slice(0,11 if info(id).rule == "eleven" else 3).map(_short)
	all[state.season] = out
	store.bench = benches.slice(0,2)
	if state.background: return
	# Awards of the player's own league: one evening for all that belong to it.
	var acts := []
	for a in of_league(key): if a.get("show","") == "league" and out.has(a.id): acts.append(a.id)
	acts.sort_custom(func(x,y): return _order(x) < _order(y))
	if acts.is_empty(): return
	var place: Array = LEAGUE_NIGHTS.get(key,[state.Universe.titles[state.league_id].get_slice(" • ",1) if " • " in state.Universe.titles[state.league_id] else state.Universe.titles[state.league_id],""])
	_nights(state,state.season)["league"] = {"open":true,"title":place[0] if LEAGUE_NIGHTS.has(key) else place[0]+" Awards","city":place[1],"key":key,"acts":acts,"rows":out.duplicate(true),"week":1}

static func _judged(c, a: Dictionary, pool: Array) -> Array:
	var rng := Tour._dice(c,["eleven",a.id,c.season])
	var out := pool.map(func(r): return r.merged({"score":r.score+rng.randf_range(-3.0,3.0)},true))
	out.sort_custom(func(x,y): return x.score > y.score if x.score != y.score else x.id < y.id)
	return out

## Small prizes first, the greatest last.
static func _order(id: String) -> int:
	var a := info(id)
	var first := {"assists":0,"clean":1,"ratio":1,"keeper":2,"defender":3,"midfielder":4,"forward":5,"goals":6,"young":7,"rookie":7,"goal":8,"coach":9,"club":9,"eleven":10,"best":14,"cup_keeper":0,"cup_goals":1,"cup_young":2,"cup":3,"scorer":5}
	if id in ["ballon","best","uefa_player"]: return 99
	return first.get(a.rule,5)*2+(1 if a.get("votes","") in ["players","fans"] else 0)

static func _nights(c, season: int) -> Dictionary: return c.Legacy.ready(c).get_or_add("nights",{}).get_or_add(season,{})
static func _crowns(c, season: int) -> Dictionary: return c.Legacy.ready(c).get_or_add("crowns",{}).get_or_add(season,{})

## What a player did in the Champions League and for the country.
static func _dress(c, season: int, pool: Array) -> void:
	var t: Dictionary = Tour.edition(c,season).get("Champions League",{})
	var goals := {}
	if not t.is_empty(): for row in Tour.scorers(t,60): goals[row[0]] = row[3]
	var glory := {}
	var stage := {}
	if t.get("winner","") != "" and not t.get("rounds",[]).is_empty():
		for i in mini(3,t.rounds.size()):
			for tie in t.rounds[-1-i].ties:
				for key in [tie.a,tie.b]:
					var club := Tour.club(c,key)
					if glory.get(club,0.0) >= [9.0,4.5,1.5][i]: continue
					glory[club] = [9.0,4.5,1.5][i]
					stage[club] = ["Reached the final","Reached the semi-final","Reached the quarter-final"][i]
		glory[Tour.club(c,t.winner)] = 15.0
		stage[Tour.club(c,t.winner)] = "Won the Champions League"
	var country := {}
	for key in Nations.edition(c,season):
		var cup: Dictionary = Nations.edition(c,season)[key]
		if cup.has("top") or cup.has("scorers"): for row in Tour.scorers(cup,40): country[row[0]] = country.get(row[0],0)+row[3]
	for line in pool:
		line.cup_goals = goals.get(line.id,0)
		line.cup_glory = glory.get(line.club,-30.0)
		line.cup_stage = stage.get(line.club,"")
		line.more_goals = line.cup_goals+country.get(line.id,0)

## Everything beyond the leagues for the season before.
static func judge(c, season: int) -> void:
	var Awards = preload("res://career/awards.gd")
	var pool: Array = Awards.candidates(c,season)
	if pool.size() < 11: return
	_dress(c,season,pool)
	var crowns := _crowns(c,season)
	var cup: bool = Tour.edition(c,season).get("Champions League",{}).get("winner","") != ""
	for a in beyond():
		if a["where"] == "Champions League" and not cup: continue
		var room := pool
		if a["where"] == "Europe" or a["where"] == "Champions League": room = pool.filter(func(r): return area(r.key) == "Europe")
		match a.rule:
			"coach": crowns[a.id] = _coaches(c,season,a)
			"club": crowns[a.id] = _clubs(c,season)
			"goal": crowns[a.id] = Awards._goals(c,season,pool,Tour._dice(c,["goal",season]))
			"eleven": crowns[a.id] = _eleven(a,pool)
			_:
				if a.rule in ["cup","cup_young","cup_keeper"]: room = room.filter(func(r): return r.cup_glory > -10.0)
				crowns[a.id] = pick(c,a,season,room)
		if crowns[a.id].is_empty(): crowns.erase(a.id)
		elif a.rule == "goal": crowns[a.id][0].won = true
	# Awards of a country that also look abroad.
	for a in book:
		if not _late(a): continue
		var room := pool.filter(func(r): return a.get("anywhere",false) or r.key == a["where"] or r.nation == a.get("plus",""))
		var rows := pick(c,a,season,room)
		if rows.size(): crowns[a.id] = rows
	var nights := _nights(c,season)
	for show in ["uefa","ballon","best"]:
		if nights.has(show): continue
		var acts := []
		for a in beyond(): if a.get("show","") == show and crowns.has(a.id): acts.append(a.id)
		acts.sort_custom(func(x,y): return _order(x) < _order(y))
		if acts.size() and SHOWS[show].main in acts: nights[show] = {"open":true,"title":SHOWS[show].name,"city":SHOWS[show].cities[season%SHOWS[show].cities.size()],"acts":acts,"week":week_of(c,show)}
	# Older seasons keep the winners, the great prize its first ten.
	for old in c.legacy.crowns:
		if old >= season: continue
		for id in c.legacy.crowns[old]: c.legacy.crowns[old][id] = c.legacy.crowns[old][id].slice(0,10) if id == "ballon" else winners(c.legacy.crowns[old][id])

static func _coaches(c, season: int, a: Dictionary) -> Array:
	var rng := Tour._dice(c,["bench",a.id,season])
	var glory: Dictionary = preload("res://career/awards.gd")._glory(c,season)
	var rows := []
	for state in [c]+c.world.values():
		if not c.Universe.ids[state.league_id].ends_with(".1"): continue
		for row in state.legacy.get("bench",[]):
			var line: Dictionary = row.duplicate()
			line.score = row.score*.5+preload("res://career/awards.gd").level(state.rosters)*.55+glory.club.get(row.club,0.0)*1.2+rng.randf_range(-2.0,2.0)
			rows.append(line)
	rows.sort_custom(func(x,y): return x.score > y.score)
	rows = rows.slice(0,5).map(_slim)
	if rows.size(): rows[0].won = true
	return rows

static func _clubs(c, season: int) -> Array:
	var glory: Dictionary = preload("res://career/awards.gd")._glory(c,season)
	var rows := []
	for state in [c]+c.world.values():
		var best: Dictionary = state.legacy.get("best",{})
		if best.get("season",0) != season: continue
		var done := {}
		for row in best.rows:
			if done.has(row.club): continue
			done[row.club] = true
			var worth: float = glory.club.get(row.club,0.0)*1.5+(12.0*best.strength/80.0 if row.title else 0.0)
			if worth > 3.0: rows.append({"id":-1-absi(hash(row.club))%1000000,"name":row.club,"club":row.club,"nation":"","position":"","club_prize":true,"score":worth})
	rows.sort_custom(func(x,y): return x.score > y.score if x.score != y.score else x.name < y.name)
	rows = rows.slice(0,5).map(_slim)
	if rows.size(): rows[0].won = true
	return rows

# ---- the calendar ----

static func week_of(c, show: String) -> int: return 1 if show == "league" else maxi({"uefa":2,"ballon":4,"best":6}[show],roundi(c.rounds()*SHOWS[show].at))
static func nominee_week(c) -> int: return maxi(3,roundi(c.rounds()*.09))
static func night(c, season: int, show: String) -> Dictionary: return c.legacy.get("nights",{}).get(season,{}).get(show,{})

## Nominees or winners of an award in a season of this career.
static func rows(c, id: String, season: int) -> Array:
	var where: Dictionary = c.legacy.get("crowns",{}).get(season,{})
	if where.has(id): return where[id]
	var n := night(c,season,"league")
	if n.get("rows",{}).has(id): return n.rows[id]
	var a := info(id)
	for state in [c]+c.world.values():
		if state.legacy.get("prizes",{}).get(season,{}).has(id): if a.get("where","") in ["*",state.competition_key]: return state.legacy.prizes[season][id]
	return []

## The evening of today that nobody has opened yet, or "".
static func tonight(c) -> String:
	if c.background or c.legacy.is_empty(): return ""
	var all: Dictionary = c.legacy.get("nights",{}).get(c.season-1,{})
	for show in ["league","uefa","ballon","best"]: if all.has(show) and all[show].open and all[show].week == c.week: return show
	return ""

static func open_rows(c, season: int, show: String) -> Array:
	var out := []
	for id in night(c,season,show).get("acts",[]): out.append([id,rows(c,id,season)])
	return out

## Whether the player (or the manager) is on one of the lists of an evening.
static func invited(c, show: String) -> bool:
	if show == "": return false
	for act in open_rows(c,c.season-1,show): if act[1].any(func(r): return r.id == OWN): return c.mode == "player" or act[1].any(func(r): return r.id == OWN and r.get("coach",false))
	return false

## Awards that are only announced, for a season: [id, week].
static func _notes(c) -> Array:
	var out := []
	for id in NEWS_AT: out.append([id,maxi(2,roundi(c.rounds()*NEWS_AT[id]))])
	for a in of_league(c.competition_key): if not a.has("show"): out.append([a.id,2 if _late(a) else 1])
	# A prize from home reaches somebody who plays abroad as well.
	for a in book: if _late(a) and a["where"] != c.competition_key and winners(rows(c,a.id,c.season-1)).any(func(r): return r.id == OWN): out.append([a.id,2])
	return out

## At the start of every round, after the calendar has moved on.
static func dawn(c) -> void:
	if c.background or c.legacy.is_empty() or c.season < 2: return
	adopt(c)
	var last: int = c.season-1
	var nights: Dictionary = c.legacy.get("nights",{}).get(last,{})
	if c.week >= 2 and Nations.summer(c).is_empty():
		if not c.legacy.get("crowns",{}).has(last) and c.week <= week_of(c,"best"):
			judge(c,last)
			nights = c.legacy.get("nights",{}).get(last,{})
	for show in nights:
		if nights[show].open and c.week > nights[show].week: close(c,last,show)
	for note in _notes(c):
		if c.week >= note[1] and c.week <= note[1]+2: announce(c,note[0],last)
	if nights.has("ballon") and nights.ballon.open and c.week >= nominee_week(c) and not nights.ballon.get("listed",false):
		nights.ballon.listed = true
		_nominate(c,last)
	var show := tonight(c)
	if show != "" and invited(c,show): c.Inbox.send(c,"gala "+show,nights[show].title+(" is tonight" if show != "best" else " are tonight"),"The car leaves at six%s. You are on the list. Your suit hangs ready in the wardrobe, and a few words in your pocket would not hurt."%(", "+nights[show].city if nights[show].city != "" else ""),"Awards")

static func _nominate(c, season: int) -> void:
	var News = preload("res://career/newsroom.gd")
	var ball := rows(c,"ballon",season)
	if ball.is_empty(): return
	var p: Dictionary = c.squad()[9]
	var mine: bool = c.mode == "player" and ball.any(func(r): return r.id == OWN)
	var show: Array = ball.filter(func(r): return r.id != OWN).map(func(r): return r.name).slice(0,8)
	show.shuffle()
	var n := night(c,season,"ballon")
	var x := {"t":"Ballon d'Or","c":ball[0].club,"p":ball[0].name,"who":ball[0].id,"d":"Among the names: %s."%Youth._list(show.slice(0,5)),"n":year(season)}
	if mine:
		x.merge({"p":p.name,"who":p.id,"c":c.club},true)
		News.file(c,"gala_named","%s is one of 30 nominees for the Ballon d'Or."%p.name,x)
		c.Inbox.send(c,"gala named","You are nominated for the Ballon d'Or","30 names in the whole world, and yours is one of them. The gala is in round %d in %s."%[n.week,n.city],"Awards")
		c.Pathway.milestone(c,"Nominated for the Ballon d'Or")
	else: News.file(c,"gala_list","The 30 nominees for the Ballon d'Or are known.",x)

## How a winner is described in a sentence.
static func figures(id: String, row: Dictionary) -> String:
	var a := info(id)
	match a.get("rule",""):
		"goals","cup_goals": return "%d goals"%row.value
		"scorer": return "%d goals for club and country"%row.value
		"assists": return "%d assists"%row.value
		"clean": return "%d clean sheets"%row.value
		"ratio": return "%.2f goals conceded per match"%row.value
		"shoe": return "%d goals, %s points"%[row.get("goals",0),str(snappedf(row.value,.5)).trim_suffix(".0")]
		"goal": return row.what.left(1).to_upper()+row.what.substr(1)
		"coach","club": return row.club
		"cup","cup_young","cup_keeper":
			# Only what happened in this competition counts here.
			var goals: int = row.get("europe",0)
			if row.get("stage","") != "": return row.stage+(", %d goal%s"%[goals,"" if goals == 1 else "s"] if goals > 0 else "")
	if row.get("position","") == "GK": return "%d clean sheets, average %.1f"%[row.get("clean",0),row.get("rating",0.0)]
	return "%d goals, %d assists, average %.1f"%[row.get("goals",0),row.get("assists",0),row.get("rating",0.0)]

static func label(row: Dictionary) -> String:
	return "The manager of "+row.club if row.get("coach",false) and row.id != OWN else row.name

## The player's own prize: remembered for good, with news, mail and what it means.
static func _win(c, id: String, season: int, row: Dictionary) -> void:
	var a := info(id)
	var won: Array = c.legacy.get_or_add("won",[])
	if won.any(func(w): return w.id == id and w.season == season): return
	won.push_front({"id":id,"season":season,"club":row.club,"note":figures(id,row) if a.rule != "eleven" else "One of eleven"})
	var wall: Dictionary = c.legacy.get("wall",{})
	if wall.get("season",0) == season and id in wall.get("ids",[]): won[0].photo = wall.photo
	if c.mode != "player": return
	var great: int = {"ballon":3,"best":3,"uefa_player":2,"pfa":2,"golden_boy":2,"shoe":2}.get(id,1)
	c.Pathway.milestone(c,"%s %d"%[a.name,year(season)])
	c.trust = mini(100,c.trust+great*2)
	if c.Life.active(c): Life.shift(c,{"fans":great*3-1,"mates":1 if great < 3 else 3,"press":great*4-1},"%s %d"%[a.name,year(season)])

static func _tell(c, id: String, season: int, rows_: Array, own_only := false) -> void:
	var News = preload("res://career/newsroom.gd")
	var a := info(id)
	var first := winners(rows_)
	if first.is_empty(): return
	var row: Dictionary = first[0]
	var mine: bool = c.mode == "player" and first.any(func(r): return r.id == OWN)
	if mine: row = first.filter(func(r): return r.id == OWN)[0]
	elif own_only: return
	if a.rule in ["eleven","club"] or row.get("coach",false): return
	var second: Array = rows_.filter(func(r): return not r.get("won",false))
	var x := {"t":"%s %d"%[a.name,year(season)],"p":row.name,"who":row.id,"c":row.club,"o":second[0].name if second.size() else "Nobody","n":row.get("votes",0),"d":a.text+" "+figures(id,row)+".","k":a.trophy}
	var wall: Dictionary = c.legacy.get("wall",{})
	var more := {"photo":wall.photo} if mine and wall.get("season",0) == season and id in wall.get("ids",[]) else {}
	News.file(c,"gala_ball" if id == "ballon" else "prize","%s wins the %s."%[row.name,a.name],x,more)

## An award without an evening. Told once.
static func announce(c, id: String, season: int) -> void:
	var told: Dictionary = c.legacy.get_or_add("told",{})
	var key := "%s %d"%[id,season]
	if told.has(key): return
	var list := rows(c,id,season)
	if list.is_empty(): return
	told[key] = true
	for old in told.keys(): if int(old.get_slice(" ",1)) < season-1: told.erase(old)
	var a := info(id)
	var first := winners(list)
	for row in first: if row.id == OWN and (c.mode == "player" or row.get("coach",false)):
		_win(c,id,season,row)
		c.Inbox.send(c,"prize "+id,"You win: "+a.name,a.text+" It was handed to you this morning, with a photographer waiting.","Awards")
	_tell(c,id,season,list)

## An evening is over, with or without the player in the hall.
static func close(c, season: int, show: String) -> void:
	var n := night(c,season,show)
	if n.is_empty() or not n.open: return
	n.open = false
	var News = preload("res://career/newsroom.gd")
	var names := []
	for act in open_rows(c,season,show):
		var a := info(act[0])
		for row in winners(act[1]):
			if row.id == OWN and (c.mode == "player" or row.get("coach",false)): _win(c,act[0],season,row)
			elif a.rule not in ["eleven","club"] and not row.get("coach",false) and names.size() < 4: names.append("%s (%s)"%[row.name,a.name])
	var main: String = n.acts[-1]
	for act in open_rows(c,season,show): _tell(c,act[0],season,act[1],act[0] != main)
	var place: int = rows(c,main,season).find_custom(func(r): return r.id == OWN)+1
	if c.mode == "player" and place > 1 and show == "ballon":
		var list := rows(c,main,season)
		c.Pathway.milestone(c,"%s in the Ballon d'Or"%Tour._nth(place))
		if c.Life.active(c): Life.shift(c,{"fans":2,"press":3},"%s in the Ballon d'Or"%Tour._nth(place))
		c.Inbox.send(c,"gala place","%s in the world"%Tour._nth(place),"%d votes. %s won it. There is another list next year."%[list[place-1].votes,list[0].name],"Awards")
	if show == "league" and names.size() > 0:
		var row: Dictionary = winners(rows(c,main,season))[0]
		News.file(c,"honours","%s: the winners."%n.title,{"t":n.title,"p":row.name if not row.get("coach",false) else names[0],"who":row.id,"c":row.club,"d":"The awards went to %s."%Youth._list(names),"k":info(main).trophy})
	if show == "league": n.erase("rows")	# they stay with the league

## A picture from the photo wall belongs to the prizes and to the stories about them.
static func pictured(c, ids: Array, season: int, file: String) -> void:
	for id in ids:
		for w in own(c): if w.id == id and w.season == season: w.photo = file
	c.legacy["wall"] = {"season":season,"ids":ids,"photo":file}
	for item in c.legacy.news: if item.get("kind","") in ["prize","gala_ball"] and item.get("x",{}).get("who",0) == OWN and ids.any(func(id): return item.x.t == "%s %d"%[info(id).name,year(season)]): item.photo = file

## A name that fits under a trophy.
static func brief(id: String) -> String:
	var name: String = info(id).name
	for part in ["Premier League ","Championship ","League Two ","La Liga ","Bundesliga ","Serie A ","Primeira Liga ","Liga Profesional ","Super League Greece ","Süper Lig ","Scottish Premiership ","Chinese Super League ","J.League ","UEFA Men's ","Champions League ","FIFA ","Eredivisie ","European ","Algerian Ligue 1 ","Egyptian Premier League ","Categoría Primera A ","Botola Pro ","Austrian 2. Liga ","Austrian Bundesliga "]:
		if name.begins_with(part) and name.length() > 22: name = name.trim_prefix(part)
	return {"best":"The Best","best_keeper":"The Best Goalkeeper","best_coach":"The Best Coach","pfa":"PFA Player of the Year","pfa_young":"PFA Young Player","pfas":"PFA Scotland Player","pfas_young":"PFA Scotland Young Player","capo":"Capocannoniere","de_player":"Footballer of the Year","asia_abroad":"Asian Player Abroad","samerica":"South American Player","be_player":"Belgian Player of the Year","aic":"Gran Galà Player","mx_balon":"Balón de Oro"}.get(id,name)

# ---- what the player owns ----

static func own(c) -> Array: return c.legacy.get("won",[])

## For the cabinet, in the shape of Tournaments.honours.
static func honours(c) -> Array:
	var out := []
	for w in own(c):
		var a := info(w.id)
		if not a.is_empty(): out.append({"name":a.name,"short":brief(w.id),"kind":a.trophy,"season":w.season,"club":w.club,"note":w.note,"personal":true,"prize":w.id})
	return out

static func count_of(c, id: String) -> int: return own(c).filter(func(w): return w.id == id).size()

## Winners of an award, the newest first: [year, name, club, own career?].
static func roll(c, id: String) -> Array:
	var a := info(id)
	var seasonal: bool = a.get("past",[]).size() > 0 and "–" in str(a.past[0][0])
	var out := []
	for season in range(c.season-1,0,-1):
		var list := rows(c,id,season)
		if hidden(c,id,season): continue
		for row in winners(list): if a.rule != "eleven": out.append([span(season) if seasonal else str(year(season)),label(row),row.club if not row.get("coach",false) else "",true,row.id == OWN and (c.mode == "player" or row.get("coach",false)),row.id])
	for row in a.get("past",[]): out.append([row[0],row[1],row[2] if row.size() > 2 else "",false,false,0])
	return out

## An envelope that is still closed.
static func hidden(c, id: String, season: int) -> bool:
	if season == c.season-1:
		for show in c.legacy.get("nights",{}).get(season,{}):
			var n: Dictionary = c.legacy.nights[season][show]
			if n.open and id in n.acts: return true
		for note in _notes(c): if note[0] == id and c.week < note[1]: return true
	return false

# ---- careers from 0.25.0 ----

## The first gala had one evening for everything. Its results become part of the new book.
static func adopt(c) -> void:
	var old: Dictionary = c.legacy.get("gala",{})
	if old.is_empty(): return
	for season in old:
		var g: Dictionary = old[season]
		var crowns := _crowns(c,season)
		var turn := func(list: Array, field := "") -> Array:
			var out := []
			for i in list.size():
				var row: Dictionary = list[i].duplicate()
				if i == 0: row.won = true
				if field != "": row.value = row.get(field,0)
				out.append(row)
			return out
		crowns["ballon"] = turn.call(g.ball)
		if g.keeper.size(): crowns["yashin"] = turn.call(g.keeper)
		if g.shoe.size(): crowns["shoe"] = turn.call(g.shoe,"points")
		if g.goal.size(): crowns["puskas"] = turn.call(g.goal)
		crowns["eleven"] = g.team.map(func(r): return r.merged({"won":true}))
		var acts := ["yashin","shoe","puskas","eleven","ballon"].filter(func(id): return crowns.has(id) and not crowns[id].is_empty())
		acts.sort_custom(func(x,y): return _order(x) < _order(y))
		_nights(c,season)["ballon"] = {"open":g.open,"title":"Ballon d'Or","city":g.city,"acts":acts,"week":week_of(c,"ballon"),"listed":true}
		if not g.open and c.mode == "player":
			for id in ["ballon","yashin","shoe","puskas"]:
				if crowns.has(id) and crowns[id][0].id == OWN: c.legacy.get_or_add("won",[]).append({"id":id,"season":season,"club":crowns[id][0].club,"note":figures(id,crowns[id][0]) if id != "ballon" else "%d votes"%crowns[id][0].votes})
			if crowns.eleven.any(func(r): return r.id == OWN): c.legacy.get_or_add("won",[]).append({"id":"eleven","season":season,"club":crowns.eleven.filter(func(r): return r.id == OWN)[0].club,"note":"One of eleven"})
	c.legacy.erase("gala")
	c.legacy.get_or_add("won",[]).sort_custom(func(x,y): return x.season > y.season)

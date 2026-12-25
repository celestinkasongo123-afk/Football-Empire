extends RefCounted
## Prizes beyond the league: the player of the month, and once a year the great
## night. After the summer everybody in the world is judged by the last season:
## the thirty for the Ballon d'Or, goalkeepers, the Golden Shoe, the team of the
## year and the goal of the year. Real marks of leagues and of the Champions
## League wait to be broken.

const Tour = preload("res://career/tournaments.gd")
const Youth = preload("res://career/youth.gd")
const Nations = preload("res://career/nations.gd")
const Life = preload("res://career/life.gd")
const MONTHS := ["January","February","March","April","May","June","July","August","September","October","November","December"]
const BALL := "Ballon d'Or"
const SHOE := {"en.1":2.0,"es.1":2.0,"de.1":2.0,"it.1":2.0,"fr.1":2.0,"nl.1":1.5,"pt.1":1.5,"be.1":1.5,"tr.1":1.5,"at.1":1.5,"gr.1":1.5,"sco.1":1.5}
## The eleven of the year: place on the pitch and who can stand there.
const ELEVEN := [["GK",["GK"]],["RB",["RB"]],["CB",["CB"]],["CB",["CB"]],["LB",["LB"]],["CM",["CM","DM"]],["DM",["DM","CM"]],["AM",["AM","CM"]],["RW",["RW"]],["ST",["ST"]],["LW",["LW"]]]
const CITIES := ["Paris","London","Milan","Madrid","Lisbon","Zurich","Vienna","Amsterdam"]
static var marks := {}

# ---- what a season is worth ----

## Best candidates of a league, kept before the figures of the season are cleared.
static func keep(c) -> void:
	var store: Dictionary = c.legacy
	var people := {}
	for squad in c.rosters: for p in squad: people[p.id] = p
	var champion: String = c.standings()[0].name
	var rows := []
	for row in store.current.values():
		if row.apps < 8 and not (row.id == 10 and c.mode == "player"): continue
		rows.append(_line(row,people.get(row.id,{}),row.club == champion))
	var strength := level(c.rosters)
	var out := []
	var take := func(list: Array): for row in list: if row not in out: out.append(row)
	rows.sort_custom(func(a,b): return worth(a,strength) > worth(b,strength))
	take.call(rows.slice(0,12))
	for kinds in [["GK"],["RB"],["LB"],["CB"],["CM","DM"],["AM"],["RW"],["LW"],["ST"]]: take.call(rows.filter(func(r): return r.position in kinds).slice(0,3 if "CB" in kinds or "CM" in kinds else 2))
	var scorers := rows.duplicate()
	scorers.sort_custom(func(a,b): return a.goals > b.goals)
	take.call(scorers.slice(0,3))
	if c.mode == "player" and not c.background: take.call(rows.filter(func(r): return r.id == 10))
	store.best = {"season":c.season,"strength":strength,"key":c.competition_key,"rows":out}

static func _line(row: Dictionary, p: Dictionary, title: bool) -> Dictionary:
	return {"id":row.id,"name":row.name,"club":row.club,"position":row.position,"age":row.age,"goals":row.goals,"assists":row.assists,"clean":row.clean,"apps":row.apps,
		"rating":snappedf(row.total_rating/maxi(1,row.apps),.01),"level":int(p.get("rating",70)),"nation":p.get("nation",""),"title":title}

static func level(rosters: Array) -> float:
	var sum := 0.0
	for squad in rosters: for i in 11: sum += squad[i].rating
	return sum/maxf(1,rosters.size()*11)

## A season in one number. Goals count more for those who seldom score them, and
## everything counts more in a strong league.
static func worth(row: Dictionary, strength: float) -> float:
	var m := clampf(.45+(strength-64.0)/28.0,.35,1.0)
	var role: String = Nations.KIND.get(row.position,"MID")
	var made: float = row.goals*{"GK":2.0,"DEF":1.9,"MID":1.3,"FWD":1.0}[role]+row.assists*.75+row.clean*{"GK":.85,"DEF":.35,"MID":.1,"FWD":0.0}[role]
	var play: float = (row.rating-6.4)*24.0*clampf(row.apps/25.0,0,1)
	return (play+made+(9.0 if row.title else 0.0))*m+(row.level-80)*1.5

## What cups and national teams add, by club and by country and player.
static func _glory(c, season: int) -> Dictionary:
	var out := {"club":{},"nation":{},"id":{}}
	var add := func(where: String, key, n: float): if key != null and str(key) != "": out[where][key] = float(out[where].get(key,0.0))+n
	const PRIZE := {"Champions League":[13.0,5.0],"Europa League":[5.0,2.0],"Copa Libertadores":[6.0,2.0],"CAF Champions League":[3.0,1.0],"AFC Champions League":[3.0,1.0]}
	for t in Tour.edition(c,season).values():
		if t.winner == "" or t.rounds.is_empty(): continue
		var prize: Array = PRIZE.get(t.key,[2.0,0.5] if t.key in ["en","es","de","it","fr"] else [1.0,0.0])
		var last: Dictionary = t.rounds.back().ties[0]
		add.call("club",Tour.club(c,t.winner),prize[0])
		add.call("club",Tour.club(c,last.b if last.a == t.winner else last.a),prize[1])
		if PRIZE.has(t.key): for row in Tour.scorers(t,10): add.call("id",row[0],row[3]*(.8 if t.key == "Champions League" else .4))
	for t in Nations.edition(c,season).values():
		if not t.get("summer",false) or t.winner in ["","–"]: continue
		var prize: Array = {"World Cup":[16.0,8.0,4.0],"European Championship":[11.0,5.0,2.0],"Copa América":[10.0,5.0,2.0]}.get(t.key,[6.0,3.0,1.0])
		var order: Array = t.get("order",[t.winner])
		for i in mini(4,order.size()): add.call("nation",order[i],prize[mini(i,2)])
		if t.has("ball"): add.call("id",t.ball.id,9.0 if t.key == "World Cup" else 6.0)
		for row in Tour.scorers(t,5): add.call("id",row[0],row[3]*.8)
	return out

## Everybody who can win something: rows with a score, the best first.
static func candidates(c, season: int) -> Array:
	var glory := _glory(c,season)
	var seen := {}
	for state in [c]+c.world.values():
		var best: Dictionary = state.legacy.get("best",{})
		if best.is_empty() or best.season < season-1 or best.season > season: continue
		for row in best.rows:
			if row.id == 10 and best.season != season: continue
			if seen.has(row.id) and seen[row.id].season >= best.season: continue
			var line: Dictionary = row.duplicate()
			line.season = best.season
			line.key = best.key
			line.score = worth(row,best.strength)+glory.club.get(row.club,0.0)+glory.nation.get(row.nation,0.0)+glory.id.get(row.id,0.0)
			seen[row.id] = line
	var out := seen.values()
	out.sort_custom(func(a,b): return a.score > b.score if a.score != b.score else a.id < b.id)
	return out

## The race for the great prize in the season that is going on.
static func race(c, count := 10) -> Array:
	var glory := _glory(c,c.season)
	var out := []
	for state in [c]+c.world.values():
		var rows: Array = state.legacy.get("current",{}).values()
		if rows.is_empty(): continue
		var strength := level(state.rosters)
		var people := {}
		for squad in state.rosters: for p in squad: people[p.id] = p
		var games := 1
		for row in rows: games = maxi(games,row.apps)
		for row in rows:
			if row.apps*2 < games: continue
			var line := _line(row,people.get(row.id,{}),false)
			# Leagues stand at different rounds, so goals are compared by the match.
			line.score = worth(line.merged({"goals":line.goals*20.0/games,"assists":line.assists*20.0/games,"clean":line.clean*20.0/games,"apps":25},true),strength)+glory.id.get(line.id,0.0)+glory.club.get(line.club,0.0)
			out.append(line)
	out.sort_custom(func(a,b): return a.score > b.score if a.score != b.score else a.id < b.id)
	return out.slice(0,count)

## The Golden Shoe as it stands: goals times the weight of the league.
static func boots(c, count := 5) -> Array:
	var out := []
	for state in [c]+c.world.values():
		var key: String = c.Universe.ids[state.league_id]
		if not SHOE.has(key): continue
		for row in state.legacy.get("current",{}).values():
			if row.goals > 0: out.append({"id":row.id,"name":row.name,"club":row.club,"goals":row.goals,"points":row.goals*SHOE[key]})
	out.sort_custom(func(a,b): return a.points > b.points if a.points != b.points else a.id < b.id)
	return out.slice(0,count)

# ---- the night ----

static func nominee_week(c) -> int: return maxi(2,roundi(c.rounds()*.08))
static func gala_week(c) -> int: return maxi(4,roundi(c.rounds()*.16))
static func edition(c, season: int) -> Dictionary: return c.legacy.get("gala",{}).get(season,{})
static func city(season: int) -> String: return CITIES[(season*3+1)%CITIES.size()]
static func me(c) -> int: return 10 if c.mode == "player" else -1

## Whether the night is today and nobody has opened the envelopes yet.
static func tonight(c) -> bool:
	if c.background or c.legacy.is_empty() or c.week != gala_week(c): return false
	var night := edition(c,c.season-1)
	return not night.is_empty() and night.open

## Judges a season. The result is fixed from here on, but nobody knows it.
static func judge(c, season: int) -> Dictionary:
	var rng := Tour._dice(c,["gala",season])
	var all := candidates(c,season)
	if all.size() < 11: return {}
	for row in all: row.score += rng.randf_range(-2.0,2.0)
	all.sort_custom(func(a,b): return a.score > b.score)
	var slim := func(row: Dictionary) -> Dictionary: return {"id":row.id,"name":row.name,"club":row.club,"nation":row.nation,"position":row.position,"goals":row.goals,"assists":row.assists,"clean":row.clean,"apps":row.apps,"rating":row.rating}
	var list := all.slice(0,30)
	var total := 0.0
	for row in list: total += exp((row.score-list[0].score)/17.0)
	var ball := list.map(func(row): return slim.call(row).merged({"votes":maxi(1,roundi(1980.0*exp((row.score-list[0].score)/17.0)/total))}))
	var keepers := all.filter(func(r): return r.position == "GK").slice(0,5).map(slim)
	var boots := all.filter(func(r): return SHOE.has(r.key) and r.goals > 0)
	boots.sort_custom(func(a,b): return a.goals*SHOE[a.key] > b.goals*SHOE[b.key] if a.goals*SHOE[a.key] != b.goals*SHOE[b.key] else a.score > b.score)
	var shoe := boots.slice(0,5).map(func(r): return slim.call(r).merged({"points":r.goals*SHOE[r.key]}))
	var team := []
	var used := {}
	for place in ELEVEN:
		var pick := {}
		for row in all:
			if row.position in place[1] and not used.has(row.id):
				pick = row
				break
		if pick.is_empty(): continue
		used[pick.id] = true
		team.append(slim.call(pick).merged({"place":place[0]}))
	return {"season":season,"open":true,"city":city(season),"ball":ball,"keeper":keepers,"shoe":shoe,"team":team,"goal":_goals(c,season,all,rng)}

## Three goals of the year. One of them is the player's best, if it was good enough.
static func _goals(c, season: int, all: Array, rng: RandomNumberGenerator) -> Array:
	const WAYS := ["an overhead kick from %d metres","a volley from %d metres into the top corner","a run past four opponents and a chip","a free kick from %d metres that dipped at the last moment","a half-volley from %d metres off the crossbar","a heel flick at the near post","a curling shot from %d metres with the weaker foot"]
	var out := []
	var own: Dictionary = c.legacy.get("strike",{}) if c.mode == "player" else {}
	if own.get("season",0) == season and own.beauty >= 34.0: out.append({"id":10,"name":c.squad()[9].name,"club":own.club,"what":own.what,"against":own.against,"beauty":own.beauty,"photo":own.get("photo","")})
	var pool := all.filter(func(r): return r.goals >= 5 and r.id != 10)
	while out.size() < 3 and not pool.is_empty():
		var row: Dictionary = pool.pop_at(rng.randi()%mini(24,pool.size()))
		var way: String = WAYS[rng.randi()%WAYS.size()]
		if out.any(func(g): return g.what.left(12) == way.left(12)): continue
		out.append({"id":row.id,"name":row.name,"club":row.club,"what":way%rng.randi_range(14,33) if "%d" in way else way,"against":"","beauty":rng.randf_range(38.0,62.0)})
	out.sort_custom(func(a,b): return a.beauty > b.beauty)
	return out

## Remembers the most beautiful goal of the season. `strikes` comes from the match.
static func goal(c, strikes: Array, against: String, season: int) -> void:
	if c.mode != "player": return
	for s in strikes:
		var beauty: float = s.range*1.45+s.solo*.7+float({"volley":14,"scissor":26,"header":2,"free kick":13,"finesse":7,"power":5,"penalty":-60}.get(s.kind,0))
		var old: Dictionary = c.Legacy.ready(c).get("strike",{})
		if old.get("season",0) == season and old.beauty >= beauty: continue
		var what: String = {"volley":"a volley from %d metres","scissor":"a scissor kick from %d metres","header":"a header from %d metres","free kick":"a free kick from %d metres","finesse":"a curling shot from %d metres","power":"a thunderbolt from %d metres"}.get(s.kind,"a run and a finish from %d metres" if s.solo > 14 else "a shot from %d metres")%maxi(1,roundi(s.range))
		c.legacy.strike = {"season":season,"new":true,"club":c.club,"against":against,"what":what,"beauty":snappedf(beauty,.1)}

## The photograph of that goal, if somebody took one.
static func photograph(c, rows: Array, season: int) -> void:
	var own: Dictionary = c.legacy.get("strike",{})
	if not own.get("new",false): return
	own.erase("new")
	if own.season != season: return
	for kind in ["strike","joy"]:
		for row in rows:
			if row.kind == kind and row.get("who",-1) == 10 and not own.has("photo"): own.photo = row.file

# ---- through the year ----

## After every round: months end, names are read out, the night comes and goes.
static func advance(c) -> void:
	if c.background or c.legacy.is_empty(): return
	_month(c)

## At the start of a round, after the calendar has moved on.
static func dawn(c) -> void:
	if c.background or c.legacy.is_empty() or c.season < 2: return
	var last: int = c.season-1
	var night := edition(c,last)
	if night.is_empty() and c.week >= nominee_week(c) and c.week <= gala_week(c) and Nations.summer(c).is_empty():
		night = judge(c,last)
		if night.is_empty(): return
		var all: Dictionary = c.legacy.get_or_add("gala",{})
		all[last] = night
		# Older nights keep the podium.
		for season in all: if season < last: all[season].ball = all[season].ball.slice(0,10)
		_nominate(c,night)
	elif not night.is_empty() and night.open and c.week > gala_week(c): close(c,last)
	if tonight(c) and invited(c): c.Inbox.send(c,"gala tonight","The gala is tonight","The car leaves at six. %s, black suit, and a speech in your pocket, just in case."%night.city,"Awards")

static func invited(c) -> bool:
	var night := edition(c,c.season-1)
	if night.is_empty() or c.mode != "player": return false
	for key in ["ball","keeper","shoe","team","goal"]: if night[key].any(func(row): return row.id == 10): return true
	return false

static func _nominate(c, night: Dictionary) -> void:
	var News = preload("res://career/newsroom.gd")
	var names: Array = night.ball.map(func(row): return row.name)
	var p: Dictionary = c.squad()[9]
	var mine: bool = c.mode == "player" and night.ball.any(func(row): return row.id == 10)
	var show: Array = names.filter(func(n): return n != p.name or not mine).slice(0,8)
	show.shuffle()
	var first: Dictionary = night.ball[0]
	var x := {"t":BALL,"c":first.club,"p":first.name,"who":first.id,"d":"Among the names: %s."%Tour_list(show.slice(0,5)),"n":year(night.season)}
	if mine:
		x.merge({"p":p.name,"who":p.id,"c":c.club},true)
		News.file(c,"gala_named","%s is one of 30 nominees for the %s."%[p.name,BALL],x)
		c.Inbox.send(c,"gala named","You are nominated for the "+BALL,"30 names in the whole world, and yours is one of them. The gala is in round %d in %s."%[gala_week(c),night.city],"Awards")
		c.Pathway.milestone(c,"Nominated for the "+BALL)
	else:
		News.file(c,"gala_list","The 30 nominees for the %s are known."%BALL,x)
		if invited(c): c.Inbox.send(c,"gala invited","You are invited to the gala","Your name is on a list for one of the prizes. The night is in round %d in %s."%[gala_week(c),night.city],"Awards")

static func Tour_list(names: Array) -> String: return Youth._list(names)
static func year(season: int) -> int: return 2026+season

## The envelopes are open: news, mail, and what it means for the career.
static func close(c, season: int) -> void:
	var night := edition(c,season)
	if night.is_empty() or not night.open: return
	night.open = false
	var News = preload("res://career/newsroom.gd")
	var p: Dictionary = c.squad()[9]
	var first: Dictionary = night.ball[0]
	var won := prizes(c,season)
	var x := {"t":"%s %d"%[BALL,year(season)],"p":first.name,"who":first.id,"c":first.club,"o":night.ball[1].name,"n":first.votes,"d":"%d goals and %d assists in %d league matches. Second is %s, third %s."%[first.goals,first.assists,first.apps,night.ball[1].name,night.ball[2].name]}
	News.file(c,"gala_ball","%s wins the %s."%[first.name,BALL],x)
	if not c.Life.active(c): return
	var place: int = night.ball.find_custom(func(row): return row.id == 10)+1
	if place == 1:
		c.Pathway.milestone(c,"%s %d"%[BALL,year(season)])
		c.trust = mini(100,c.trust+8)
		Life.shift(c,{"fans":9,"mates":3,"press":12},"%s %d"%[BALL,year(season)])
	elif place > 0:
		c.Pathway.milestone(c,"%s in the %s"%[Tour._nth(place),BALL])
		Life.shift(c,{"fans":2,"press":3},"%s in the %s"%[Tour._nth(place),BALL])
		c.Inbox.send(c,"gala place","%s in the world"%Tour._nth(place).capitalize(),"%d votes. %s won it. There is another list next year."%[night.ball[place-1].votes,first.name],"Awards")
	for prize in won:
		if prize[0] == BALL: continue
		c.Pathway.milestone(c,"%s %d"%[prize[0],year(season)])
		Life.shift(c,{"fans":2,"press":3},prize[0])

## What the player takes home: [name, kind for the cabinet, note].
static func prizes(c, season: int) -> Array:
	var night := edition(c,season)
	var out := []
	if night.is_empty() or c.mode != "player": return out
	if night.ball[0].id == 10: out.append([BALL,"ball","%d votes"%night.ball[0].votes])
	if night.keeper.size() and night.keeper[0].id == 10: out.append(["Goalkeeper of the Year","glove","%d clean sheets"%night.keeper[0].clean])
	if night.shoe.size() and night.shoe[0].id == 10: out.append(["Golden Shoe","boot","%d goals"%night.shoe[0].goals])
	if night.team.any(func(row): return row.id == 10): out.append(["Team of the Year","award","One of eleven"])
	if night.goal.size() and night.goal[0].id == 10: out.append(["Goal of the Year","award",night.goal[0].what.left(1).to_upper()+night.goal[0].what.substr(1)])
	return out

## Prizes for the cabinet, in the shape of Tournaments.honours.
static func honours(c) -> Array:
	var out := []
	if c.mode != "player": return out
	for season in c.legacy.get("gala",{}):
		var night: Dictionary = c.legacy.gala[season]
		if night.open: continue
		for prize in prizes(c,season):
			var row = night.ball.filter(func(r): return r.id == 10)
			out.append({"name":prize[0],"kind":prize[1],"season":season,"club":row[0].club if row.size() else "","note":prize[2],"personal":true})
	for m in c.legacy.get("months",[]):
		if m.id == 10: out.append({"name":"Player of the Month","kind":"award","season":m.season,"club":m.club,"note":"%s, %d goals"%[m.month,m.goals],"personal":true})
	return out

# ---- the player of the month ----

static func month_at(c, week: int) -> int:
	return Time.get_date_dict_from_unix_time((20454+c.Universe.day(c.league_id,clampi(week,1,c.rounds())))*86400).month

## Called after a round has been played and before the calendar moves on.
static func _month(c) -> void:
	var store: Dictionary = c.legacy
	var now := month_at(c,c.week)
	if c.week < c.rounds() and month_at(c,c.week+1) == now: return
	var before: Dictionary = store.get("month",{"season":0})
	var from: Dictionary = before.rows if before.season == c.season else {}
	var fresh: bool = from.is_empty() and c.week > 9	# somebody has just come to this league
	var played := 0
	var rows := []
	for row in store.current.values():
		var old: Array = from.get(row.id,[0,0,0,0,0.0])
		var apps: int = row.apps-old[0]
		if apps < 1: continue
		played = maxi(played,apps)
		var line := {"id":row.id,"name":row.name,"club":row.club,"position":row.position,"apps":apps,"goals":row.goals-old[1],"assists":row.assists-old[2],"clean":row.clean-old[3],"rating":snappedf((row.total_rating-old[4])/apps,.01)}
		var role: String = Nations.KIND.get(row.position,"MID")
		line.score = (line.rating-6.3)*apps*1.2+line.goals*{"GK":2.0,"DEF":1.5,"MID":1.2,"FWD":1.0}[role]+line.assists*.7+line.clean*{"GK":.8,"DEF":.4,"MID":.0,"FWD":.0}[role]
		rows.append(line)
	# One or two matches do not make a month.
	if played < 3 and c.week < c.rounds(): return
	store.month = {"season":c.season,"rows":{}}
	for row in store.current.values(): store.month.rows[row.id] = [row.apps,row.goals,row.assists,row.clean,row.total_rating]
	if c.week >= c.rounds(): store.erase("month")
	if rows.is_empty() or played < 2 or fresh: return
	rows.sort_custom(func(a,b): return a.score > b.score if a.score != b.score else a.id < b.id)
	var win: Dictionary = rows[0].duplicate()
	win.erase("score")
	win.merge({"season":c.season,"month":MONTHS[now-1],"next":rows.slice(1,4).map(func(r): return [r.name,r.club,r.goals,r.assists])})
	var list: Array = store.get_or_add("months",[])
	list.push_front(win)
	if list.size() > 60: list.pop_back()
	var Academy = preload("res://career/academy.gd")
	if Academy.active(c): return
	var x := {"p":win.name,"who":win.id,"c":win.club,"t":win.month,"n":win.goals,"r":"%.1f"%win.rating,"d":"%d goals, %d assists and an average of %.1f in %d matches."%[win.goals,win.assists,win.rating,win.apps]}
	preload("res://career/newsroom.gd").file(c,"month","%s is the player of the month for %s."%[win.name,win.month],x)
	if win.id == 10 and c.mode == "player":
		c.Pathway.milestone(c,"Player of the Month   •   "+win.month)
		c.Inbox.send(c,"month","Player of the month: "+win.month,x.d+" The league has sent a trophy.","Awards")
		Life.shift(c,{"fans":2,"press":3},"Player of the month, "+win.month)

# ---- real marks ----

static func _load() -> void:
	if marks.is_empty(): marks = JSON.parse_string(FileAccess.get_file_as_string("res://data/records.json"))

## The player's own figures in one league over the whole career.
static func total(c, key: String, field: String) -> int:
	var sum: int = int(c.legacy.get("tally",{}).get(key,{}).get(field,0))
	return sum

## Adds the league match just played to the figures of the player in this league.
static func count(c, goals: int, assists: int, minutes: int) -> void:
	if c.background or c.mode != "player" or minutes <= 0: return
	var all: Dictionary = c.Legacy.ready(c).get_or_add("tally",{})
	if not all.has(c.competition_key):
		# Careers from before start with what the season log knows.
		all[c.competition_key] = {"goals":0,"assists":0,"apps":0}
		for year in c.season_log: if year.get("club","") in c.CLUBS: for field in ["goals","assists"]: all[c.competition_key][field] += int(year.get(field,0))
		all[c.competition_key].goals += c.season_goals-goals
		all[c.competition_key].assists += c.season_assists-assists
		var row: Dictionary = c.legacy.get("lifetime",{}).get(10,{})
		all[c.competition_key].apps += maxi(0,int(row.get("apps",0))-1)
	var mine: Dictionary = all[c.competition_key]
	mine.goals += goals
	mine.assists += assists
	mine.apps += 1
	_chase(c,goals,assists)

## Everything there is to break: [title, holder, mark, own figure, when, field].
static func chase(c) -> Array:
	_load()
	var out := []
	var league: Dictionary = marks.leagues.get(c.competition_key,{})
	var name: String = c.Universe.titles[c.league_id].get_slice(" • ",1) if " • " in c.Universe.titles[c.league_id] else c.Universe.titles[c.league_id]
	var add := func(field: String, title: String, own: int): if league.has(field): out.append({"title":title,"holder":league[field][0],"mark":int(league[field][1]),"own":own,"when":league[field][2] if league[field].size() > 2 else "","field":field})
	add.call("goals","Goals in the "+name,total(c,c.competition_key,"goals"))
	add.call("season_goals","Goals in one season",c.season_goals)
	add.call("assists","Assists in the "+name,total(c,c.competition_key,"assists"))
	add.call("season_assists","Assists in one season",c.season_assists)
	add.call("apps","Matches in the "+name,total(c,c.competition_key,"apps"))
	var europe := [0,0]
	for season in c.legacy.get("cups",{}):
		var t: Dictionary = c.legacy.cups[season].get("Champions League",{})
		for line in t.get("lines",[]):
			if line.get("player_id",10) != 10: continue
			europe[0] += line.goals
			if season == c.season: europe[1] += line.goals
	var cup: Dictionary = marks.cups["Champions League"]
	out.append({"title":"Goals in the Champions League","holder":cup.goals[0],"mark":int(cup.goals[1]),"own":europe[0],"when":"","field":"ucl"})
	out.append({"title":"Goals in one Champions League season","holder":cup.season_goals[0],"mark":int(cup.season_goals[1]),"own":europe[1],"when":cup.season_goals[2],"field":"ucl_season"})
	var balls: int = honours(c).filter(func(h): return h.name == BALL).size()
	out.append({"title":"Wins of the "+BALL,"holder":"Lionel Messi","mark":8,"own":balls,"when":"","field":"ball"})
	return out

## News when a mark of the league comes close or falls.
static func _chase(c, goals: int, assists: int) -> void:
	var News = preload("res://career/newsroom.gd")
	var p: Dictionary = c.squad()[9]
	for row in chase(c):
		var step: int = {"goals":goals,"season_goals":goals,"assists":assists,"season_assists":assists,"apps":1}.get(row.field,0)
		if step == 0: continue
		var before: int = row.own-step
		var close: int = {"goals":10,"season_goals":3,"assists":6,"season_assists":2,"apps":10}[row.field]
		var x := {"p":p.name,"who":p.id,"c":c.club,"o":row.holder,"n":row.mark,"t":row.title}
		if before <= row.mark and row.own > row.mark:
			x.d = "%s held it with %d. The new mark is %d."%[row.holder,row.mark,row.own]
			News.file(c,"mark_broken","%s breaks the record of %s."%[p.name,row.holder],x)
			c.Pathway.milestone(c,"Record   •   %s   •   %d"%[row.title,row.own])
			c.Inbox.send(c,"record "+row.field+str(c.season),"A record has fallen","%s: %d. %s had %d."%[row.title,row.own,row.holder,row.mark],"Awards")
			Life.shift(c,{"fans":4,"press":6},"Record: "+row.title)
		elif before < row.mark-close and row.own >= row.mark-close and row.own <= row.mark:
			x.d = "%s: %d. The record of %s is %d."%[row.title,row.own,row.holder,row.mark]
			News.file(c,"mark_close","%s closes in on the record of %s."%[p.name,row.holder],x)

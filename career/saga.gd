extends RefCounted
## Storylines. What happens on the pitch starts them, moves them on and ends them, and
## now and then something happens that has hardly ever happened before.
##
## data/sagas.json holds arcs (a start, chapters and endings) and feats (great moments).
## Each of them says in `when` which signs have to be true. `signs()` reads them off the
## career, so a storyline never decides about results: it only notices them.
##
## On the player, `saga` keeps the arcs that are running, a book of everything that has
## happened, the scenes nobody has seen yet and a few counters that no other page needs.

const Tour = preload("res://career/tournaments.gd")
const Prizes = preload("res://career/prizes.gd")
const Rivals = preload("res://career/rivals.gd")
const Scenes = preload("res://career/scenes.gd")
const MOST := 2		# great storylines at the same time, and one small one beside them
const LONG := 2		# storylines about people, which take their time, run beside those of football
const PAGES := 110	# of the book
const WAITING := 3	# scenes that wait to be seen
const CONTINENT := ["Champions League","Copa Libertadores","CAF Champions League","AFC Champions League"]
const LISTS := {"arc":"arcs","feat":"feats"}

## Set by the options: 0 all scenes, 1 the great ones, 2 none.
static var level := 0
static var arcs := []
static var feats := []
static var plans := {}	# key such as "prodigy 0" to its chapter

static func _load() -> void:
	if not arcs.is_empty(): return
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/sagas.json"))
	arcs = file.arcs+Scenes.load_into(plans)
	feats = file.feats
	for arc in arcs:
		for i in arc.steps.size(): plans["%s %d"%[arc.id,i]] = arc.steps[i].merged({"arc":arc.id,"name":arc.name,"icon":arc.icon})
		for end in arc.ends: plans["%s %s"%[arc.id,end.id]] = end.merged({"arc":arc.id,"name":arc.name,"icon":arc.icon,"last":true})
	for feat in feats: plans["feat "+feat.id] = feat.merged({"title":feat.name,"feat":true,"icon":"star"},true)

static func active(c) -> bool: return c.mode == "player" and not c.background and not c.rosters.is_empty()

static func _arc(id: String) -> Dictionary:
	for arc in arcs: if arc.id == id: return arc
	return {}

static func of(c) -> Dictionary:
	_load()
	var p: Dictionary = c.squad()[9]
	if not p.get("saga") is Dictionary or not p.saga.has_all(["arcs","book","done","queue","rest"]):
		p.saga = {"arcs":[],"book":[],"done":{},"queue":[],"rest":{},"streak":0,"best":0,"cold":0,"starts":0,"clean_run":0,"leaky":0,"visited":[]}
		# What an older career has already seen is not news any more.
		var s: Dictionary = p.saga
		s.trophies = Tour.honours(c).map(_mark)
		s.prizes = Prizes.own(c).size()
		var goals := career_goals(c)
		var row: Dictionary = c.legacy.get("lifetime",{}).get(p.id,{})
		for pair in [["first_goal",goals>=1],["hundred",goals>=100],["many",goals>=500],["thousand",goals>=1000],["debut",row.get("apps",0)>=1],
			["clean_hundred",row.get("clean",0)>=100],["captain_young",c.Life.captain(c)],["captain",c.Life.captain(c)],["cap_young",p.get("caps",0)>=1],["cap_first",p.get("caps",0)>=1],["debut_late",row.get("apps",0)>=1],["goal_late",goals>=1],["fifty",goals>=50],["apps_100",row.get("apps",0)>=100],["apps_500",row.get("apps",0)>=500],["title_first",c.season_log.any(func(y): return y.rank == 1)]]:
			if pair[1]: s.done[pair[0]] = 0
	return p.saga

static func _mark(h: Dictionary) -> String: return "%s %d"%[h.name,h.season]

static func career_goals(c) -> int:
	var p: Dictionary = c.squad()[9]
	return int(c.legacy.get("lifetime",{}).get(p.id,{}).get("goals",0))+int(Tour.record(c).reduce(func(sum,l): return sum+(l.goals if l.get("player_id",p.id) == p.id else 0),0))+int(p.get("international_goals",0))

# ---- signs ----

## Everything a storyline can ask for. Numbers stay numbers, the rest is yes or no.
static func signs(c, arc := {}) -> Dictionary:
	var p: Dictionary = c.squad()[9]
	var s := of(c)
	var Academy = preload("res://career/academy.gd")
	var academy: bool = Academy.active(c)
	var free: bool = c.Contract.unattached(c)
	var gk: bool = c.Keeper.mine(c)
	var row: Dictionary = c.legacy.get("current",{}).get(p.id,{})
	var f: Dictionary = s.get("f",{})
	var role: String = c.Roles.today(c)
	var table: Array = c.standings()
	var place: int = table.find_custom(func(r): return r.name == c.club)+1
	var size := table.size()
	var points: int = c.season_goals+c.season_assists
	var clean: int = row.get("clean",0)
	var last: Dictionary = c.season_log.back() if c.season_log.size() and c.season_log.back().season == c.season-1 else {}
	var dawn_of_season: bool = c.week <= 2 and c.season > 1
	var out := {"senior":not academy and not free,"academy":academy,"free":free,"gk":gk,"outfield":not gk,"forward":role in ["ST","LW","RW","AM"],"defender":p.position in ["CB","LB","RB"],
		"age":int(p.age),"week":int(c.week),"left":int(c.rounds()-c.week+1),"season":int(c.season),"apps":int(row.get("apps",0)),"goals":int(c.season_goals),"assists":int(c.season_assists),"points":points,"clean_season":clean,"rich":c.earnings >= 60000,
		"avg":float(row.get("total_rating",0.0))/maxf(1,row.get("apps",0)),"dry":int(s.get("dry",0)),"streak":int(s.streak),"cold":int(s.cold),"starts":int(s.starts),"clean_run":int(s.clean_run),"leaky":int(s.leaky),
		"shine":points >= 4 if not gk else clean >= 3,"great":points >= 10 if not gk else clean >= 7,"huge":points >= 18 if not gk else clean >= 12,
		"fans":float(c.Life.of(c).fans) if not academy else 50.0,"trust":int(c.trust),"hurt":p.has("hurt"),"hurt_total":int(p.get("hurt",{}).get("total",0)),
		"place":place,"hope":int(s.get("hope",0)),"gap":0,"tight":false,"bottom":place > size-3 and c.week > size/2,"clear":place <= size-5,"champion":dawn_of_season and last.get("rank",0) == 1,
		"safe_last":int(s.get("final",{}).get("place",1)) <= size-3,"boot_won":float(s.get("final",{}).get("boot_gap",-9)) > 0,"duel_won":float(s.get("final",{}).get("duel_gap",-9)) > 0,"last_goals":int(last.get("goals",0)),
		"titles":c.season_log.filter(func(y): return y.rank == 1).size(),"years":int(c.Story._years(c)),"captain":c.Life.captain(c),"caps":int(p.get("caps",0)),
		"scored":f.get("goals",0) > 0,"goals_now":int(f.get("goals",0)),"assists_now":int(f.get("assists",0)),"drew":f.has("gf") and f.gf == f.ga,"mark":float(f.get("rating",0.0)),"won":f.get("gf",0) > f.get("ga",0) or f.get("won",false),"final":f.get("final",false),"derby":f.get("derby",false),"clean":f.get("clean",false),
		"disgrace":f.get("red",false) or f.get("missed",false) and f.get("gf",0) <= f.get("ga",0),"shone":f.get("goals",0) > 0 or f.get("rating",0.0) >= 7.6 or f.get("clean",false),
		"career_apps":int(c.legacy.get("lifetime",{}).get(p.id,{}).get("apps",0)),"career_goals":career_goals(c),"career_clean":int(c.legacy.get("lifetime",{}).get(p.id,{}).get("clean",0)),
		"fairy_on":s.arcs.any(func(a): return a.id == "fairy"),"goal_now":0,"start_now":0,"hero_now":0,"clean_now":0,"back_now":0,"former_now":0,"derby_now":0,"gift_now":0,"count":0,
		"lucky":hash([p.name,c.club,c.season,c.week])%6 == 0,"derby_next":false,"team_low":false,"abroad":false,
		"academy_apps":0,"academy_shine":false,"academy_ready":false,"merit":0}
	out.merge(Scenes.signs(c,s,out),true)
	out.arc_title = out.champion and s.arcs.any(func(a): return a.id in ["fairy","race"])
	if size > 1 and not academy and place > 0:
		var ahead: int = table[0].pts-table[place-1].pts
		var lead: int = table[0].pts-table[1].pts
		out.gap = ahead
		out.tight = (ahead if place > 1 else lead) <= 4 and c.week > size/2
	if academy:
		var r: Dictionary = Academy.record(c)
		out.merge({"academy_apps":int(Academy.apps(r)),"academy_shine":r.merit >= 4,"academy_ready":Academy.ready(c),"merit":int(r.merit)},true)
	# The race for the most goals.
	var best := _scorer(c)
	out.merge({"boot_rank":1+c.legacy.get("current",{}).values().filter(func(r): return r.get("goals",0) > c.season_goals and r.get("id",0) != p.id).size() if not academy else 99,"boot_gap":int(c.season_goals)-int(best.get("goals",0))})
	# The great rival.
	var story: Dictionary = c.Story.of(c)
	var duel: Array = c.Story.duel(c) if story.has("rival") else []
	out.merge({"has_rival":duel.size() == 2,"duel_gap":int(duel[0]-duel[1]) if duel.size() == 2 else 0,"duel_close":duel.size() == 2 and absi(duel[0]-duel[1]) <= 6 and duel[0]+duel[1] >= 24,
		"rival_next":duel.size() == 2 and not free and not academy and c.opponent() == story.rival.club})
	out.former_next = not academy and not free and c.opponent() in _homes(c) and c.opponent() not in s.visited
	if not academy and not free and c.week <= c.rounds():
		out.derby_next = not Rivals.between(Rivals.key_of(c,c.club_id),Rivals.key_of(c,c.opponent_id())).is_empty()
		out.team_low = out.hope > 0 and place >= out.hope+5 and c.week >= 8 and out.left >= 8
	# The last move.
	var move: Dictionary = s.get("move",{})
	var here: bool = move.get("club","") == c.club
	out.merge({"fresh_fee":move.get("fee",0)/1e6 if here and _rounds(c,move.at) <= 2 else 0.0,"club_points":int(c.goals+c.assists)-int(move.get("points",0)) if here else 0,"club_clean":int(out.career_clean)-int(move.get("clean",0)) if here else 0})
	out.abroad = here and move.get("abroad",false) and _rounds(c,move.at) <= 3
	if arc.is_empty(): return out
	# And what only this storyline knows.
	var x: Dictionary = arc.get("x",{})
	var gone: int = _rounds(c,arc.at)
	out.merge({"step":int(arc.step),"since":gone,"new_season":c.season > arc.at[0],"moved":x.get("club",c.club) != c.club,"against_former":f.get("opponent","") == x.get("o","?") and f.get("at",[]) != arc.get("f_at",[]) and gone > 0})
	var fresh: bool = f.get("at",[]) != arc.get("f_at",[]) and gone > 0
	out.merge({"played":fresh and f.get("minutes",0) > 0,"derby_over":fresh and f.get("opponent","") == x.get("o","?"),"pick":int(x.get("pick",-1)),"climbed":int(x.get("place0",place))-place,
		"gained":(clean if gk else points)-int(x.get("gained0",0)),"target":int(x.get("target",99))})
	out.merge(Scenes.since(c,x,out,arc.id),true)
	out.hurt_total = maxi(out.hurt_total,int(x.get("hurt_total",0)))
	out.healed = out.hurt_total-int(p.get("hurt",{}).get("left",0))
	out.hurt_half = out.healed*2 >= out.hurt_total
	return out

static func _rounds(c, at: Array) -> int: return (c.season-int(at[0]))*c.rounds()+c.week-int(at[1])

## Clubs that were home once, the present one left out.
static func _homes(c) -> Array:
	var out := []
	for y in c.season_log: if y.club != c.club and y.club not in out: out.append(y.club)
	for old in of(c).get("homes",[]): if old != c.club and old not in out: out.append(old)
	return out

## Whoever else has the most goals in the league.
static func _scorer(c) -> Dictionary:
	var best := {}
	var me: int = c.squad()[9].id
	for id in c.legacy.get("current",{}):
		var r: Dictionary = c.legacy.current[id]
		if id != me and (best.is_empty() or r.get("goals",0) > best.goals): best = r
	return best

static func holds(when: String, now: Dictionary) -> bool:
	for word in when.split(" ",false):
		var no := word.begins_with("!")
		if no: word = word.substr(1)
		var ok := false
		var found := false
		for sign in [">=","<=","=="]:
			if sign not in word: continue
			var pair := word.split(sign)
			var a := float(now.get(pair[0],0))
			var b := float(pair[1]) if pair[1].is_valid_float() else float(now.get(pair[1],0))
			ok = a >= b if sign == ">=" else a <= b if sign == "<=" else is_equal_approx(a,b)
			found = true
			break
		if not found: ok = bool(now.get(word,false))
		if ok == no: return false
	return true

# ---- words ----

static func facts(c, now: Dictionary, arc := {}) -> Dictionary:
	var p: Dictionary = c.squad()[9]
	var f: Dictionary = of(c).get("f",{})
	var story: Dictionary = c.Story.of(c)
	var x := {"p":p.name,"who":p.id,"c":c.club,"o":c.opponent() if not c.Contract.unattached(c) and c.week <= c.rounds() else "","a":int(p.age),"shirt":int(p.get("shirt",p.number)),"land":p.nation,"left":now.left,"years":now.years,"r":"%.1f"%now.avg,
		"m":int(now.streak),"d":p.get("hurt",{}).get("name",""),"fee":"","x":"","xc":"","n":"","count":int(now.count),"t":"","v":c.season*2+int(c.week > c.rounds()/2)}
	x.merge(arc.get("x",{}),true)
	x.p = p.name
	# The score belongs to stories that a match has just told.
	if f.get("at",[]).slice(0,2) == [c.season,c.week]: x.s = "%d–%d"%[f.gf,f.ga]
	if arc.get("id","") == "duel" and story.has("rival"): x.merge({"x":story.rival.name,"xc":story.rival.club},true)
	return x

static func fill(c, words: String, x: Dictionary) -> String:
	if "{" not in words: return words
	var last: String = preload("res://career/feed.gd").surname(x.p)
	words = words.replace("{P}",x.p).replace("{p}",last).replace("{S}",last.to_upper())
	for key in x: words = words.replace("{%s}"%key,str(x[key]))
	return c.Story.fill(c,words)

## Stories that come back every year have their words in several versions.
static func _words(c, plan: Dictionary, x: Dictionary) -> String:
	return _quotes(fill(c,plan.text if plan.text is String else plan.text[int(x.get("v",0))%plan.text.size()],x))

# ---- after a match ----

## Called once for every match, in the league and in the cups.
static func after(c, f: Dictionary) -> void:
	if not active(c): return
	var s := of(c)
	var there: bool = f.get("minutes",0) > 0
	if there:
		s.dry = 0 if f.goals > 0 else int(s.get("dry",0))+int(f.minutes >= 30)
		if f.goals > 0: s.streak += 1
		elif f.minutes >= 30: s.streak = 0
		s.best = maxi(s.best,s.streak)
		if f.get("keeper",false):
			s.clean_run = s.clean_run+1 if f.get("clean",false) else 0
			s.leaky = s.leaky+1 if f.get("conceded",f.ga) >= 3 else 0
	if not f.get("cup",false):
		var out: bool = c.Medical.out(c.squad()[9])
		s.cold = 0 if f.minutes >= 45 or out else s.cold+1
		s.starts = s.starts+1 if f.minutes >= 60 else 0
	s.f = {"goals":int(f.get("goals",0)),"assists":int(f.get("assists",0)),"rating":float(f.get("rating",0.0)),"minutes":int(f.get("minutes",0)),"gf":int(f.gf),"ga":int(f.ga),"opponent":f.get("opponent",""),"red":f.get("red",false),"missed":f.get("missed",false),
		"derby":f.get("derby",false),"derby_name":f.get("derby_name",""),"final":f.get("final",false),"won":f.get("won_cup",false),"clean":f.get("clean",false),"cup":f.get("cup_name",""),"at":[c.season,c.week,f.get("cup",false)]}
	Scenes.after(c,s,f)
	if not there: return
	var now := signs(c)
	for feat in feats: if feat.on == "match": _feat(c,s,feat,now,{"o":f.get("opponent",""),"d":str(f.get("derby_name","the derby")),"t":f.get("cup_name","")})
	# A storyline that ends with a goal ends tonight and not next week.
	_go_on(c,s,true)

## A move to another club for money. Older clubs are remembered for a reunion.
static func signed(c, from: String, fee: int) -> void:
	if not active(c): return
	var s := of(c)
	if from != "" and from not in s.get_or_add("homes",[]): s.homes.append(from)
	s.move = {"club":c.club,"fee":fee,"abroad":s.get("league",c.competition_key) != c.competition_key,"at":[c.season,c.week],"points":int(c.goals+c.assists),"clean":int(c.legacy.get("lifetime",{}).get(c.squad()[9].id,{}).get("clean",0))}

## A record of a league has fallen, see awards.gd.
static func record(c, x: Dictionary) -> void:
	if not active(c): return
	for feat in feats: if feat.on == "record": _feat(c,of(c),feat,signs(c),{"d":x.get("d",""),"n":x.get("n",""),"t":x.get("t",""),"x":x.get("o","")})

## The last match of a season has been played and the table is still there.
static func season_over(c) -> void:
	if not active(c): return
	var duel: Array = c.Story.duel(c)
	Scenes.remember(c,of(c))
	of(c).final = {"place":c.standings().find_custom(func(r): return r.name == c.club)+1,"boot_gap":int(c.season_goals)-int(_scorer(c).get("goals",0)),"duel_gap":int(duel[0]-duel[1]) if duel.size() == 2 else 0}

# ---- a new round ----

static func dawn(c) -> void:
	if not active(c): return
	var s := of(c)
	_academy(c,s)
	if s.get("hope_of",[]) != [c.season,c.club] and not c.Contract.unattached(c):
		# What the papers expect of the club this year.
		var own: float = c._strength(c.club_id)
		s.hope = 1+range(c.CLUBS.size()).filter(func(i): return i != c.club_id and c._strength(i) > own).size()
		s.hope_of = [c.season,c.club]
	if not preload("res://career/academy.gd").active(c) and not c.Contract.unattached(c): s.league = c.competition_key
	if s.has("recap"):
		s.queue.append(s.recap.merged({"at":[c.season,c.week],"size":2}))
		s.erase("recap")
	trophies(c)
	prizes(c)
	var now := signs(c)
	for feat in feats: if feat.on == "round": _feat(c,s,feat,now)
	if level == 0: Scenes.dawn(c,s,now)
	_go_on(c,s,false)
	_begin(c,s)

## Matches of the academy are kept somewhere else.
static func _academy(c, s: Dictionary) -> void:
	var Academy = preload("res://career/academy.gd")
	if not Academy.active(c): return
	var log: Array = Academy.record(c).history
	if log.is_empty() or s.get("read",[]) == [log[0].season,log[0].week,log[0].get("cup",false)]: return
	s.read = [log[0].season,log[0].week,log[0].get("cup",false)]
	if log[0].get("fit",true): s.f = {"goals":int(log[0].goals),"assists":int(log[0].assists),"rating":float(log[0].get("rating",0.0)),"minutes":90,"gf":int(log[0].gf),"ga":int(log[0].ga),"opponent":log[0].get("rival",""),"at":[c.season,c.week,false]}

## New trophies since the last look. Three in one year are a story of their own.
static func trophies(c) -> void:
	if not active(c): return
	var s := of(c)
	var all: Array = Tour.honours(c)
	var fresh := all.filter(func(h): return _mark(h) not in s.trophies)
	if fresh.is_empty(): return
	s.trophies = all.map(_mark)
	var now := signs(c)
	for h in fresh:
		var of_: String = "World Cup" if h.kind == "World Cup" and " U" not in h.name and "U1" not in h.name and "U2" not in h.name else "league" if h.kind == "league" else "continent" if h.name in CONTINENT else "nations" if h.kind == "nations" and "U1" not in h.name and "U2" not in h.name else h.kind
		if h.kind == "award" or h.kind == "boot" or of_ == "youth": continue
		var x := {"t":h.name,"c":h.club if of_ not in ["World Cup","nations"] else c.club}
		var year := all.filter(func(o): return o.season == h.season)
		if of_ in ["league","cup","continent"] and year.any(func(o): return o.kind == "league") and year.any(func(o): return o.kind == "cup") and year.any(func(o): return o.name in CONTINENT):
			for feat in feats: if feat.get("of","") == "treble": _feat(c,s,feat,now,x)
		if of_ == "league":
			var log: Dictionary = c.season_log.filter(func(y): return y.season == h.season).back()
			if log.get("losses",1) == 0: for feat in feats: if feat.get("of","") == "invincible": _feat(c,s,feat,now,x)
		for feat in feats: if feat.on == "honour" and feat.of == of_: _feat(c,s,feat,now,x)

## New prizes since the last look. The gala asks for this right after the curtain.
static func prizes(c) -> void:
	if not active(c): return
	var s := of(c)
	var all: Array = Prizes.own(c)
	if all.size() < int(s.get("prizes",0)): s.prizes = 0
	var fresh: Array = all.slice(0,all.size()-int(s.get("prizes",0)))
	if fresh.is_empty(): return
	s.prizes = all.size()
	for w in fresh:
		var info := Prizes.info(w.id)
		var now := signs(c)
		now.count = all.filter(func(o): return o.id == w.id).size()
		for feat in feats:
			if feat.on != "prize" or feat.of != w.id and feat.of != info.get("rule",""): continue
			_feat(c,s,feat,now,{"count":now.count,"t":info.get("name","")}.merged({"k":info.trophy} if info.has("trophy") else {}))

# ---- telling it ----

static func _feat(c, s: Dictionary, feat: Dictionary, now: Dictionary, more := {}) -> void:
	var stamp: int = (c.season-1)*100+c.week
	if s.done.has(feat.id) and (not feat.get("each",false) or stamp-int(s.done[feat.id]) < int(feat.get("rest",1))): return
	# Only the greatest of a kind is told, and only once a night.
	if feat.has("group") and s.get("told",{}).get(feat.group,-1) == stamp: return
	if not holds(feat.get("when",""),now): return
	s.done[feat.id] = stamp
	if feat.has("group"): s.get_or_add("told",{})[feat.group] = stamp
	var x := facts(c,now)
	x.merge(more,true)
	if feat.has("n"): x.n = now[feat.n]
	_tell(c,s,"feat "+feat.id,x)
	if feat.has("follow"):
		var life: Dictionary = c.Life.of(c)
		life.followers = roundi(life.followers*float(feat.follow))+20000
		if life.offers.size() < 3: c.Life._knock(c,life)

static func _begin(c, s: Dictionary) -> void:
	# Three rows of storylines run beside each other: great ones, those about people, and a small one.
	var small: int = s.arcs.filter(func(a): return _arc(a.id).get("side",false)).size()
	var slow: int = s.arcs.filter(func(a): return _arc(a.id).get("slow",false)).size()
	var great: int = s.arcs.size()-small-slow
	if Scenes.waiting(s) >= 2: return
	if small > 0 and slow >= LONG and great >= MOST: return
	var now := signs(c)
	var stamp: int = (c.season-1)*100+c.week
	var dice := Tour._dice(c,["begin",c.season,c.week,c.squad()[9].name])
	# What grows out of matches begins at once. The others wait for a quiet week.
	var order := arcs.map(func(arc): return [pow(dice.randf(),1.0/float(arc.get("weight",400.0 if not arc.get("side",false) else 30.0))),arc])
	order.sort_custom(func(a,b): return a[0] > b[0])
	for pair in order:
		var arc: Dictionary = pair[1]
		if s.arcs.any(func(a): return a.id == arc.id) or stamp < int(s.rest.get(arc.id,0)): continue
		if small > 0 if arc.get("side",false) else slow >= LONG if arc.get("slow",false) else great >= MOST: continue
		# Two storylines about people do not begin in the same weeks.
		if arc.get("slow",false) and stamp-int(s.get("slow_at",-99)) < 8: continue
		if not holds(arc.start,now): continue
		# The small ones keep a distance, apart from those that belong to a certain day.
		if arc.get("side",false) and arc.id not in ["derby","abroad","roof"] and stamp-int(s.get("aside",-99)) < 7: continue
		if arc.get("side",false): s.aside = stamp
		if arc.get("slow",false): s.slow_at = stamp
		for flag in _flags(arc): s.get_or_add("flags",{}).erase(flag)
		var run := {"id":arc.id,"step":0,"at":[c.season,c.week],"f_at":s.get("f",{}).get("at",[]),"best":int({"drought":now.dry,"cold":now.cold,"wall":now.clean_run}.get(arc.id,now.streak)),"x":{"club":c.club,"hurt_total":now.hurt_total}.merged(Scenes.start(c))}
		match arc.id:
			"boot":
				var other := _scorer(c)
				run.x.merge({"x":other.get("name",""),"xc":other.get("club","")})
			"price": run.x.fee = "£%dM"%roundi(now.fresh_fee)
			"former":
				run.x.o = c.opponent()
				s.visited.append(c.opponent())
			"comeback": run.x.d = c.squad()[9].hurt.name
			"derby": run.x.merge({"o":c.opponent(),"d":Rivals.called(Rivals.between(Rivals.key_of(c,c.club_id),Rivals.key_of(c,c.opponent_id())))})
			"room": run.x.place0 = now.place
			"hands": run.x.gained0 = now.clean_season
			"bet":
				var many: int = 3 if now.gk else 2 if now.defender else 5 if now.forward else 3
				var words: String = ["","","two","three","four","five"][many]+(" clean sheets" if now.gk else " goals and assists")
				run.x.merge({"target":many,"gained0":now.clean_season if now.gk else now.points,"goal":words,"Goal":words[0].to_upper()+words.substr(1)})
		s.arcs.append(run)
		_chapter(c,s,run,arc.steps[0],"%s 0"%arc.id)
		return	# one at a time

static func _chapter(c, s: Dictionary, run: Dictionary, plan: Dictionary, key: String) -> void:
	var now := signs(c,run)
	var x := facts(c,now,run)
	x.m = int(run.best)
	if plan.has("n"): x.n = int(now.get(plan.n,0))
	_tell(c,s,key,x)

## `tonight` is right after the whistle: endings that hang on the match itself.
static func _go_on(c, s: Dictionary, tonight: bool) -> void:
	for run in s.arcs.duplicate():
		var arc := _arc(run.id)
		if arc.is_empty():
			s.arcs.erase(run)
			continue
		var now := signs(c,run)
		run.best = maxi(int(run.best),int({"drought":now.dry,"cold":now.cold,"wall":now.clean_run}.get(run.id,now.streak)))
		if s.get("f",{}).get("at",[]) == run.f_at and tonight: continue
		var over := false
		for end in arc.ends:
			if tonight and not ("scored" in end.when or "dry==0" in end.when or "clean" in end.when or "mark" in end.when or "shone" in end.when or "streak==0" in end.when): continue
			if not holds(end.when,now): continue
			s.arcs.erase(run)
			s.rest[run.id] = (c.season-1)*100+c.week+int(arc.rest)
			_chapter(c,s,run,end,"%s %s"%[run.id,end.id])
			over = true
			break
		if over or tonight: continue
		# A chapter that hangs on another answer than the one given is left out.
		var next: int = run.step+1
		while next < arc.steps.size() and "is_" in arc.steps[next].get("when","") and not holds(arc.steps[next].when,now): next += 1
		# Whoever has not seen the last chapters yet does not get another one on top.
		if arc.get("slow",false) and Scenes.waiting(s) >= 2 and level < 2: continue
		if next < arc.steps.size() and _rounds(c,run.at) > 0 and holds(arc.steps[next].get("when",""),now):
			run.step = next
			_chapter(c,s,run,arc.steps[next],"%s %d"%[run.id,next])

static func _tell(c, s: Dictionary, key: String, x: Dictionary) -> void:
	var plan: Dictionary = plans[key]
	var p: Dictionary = c.squad()[9]
	var title := fill(c,plan.title,x)
	var text := _words(c,plan,x)
	s.book.push_front({"key":key,"season":c.season,"week":mini(c.week,c.rounds()),"title":title,"text":text,"club":c.club,"age":p.age,"x":x})
	_shorten(s)
	var academy: bool = preload("res://career/academy.gd").active(c)
	if plan.has("news") and not academy: preload("res://career/newsroom.gd").file(c,"saga "+key,fill(c,plan.news.title[0],x)+".",x)
	if plan.size >= 1:
		c.Pathway.milestone(c,("" if plan.get("feat",false) else plan.name+": ")+title)
		# Whoever has seen it does not need a letter about it.
		var shown: bool = plan.has("show") and (level == 0 or level == 1 and plan.size >= 3)
		if not shown and not plan.get("quiet",false): c.Inbox.send(c,"saga "+key,title,text,"Storyline")
	if plan.has("by"): c.Story.apply(c,plan.by,title)
	if plan.has("show"):
		s.queue.append({"key":key,"x":x,"at":[c.season,c.week],"size":int(plan.size)})
		# The oldest small one gives way. All of them stay in the book.
		while s.queue.size() > WAITING+1:
			var least := 0
			for i in s.queue.size(): if s.queue[i].size < s.queue[least].size: least = i
			s.queue.remove_at(least)

# ---- what the pages need ----

## The next scene that wants to be seen, or {}. Old ones are left to the book.
static func due(c) -> Dictionary:
	_load()
	if level >= 2 or c.background or not active(c) and not c.Office.active(c): return {}
	var s := Scenes.store(c)
	s.queue = s.queue.filter(func(q): return _rounds(c,q.at) <= 4 and (level == 0 or q.size >= 3) and (plans.has(q.key) or q.key == "recap"))
	for q in s.queue: if q.size >= 3: return q
	# Of the smaller ones there is one in a round, so that nobody has to sit through three.
	if s.queue.is_empty(): return {}
	if s.queue[0].key.begins_with("match "): return s.queue[0]
	if s.get("shown",-1) == Scenes.stamp(c): return {}
	# Storylines before ordinary weeks, unless those have waited already.
	for q in s.queue: if not q.key.begins_with("day ") or _rounds(c,q.at) >= 2: return q
	return s.queue[0]

## A career that has not played a minute yet begins with a scene of its own.
static func opening(c) -> void:
	if not active(c) or c.season > 1 or c.week > 1 or c.legacy.get("lifetime",{}).get(c.squad()[9].id,{}).get("apps",0) > 0: return
	var s := of(c)
	var now := signs(c)
	if now.academy_apps > 0 or s.done.has("opening") or s.done.has("opening_young"): return
	for feat in feats: if feat.on == "start": _feat(c,s,feat,now)

static func seen(c, key: String) -> void:
	var s := Scenes.store(c)
	s.queue = s.queue.filter(func(q): return q.key != key)
	if not key.begins_with("match "): s.shown = Scenes.stamp(c)
	# Single scenes come into the book when they have been seen.
	if key.begins_with("day ") or key.begins_with("manager "):
		s.book.push_front({"key":key,"season":c.season,"week":mini(c.week,c.rounds()),"title":plans[key].title,"text":plans[key].text,"club":c.club,"age":c.squad()[9].age,"x":Scenes.facts(c)})
		_shorten(s)
	c._save()

## A chapter ready for the screen: shots with their words filled in.
static func scene(c, entry: Dictionary) -> Dictionary:
	_load()
	if entry.key == "recap": return Scenes.recap(c,entry)
	var plan: Dictionary = plans[entry.key]
	var x: Dictionary = entry.x
	var shots := []
	for one in plan.get("show",[]):
		var row: Dictionary = one.duplicate(true)
		if row.has("line") and "{" not in row.line: row.raw = row.line	# as it was recorded
		for field in ["line","ask"]: if row.has(field): row[field] = _quotes(fill(c,row[field],x))
		if row.has("options"):
			# Every answer keeps its number, also when one of them is not possible today.
			var now := signs(c) if active(c) else {}
			for i in row.options.size(): row.options[i].merge({"i":i,"say":_quotes(fill(c,row.options[i].say,x))},true)
			row.options = row.options.filter(func(o): return holds(o.get("if",""),now))
		shots.append(row)
	var sheet: Dictionary = plan.get("news",{})
	var head: String = fill(c,sheet.title[0],x) if sheet.has("title") else fill(c,plan.title,x)
	return {"key":entry.key,"kicker":plan.get("kicker","A GREAT MOMENT"),"name":plan.name if not plan.get("feat",false) else "","title":fill(c,plan.title,x),"text":_words(c,plan,x),"feat":plan.get("feat",false),"last":plan.get("last",false),"loose":plan.get("loose",false),"icon":plan.icon,"tone":plan.get("tone","history"),
		"chapter":int(entry.key.get_slice(" ",1))+1 if entry.key.get_slice(" ",1).is_valid_int() else 0,"head":head,"shout":fill(c,sheet.shout[0],x) if sheet.get("shout",[]).size() else head.to_upper(),"lead":fill(c,sheet.lead[0],x) if sheet.has("lead") else "","shots":shots,"x":x}

## An answer in front of the cameras. Returns the words that follow and what has changed.
static func answer(c, key: String, shot: int, index: int) -> Dictionary:
	var o: Dictionary = plans[key].show[shot].options[index]
	# Some storylines end the way you have answered.
	var s := Scenes.store(c)
	for run in s.arcs: if run.id == key.get_slice(" ",0): run.x.pick = index
	for flag in o.by.get("flags",[]): s.get_or_add("flags",{})[flag] = Scenes.stamp(c)
	var why: String = plans[key].title if "{" not in plans[key].title else plans[key].name
	var done: Dictionary = c.Story.apply(c,o.by,why) if active(c) else Scenes.apply(c,o.by,why)
	return {"words":_quotes(fill(c,o.out,s.book[0].x if s.book.size() else {"p":c.squad()[9].name})),"by":done}

## Typed quotation marks become printed ones.
static func _quotes(words: String) -> String:
	if '"' not in words: return words
	var out := ""
	var open := true
	for letter in words:
		if letter == '"':
			out += "“" if open else "”"
			open = not open
		else: out += letter
	return out

## What answers of a storyline leave behind for its later chapters.
static func _flags(arc: Dictionary) -> Array:
	var out := []
	for plan in arc.steps+arc.ends: for shot in plan.get("show",[]): for o in shot.get("options",[]): out.append_array(o.by.get("flags",[]))
	return out

## The book is full: single scenes of long ago go first.
static func _shorten(s: Dictionary) -> void:
	while s.book.size() > PAGES:
		var last: int = s.book.size()-1
		for i in range(s.book.size()-1,20,-1): if s.book[i].key.begins_with("day "):
			last = i
			break
		s.book.remove_at(last)

## Running storylines for the page: name, chapter, words and what is at stake.
static func running(c) -> Array:
	if not active(c): return []
	var out := []
	for run in of(c).arcs:
		var arc := _arc(run.id)
		if arc.is_empty(): continue
		var plan: Dictionary = arc.steps[run.step]
		var now := signs(c,run)
		var x := facts(c,now,run)
		if plan.has("n"): x.n = int(now.get(plan.n,0))
		var row := {"id":run.id,"name":arc.name,"icon":arc.icon,"title":fill(c,plan.title,x),"text":_words(c,plan,x),"step":run.step,"steps":arc.steps.size(),"at":run.at}
		if plan.has("stake"):
			var goal: float = now.get(plan.stake.of,0) if plan.stake.of is String else plan.stake.of
			row.stake = {"text":fill(c,plan.stake.text,x),"now":float(now.get(plan.stake.now,0)),"of":goal,"down":plan.stake.get("down",false)}
		out.append(row)
	return out

## The storyline that belongs to the next match, for the pages around it. {} without one.
static func strap(c) -> Dictionary:
	var rows := running(c)
	for row in rows: if row.id in ["former","fire","drought","duel","race","drop"]: return row
	return {} if rows.is_empty() else rows[0]

## How far a goal has come, from 0 to 1.
static func share(stake: Dictionary) -> float:
	if stake.of == 0: return 1.0 if stake.now <= 0 else 0.0
	return clampf(stake.of/maxf(stake.now,.001) if stake.down else stake.now/stake.of,0,1)

## What supporters write on a cloth while a storyline runs.
static func cloth(c) -> String:
	if not active(c): return ""
	for run in of(c).arcs:
		var words: String = _arc(run.id).get("cloth","")
		if words != "": return fill(c,words,{"p":c.squad()[9].name})
	return ""

## A goal of the player during a match. goals: how many tonight, with this one.
## Returns what it means for the storyline, for the goal card, or "".
static func goal(c, goals: int, minute: float, opponent := "") -> String:
	if not active(c): return ""
	var s := of(c)
	var p: Dictionary = c.squad()[9]
	var senior: bool = not preload("res://career/academy.gd").active(c)
	var total := career_goals(c)+goals if senior else -1
	if total == 1: return "THE FIRST GOAL OF A CAREER"
	if total in [50,100,150,200,250,300,400,500,600,700,800,900,1000]: return "CAREER GOAL NUMBER %d"%total
	if goals == 1:
		if int(s.get("dry",0)) >= 4: return "THE SILENCE IS OVER AFTER %d MATCHES"%s.dry
		if s.arcs.any(func(a): return a.id == "former" and a.x.get("o","") == opponent): return "AGAINST THE CLUB THAT LET %s GO"%fill(c,"{S}",{"p":p.name})
		if s.arcs.any(func(a): return a.id == "comeback"): return "BACK FROM INJURY, AND BACK ON THE LIST"
		if int(s.streak) >= 2: return "%d MATCHES IN A ROW WITH A GOAL"%(int(s.streak)+1)
	if goals == 3: return "HAT-TRICK AT %d YEARS OF AGE"%p.age if p.age <= 19 else "THREE TONIGHT"
	if goals == 4: return "FOUR TONIGHT. THE BALL IS YOURS"
	if goals >= 5: return "%d TONIGHT. NOBODY WILL BELIEVE THIS"%goals
	if minute >= 86 and s.arcs.any(func(a): return a.id in ["race","fairy","drop"]): return "SO LATE, AND SO IMPORTANT"
	if senior and s.arcs.any(func(a): return a.id == "boot") and c.season_goals+goals > int(_scorer(c).get("goals",0)): return "TOP OF THE SCORERS"
	if goals == 1 and p.age <= 18: return "%d YEARS OLD"%p.age
	return ""

## The collection of great moments: what is done, what can still be done and how.
static func shelf(c) -> Array:
	var s := of(c)
	var gk: bool = c.Keeper.mine(c)
	var back: bool = c.squad()[9].position in ["CB","LB","RB"]
	var out := []
	for feat in feats:
		if feat.on == "start": continue
		if not s.done.has(feat.id) and (" gk" in " "+feat.get("when","") and not gk or "defender" in feat.get("when","") and not back): continue
		var page := {}
		for row in s.book: if row.key == "feat "+feat.id:
			page = row
			break
		if feat.get("hide",false) and not s.done.has(feat.id) and c.squad()[9].age > 23: continue
		var limit := RegEx.create_from_string("age<=(\\d+)").search(feat.get("when",""))
		out.append({"id":feat.id,"name":feat.known,"how":feat.how,"done":s.done.has(feat.id),"page":page,"gone":not s.done.has(feat.id) and limit != null and c.squad()[9].age > int(limit.get_string(1))})
	return out

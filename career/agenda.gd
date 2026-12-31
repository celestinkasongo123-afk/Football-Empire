extends RefCounted
## Everything that happens in the week before the next league match, and what the weeks after
## it bring: every match of the club, the country and the youth teams, with a day of its own,
## and everything else somebody would write into a calendar. This file only looks. It never
## changes a career.

const Tour = preload("res://career/tournaments.gd")
const Youth = preload("res://career/youth.gd")
const Nations = preload("res://career/nations.gd")
const Cups = preload("res://career/cups.gd")
const Academy = preload("res://career/academy.gd")
const Prizes = preload("res://career/prizes.gd")
const Kits = preload("res://game/kits.gd")
const FRIENDLY := "U18 friendly"
const GROWN := "Now with the senior national team"
const SHORT := [["European Championship","Euros"],["Africa Cup of Nations","AFCON"],["Olympic Football Tournament","Olympics"],["International friendlies","Friendly"],[" qualifying"," qualifier"]]

static func brief(name: String) -> String:
	for pair in SHORT: name = name.replace(pair[0],pair[1])
	return name

## Competition and stage in one line, without saying a thing twice.
static func full(name: String, stage: String) -> String:
	var short := brief(name)
	return short if stage in ["","International"] or stage.to_lower() in short.to_lower() else short+", "+stage.left(1).to_lower()+stage.substr(1)

# ---- the matches of this week ----

## Changes with everything the list depends on, so that a page can ask as often as it likes.
static func _stamp(c) -> Array:
	var done := 0
	for list in [Nations.edition(c),Youth.edition(c),Tour.edition(c)]: for t in list.values(): done += int(t.done)*31+t.lines.size()
	var p: Dictionary = c.squad()[9]
	return [c.get_instance_id(),c.mode,c.season,c.week,c.club_id,c.competition_key,c.fitness,c.trust,roundi(c.form*20),roundi(c.skill*20),p.age,p.nation,p.position,p.has("hurt"),p.get("suspension",0),p.has("unsigned"),p.get("caps",0),p.get("stage",1),p.get("intl_retired",0),c.youth.size(),done]

static var _key := []
static var _list := []

## Matches besides the one that ends the week, in the order they take place:
## {id, kind (club, nation, young, friendly), name, stage, mine, other, home, before (days before
## the end of the week), done, score, line, fixture (for main.start_game, {} when it is over)}
static func matches(c) -> Array:
	var stamp := _stamp(c)
	if stamp != _key:
		_list = _matches(c)
		_key = stamp
	return _list

static func _matches(c) -> Array:
	var out := []
	if c.background or c.rosters.is_empty() or c.week > c.rounds(): return out
	var player: bool = c.mode == "player"
	var p: Dictionary = c.squad()[9]
	if player:
		for r in c.youth: if r.season == c.season and r.week == c.week and r.played and str(r.competition).begins_with(FRIENDLY):
			var score: PackedStringArray = str(r.competition).trim_prefix(FRIENDLY).strip_edges().split(" – ")
			out.append({"id":FRIENDLY,"rank":-2,"kind":"friendly","name":FRIENDLY,"stage":"International","mine":r.nation,"other":r.opponent,"home":true,"done":true,"score":[int(score[0]),int(score[1])],"line":r,"fixture":{}})
		var call: Dictionary = Cups.youth_call(c)
		if not call.is_empty(): out.append({"id":FRIENDLY,"rank":-2,"kind":"friendly","name":FRIENDLY,"stage":"International","mine":p.nation,"other":call.opponent,"home":true,"done":false,"fixture":call})
		for list in [Nations.edition(c),Youth.edition(c)]: for t in list.values():
			for line in t.lines: if line.week == c.week and line.season == c.season and line.get("played",false): out.append(_past(t,line,"young"))
		for f in Youth.due(c): out.append({"id":f.young,"rank":Youth.rank_of(f),"kind":"nation" if f.has("country") else "young","name":f.key,"stage":f.stage,"mine":f.get("country",c.club),"other":f.opponent,"home":not f.away,"neutral":f.get("arena","") != "","done":false,"fixture":f,"minutes":f.get("minutes",90)})
	if not (player and (Academy.active(c) or c.Contract.unattached(c))):
		for t in Tour.edition(c).values(): for line in t.lines: if line.week == c.week and line.season == c.season and line.get("played",true): out.append(_past(t,line,"club"))
		for f in Tour.due(c): out.append({"id":f.tour,"rank":10,"kind":"club","name":f.key,"stage":f.stage+(", leg %d"%f.leg if f.leg else ""),"mine":c.club,"other":f.opponent,"home":not f.away,"done":false,"fixture":f})
		# Careers from before the real competitions.
		for key in [c.competition_key,"Champions League"]+(Cups.NATIONAL.keys() if player else []):
			var f: Dictionary = Cups.fixture(c,key)
			if not f.is_empty(): out.append({"id":key,"rank":11,"kind":"nation" if f.has("country") else "club","name":"National cup" if key == c.competition_key else key,"stage":"Knockout","mine":f.get("country",c.club),"other":f.opponent,"home":not f.away,"done":false,"fixture":f})
	out.sort_custom(func(a,b): return a.rank < b.rank if a.rank != b.rank else a.id < b.id)
	var days := spread(preload("res://career/week.gd").length(c),out.size())
	for i in out.size(): out[i].before = days[i]
	return out

static func _past(t: Dictionary, line: Dictionary, kind: String) -> Dictionary:
	var rank := 10 if kind == "club" else -1 if Youth.senior(t) else 0 if t.nations else 9 if t.key == "Under-21 League" else 1
	return {"id":t.key,"rank":rank,"kind":"nation" if kind == "young" and t.nations else kind,"name":t.name,"stage":line.stage,"mine":line.club,"other":line.opponent,"home":true,"done":true,"score":[line.gf,line.ga],"line":line,"fixture":{}}

## Days before the end of the week for a number of matches, the first one first, as far apart
## as the week allows.
static func spread(length: int, count: int) -> Array:
	var out := []
	for i in count:
		var at := roundi(length*(i+1.0)/(count+1.0)-.01)
		out.push_front(clampi(at,1,length-1))
	# More matches than days cannot happen in a real calendar, but nothing may break then.
	for i in range(1,out.size()): if out[i] >= out[i-1]: out[i] = maxi(1,out[i-1]-1)
	return out

static func on(c, before: int) -> Dictionary:
	for m in matches(c): if m.before == before: return m
	return {}

## What has to be played next, the end of the week not included.
static func next(c) -> Dictionary:
	for m in matches(c): if not m.done: return m
	return {}

## The day of a fixture, or 0 for the match that ends the week.
static func day_of(c, fixture: Dictionary) -> int:
	if fixture.is_empty(): return 0
	var id: String = fixture.get("young",fixture.get("tour",fixture.get("key","")))
	for m in matches(c): if m.id == id: return m.before
	return 0

## The match at the end of the week: league, academy league or cup, or nothing.
static func last(c) -> Dictionary:
	if c.week > c.rounds() or c.mode == "player" and c.Contract.unattached(c) or c.mode == "manager" and c.Office.idle(c): return {}
	if c.mode == "player" and Academy.active(c):
		var f: Dictionary = Academy.fixture(c)
		var pair: Array = Academy.games(c,c.week)[0]
		var other: int = f.other if not f.is_empty() else pair[0]+pair[1]-c.club_id
		return {"kind":"academy","name":f.key if not f.is_empty() and f.cup else "Academy League","stage":"Under 18","mine":c.club,"other":c.CLUBS[other],"club":other,"home":not f.away if not f.is_empty() else pair[0] == c.club_id,"fixture":f,"out":f.is_empty()}
	var plan: Dictionary = c.match_plan()
	return {"kind":"league","name":title_of(c),"stage":"Round %d"%c.week,"mine":c.club,"other":c.opponent(),"club":c.opponent_id(),"home":c.fixtures()[0][0] == c.club_id,"fixture":{},"out":plan.minutes == 0,"why":plan.get("reason",""),"minutes":plan.minutes}

static func title_of(c) -> String:
	var name: String = c.Universe.titles[c.league_id]
	return name.get_slice(" • ",1) if " • " in name else name

## Matches of the own teams that take place without the player, and why.
static func without(c) -> Array:
	var out := []
	if c.mode != "player" or c.background or c.week > c.rounds(): return out
	var p: Dictionary = c.squad()[9]
	for list in [Nations.edition(c),Youth.edition(c)]: for t in list.values():
		if t.key == "Under-21 League" or t.winner != "" or t.done >= t.weeks.size() or t.weeks[t.done] != c.week: continue
		var me: String = Youth.mine(c,t)
		if me not in t.clubs or not Youth.alive(t,me) or not Youth.fixture(c,t.key).is_empty(): continue
		if not Youth.senior(t) and p.age > t.age: continue
		if Youth.senior(t) and Academy.active(c): continue
		if not t.nations and not Academy.active(c): continue
		var now: Dictionary = Youth.upcoming(c,t)
		if now.is_empty() or now.week != c.week or now.other == "": continue
		var role: Dictionary = Youth.role(c,t)
		if role.get("why","") == GROWN: continue	# not one of them any more
		out.append({"name":t.name,"stage":now.stage,"mine":me,"other":Youth.club(c,now.other),"nation":t.nations,"why":role.get("why","")})
	if p.age < 18 and c.week in Youth.FRIENDLY and Kits.NATIONAL.has(p.nation) and Cups.youth_available(c) and Cups.youth_call(c).is_empty():
		out.append({"name":FRIENDLY,"stage":"International","mine":p.nation,"other":Cups.youth_rival(c),"nation":true,"why":"Injured" if c.Medical.injured(p) else "Not fit enough" if c.fitness < 60 else "The coach wants to see better form"})
	if not Academy.active(c) and not c.Contract.unattached(c): for t in Tour.edition(c).values():
		var when: Array = Tour.weeks(c,t)
		if t.winner != "" or t.done >= when.size() or when[t.done] != c.week or not Tour.fixture(c,t.key).is_empty(): continue
		var now: Dictionary = Tour.upcoming(c,t)
		if now.is_empty() or now.week != c.week or now.other == "": continue
		out.append({"name":t.name,"stage":now.stage,"mine":c.club,"other":Tour.club(c,now.other),"nation":false,"why":c.match_plan().get("reason","")})
	return out

# ---- what has been played ----

## Every match of this season so far with the player or the club in it, the newest first:
## {week, icon, name, stage, mine, other, nation, home, score, line}. The league is one of many.
static func played(c, count := 99) -> Array:
	var out := []
	if c.background or c.rosters.is_empty(): return out
	var young: bool = c.mode == "player" and Academy.active(c)
	if young:
		for r in Academy.record(c).history: if r.season == c.season: out.append({"week":r.week,"rank":0,"icon":"trophy" if r.get("cup",false) else "ball","name":"Academy Cup" if r.get("cup",false) else "Academy League","stage":"","other":r.rival,"nation":false,"home":true,"place":"","score":[r.gf,r.ga],"line":r})
	else:
		for r in c.archive: if r[0] == c.season and c.club_id in [r[2],r[3]]:
			var k := 0 if r[2] == c.club_id else 1
			out.append({"week":r[1],"rank":0,"icon":"ball","name":title_of(c),"stage":"","other":c.CLUBS[r[3-k]],"club":r[3-k],"nation":false,"home":k == 0,"place":"H" if k == 0 else "A","score":[r[4+k],r[5-k]],"line":{}})
	if c.mode == "player":
		for list in [Nations.edition(c),Youth.edition(c)]: for t in list.values(): for l in t.lines: if l.season == c.season and l.appeared and l.week <= c.rounds(): out.append(_told(t,l,"globe" if t.nations else "cap"))
		for r in c.youth: if r.season == c.season and r.status == "Selected" and str(r.competition).begins_with(FRIENDLY):
			var score: PackedStringArray = str(r.competition).trim_prefix(FRIENDLY).strip_edges().split(" – ")
			out.append({"week":r.week,"rank":3,"icon":"globe","name":FRIENDLY,"stage":"","other":r.opponent,"nation":true,"home":true,"place":"","score":[int(score[0]),int(score[1])],"line":r})
	if not young: for t in Tour.edition(c).values(): for l in t.lines: if l.season == c.season: out.append(_told(t,l,"trophy"))
	out.sort_custom(func(a,b): return a.week > b.week if a.week != b.week else a.rank < b.rank)
	return out.slice(0,count)

static func _told(t: Dictionary, l: Dictionary, icon: String) -> Dictionary:
	return {"week":l.week,"rank":{"globe":2,"cap":1,"trophy":1}[icon],"icon":icon,"name":t.name,"stage":l.stage,"other":l.opponent,"nation":icon == "globe","home":true,"place":"","score":[l.gf,l.ga],"line":l}

# ---- the weeks after this one ----

## Matches of one round to come: {icon, name, stage, other, home, sure}. `sure` is false when
## the team has to get there first or the draw is still to come.
static func round_of(c, week: int) -> Array:
	var out := []
	if week > c.rounds(): return out
	var young: bool = c.mode == "player" and Academy.active(c)
	var free: bool = c.mode == "player" and c.Contract.unattached(c)
	if c.mode == "player":
		var p: Dictionary = c.squad()[9]
		if p.age < 18 and week in Youth.FRIENDLY and Kits.NATIONAL.has(p.nation): out.append({"icon":"globe","nation":p.nation,"name":FRIENDLY,"stage":"","other":Cups.youth_rival(c,week),"home":true,"sure":true})
		for list in [Nations.edition(c),Youth.edition(c)]: for t in list.values():
			if t.key == "Under-21 League" and (young or c.match_plan().minutes > 0): continue
			if Youth.senior(t) and young or not Youth.senior(t) and p.age > t.age or not t.nations and not young and t.key != "Under-21 League": continue
			var row := _step(c,t,Youth.mine(c,t),week,t.weeks)
			if not row.is_empty(): out.append(row.merged({"icon":"globe" if t.nations else "cap","nation":p.nation if t.nations else ""}))
	if not young and not free:
		for t in Tour.edition(c).values():
			var row := _step(c,t,Tour.own(c),week,Tour.weeks(c,t))
			if not row.is_empty(): out.append(row.merged({"icon":"trophy","nation":""}))
	if young:
		var pair: Array = Academy.games(c,week)[0]
		var other: int = pair[0]+pair[1]-c.club_id
		var cup: bool = week >= c.rounds()-2 and week < c.rounds()
		out.append({"icon":"ball","nation":"","name":"Academy League","stage":"","other":c.CLUBS[other],"club":other,"home":pair[0] == c.club_id,"sure":true})
		if cup: out.append({"icon":"trophy","nation":"","name":"Academy Cup","stage":"Semi-final" if week == c.rounds()-2 else "Final","other":"","home":true,"sure":false})
	elif not free:
		var other: int = c.opponent_id(week)
		out.append({"icon":"ball","nation":"","name":"League","stage":"","other":c.CLUBS[other],"club":other,"home":c.fixtures(week)[0][0] == c.club_id,"sure":true})
	return out

static func _step(c, t: Dictionary, me: String, week: int, weeks: Array) -> Dictionary:
	var step := weeks.find(week)
	if me == "" or step < t.done or t.winner != "" or me not in t.clubs: return {}
	var tour := not t.has("weeks")
	if not (Tour.alive(t,me) if tour else Youth.alive(t,me)): return {}
	var at: Array = Tour.locate(t,step) if tour else Youth.locate(t,step)
	var row := {"name":t.name,"stage":Tour.stage(t,step) if tour else Youth.stage(t,step),"other":"","home":true,"sure":false}
	if at[0] >= 0:
		if at[0] >= t.days.size(): return row
		for g in t.days[at[0]]: if me in [g[0],g[1]] and g.size() == 2: return row.merged({"other":Tour.club(c,g[1] if g[0] == me else g[0]),"home":g[0] == me,"sure":true},true)
		return {}
	if at[1] < t.rounds.size():
		for tie in t.rounds[at[1]].ties: if me in [tie.a,tie.b]: return row.merged({"other":Tour.club(c,tie.b if tie.a == me else tie.a),"home":(tie.a == me) == (at.size() < 3 or at[2] == 0),"sure":true},true)
		return {}	# through without a match
	return row

# ---- everything else ----

## What else happens: {before, icon, title, text, go, tone}. `go` names the page behind it.
static func events(c) -> Array:
	var out := []
	if c.background or c.rosters.is_empty() or c.week > c.rounds(): return out
	var Week = preload("res://career/week.gd")
	var long: int = Week.length(c)
	var today: int = long-1
	if c.mode == "player":
		var ahead: Array = Week.ahead(c)
		today = ahead[0] if ahead.size() else 0
	var add := func(before: int, icon: String, title: String, text := "", go := "", tone := ""): out.append({"before":clampi(before,0,long-1),"icon":icon,"title":title,"text":text,"go":go,"tone":tone})
	_season(c,long,today,add)
	if c.mode == "player": _player(c,long,today,add)
	else: _manager(c,today,add)
	_cups(c,add)
	var show := television(c)
	if not show.is_empty(): add.call(show.before,"camera","On TV: %s against %s"%[show.home,show.away],show.league,"world","quiet")
	for night in elsewhere(c): add.call(3 if long > 4 else 1,"camera","On TV: %s against %s"%[night.home,night.away],full(night.name,night.stage),night.go,"quiet")
	out.sort_custom(func(a,b): return a.before > b.before)
	return out

static func _season(c, long: int, today: int, add: Callable) -> void:
	var tonight: String = Prizes.tonight(c)
	if tonight != "" and not (c.mode == "player" and Academy.active(c)): add.call(maxi(1,long-2),"star",Prizes.night(c,c.season-1,tonight).title,"You are invited" if Prizes.invited(c,tonight) else "The evening of the winners","gala","gold")
	elif c.season > 1 and c.week == Prizes.nominee_week(c) and Prizes.night(c,c.season-1,"ballon").get("open",false): add.call(3,"star","The thirty names for the Ballon d'Or are out","The evening is in round %d"%Prizes.week_of(c,"ballon"),"awards","gold")
	if c.week <= c.rounds() and not (c.mode == "player" and Academy.active(c)):
		if c.week in [1,12]: add.call(today,"transfer","The transfer window %s"%("is open" if c.week == 1 else "opens"),"Three rounds, then it closes","transfers")
		elif c.week in [3,14]: add.call(0,"transfer","The transfer window closes","After this match nobody can move any more","transfers","alarm")
	var Awards = preload("res://career/awards.gd")
	if c.week > 2 and (c.week == c.rounds() or Awards.month_at(c,c.week+1) != Awards.month_at(c,c.week)): add.call(0,"medal","The player of the month is chosen","This match counts for %s"%["January","February","March","April","May","June","July","August","September","October","November","December"][Awards.month_at(c,c.week)-1],"awards")
	if c.week == c.rounds(): add.call(0,"flag","Last round of the season","","table","gold")
	elif c.week == c.rounds()/2: add.call(0,"flag","The season is half over after this match","","table")

static func _player(c, long: int, today: int, add: Callable) -> void:
	var p: Dictionary = c.squad()[9]
	var young: bool = Academy.active(c)
	var free: bool = c.Contract.unattached(c)
	for m in without(c): add.call(3 if on(c,3).is_empty() else 4 if long > 5 else 1,"globe" if m.nation else "trophy","%s: %s against %s"%[brief(m.name),m.mine,m.other],"Without you.  "+m.why,"country" if m.nation else "cups","quiet")
	# The body.
	if p.has("hurt"): add.call(today,"heart","%s: %d round%s to go"%[p.hurt.name,p.hurt.left,"" if p.hurt.left == 1 else "s"],"The physio has a plan for you","medical","alarm")
	if p.get("suspension",0) > 0: add.call(0,"warning","Suspended","%d match%s"%[p.suspension,"" if p.suspension == 1 else "es"],"","alarm")
	if not c.trained and not p.has("hurt"): add.call(today,"cone","A personal session is waiting","One attribute each round","training")
	# Decisions.
	var wait: Dictionary = c.Story.waiting(c)
	if not wait.is_empty(): add.call(today,"talk",wait.title,"Decide within %d round%s"%[c.Story.of(c).moment.left,"" if c.Story.of(c).moment.left == 1 else "s"],"story","gold")
	if c.offers.size() and not young: add.call(today,"file","%d club%s would like to sign you"%[c.offers.size(),"" if c.offers.size() == 1 else "s"],"The window closes after this match" if c.week in [3,14] else "","transfers","alarm" if c.week in [3,14] else "gold")
	if young:
		if Academy.ready(c): add.call(today,"file","The first team has an offer for you","","academy","gold")
		elif Academy.trial_available(c): add.call(long-2 if on(c,long-2).is_empty() else today,"whistle","A trial with the first team","Whenever you feel ready this season","trial","gold")
		else:
			var missing: String = Academy.missing(c)
			if missing != "": add.call(0,"target","On the way to the first team",missing.left(1).to_upper()+missing.substr(1),"academy")
	else:
		_contract(c,p,today,add)
		_sponsors(c,today,add)
		_coach(c,add)
	if not free and not young: _rival(c,add)
	if not young and Kits.NATIONAL.has(p.nation) or Youth.region(p.nation) != "": _squad(c,add)
	_marks(c,p,add)
	var line: Dictionary = c.Saga.strap(c) if c.Saga.active(c) else {}
	if not line.is_empty() and not free: add.call(0,line.icon,line.name,line.stake.text if line.has("stake") else line.title,"story")
	if c.fitness < 65 and not p.has("hurt"): add.call(today,"heart","Your legs are heavy","Fitness %d. Rest helps before the match"%c.fitness,"","alarm")

static func _contract(c, p: Dictionary, today: int, add: Callable) -> void:
	var K = c.Contract
	if K.unattached(c): return
	if p.has("loan") and p.loan.get("end",-1) >= 0:
		var left: int = p.loan.end-c.week
		if left <= 2: add.call(0,"file","Your loan ends"+(" after this match" if left <= 0 else " in %d rounds"%left),"","agent","alarm")
	if not K.final_year(c) or not K.agreed(c).is_empty(): return
	if not K.talks(c).is_empty() and K.talks(c).get("status","") == "Open": add.call(today,"pen","A new contract lies on the table","The offer stands until the season ends","contract","gold")
	elif c.week == K.half(c)-1: add.call(0,"file","The club decides about your contract","After this match they say whether they want to keep you","contract","alarm")
	if K.suitors(c).size(): add.call(today,"file","%d club%s ask about next season"%[K.suitors(c).size(),"" if K.suitors(c).size() == 1 else "s"],"You can agree a free transfer for the summer","contract","gold")
	if c.week >= c.rounds()-1: add.call(0,"warning","Your contract runs out in %d round%s"%[c.rounds()-c.week+1,"" if c.week == c.rounds() else "s"],"","contract","alarm")

static func _sponsors(c, today: int, add: Callable) -> void:
	var life: Dictionary = c.Life.of(c)
	var now: int = (c.season-1)*60+c.week
	for o in life.offers: if o.until-now <= 2: add.call(today,"file","%s want an answer"%o.brand,"Their offer ends "+("after this match" if o.until-now <= 1 else "in two rounds"),"life","alarm")
	var fresh: int = life.offers.filter(func(o): return o.until-now > 2).size()
	if fresh: add.call(today,"bag","%d sponsor%s would like to work with you"%[fresh,"" if fresh == 1 else "s"],"","life","quiet")
	for d in life.deals:
		var what: String = "clean sheet" if c.Keeper.mine(c) else "goal or assist"
		if not d.get("hit",false) and d.goal-d.done == 1: add.call(0,"bag","One %s to the bonus of %s"%[what,d.brand],"£%s"%c.Life._money(d.bonus),"life","gold")
		elif d.left == 1: add.call(0,"bag","Last round of the deal with %s"%d.brand,"","life")

static func _coach(c, add: Callable) -> void:
	var r: Dictionary = preload("res://career/coach.gd").report(c)
	if r.get("active",false): add.call(0,"whistle","Target of your coach: match %d of 3"%(r.games.size()+1),("A goal or an assist" if r.impact else "A rating of 6.5")+" counts, %d so far"%r.hits,"manager")
	var promise: Dictionary = c.squad()[9].get("promise",{})
	if promise.get("status","") == "Active": add.call(0,"clock","Promised playing time: %d of %d minutes"%[promise.played,promise.target],"Match %d of 6"%(promise.rounds+1),"manager")
	if c.Life.captain(c): add.call(0,"flag","You wear the armband","","life")

static func _rival(c, add: Callable) -> void:
	var R = preload("res://career/rivals.gd")
	var derby: Dictionary = R.between(R.key_of(c,c.club_id),R.key_of(c,c.opponent_id()))
	if derby.get("heat",0) >= 1: add.call(0,"flag",derby.name,"A win means more than three points","table","gold")
	var stake: String = R.stakes(c)
	if stake in ["title","drop"]: add.call(0,"trophy" if stake == "title" else "warning","The title is at stake" if stake == "title" else "The place in the league is at stake","","table","alarm" if stake == "drop" else "gold")
	var them: Dictionary = c.Story.of(c).get("rival",{})
	if not them.is_empty() and them.get("club","") == c.opponent(): add.call(0,"people","%s plays for them"%them.name,"Your rival this season","story","gold")

## The country names its squad in the round before a match.
static func _squad(c, add: Callable) -> void:
	for list in [Nations.edition(c),Youth.edition(c)]: for t in list.values():
		if not t.nations or not Youth.senior(t) and c.squad()[9].age > t.age or Youth.senior(t) and Academy.active(c): continue
		if t.winner != "" or t.done >= t.weeks.size() or t.weeks[t.done] != c.week+1: continue
		var up: Dictionary = Youth.upcoming(c,t)
		if up.is_empty(): continue
		var role: Dictionary = Youth.role(c,t)
		if role.get("why","") == GROWN: continue
		add.call(2,"globe","%s name their squad"%Youth.team(c,t,Youth.mine(c,t)),"%s, next round. %s"%[brief(t.name),"You are in it as things stand" if role["in"] else role.get("why","")],"country","gold" if role["in"] else "quiet")

static func _marks(c, p: Dictionary, add: Callable) -> void:
	if Academy.active(c): return
	var row: Dictionary = c.legacy.get("lifetime",{}).get(p.id,{})
	for part in [["apps","match","matches",1],["goals","goal","goals",2],["assists","assist","assists",2]]:
		for mark in [10,25,50,100,150,200,300,400,500]:
			var left: int = mark-int(row.get(part[0],0))
			if left >= 1 and left <= part[3]: add.call(0,"medal","Your %d%s league %s"%[mark,"th",part[1]] if left == 1 else "%d %s to your %dth in the league"%[left,part[2],mark],"","records")
	if c.season_goals+c.season_assists < 5: return
	for r in preload("res://career/awards.gd").chase(c):
		var left: int = r.mark-r.own+1
		if left >= 1 and left <= 3 and r.field != "ball": add.call(0,"medal","%d to go: %s"%[left,r.title],"%s holds the record with %d"%[r.holder,r.mark],"records","gold")

## Rounds that are drawn when the matches of this week are over.
static func _cups(c, add: Callable) -> void:
	var lists := [[Tour.edition(c).values(),true]] if not (c.mode == "player" and Academy.active(c)) else []
	if c.mode == "player": lists.append([Youth.edition(c).values(),false])
	for list in lists: for t in list[0]:
		var me: String = Tour.own(c) if list[1] else Youth.mine(c,t)
		if t.winner != "" or me not in t.clubs or t.key == "Under-21 League" or not (Tour.alive(t,me) if list[1] else Youth.alive(t,me)): continue
		if not list[1] and (c.squad()[9].age > t.age or not t.nations and not Academy.active(c)): continue
		var weeks: Array = Tour.weeks(c,t) if list[1] else t.weeks
		if t.done >= weeks.size()-1 or weeks[t.done] != c.week: continue
		var here: Array = Tour.locate(t,t.done) if list[1] else Youth.locate(t,t.done)
		var then: Array = Tour.locate(t,t.done+1) if list[1] else Youth.locate(t,t.done+1)
		if then[1] > here[1] and then[1] >= 1: add.call(1,"cup","%s: draw of the next round"%brief(t.name),Tour.stage(t,t.done+1) if list[1] else Youth.stage(t,t.done+1),"cups" if list[1] else "youth")

static func _manager(c, today: int, add: Callable) -> void:
	if c.Office.idle(c):
		add.call(today,"file","You are looking for a job","","office","alarm")
		return
	var o: Dictionary = c.Office.of(c)
	if o.has("question"): add.call(today,"mic","The press is waiting for an answer","","office","gold")
	if o.bids.size(): add.call(today,"transfer","%d bid%s for your players"%[o.bids.size(),"" if o.bids.size() == 1 else "s"],"","bids","gold")
	if o.confidence < c.Office.WARN: add.call(0,"warning","The board is losing patience","The next results decide","office","alarm")
	var away: Array = c.Medical.absent(c,c.club_id)
	if away.size(): add.call(today,"heart","%d player%s missing"%[away.size()," is" if away.size() == 1 else "s are"],"","lineup","alarm")
	if c.week%6 == 0: add.call(0,"building","New vacancies after this round","","office")
	_rival_boss(c,add)

static func _rival_boss(c, add: Callable) -> void:
	var R = preload("res://career/rivals.gd")
	var derby: Dictionary = R.between(R.key_of(c,c.club_id),R.key_of(c,c.opponent_id()))
	if derby.get("heat",0) >= 1: add.call(0,"flag",derby.name,"The supporters expect a lot","table","gold")
	var stake: String = R.stakes(c)
	if stake in ["title","drop"]: add.call(0,"trophy" if stake == "title" else "warning","The title is at stake" if stake == "title" else "The place in the league is at stake","","table","alarm" if stake == "drop" else "gold")

# ---- what is on television ----

static var _nights := [[],[]]

## The greatest match of other teams in the Champions League and its sisters, and between
## countries, when they play this week.
static func elsewhere(c) -> Array:
	var stamp := [c.season,c.week,c.competition_key,c.club_id,Tour.edition(c).values().reduce(func(sum,t): return sum+t.done,0)]
	if _nights[0] == stamp: return _nights[1]
	var out := []
	var best := {}
	var most := 0.0
	var seats: Dictionary = Tour.places(c)
	for t in Tour.edition(c).values():
		if not Tour.PLANS.has(t.key) or t.winner != "": continue
		var when: Array = Tour.weeks(c,t)
		if t.done >= when.size() or when[t.done] != c.week: continue
		var at: Array = Tour.locate(t,t.done)
		var pairs: Array = t.days[at[0]].filter(func(g): return g.size() == 2) if at[0] >= 0 and at[0] < t.days.size() else t.rounds[at[1]].ties.map(func(x): return [x.a,x.b]) if at[1] >= 0 and at[1] < t.rounds.size() else []
		for pair in pairs:
			if Tour.own(c) in pair or not seats.has(pair[0]) or not seats.has(pair[1]): continue
			var a: float = Tour.power(c,seats[pair[0]])
			var b: float = Tour.power(c,seats[pair[1]])
			var value := minf(a,b)*2.0+maxf(a,b)+(6.0 if t.key == "Champions League" else 0.0)
			if value > most:
				most = value
				best = {"home":Tour.club(c,pair[0]),"away":Tour.club(c,pair[1]),"name":t.name,"stage":Tour.stage(t,t.done),"go":"cups"}
	if not best.is_empty(): out.append(best)
	best = {}
	most = 9999.0
	var order: Array = Nations.by_rank(c,Nations.points(c).keys()) if not Nations.edition(c).is_empty() else []
	for t in Nations.edition(c).values():
		if t.winner != "" or t.done >= t.weeks.size() or t.weeks[t.done] != c.week: continue
		var at: Array = Youth.locate(t,t.done)
		var pairs: Array = t.days[at[0]].filter(func(g): return g.size() == 2) if at[0] >= 0 and at[0] < t.days.size() else t.rounds[at[1]].ties.map(func(x): return [x.a,x.b]) if at[1] >= 0 and at[1] < t.rounds.size() else []
		for pair in pairs:
			if c.mode == "player" and c.squad()[9].nation in pair: continue
			var a := order.find(pair[0])
			var b := order.find(pair[1])
			if a < 0 or b < 0: continue
			var value := maxf(a,b)*2.0+minf(a,b)
			if value < most:
				most = value
				best = {"home":pair[0],"away":pair[1],"name":t.name,"stage":Youth.stage(t,t.done),"go":"world"}
	if not best.is_empty(): out.append(best)
	_nights = [stamp,out]
	return out

static var _seen := [[],{}]

## The best match of all other leagues in these days: {home, away, league, before}.
static func television(c) -> Dictionary:
	var stamp := [c.season,c.week,c.competition_key,c.world.size()]
	if _seen[0] == stamp: return _seen[1]
	var U = c.Universe
	var end: int = 365*(c.season-1)+U.day(c.league_id,c.week,c.club_id)
	var from: int = end-preload("res://career/week.gd").length(c)
	var best := {}
	var most := 0.0
	for key in c.world:
		var w: Dictionary = c.world[key]
		var i: int = w.league_id
		if i < 3 or w.week > 2*(U.groups[i].size()-1) or i == c.league_id: continue
		var strength: Array = w.rosters.map(func(squad): return squad.slice(0,11).reduce(func(sum,p): return sum+p.rating,0)/11.0)
		for pair in U.fixtures(i,w.week):
			if pair[0] >= strength.size() or pair[1] >= strength.size(): continue
			var value: float = minf(strength[pair[0]],strength[pair[1]])*2.0+maxf(strength[pair[0]],strength[pair[1]])
			if value <= most: continue
			var day: int = 365*(w.season-1)+U.day(i,w.week,pair[0])
			if day <= from or day > end: continue
			most = value
			best = {"home":U.groups[i][pair[0]],"away":U.groups[i][pair[1]],"league":U.titles[i].get_slice(" • ",1) if " • " in U.titles[i] else U.titles[i],"before":end-day}
	_seen = [stamp,best]
	return best

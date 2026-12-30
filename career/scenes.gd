extends RefCounted
## The scenes of data/story.json that are not storylines: ordinary weeks, match days and the
## office of a manager. It also reads the signs that only these scripts ask for.
## The scripts themselves are written in tools/story.

const Tour = preload("res://career/tournaments.gd")
const Rivals = preload("res://career/rivals.gd")
const APART := 2		# rounds between two scenes of ordinary weeks
const AGAIN := 170		# rounds until one of them may come back, 100 are a season
const RETURN := 34		# the same for scenes around a match
const YOUNG := ["ar_bus","ar_tunnel","ar_kit","ta_simple","ta_standard","ta_rainy","ha_lead","ha_trail","ha_level","ha_rain","ha_goal","ha_poor","af_win","af_loss","af_draw","af_hat"]	# also played in the academy
const TITLES := {"day":"EVERYDAY LIFE","match":"MATCH DAY","manager":"IN THE OFFICE"}

## Set by the options: scenes around matches. 0 now and then, 1 every match, 2 only great matches, 3 none.
static var often := 0
static var days := []
static var matches := []
static var desks := []
static var _near := []		# what was worked out last, and for which moment
static var _found := {}

## Called by saga.gd when it reads its own file. Returns the storylines.
static func load_into(plans: Dictionary) -> Array:
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/story.json"))
	days = file.days
	matches = file.matches
	desks = file.manager
	for pair in [["day",days],["match",matches],["manager",desks]]:
		for row in pair[1]: plans["%s %s"%[pair[0],row.id]] = row.steps[0].merged({"arc":row.id,"name":"","icon":row.icon,"kicker":TITLES[pair[0]],"loose":true})
	return file.arcs

## Where a career keeps what it has seen. A manager has no player to keep it.
static func store(c) -> Dictionary:
	if c.mode == "player": return c.Saga.of(c)
	var o: Dictionary = c.Office.of(c)
	if not o.get("saga") is Dictionary: o.saga = {"book":[],"done":{},"queue":[],"rest":{},"arcs":[],"flags":{}}
	return o.saga

## Scenes that nobody has seen yet. Those of a match are over before the next one begins.
static func waiting(s: Dictionary) -> int: return s.queue.filter(func(q): return not q.key.begins_with("match ")).size()

static func stamp(c) -> int: return (c.season-1)*100+c.week

# ---- signs ----

## Signs of the calendar, the cups and the people. `s` is the store of the player.
static func signs(c, s: Dictionary, out: Dictionary) -> Dictionary:
	var life: Dictionary = c.Life.of(c)
	var story: Dictionary = c.Story.of(c)
	var f: Dictionary = s.get("f",{})
	var more := _around(c)
	var share := float(c.week)/maxf(1,c.rounds())
	more.merge({"money":int(c.earnings),"form":float(c.form),"press":float(life.press),"mates":float(life.mates),"family":float(story.bonds.get("family",60)),"agent":float(story.bonds.get("agent",50)),
		"winter":share > .40 and share < .62,"spring":share >= .68,"offers":c.offers.size() if not out.free else 0,"contract_short":out.senior and c.Contract.final_year(c),
		"missed_pen":f.get("missed",false),"poor_run":int(s.get("poor",0)),"season_here":out.years,"lost":f.has("gf") and f.gf < f.ga,"home":not out.free and c.fixtures()[0][0] == c.club_id if c.week <= c.rounds() else false,
		"win_run":int(s.get("wins",0)),"lose_run":int(s.get("losses",0)),"red":f.get("red",false)},true)
	more.away = not more.home
	var total: int = out.career_goals
	more.to_round = (50-total%50) if total < 200 else 100-total%100
	for flag in s.get("flags",{}): more["is_"+flag] = true
	for run in s.arcs: more[run.id+"_on"] = true
	return more

## What takes a while to find out, once for every moment.
static func _around(c) -> Dictionary:
	var f: Array = c.squad()[9].get("saga",{}).get("f",{}).get("at",[]) if c.mode == "player" else []
	var key := [c.get_instance_id(),c.season,c.week,c.club,f,c.offers.size()]
	if key == _near: return _found.duplicate()
	var out := {"cup_on":false,"cup_left":9,"cup_next":false,"cup_won":false,"euro_on":false,"euro_next":false,"called":false,"abroad_now":false,"top_next":false,"weak_next":false}
	var me := Tour.own(c)
	if me != "" and not preload("res://career/academy.gd").active(c):
		for t in Tour.edition(c).values():
			if me not in t.clubs: continue
			var far: bool = Tour.PLANS.has(t.key)
			if t.winner == me and not far: out.cup_won = true
			if t.winner != "" or not Tour.alive(t,me): continue
			var next := Tour.upcoming(c,t)
			var soon: bool = not next.is_empty() and next.week <= c.week+1
			if far:
				out.euro_on = true
				out.euro_next = out.euro_next or soon
			else:
				out.cup_on = true
				out.cup_next = out.cup_next or soon
				out.cup_left = mini(out.cup_left,t.format.size()-maxi(0,Tour.locate(t,t.done)[1]))
		if c.mode == "player" and c.week <= c.rounds():
			out.called = preload("res://career/nations.gd").role(c)["in"]
			var land: String = preload("res://career/youth.gd").COUNTRY.get(c.competition_key.get_slice(".",0),"")
			out.abroad_now = land != "" and land != c.squad()[9].nation
		if c.week <= c.rounds():
			var gap: float = c._strength(c.opponent_id())-c._strength(c.club_id)
			out.top_next = gap >= 2.5
			out.weak_next = gap <= -6
	_near = key
	_found = out
	return out.duplicate()

## A storyline knows what has changed since it began.
static func since(c, x: Dictionary, now: Dictionary, arc := "") -> Dictionary:
	var row: Dictionary = c.legacy.get("lifetime",{}).get(c.squad()[9].id,{})
	var out := {"new_goals":int(c.goals)-int(x.get("goals0",c.goals)),"new_assists":int(c.assists)-int(x.get("assists0",c.assists)),"new_clean":int(row.get("clean",0))-int(x.get("clean0",row.get("clean",0))),"word_done":false}
	if arc == "word":
		match int(x.get("pick",-1)):
			0: out.word_done = out.new_goals >= 3
			1: out.word_done = out.new_assists >= 3
			2: out.word_done = out.new_clean >= 2
			_: out.word_done = now.since >= 2 and now.mark >= 7.2
	return out

static func start(c) -> Dictionary: return {"goals0":int(c.goals),"assists0":int(c.assists),"clean0":int(c.legacy.get("lifetime",{}).get(c.squad()[9].id,{}).get("clean",0))}

## What a manager can be asked.
static func office(c) -> Dictionary:
	var o: Dictionary = c.Office.of(c)
	var s := store(c)
	var share := float(c.week)/maxf(1,c.rounds())
	var out := _around(c)
	var spell: Dictionary = o.spells[0] if o.spells.size() else {}
	out.merge({"week":int(c.week),"left":int(c.rounds()-c.week+1),"season":int(c.season),"here":c.season-int(spell.get("from",[c.season])[0]),"confidence":float(o.confidence),"fans":float(o.fans),"rep":float(o.rep),"rank":c.Office.rank(c),"winter":share > .40 and share < .62,"spring":share >= .68,
		"won":s.get("last",[0,0])[0] > s.get("last",[0,0])[1],"lost":s.get("last",[0,0])[0] < s.get("last",[0,0])[1],"win_run":int(s.get("wins",0)),"lose_run":int(s.get("losses",0)),"mark":0.0,
		"derby_next":c.week <= c.rounds() and not Rivals.between(Rivals.key_of(c,c.club_id),Rivals.key_of(c,c.opponent_id())).is_empty()},true)
	for flag in s.flags: out["is_"+flag] = true
	return out

# ---- choosing ----

## One of the rows whose conditions hold. The more exactly a scene fits, the more likely it is.
static func _pick(c, rows: Array, prefix: String, now: Dictionary, s: Dictionary, rest: int, more := "") -> Dictionary:
	var pool := []
	var sum := 0.0
	var here := stamp(c)
	for row in rows:
		var last: int = s.done.get(prefix+row.id,-9999)
		if here-last < rest or not c.Saga.holds(row.start,now): continue
		var weight: float = float(row.get("weight",1.0))*(1.0+row.start.split(" ",false).size()*.8)
		if last > -9999: weight *= .2
		# Not the same place twice running.
		if row.steps[0].show[0].at.get_slice("/",0) == s.get("place",""): weight *= .3
		sum += weight
		pool.append([row,sum])
	if pool.is_empty(): return {}
	var dice := Tour._dice(c,["scene",prefix,more,c.season,c.week,c.squad()[9].name])
	var at := dice.randf()*sum
	for pair in pool: if at <= pair[1]: return pair[0]
	return pool.back()[0]

static func _entry(c, s: Dictionary, kind: String, row: Dictionary) -> Dictionary:
	s.done["%s %s"%[kind,row.id]] = stamp(c)
	s.place = row.steps[0].show[0].at.get_slice("/",0)
	return {"key":"%s %s"%[kind,row.id],"x":facts(c),"at":[c.season,c.week],"size":2 if kind == "match" else 1,"club":c.club}

static func facts(c) -> Dictionary:
	if c.mode == "player": return c.Saga.facts(c,{"left":0,"years":0,"avg":0.0,"streak":0,"count":0})
	return {"p":c.manager_name if c.manager_name != "" else c.squad()[9].name,"who":c.squad()[9].id,"c":c.club,"o":c.opponent() if c.week <= c.rounds() and not c.Office.idle(c) else "","a":46,"shirt":10,"land":"","left":0,"years":0,"r":"","m":0,"d":"","fee":"","x":"","xc":"","n":"","count":0,"t":"","v":0}

## A scene of an ordinary week, now and then. Storylines go first.
static func dawn(c, s: Dictionary, now: Dictionary) -> void:
	# In busy weeks they get their turn after a while all the same.
	var pause: int = stamp(c)-int(s.get("day_at",-99))
	if pause < APART or waiting(s) > (1 if pause >= 4 else 0): return
	var row := _pick(c,days,"day ",now,s,AGAIN)
	if row.is_empty(): return
	s.day_at = stamp(c)
	s.queue.append(_entry(c,s,"day",row))

static func office_dawn(c) -> void:
	if not c.Office.active(c) or c.Office.idle(c): return
	var s := store(c)
	if not s.queue.is_empty() or stamp(c)-int(s.get("day_at",-99)) < APART+1: return
	var row := _pick(c,desks,"manager ",office(c),s,AGAIN)
	if row.is_empty(): return
	s.day_at = stamp(c)
	s.queue.append(_entry(c,s,"manager",row))

## The result of a league match of a manager.
static func office_after(c, scored: int, conceded: int) -> void:
	if not c.Office.active(c): return
	var s := store(c)
	s.last = [scored,conceded]
	run(s,scored,conceded)

static func run(s: Dictionary, scored: int, conceded: int) -> void:
	s.wins = int(s.get("wins",0))+1 if scored > conceded else 0
	s.losses = int(s.get("losses",0))+1 if scored < conceded else 0

# ---- match days ----

## A scene for a moment of a match: arrival, talk, half or after. `more` holds what only the match knows.
static func moment(c, on: String, more: Dictionary, big := false) -> Dictionary:
	c.Saga._load()
	if c.mode != "player" or often >= 3 or c.Saga.level >= 2 or c.background: return {}
	var s: Dictionary = c.Saga.of(c)
	var dice := Tour._dice(c,["moment",on,c.season,c.week,c.squad()[9].name,more.get("opponent","")])
	if not big and (often == 2 or often == 0 and dice.randf() > {"arrival":.34,"talk":.30,"half":.42,"after":.45}[on]): return {}
	var now: Dictionary = c.Saga.signs(c)
	now.merge(more,true)
	var young: bool = preload("res://career/academy.gd").active(c)
	var rows := matches.filter(func(m): return m.on == on and (not young or m.id in YOUNG))
	var row := _pick(c,rows,"match ",now,s,RETURN,on)
	if row.is_empty(): return {}
	var entry := _entry(c,s,"match",row)
	if more.has("opponent"): entry.x.o = more.opponent
	return entry

## Right after a match. The scene waits until the pages of the match are closed.
static func after(c, s: Dictionary, f: Dictionary) -> void:
	run(s,int(f.gf),int(f.ga))
	var late: bool = c.has_meta("late")
	if late: c.remove_meta("late")
	s.poor = int(s.get("poor",0))+1 if f.get("minutes",0) >= 45 and f.get("rating",6.5) < 6.3 else 0
	if f.get("minutes",0) <= 0 or not f.get("played",true): return
	var big: bool = f.get("final",false) or f.get("derby",false) or f.get("goals",0) >= 3 or f.get("red",false) or f.get("missed",false)
	var gap: int = int(f.gf)-int(f.ga)
	var entry := moment(c,"after",{"opponent":f.get("opponent",""),"derby_now":f.get("derby",false),"missed_now":f.get("missed",false),"won_cup_now":f.get("won_cup",false),"big_win":gap >= 4,"big_loss":gap <= -4,"late_goal":late,"subbed":f.get("minutes",0) in range(20,85),
		"won":gap > 0 or f.get("won",false),"lost":gap < 0 or f.get("over",false) and not f.get("won",false),"drew":gap == 0 and not f.get("over",false),"home":not f.get("away",false),"away":f.get("away",false)},big)
	if entry.is_empty(): return
	entry.size = 3 if big else 2
	s.queue = s.queue.filter(func(q): return not q.key.begins_with("match "))
	s.queue.push_front(entry)

# ---- answers ----

## Effects of an answer for a manager.
static func apply(c, by: Dictionary, why: String) -> Dictionary:
	var o: Dictionary = c.Office.of(c)
	var before := {"board":o.confidence,"fans":o.fans,"rep":o.rep}
	c.Office.shift(o,by,why,c)
	return {"board":o.confidence-before.board,"fans":o.fans-before.fans,"rep":o.rep-before.rep}

# ---- a season in pictures ----

const WORDS := {"goal":["That one. Everybody still talks about that one.","It went in. You can see it in all the faces.","You remember the sound."],"joy":["Nobody could hold you.","For a moment everything was simple.","Look who came running first."],"strike":["Half a second before it.","It looks easy in the picture."],
	"save":["This one stayed out.","How did you get there? You do not know either."],"duel":["Nobody said that it would be easy.","You got up again."],"portrait":["What were you thinking of here?","You did not know that anybody was looking."],"trophy":["And then this.","It is heavier than it looks."],
	"sorrow":["That is part of it, too.","It took you until Tuesday.","Some pictures you keep all the same."],"card":["Not every picture belongs on the wall.","The referee remembers it differently."],"dribble":["He is still looking for you there.","One step to the left, and he was gone."],"ground":["Here it was.","The light was special that evening."]}

## Called when the last match of a season is over: the best pictures and what the year was worth.
static func remember(c, s: Dictionary) -> void:
	var Album = preload("res://career/album.gd")
	var rows: Array = Album.list(c).filter(func(r): return r.season == c.season and not r.has("gone"))
	rows.sort_custom(func(a,b): return a.weight > b.weight)
	var best := []
	for row in rows:
		if best.filter(func(r): return r.kind == row.kind).size() >= 3: continue
		best.append(row)
		if best.size() == 6: break
	best.sort_custom(func(a,b): return a.week*100+a.minute < b.week*100+b.minute)
	var line: Dictionary = c.legacy.get("current",{}).get(c.squad()[9].id,{})
	if int(line.get("apps",0)) < 3 or preload("res://career/academy.gd").active(c): return
	var x := facts(c)
	x.merge({"pictures":best.map(func(r): return {"file":r.file,"kind":r.kind,"week":r.week,"goal":r.get("goal","")}),"apps":int(line.apps),"goals":int(c.season_goals),"assists":int(c.season_assists),"clean":int(line.get("clean",0)),"mark":float(line.get("total_rating",0.0))/maxf(1,line.apps),"place":c.standings().find_custom(func(r): return r.name == c.club)+1,"gk":c.Keeper.mine(c),"season":c.season},true)
	s.recap = {"key":"recap","x":x,"club":c.club}

## The film of the season, built from photographs of matches that were really played.
static func recap(c, entry: Dictionary) -> Dictionary:
	var x: Dictionary = entry.x
	var shots := []
	var Prize = preload("res://career/tournaments.gd")
	shots.append({"at":"photo" if x.pictures.size() else "arena","cast":"you","extras":false,"file":x.pictures[0].file if x.pictures.size() else "","big":"SEASON %d"%x.season,"small":str(x.c).to_upper(),"music":"hope","long":4.6})
	var used := {}
	for i in x.pictures.size():
		var row: Dictionary = x.pictures[i]
		var list: Array = WORDS.get(row.kind,["Round %d."%row.week])
		var n: int = used.get(row.kind,hash([x.season,x.c])%3)
		used[row.kind] = n+1
		shots.append({"at":"photo","file":row.file,"line":("Round %d. "%row.week if i%2 == 0 else "")+list[n%list.size()],"long":4.4})
		if i == 1: shots.append({"at":"photo","file":row.file,"big":"%d"%x.apps,"small":"MATCHES","long":2.9})
		if i == 2: shots.append({"at":"photo","file":row.file,"big":"%d"%(x.clean if x.gk else x.goals),"small":"MATCHES WITHOUT CONCEDING" if x.gk else "GOALS   •   %d ASSISTS"%x.assists,"long":2.9})
	if x.pictures.size() < 3: shots.append({"at":"arena","cast":"you","extras":false,"line":"%d matches, %d goals, %d assists."%[x.apps,x.goals,x.assists] if not x.gk else "%d matches, %d of them without a goal against you."%[x.apps,x.clean]})
	var kit := "Next year they count from nought again. That is the beautiful thing about it."
	shots.append({"at":"photo" if x.pictures.size() else "arena","cast":"you","extras":false,"file":x.pictures.back().file if x.pictures.size() else "","big":Prize._nth(x.place),"small":"IN THE LEAGUE   •   AVERAGE MARK %.1f"%x.mark,"long":3.6})
	shots.append({"at":"kitroom","cast":"kit@b","line":kit,"who":"kit","do":"calm,close","raw":kit,"extras":false,"music":"hope"})
	return {"key":"recap","kicker":"THE SEASON IN PICTURES","name":"","title":"What is left of %d weeks"%c.rounds(),"text":"","feat":false,"last":true,"loose":true,"icon":"camera","tone":"history","chapter":0,"head":"The season of %s"%x.p,"shout":"THANK YOU","lead":"","shots":shots,"x":x}

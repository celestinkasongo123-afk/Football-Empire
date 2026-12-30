extends SceneTree
# Scenes of ordinary weeks, match days and the office of a manager, the storylines about people, their voices and the film of a season.
const Career = preload("res://career/career.gd")
const Saga = preload("res://career/saga.gd")
const Scenes = preload("res://career/scenes.gd")
const Cast = preload("res://world/cast.gd")
const Stage = preload("res://world/stage.gd")
const Director = preload("res://world/director.gd")
const FilmSet = preload("res://world/film_set.gd")
const U = preload("res://career/universe.gd")
const LIVE := ["leading","trailing","level_now","big_lead","big_trail","goals_now","poor","red_team","tired","final_next","derby_next","bench_next","derby_now","missed_now","won_cup_now","big_win","big_loss","late_goal","subbed","drew"]
const SIGHTS := ["papers","phone","presses","mural","parade","kids","dawn"]

func _initialize(): call_deferred("run")

func begin(mode := "player", stage := 2, age := 24):
	var c = Career.new()
	c.use_new_slot(mode)
	c.begin(mode,U.ids.find("en.1"),9,false)
	if mode=="player":
		c.set_origin(stage,"Right","England","ST",age,80)
		c.squad()[9].name = "Marlon Reed"
		c.trust = 60
	c.Legacy.ready(c)
	return c

func run():
	_script()
	_voices()
	_branches()
	_word()
	_weeks()
	_match_days()
	_office()
	_season()
	await _match()
	print("Scenes: scripts, voices, branches, challenges, ordinary weeks, match days, managers, the film of a season and a real match passed")
	quit()

func _rule(rule: String, signs: Dictionary, where: String) -> void:
	for word in rule.split(" ",false):
		var bare: String = word.trim_prefix("!")
		for sign in [">=","<=","=="]:
			if sign in bare:
				assert(bare.get_slice(sign,1).is_valid_float() or signs.has(bare.get_slice(sign,1)),where+": "+word)
				bare = bare.get_slice(sign,0)
		assert(signs.has(bare) or bare in LIVE or bare.begins_with("is_") or bare.ends_with("_on"),where+": nobody knows the sign "+bare)

## Everything the scripts ask for exists: signs, places, seats, people, moods and shots.
func _script():
	var c = begin()
	var base := Saga.signs(c)
	var told := Saga.signs(c,{"id":"word","step":0,"at":[1,1],"x":{}})
	var office := Scenes.office(begin("manager"))
	var count := {"scenes":0,"answers":0,"shots":0}
	var flags := []
	var x := Scenes.facts(c)
	for arc in Saga.arcs: flags.append_array(Saga._flags(arc))
	for arc in Saga.arcs:
		if not arc.has("start"): continue
		_rule(arc.start,base,arc.id)
		for plan in arc.steps+arc.ends:
			_rule(plan.get("when",""),told,arc.id+" "+plan.title)
			for word in plan.get("when","").split(" ",false): if "is_" in word: assert(word.trim_prefix("!").substr(3) in flags,arc.id+": "+word)
			if plan.has("stake"): for side in ["now","of"]: assert(not plan.stake.get(side) is String or told.has(plan.stake[side]),arc.id)
	for row in Scenes.days+Scenes.matches: _rule(row.start,base,row.id)
	for row in Scenes.desks: _rule(row.start,office,row.id)
	for row in Scenes.matches: assert(row.on in ["arrival","talk","half","after"],row.id)
	for key in Saga.plans:
		var plan: Dictionary = Saga.plans[key]
		if not plan.has("show"): continue
		count.scenes += 1
		var length := 0
		for shot in plan.show:
			count.shots += 1
			for part in ["line","ask"]:
				var words := Saga.fill(c,shot.get(part,""),x.merged({"goal":"a","Goal":"A","s":"1–0"}))
				assert("{" not in words and words.length()<=170,key+": "+words)
			if not shot.has("cast"): continue
			length += 1
			var where: String = shot.at.get_slice("/",0)
			assert(FilmSet.exists(where),key+" "+where)
			var ids: Array = Array(shot.cast.split(" ",false)).map(func(w): return w.get_slice("@",0).get_slice(":",0))
			for id in ids: assert(id in ["you","family"] or Cast.PEOPLE.has(id),key+" "+id)
			for word in shot.get("do","").split(",",false): assert(Stage.MOODS.has(word) or Director.Kinds.has(word),key+" "+word)
			if shot.has("who"): assert(shot.who in ids,key+": "+shot.who+" is not there")
			if shot.has("act"): assert(Stage.PAIRS.has(shot.act.get_slice(" ",0)) and shot.act.get_slice(" ",1) in ids and shot.act.get_slice(" ",2) in ids,key)
			for o in shot.get("options",[]):
				count.answers += 1
				assert(o.say.length()<=66 and o.out!="" and o.by.size()>0,key+" "+o.say)
		assert(length<=22,key+" is too long")
	assert(count.scenes>=400 and count.answers>=530,str(count))
	assert(Scenes.days.size()>=90 and Scenes.matches.size()>=60 and Scenes.desks.size()>=25)
	print("scripts: ",count)

## Whoever has a line without a name in it can be heard.
func _voices():
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/story_voice.json"))
	var bank := FileAccess.open("res://art/voice/story.bank",FileAccess.READ)
	var end: Array = index.groups.back()
	assert(bank.get_length()==int(end[0])+int(end[1]))
	for clip in index.clips.values(): assert(int(clip[0])<index.groups.size() and clip[2]>150 and clip[2]<16000,str(clip))
	var c = begin()
	var heard := 0
	var mute := []
	for key in Saga.plans: for shot in Saga.plans[key].get("show",[]):
		if not shot.has("who") or not shot.has("line") or shot.who=="you" or "{" in shot.line: continue
		if index.clips.has(Cast.clip_of(c,shot.who,shot.line)): heard += 1
		else: mute.append(key+" "+shot.who+": "+shot.line)
	assert(mute.is_empty(),str(mute.size())+" lines without a voice, such as "+str(mute.slice(0,3)))
	assert(heard>=680,str(heard))
	# Every member of the family has their own.
	var other := {}
	for who in Cast.FAMILY: other[Cast.VOICES[Cast.FAMILY[who][0]]] = true
	assert(other.size()>=5)

## Another answer, another chapter.
func _branches():
	for pick in 3:
		var c = begin()
		c.earnings = 50000
		var s := Saga.of(c)
		s.arcs = [{"id":"milo","step":1,"at":[c.season,c.week],"f_at":[],"best":0,"x":{"club":c.club}}]
		Saga._tell(c,s,"milo 1",Scenes.facts(c))
		var at: int = Saga.plans["milo 1"].show.find_custom(func(q): return q.has("ask"))
		var done := Saga.answer(c,"milo 1",at,pick)
		assert(done.words!="" and s.flags.has("milo_coach")==(pick<2) and (c.earnings<50000)==(pick<2))
		s.queue = []
		c.week += 13
		Saga._go_on(c,s,false)
		assert(s.book[0].key==("milo 2" if pick<2 else "milo 3"),s.book[0].key)
		s.queue = []
		c.season += 1
		Saga._go_on(c,s,false)
		assert(s.book[0].key==("milo gave" if pick<2 else "milo apart"),s.book[0].key)
		assert(s.arcs.is_empty() and s.rest.has("milo"))
	# A storyline that comes back begins without the answers of last time.
	var again = begin()
	var t := Saga.of(again)
	t.flags = {"voss_open":1,"ida":1}
	for flag in Saga._flags(Saga._arc("voss")): t.flags.erase(flag)
	assert(t.flags.keys()==["ida"])

## What is promised to the coach is measured from that day on.
func _word():
	for row in [[0,"goals",3],[1,"assists",3]]:
		var c = begin()
		c.goals = 50
		c.assists = 20
		var s := Saga.of(c)
		var run := {"id":"word","step":0,"at":[c.season,c.week],"f_at":[],"best":0,"x":{"club":c.club,"pick":row[0]}.merged(Scenes.start(c))}
		s.arcs = [run]
		c.week += 1
		assert(not Saga.signs(c,run).word_done)
		c.set(row[1],c.get(row[1])+row[2])
		assert(Saga.signs(c,run).word_done)
		Saga._go_on(c,s,false)
		assert(s.book[0].key=="word kept")

## Ordinary weeks: not too often, not twice, and storylines go first.
func _weeks():
	var c = begin()
	var s := Saga.of(c)
	var seen := []
	for i in 30:
		c.week = 1+i%38
		c.season = 1+i/38
		s.queue = []
		Scenes.dawn(c,s,Saga.signs(c))
		if s.queue.size():
			assert(s.queue[0].key.begins_with("day ") and s.queue[0].key not in seen,s.queue[0].key)
			seen.append(s.queue[0].key)
			assert(Saga.due(c).key==s.queue[0].key)
			Saga.seen(c,seen.back())
			assert(s.book[0].key==seen.back() and s.queue.is_empty())
	assert(seen.size() in range(10,17),str(seen.size()))
	# In the academy only scenes of the academy.
	var young = begin("player",0,16)
	for i in 12:
		young.week += 2
		Saga.of(young).queue = []
		Scenes.dawn(young,Saga.of(young),Saga.signs(young))
		for q in Saga.of(young).queue: assert(q.key.begins_with("day ac_") or q.key=="day driving",q.key)
	# The book stays readable: single scenes give way to chapters.
	for i in 130: s.book.push_front({"key":"day kettle" if i%2 else "milo 0"})
	Saga._shorten(s)
	assert(s.book.size()==Saga.PAGES and s.book.slice(0,20).size()==20)
	# Great moments only: no ordinary weeks at all.
	Saga.level = 1
	var d = begin()
	for i in 12: d.simulate()
	assert(not Saga.of(d).queue.any(func(q): return q.key.begins_with("day ")) and not Saga.of(d).done.keys().any(func(k): return k.begins_with("day ")))
	Saga.level = 0

func _after(c, more: Dictionary) -> Dictionary:
	var s := Saga.of(c)
	s.queue = []
	s.arcs = []
	Saga.after(c,{"goals":0,"assists":0,"rating":6.8,"minutes":90,"gf":1,"ga":1,"opponent":c.opponent(),"played":true}.merged(more,true))
	var found: Array = s.queue.filter(func(q): return q.key.begins_with("match "))
	return found[0] if found.size() else {}

func _match_days():
	var c = begin()
	var s := Saga.of(c)
	var before := {"home":true,"away":false,"final_next":true,"derby_next":false,"euro_next":false,"cup_next":false,"top_next":false,"weak_next":false,"former_next":false,"bench_next":false}
	# A final always has its scenes, and the right ones come first.
	var got := {}
	for week in 20:
		c.week = week+1
		s.done = {}
		var entry := Scenes.moment(c,"talk",before,true)
		assert(not entry.is_empty())
		got[entry.key] = got.get(entry.key,0)+1
		assert(Saga.scene(c,entry).loose and Saga.scene(c,entry).shots.size()>=2)
	assert(got.get("match ta_final",0)>=8,str(got))
	# Ordinary matches only now and then, every match when that is wished, none when it is off.
	before.final_next = false
	var often := [0,0,0,0]
	for wish in 4:
		Scenes.often = wish
		for week in 38:
			c.week = week+1
			s.done = {}
			if not Scenes.moment(c,"arrival",before).is_empty(): often[wish] += 1
	assert(often[0] in range(5,24) and often[1]==38 and often[2]==0 and often[3]==0,str(often))
	Scenes.often = 1
	assert(_after(c,{"goals":3,"gf":3,"rating":9.0}).get("size",0)==3)
	var kinds := {}
	for week in 38:
		c.week = week+1
		s.done = {}
		for more in [{"goals":3,"gf":3},{"red":true,"gf":0},{"missed":true,"gf":0},{"gf":0,"ga":5}]:
			var e := _after(c,more)
			kinds[e.key] = true
			assert("af_win" not in e.key or more.get("gf",0)>1,e.key)
	for want in ["match af_hat","match af_red","match af_pen","match af_bigloss"]: assert(kinds.has(want),want+" never comes: "+str(kinds.keys()))
	# A match that was only simulated has nothing to tell, one with a late winner has.
	assert(_after(c,{"played":false,"gf":3,"goals":3}).is_empty())
	c.set_meta("late",true)
	_after(c,{"gf":2})
	assert(not c.has_meta("late"))
	Scenes.often = 0
	# They come before anything else, and do not use up the scene of the week.
	s.queue = [{"key":"match af_win","x":Scenes.facts(c),"at":[c.season,c.week],"size":2},{"key":"day kettle","x":Scenes.facts(c),"at":[c.season,c.week],"size":1}]
	s.shown = 0
	assert(Saga.due(c).key=="match af_win")
	Saga.seen(c,"match af_win")
	assert(Saga.due(c).key=="day kettle")
	Saga.seen(c,"day kettle")
	assert(Saga.due(c).is_empty())

## Manager Career has scenes of its own, and answers count with the board.
func _office():
	var c = begin("manager")
	c.manager_name = "Alex Morgan"
	Scenes.office_dawn(c)
	var next := Saga.due(c)
	assert(next.key.begins_with("manager "),str(next))
	var scene := Saga.scene(c,next)
	assert(scene.kicker=="IN THE OFFICE" and scene.shots.any(func(q): return q.has("ask")))
	var o: Dictionary = c.Office.of(c)
	var board: float = o.confidence
	var at: int = Saga.plans["manager board1"].show.find_custom(func(q): return q.has("ask"))
	var done := Saga.answer(c,"manager board1",at,0)
	assert(o.confidence>board and done.by.board>0 and done.words!="")
	Saga.seen(c,next.key)
	assert(Saga.due(c).is_empty() and Scenes.store(c).book[0].key==next.key)
	for i in 6: c.simulate()
	assert(int(Scenes.store(c).wins)+int(Scenes.store(c).losses)>=0 and Scenes.store(c).has("last"))
	c._save()
	var kept: Dictionary = Scenes.store(c).duplicate(true)
	assert(c.resume("manager") and Scenes.store(c)==kept)
	assert(Cast.name_of(c,"you")=="MORGAN" and Cast.name_of(c,"family")=="AT HOME")

## The season in pictures, with and without photographs.
func _season():
	var c = begin()
	var s := Saga.of(c)
	c.legacy.get_or_add("current",{})[c.squad()[9].id] = {"id":10,"apps":30,"goals":14,"assists":6,"total_rating":213.0,"clean":0}
	c.season_goals = 14
	c.season_assists = 6
	c.legacy.album = range(9).map(func(i): return {"file":"p%05d.webp"%i,"kind":["joy","strike","sorrow","save"][i%4],"weight":100-i,"season":c.season,"week":30-i*3,"minute":i})
	Scenes.remember(c,s)
	assert(s.recap.x.pictures.size()==6 and s.recap.x.apps==30)
	c.week = 1
	c.season += 1
	Saga.dawn(c)
	assert(s.queue.any(func(q): return q.key=="recap") and not s.has("recap"))
	var film := Saga.scene(c,s.queue.filter(func(q): return q.key=="recap")[0])
	assert(film.shots.any(func(q): return q.get("big","")=="14") and film.shots.any(func(q): return q.get("big","")=="30") and film.shots.back().who=="kit")
	s.queue = s.queue.filter(func(q): return q.key=="recap")
	s.shown = 0
	assert(Saga.due(c).key=="recap")
	Saga.seen(c,"recap")
	c.legacy.album = []
	c.legacy.current = {}
	Scenes.remember(c,s)
	assert(not s.has("recap"),"Nothing was played this season")

## On the way to a match, at half-time, and back in the match without losing anything.
func _match():
	var app = preload("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.career = begin()
	OS.set_environment("FE_SAGA","1")
	app.options.matchscenes = 1
	app.start_game("player",true)
	assert(app.page=="cinema" and app.cinema.entry.key.begins_with("match ") and not app.game.visible,app.page)
	assert(app.cinema.strip==app.game.kits[0])
	for i in 60:
		if app.page!="cinema": break
		var film = app.cinema
		for k in 3: film.tick(app,.2)
		if film.shots[film.shot].has("ask") and not film.asked:
			film.skip(app)
			assert(app.page=="cinema" and film.entry.key.begins_with("match "))
			film._say(0)
		else: film.skip(app)
	assert(app.page in ["preview","walkout"] and app.game.visible and app.cinema.strip.is_empty(),app.page)
	app.hud()
	var g = app.game
	g.second_half = true
	g.message = "Half time"
	g.home = 2
	app.interval_seen = false
	app._process(.016)
	assert(app.page=="cinema" and app.cinema.entry.key.begins_with("match ha_") and app.interval_seen,app.page+" "+str(app.cinema.entry))
	app.cinema.effect = {"form":.3,"mates":4}
	var legs: float = g.energy[g.STAR]
	var mate: float = g.energy[5]
	for i in 30:
		if app.page!="cinema": break
		if app.cinema.shots[app.cinema.shot].has("ask") and not app.cinema.asked: app.cinema._say(0)
		app.cinema.tick(app,.3)
		app.cinema.skip(app)
	assert(app.page=="pause" and g.visible and g.energy[5]>=mate and g.energy[g.STAR]>=legs)
	Scenes.often = 3
	assert(not app.cinema.before(app,func(): pass) and not app.cinema.half(app,func(): pass))
	app.options.matchscenes = 0
	Scenes.often = 0
	OS.unset_environment("FE_SAGA")
	app.queue_free()
	await process_frame

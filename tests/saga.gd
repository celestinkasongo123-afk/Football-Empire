extends SceneTree
# Storylines (the scenes of tools/story have tests of their own, scenes.gd, film.gd and film_days.gd): the words behind every chapter, their start and end, great moments, scenes, pages, letters, saves and settings.
const Career = preload("res://career/career.gd")
const Saga = preload("res://career/saga.gd")
const Newsroom = preload("res://career/newsroom.gd")
const Scenery = preload("res://world/scenery.gd")
const U = preload("res://career/universe.gd")

func _initialize():
	call_deferred("run")

func begin(stage := 2, age := 22, rating := 80, position := "ST", league := "en.1", team := 9):
	var c = Career.new()
	c.use_new_slot("player")
	c.begin("player",U.ids.find(league),team,false)
	c.set_origin(stage,"Right","England",position,age,rating)
	c.squad()[9].name = "Marlon Reed"
	c.trust = 60
	c.Legacy.ready(c)
	return c

func run():
	_book()
	_starts()
	_course()
	_choices()
	_moments()
	_old_career()
	_match_day()
	await _screens()
	print("Storylines: words, starts, endings, answers, great moments, older careers, match day, every scene, pages and settings passed")
	quit()

func _chapters() -> Array:
	Saga._load()
	var out := []
	var own: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/sagas.json")).arcs.map(func(arc): return arc.id)
	for key in Saga.plans: if key.get_slice(" ",0) in own or key.begins_with("feat "): out.append([key,Saga.plans[key]])
	return out

## Everything the file says exists: signs, places, voices, pictures and icons.
func _book():
	var c = begin()
	var signs := Saga.signs(c,{"id":"prodigy","step":0,"at":[1,1],"x":{}})
	var voice: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/voice.json"))
	var spoken: Dictionary = voice.lines
	var places := ["studio","screen","expert","papers","press","presses","square","mural","home","kids","tunnel","dressing","parade","dawn","phone"]
	var checked := 0
	assert(Saga.arcs.size()>=28 and Saga.feats.size()>=36)
	var rules := []
	for arc in Saga.arcs:
		if arc.has("weight") or arc.get("slow",false): continue	# see tests/scenes.gd
		rules.append(arc.start)
		assert(arc.ends.size()>0 and arc.steps.size()>0,arc.id)
		for e in arc.ends: rules.append(e.when)
		for i in range(1,arc.steps.size()): rules.append(arc.steps[i].when)
		for one in arc.steps: if one.has("stake"): for side in ["now","of"]: assert(not one.stake.get(side) is String or signs.has(one.stake[side]),arc.id+" "+str(one.stake[side]))
	for feat in Saga.feats:
		rules.append(feat.get("when",""))
		assert(feat.has("known") and feat.has("how") and feat.on in ["match","round","honour","prize","record","start"],feat.id)
	for rule in rules:
		for word in rule.split(" ",false):
			var bare: String = word.trim_prefix("!")
			for sign in [">=","<=","=="]:
				if sign in bare:
					var pair := bare.split(sign)
					assert(signs.has(pair[0]) and (pair[1].is_valid_float() or signs.has(pair[1])),"Unknown sign in "+rule)
					bare = pair[0]
			assert(signs.has(bare),"Unknown sign "+bare)
	var x := Saga.facts(c,signs).merged({"goal":"a","Goal":"A"})
	for row in _chapters():
		var plan: Dictionary = row[1]
		var texts: Array = [plan.title]+(plan.text if plan.text is Array else [plan.text])
		for one in plan.get("show",[]):
			assert(one.at in places,row[0])
			if one.has("tv"): assert(spoken.has(one.tv),"No voice for "+one.tv)
			else: assert(one.has("line") or one.has("ask") or one.at=="papers",row[0])
			texts.append_array([one.get("line",""),one.get("ask","")])
			for o in one.get("options",[]):
				texts.append_array([o.say,o.out])
				assert(o.by.size()>0 and o.say.length()<=62,row[0])
		if plan.has("news"):
			for part in ["title","lead","shout"]: texts.append_array(plan.news[part])
			for list in plan.news.body: texts.append_array(list)
			assert(Newsroom.article(c,{"text":"x.","kind":"saga "+row[0],"x":x,"season":1,"week":1}).title!="",row[0])
		for text in texts:
			var full := Saga.fill(c,text,x.merged({"s":"3–1"}) if plan.get("on","")=="match" else x)	# only a match has a score
			assert("{" not in full and "}" not in full,row[0]+": "+full)
			checked += 1
		assert(int(plan.size) in [0,1,2,3] and (plan.size>=2)==plan.has("show"),row[0]+" needs a scene from size 2")
	assert(checked>600,str(checked))

## Every storyline begins when its signs are there.
func _starts():
	for arc in Saga.arcs:
		var now := {"now":true}
		for word in arc.start.split(" ",false):
			if word.begins_with("!"): now[word.substr(1)] = false
			elif ">=" in word: now[word.get_slice(">=",0)] = float(word.get_slice(">=",1))
			elif "<=" in word: now[word.get_slice("<=",0)] = float(word.get_slice("<=",1)) if not now.has(word.get_slice("<=",0)) else now[word.get_slice("<=",0)]
			else: now[word] = true
		assert(Saga.holds(arc.start,now),arc.id)
		assert(not Saga.holds(arc.start,{}),arc.id+" must not start by itself")

func _play(c, goals: int, more := {}) -> void:
	Saga.after(c,{"goals":goals,"assists":0,"rating":7.0+goals*.8,"minutes":90,"gf":goals,"ga":1,"opponent":c.opponent(),"played":false}.merged(more,true))	# scenes around matches: scenes.gd

## A silence of five matches, and the goal that ends it.
func _course():
	var c = begin()
	for i in 5:
		_play(c,0)
		c.week += 1
	Saga.dawn(c)
	var s := Saga.of(c)
	assert(s.arcs.any(func(a): return a.id=="drought") and s.book[0].key=="drought 0" and s.queue.size()>0)
	var card: Dictionary = Saga.running(c).filter(func(r): return r.id=="drought")[0]
	assert(card.stake.of==1 and Saga.share(card.stake)==0 and Saga.strap(c).id=="drought" and "REED" in Saga.cloth(c))
	var first := Saga.due(c)
	assert(first.key=="drought 0")
	Saga.seen(c,first.key)
	assert(Saga.due(c).is_empty() or Saga.due(c).size>=3 or Saga.due(c).key.begins_with("match "),"One smaller scene in a round")
	assert(Saga.goal(c,1,70.0)=="THE FIRST GOAL OF A CAREER")
	_play(c,1)
	assert(not s.arcs.any(func(a): return a.id=="drought") and s.book.any(func(b): return b.key=="drought goal"))
	# It does not begin again at once.
	s.dry = 9
	Saga._begin(c,s)
	assert(not s.arcs.any(func(a): return a.id=="drought"))
	# Two great ones, two about people and one small one, never more.
	s.arcs = []
	s.rest = {}
	for id in ["prodigy","race","derby","milo","ida"]: s.arcs.append({"id":id,"step":0,"at":[c.season,c.week],"f_at":[],"best":0,"x":{"club":c.club}})
	Saga._begin(c,s)
	assert(s.arcs.size()==5)
	# Letters only when no scene is shown, and with a way to the page.
	for level in 3:
		Saga.level = level
		var d = begin()
		for i in 5: _play(d,0)
		Saga.dawn(d)
		var mail: Array = d.Inbox.rows(d).filter(func(m): return m.link=="Storyline")
		assert((mail.size()>0)==(level>0) and Saga.due(d).is_empty()==(level>0),str(level))
	Saga.level = 0

## Some endings depend on what was answered.
func _choices():
	for pick in [0,1,2,-1]:
		var c = begin()
		c.earnings = 200000
		var s := Saga.of(c)
		s.arcs = [{"id":"cage","step":0,"at":[c.season,c.week],"f_at":[],"best":0,"x":{"club":c.club}}]
		Saga._chapter(c,s,s.arcs[0],Saga._arc("cage").steps[0],"cage 0")
		var scene := Saga.scene(c,s.queue.back())
		var at: int = scene.shots.find_custom(func(q): return q.has("ask"))
		assert(scene.shots[at].options.size()==3 and scene.shots[at].options[2].i==2)
		if pick>=0:
			var fans: float = c.Life.of(c).fans
			var answer := Saga.answer(c,"cage 0",at,pick)
			assert(answer.words!="" and "{" not in answer.words and c.Life.of(c).fans!=fans and (c.earnings<200000)==(pick==0))
		c.week += 6
		Saga._go_on(c,s,false)
		assert(s.book[0].key=="cage "+{0:"paid",1:"saved",2:"gone",-1:"saved"}[pick],s.book[0].key)
	# Without money there is no offer to pay.
	var poor = begin()
	poor.earnings = 0
	var x := Saga.facts(poor,Saga.signs(poor))
	assert(Saga.scene(poor,{"key":"cage 0","x":x}).shots[1].options.map(func(o): return o.i)==[1,2])

## Prizes, trophies, hat-tricks and firsts.
func _moments():
	var c = begin(2,17,84)
	c.squad()[9].age = 17
	Saga.opening(c)
	assert(Saga.of(c).done.has("opening") and Saga.due(c).key=="feat opening")
	Saga.seen(c,"feat opening")
	Saga.opening(c)
	assert(Saga.due(c).is_empty(),"A career begins once")
	var young = begin(0,16,60)
	Saga.opening(young)
	assert(Saga.due(young).key=="feat opening_young")
	# The youngest winner of the world award.
	var s := Saga.of(c)
	var before: int = c.Life.of(c).followers
	c.Prizes._win(c,"ballon",c.season,{"id":c.squad()[9].id,"name":c.squad()[9].name,"club":c.club,"goals":40,"assists":10,"apps":40,"rating":8.4,"age":17,"place":1,"won":true})
	Saga.prizes(c)
	Saga.prizes(c)
	assert(s.book[0].key=="feat ballon_teen" and s.done.has("ballon_teen") and not s.done.has("ballon_first") and c.Life.of(c).followers>before+15000)
	var scene := Saga.scene(c,Saga.due(c))
	assert(scene.feat and scene.shout=="17!" and scene.tone=="age" and scene.shots.size()>=9 and scene.x.k=="ball")
	assert(c.legacy.news.any(func(n): return n.get("kind","")=="saga feat ballon_teen"))
	# Three goals at 17, five at 22, a perfect mark.
	c.week += 1
	_play(c,3,{"gf":3})
	assert(s.done.has("hattrick_teen") and s.done.has("debut")==(c.legacy.get("lifetime",{}).get(10,{}).get("apps",0)==1))
	_play(c,5,{"gf":5,"rating":10.0})
	assert(s.done.has("five") and s.done.has("perfect"))
	assert(Saga.goal(c,3,50.0)=="HAT-TRICK AT 17 YEARS OF AGE")
	var shelf := Saga.shelf(c)
	assert(shelf.filter(func(f): return f.done).size()==s.done.size()-1 and not shelf.any(func(f): return f.id=="ballon_keeper"))
	c.squad()[9].age = 24
	assert(Saga.shelf(c).any(func(f): return f.id=="world_teen" and f.gone))
	var pages: int = s.book.size()
	# The book and what waits to be seen are part of the save.
	var kept = begin(2,17,84)
	Saga.opening(kept)
	kept.simulate()
	Saga.of(kept).arcs = [{"id":"race","step":0,"at":[1,1],"f_at":[],"best":0,"x":{"club":kept.club}}]
	kept._save()
	var written: Dictionary = Saga.of(kept).duplicate(true)
	assert(kept.resume("player") and Saga.of(kept)==written and Saga.due(kept).key=="feat opening")
	# A title without a defeat is told once, and by its greatest name.
	c.season_log.append({"season":c.season,"rank":1,"club":c.club,"goals":20,"assists":4,"wins":30,"draws":8,"losses":0,"pts":98,"winner":c.club})
	c.week += 1
	Saga.trophies(c)
	Saga.trophies(c)
	assert(s.book.size()==pages+1 and s.book[0].key=="feat invincible",s.book[0].key)

## Careers from before this version know their past already.
func _old_career():
	var c = begin()
	c.legacy.get_or_add("lifetime",{})[c.squad()[9].id] = {"apps":300,"goals":140,"assists":40,"clean":0}
	c.squad()[9].erase("saga")
	var s := Saga.of(c)
	assert(s.done.has("hundred") and s.done.has("debut_late") and s.done.has("goal_late") and s.done.has("apps_100") and s.queue.is_empty())
	_play(c,1)
	assert(not s.book.any(func(b): return b.key in ["feat hundred","feat goal_late","feat first_goal","feat debut_late"]))
	# Nothing for managers.
	var m = Career.new()
	m.begin("manager",0,3,false)
	assert(Saga.running(m).is_empty() and Saga.due(m).is_empty() and Saga.strap(m).is_empty() and Saga.cloth(m)=="" and Saga.goal(m,1,10.0)=="")
	Saga.dawn(m)

func _match_day():
	var c = begin(2,18)
	var s := Saga.of(c)
	c.legacy.get_or_add("lifetime",{})[c.squad()[9].id] = {"apps":30,"goals":12,"assists":4,"clean":0}
	s.dry = 6
	assert("SILENCE" in Saga.goal(c,1,20.0))
	s.dry = 0
	s.arcs = [{"id":"former","step":0,"at":[1,1],"f_at":[],"best":0,"x":{"club":c.club,"o":"Old Club"}}]
	assert("LET REED GO" in Saga.goal(c,1,20.0,"Old Club") and "LET" not in Saga.goal(c,1,20.0,"Other"))
	s.arcs = []
	s.streak = 3
	assert(Saga.goal(c,1,20.0)=="4 MATCHES IN A ROW WITH A GOAL")
	c.legacy.lifetime[c.squad()[9].id].goals = 49
	assert(Saga.goal(c,1,20.0)=="CAREER GOAL NUMBER 50")

## Every scene of the book from the first shot to the last, and the pages around them.
func _screens():
	var app = preload("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.career = begin()
	var c = app.career
	c.earnings = 100000
	var x := Saga.facts(c,Saga.signs(c)).merged({"goal":"five goals","Goal":"Five goals","o":"Chelsea FC","t":"FA Cup"},true)
	var seen := {}
	var ends := [0]
	for row in _chapters():
		if not row[1].has("show"): continue
		app.cinema.run(app,{"key":row[0],"x":x.duplicate(),"at":[1,1],"size":row[1].size,"season":1,"week":1,"club":c.club},func(): ends[0] += 1)
		var scene = app.cinema
		for i in 20:
			if app.page!="cinema" or scene.shot>=scene.shots.size()-1: break
			seen[scene.shots[scene.shot].at] = true
			for k in 3: scene.tick(app,.3)
			if scene.shots[scene.shot].has("ask"):
				assert(app.first and app.first.has_meta("choice"))
				var there: int = scene.shot
				scene.advance()
				scene.skip(app)
				assert(scene.shot==there,"A question waits for its answer")
				scene._say(0)
				assert(scene.asked and scene.words!="" and scene.reply.words!="")
				for k in 2: scene.tick(app,.3)
			scene.advance()
		assert(scene.shots[scene.shot].at=="card",row[0])
		scene.tick(app,.4)
		scene.advance()
	assert(ends[0]==_chapters().filter(func(r): return r[1].has("show")).size())
	for place in ["studio","screen","expert","papers","press","presses","square","mural","home","kids","tunnel","dressing","parade","dawn","phone"]: assert(seen.has(place),place+" is never used")
	# Skipping leads to the last card, and B leaves it.
	app.cinema.run(app,{"key":"feat treble","x":x,"at":[1,1],"size":3},app.hub)
	app.cinema.skip(app)
	assert(app.cinema.shots[app.cinema.shot].at=="card")
	app.cinema.skip(app)
	assert(app.page=="hub")
	# The hub plays what waits, and then it is the hub.
	OS.set_environment("FE_SAGA","1")
	app.hub()
	assert(app.page=="cinema" and app.cinema.entry.key=="feat opening")
	app.cinema.skip(app)
	app.cinema.skip(app)
	assert(app.page=="hub" and Saga.due(c).is_empty())
	OS.unset_environment("FE_SAGA")
	# The pages: quiet, one, two and three storylines, a long book, the collection.
	app.story_ui.open(app,"Storyline")
	assert(app.page=="story")
	var s := Saga.of(c)
	for id in ["prodigy","race","derby"]:
		s.arcs.append({"id":id,"step":0,"at":[c.season,c.week],"f_at":[],"best":0,"x":{"club":c.club,"o":"Chelsea FC","d":"the derby"}})
		app.story_ui.open(app,"Storyline")
		await process_frame
	for i in 24: s.book.push_front({"key":"derby won","season":1,"week":i,"title":"Yours","text":"x","club":c.club,"age":20,"x":x})
	app.story_ui.open(app,"Storyline")
	for k in 3:
		var more = app.canvas.find_children("*","BaseButton",true,false).filter(func(b): return not b.is_queued_for_deletion() and b.text in ["Older chapters","Newest chapters"])
		assert(more.size()==1)
		more[0].pressed.emit()
	app.first.pressed.emit()
	assert(app.page=="cinema" and app.cinema.again)
	app.cinema.skip(app)
	app.cinema.skip(app)
	assert(app.page=="story")
	var chapters = load("res://ui/chapters.gd")
	chapters.shelf = true
	app.story_ui.open(app,"Storyline")
	await process_frame
	chapters.shelf = false
	app.hub()
	await process_frame
	# Settings: a tab of its own for the career.
	app.options.panel(app,"scenes")
	app.options.change(app,"scenes")
	assert(Saga.level==1 and app.options.values().scenes=="Great moments")
	app.options.change(app,"scenes")
	app.options.change(app,"scenes")
	assert(Saga.level==0)
	app.queue_free()
	await process_frame

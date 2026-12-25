extends SceneTree
# What only shows after years: leagues that stay strong and young, saves that do
# not grow for ever, growth with a sense of proportion, and small repairs.
const Career = preload("res://career/career.gd")
const Dev = preload("res://career/development.gd")
const Nations = preload("res://career/nations.gd")
const Youth = preload("res://career/youth.gd")
const Tour = preload("res://career/tournaments.gd")
const Style = preload("res://ui/style.gd")

func _initialize():
	call_deferred("run")

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	for key in ["en.1","eg.1","br.1"]: _years(key)
	_growth()
	_memory()
	_cards()
	_grown()
	_names()
	var a = preload("res://main.tscn").instantiate()
	root.size = Vector2i(1920,1080)
	root.add_child(a)
	await process_frame
	await _pages(a)
	print("Fifteen summers, growth, short memory, cards, tired legs, names and the way back with the mouse passed")
	quit()

func mean(c) -> float:
	var sum = 0.0
	for squad in c.rosters: for i in 11: sum += squad[i].rating
	return sum/(c.rosters.size()*11)

func _years(key):
	var c = Career.new()
	c.background = true
	c.begin("manager",c.Universe.ids.find(key),0,false)
	c.Legacy.ready(c)
	var before = mean(c)
	var all = c.rosters.size()*18
	for s in 15:
		Dev.age_squads(c)
		c.season += 1
		var ids = {}
		var old = 0
		for squad in c.rosters:
			assert(squad.size()==18)
			for i in 18:
				var p = squad[i]
				assert(p.number==i+1 and p.position==c.ROLES[i] and p.rating>=40 and p.rating<=99 and p.potential>=p.rating and p.name!="?" and p.has("pace"),str(p))
				ids[p.id] = true
				old += int(p.age>=35)
		assert(ids.size()==all,"Nobody twice")
		assert(absf(mean(c)-before)<4.0 and old<all*.14,"%s in year %d: %.1f from %.1f, %d of %d over 34"%[key,s,mean(c),before,old,all])
	if key=="en.1":
		# A league that an older version has let down recovers.
		c.legacy.erase("levels")
		for squad in c.rosters: for p in squad: Dev.adjust_rating(p,p.rating-6)
		var low = mean(c)
		for s in 6:
			Dev.age_squads(c)
			c.season += 1
		print("  recovers from %.1f to %.1f in six years"%[low,mean(c)])
		assert(mean(c)>low+2.5)
	print("  ",key," %.1f after fifteen years, %.1f before"%[mean(c),before])

func _growth():
	var gains = []
	for goals in [0,1,3]:
		var c = Career.new()
		c.begin("player",0,0,false)
		c.set_origin(0,"Right","England","ST",17,60)
		for i in 40: c.learn({"minutes":90,"goals":goals,"assists":0,"rating":clampf(6.4+goals*.9,0,10)})
		gains.append(c.skill-60)
	print("  Forty matches with 0, 1 and 3 goals each: ",gains)
	assert(gains[0]>2 and gains[1]>gains[0]+2 and gains[2]>gains[1]+1.5 and gains[2]<15)
	# A new season begins with new strength.
	var c = Career.new()
	c.begin("player",0,0,false)
	for i in 40: c.learn({"minutes":90,"goals":2,"assists":0,"rating":8.0})
	var first = c.skill
	c.learn({"minutes":90,"goals":2,"assists":0,"rating":8.0})
	var late = c.skill-first
	c.season += 1
	first = c.skill
	c.learn({"minutes":90,"goals":2,"assists":0,"rating":8.0})
	assert(c.skill-first>late*2)

func _memory():
	var U = Career.new().Universe
	var c = Career.new()
	c.begin("player",U.ids.find("en.1"),1,false)
	# Six seasons of scores abroad become three.
	var w = c.world["de.1"]
	var games = w.rosters.size()/2
	var length = 2*(w.rosters.size()-1)
	w.season = 6
	w.week = 3
	w.archive = []
	for s in range(1,7): for week in range(1,(length if s<6 else 2)+1): for i in games: w.archive.append([s,week,i,i+games,1,0])
	assert(U.whole(w.archive,6,3,length,games))
	var other = Career.new()
	other.background = true
	U.install(other,w)
	U._trim(other)
	assert(other.archive[0][0]==4 and U.whole(other.archive,6,3,length,games) and not U.whole(other.archive.slice(1),6,3,length,games))
	assert(not U.whole(other.archive,6,4,length,games))
	# Cups of long ago without the career keep what matters.
	for i in 12: c.simulate()
	var cup = Tour.edition(c)["es"]
	cup.rounds = [{"name":"Semi-finals","legs":1,"rest":[],"ties":[{},{}]},{"name":"Final","legs":1,"rest":[],"ties":[{"a":"es.real-madrid-cf","b":"es.fc-barcelona","legs":[[1,0]],"win":"es.real-madrid-cf"}]}]
	cup.winner = "es.real-madrid-cf"
	Tour._file(c,cup)
	Tour.shrink(cup)
	assert(cup.rounds.size()==1 and cup.winner=="es.real-madrid-cf" and cup.clubs.size()==2 and not cup.has("standing"))
	var mine = Tour.edition(c)["en"]
	var size = mine.rounds.size()
	mine.winner = "en.arsenal-fc"
	mine.lines = [{"goals":1}]
	Tour.shrink(mine)
	assert(mine.rounds.size()==size,"What the player was part of stays")

func _cards():
	var c = Career.new()
	c.begin("player",c.Universe.ids.find("en.1"),1,false)
	c.set_origin(2,"Right","England","ST",24,92)
	c.simulate()
	c.fitness = 100
	c.skill = 95.0
	c.form = 7.5
	var t = Nations.edition(c)["UEFA Nations League"]
	t.done = 1
	var line = {"played":true,"goals":0,"assists":0,"rating":6.8,"gf":1,"ga":1,"won":false,"opponent":"Wales","stage":"Group match 1","week":4,"yellow":1}
	Nations.capped(c,t,line)
	t.done = 2
	assert(Nations.role(c,t)["in"])
	Nations.capped(c,t,line)
	t.done = 3
	assert(not Nations.role(c,t)["in"] and "Suspended" in Nations.role(c,t).why)
	t.done = 4
	assert(Nations.role(c,t)["in"])
	line.merge({"yellow":0,"red":true},true)
	Nations.capped(c,t,line)
	t.done = 5
	assert(not Nations.role(c,t)["in"])
	assert(c.fitness==100,"Only the summer has a match every four days")
	var final = {"key":"World Cup","name":"World Cup 2030","summer":true,"done":0,"lines":[],"span":3,"format":[]}
	Nations.capped(c,final,{"played":true,"goals":0,"assists":0,"rating":6.8,"gf":1,"ga":1,"won":false,"opponent":"Wales","stage":"Group match 1","week":40})
	assert(c.fitness==91)
	# Reporters ask about the match for the country and nothing about the club.
	t.lines = [{"opponent":"Wales","gf":3,"ga":0,"goals":3,"assists":0,"minutes":90,"rating":9.4,"over":false,"won":true,"title":false}]
	var facts = Nations.facts(c,{"young":t.key,"season":1,"final":false})
	var Press = preload("res://career/press.gd")
	var asked = Press.due(c,facts)
	assert(asked.size()>=1 and asked[0].when=="hattrick" and asked.all(func(q): return q.when not in ["transfer","contract","top","win"]))

## A first team player of 25 is not told about the U19s.
func _grown():
	var c = Career.new()
	c.begin("player",c.Universe.ids.find("en.1"),c.Universe.lists[c.Universe.ids.find("en.1")].find("en.arsenal-fc"),false)
	c.set_origin(2,"Right","England","ST",25,88)
	for i in 22: c.simulate()
	assert(Youth.edition(c).values().any(func(t): return Youth.mine(c,t) in t.clubs and t.lines.size()>2))
	assert(not preload("res://career/inbox.gd").rows(c).any(func(m): return m.link=="Youth" and not "alent" in m.title),str(preload("res://career/inbox.gd").rows(c).filter(func(m): return m.link=="Youth")))
	assert(not c.legacy.news.any(func(item): return item.get("kind","") in ["youth_next","youth_out","youth_match","youth_call"]))

func _names():
	assert(Style.brief("Real Racing Club de Santander")=="Racing Santander" and Style.brief("BRIGHTON & HOVE ALBION FC")=="BRIGHTON")
	assert(Style.brief("You will meet Manchester United FC, Club Atlético de Madrid and FC Porto.")=="You will meet Man United, Atlético Madrid and FC Porto.")
	assert(Style.brief("Arsenal FC")=="Arsenal")

## The hint for the way back can be clicked on pages without another button.
func _pages(a):
	var c = a.career
	c.begin("player",12,3)
	c.simulate()
	a.start_game("player")
	a.game.set_physics_process(false)
	a.game.finished.emit(1,0,0,0)
	a.show_stats()
	assert(a.page=="report")
	await _click(a)
	assert(a.page=="result")
	a.leave()
	if a.page=="paper": a.paper.finish(a)
	a.nations_ui.show(a)
	await _click(a)
	assert(a.page=="hub")
	a.club_ui.calendar(a)
	for i in 3: await process_frame

func _click(a):
	for i in 4: await process_frame
	var bar = a.canvas.find_children("*","Control",true,false).filter(func(n): return n.get_script()==preload("res://ui/prompts.gd"))[-1]
	assert(bar.way.has_area())
	var at = bar.get_global_transform()*bar.way.get_center()
	for down in [true,false]:
		var e = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		root.push_input(e,true)
		await process_frame
	for i in 3: await process_frame

extends SceneTree
# The farewell: who can come, both teams, the match and its board, every scene, gifts of the club, comeback, manager afterwards, last home match.
const Career = preload("res://career/career.gd")
const Farewell = preload("res://career/farewell.gd")
const Story = preload("res://career/story.gd")
const U = preload("res://career/universe.gd")

func _initialize():
	call_deferred("run")

func begin(league := "en.1", club := 6):
	var c = Career.new()
	c.use_new_slot("player")
	c.begin("player",U.ids.find(league) if league!="" else 0,club,false)
	c.set_origin(2,"Right","England","ST",33,84)
	Story.of(c)
	c.Legacy.ready(c).launch = 99
	return c

## Seasons before the one that was played, only in memory.
func past(c, seasons: int):
	var mine = c.season_log.pop_back()
	for y in seasons:
		c.season_log.append({"season":y+1,"club":c.club if y>1 else c.CLUBS[3],"goals":18,"assists":6,"rank":1 if y in [3,5] else 5,"winner":c.club,"pts":80,"wins":20,"draws":8,"losses":8,"target_met":true,"skill":84})
	c.season_log.append(mine)
	return c

## One career that ended once, loaded as often as it is needed.
var slot := -1
func ended(seasons := 0):
	if slot<0:
		var first = finish_career(begin())
		first._save()
		slot = first.slot
	var c = Career.new()
	c.slot = slot
	assert(c.resume("player") and Farewell.due(c))
	c.use_new_slot("player")
	return past(c,seasons)

func finish_career(c):
	assert(Story.announce(c) and Story.leaving(c) and not Farewell.due(c))
	var last = 0
	while not Story.of(c).has("goodbye"):
		if Farewell.last_home(c): last += 1
		c.simulate()
	assert(last==1,"One last home match")
	return c

func run():
	_rules()
	_gifts()
	_saves()
	_speech()
	print("Farewell: opponents, guests and teams in three worlds, gifts, comeback, saving, manager afterwards and speech passed")
	quit()

func _rules():
	for league in ["en.1","tr.1",""]:
		var c = past(finish_career(begin(league)),4) if league!="en.1" else ended(4)
		assert(Farewell.due(c) and Farewell.called(c,Farewell.host(c))==Story.of(c).goodbye_club)
		var rivals = Farewell.opponents(c)
		assert(rivals.size()>=3 and rivals[0].kind=="world" and rivals.any(func(o): return o.kind=="club" and o.id==Farewell.former(c)[0]))
		assert(Farewell.grounds(c).size()==1+Farewell.former(c).size())
		var guests = Farewell.people(c)
		assert(guests.size()>=1 and guests.size()<=6)
		for k in rivals.size():
			Farewell.plan(c).against = k
			var f = Farewell.fixture(c)
			var list = Farewell.sides(c,f)
			assert(list.size()==22 and list[9].id==10 and list[0].position=="GK" and list[11].position=="GK",rivals[k].name)
			var ids = list.map(func(p): return p.id)
			for id in ids: assert(ids.count(id)==1,"%s twice against %s"%[id,rivals[k].name])
			for g in guests: if g["with"]: assert(ids.find(g.id) in range(11) or g.player.position=="GK",g.name)
			for i in 11: if rivals[k].kind=="world" and league!="": assert(list[11+i].rating>=70)
		# Somebody who stays at home is not on the pitch.
		Farewell.plan(c).against = 0
		var g = guests[0]
		Farewell.plan(c)["away"].append(g.id)
		if not Farewell.side(c,Farewell.host(c)).any(func(p): return p.id==g.id): assert(Farewell.sides(c,Farewell.fixture(c)).all(func(p): return p.id!=g.id))
	# Nobody else has a farewell.
	var boss = Career.new()
	boss.begin("manager",3,1,false)
	assert(not Farewell.due(boss) and not Farewell.last_home(boss) and Farewell.done(boss).is_empty() and Farewell.resting(boss,40).is_empty())

func _gifts():
	var seen = []
	for years in [0,4,9]:
		var c = ended(years)
		var level = Farewell.gift(c)
		seen.append(level)
		var f = Farewell.fixture(c)
		var before = {"apps":c.legacy.lifetime[10].apps,"goals":c.goals,"money":c.earnings}
		var out = Farewell.book(c,f,5,4,{"goals":2,"assists":1},30000,"mates")
		assert(out.gift==level and out.raised==930000 and not Farewell.due(c) and Farewell.done(c).score==[5,4])
		assert(c.legacy.lifetime[10].apps==before.apps and c.goals==before.goals and c.earnings==before.money,"The match counts for nothing")
		assert(Farewell.book(c,f,1,1,{},5)==out,"Once")
		assert(Farewell.resting(c,f.home_id).size()==int(level>=1) and (Farewell.stand(c,f.home_id)!="")==(level==2))
		assert(c.legacy.news.any(func(n): return n.get("kind","")=="farewell_match"))
		var story = preload("res://career/newsroom.gd").big(c,c.season,c.week)
		assert(story.get("kind","")=="farewell_match")
		if level==2: assert(Farewell.stand(c,f.home_id).ends_with(" STAND"))
		# A comeback clears the way for another one.
		Story.play_on(c)
		assert(not Story.of(c).has("goodbye") and Story.of(c).comebacks.size()==1 and not Farewell.due(c) and Story.announce(c))
	assert(seen==[0,1,2],str(seen))
	var own = ended(4)
	Farewell.plan(own).cause = "family"
	var money = own.earnings
	Farewell.book(own,Farewell.fixture(own),1,0,{},10000)
	assert(own.earnings==money+240000)
	var shy = ended(1)
	Farewell.quiet(shy)
	assert(not Farewell.due(shy))

## Saving, loading and the career as a manager, with a season that was really played.
func _saves():
	var c = ended()
	c.season_log.back().goals = 400
	assert(Farewell.gift(c)==2)
	Farewell.plan(c)["away"].append(5)
	c._save()
	assert(c.resume("player") and Farewell.due(c) and Farewell.plan(c)["away"]==[5])
	var f = Farewell.fixture(c)
	var out = Farewell.book(c,f,3,3,{"goals":1,"assists":0},20000)
	assert(c.resume("player") and Farewell.done(c).score==[3,3])
	var coach = c.retire_to_management()
	assert(coach!=null and coach.squad()[9].number!=out.number and Farewell.resting(coach,f.home_id)==[out.number] and Farewell.stand(coach,f.home_id)!="")
	# Nobody wears it in a match, but the player himself still does.
	var list = Farewell.side(coach,f.home_id).slice(0,11).duplicate(true)+Farewell.side(coach,f.home_id).slice(0,11).duplicate(true)
	list[4].shirt = out.number
	preload("res://career/registrations.gd").shirts(list,false,[[out.number],[]])
	assert(list.slice(0,11).all(func(p): return p.shirt!=out.number))

func _speech():
	var c = ended(5)
	for id in Farewell.thanks():
		for last in 3:
			var words = Farewell.speech(c,id,last)
			assert(words.size()==5 and words.all(func(w): return w.length()>8 and not "{" in w),str(words))
			assert(words==Farewell.speech(c,id,last))
	assert(Farewell.facts(c).matches.ends_with("matches"))

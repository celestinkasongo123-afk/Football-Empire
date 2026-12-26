extends SceneTree
const Life = preload("res://career/life.gd")
const Feed = preload("res://career/feed.gd")
const Press = preload("res://career/press.gd")
const Box = preload("res://game/commentary.gd")

func _initialize():
	run.call_deferred()

func begin(mode := "player"):
	var c = preload("res://career/career.gd").new()
	var at = c.Universe.ids.find("en.1")
	c.begin(mode,at,c.Universe.lists[at].find("en.arsenal-fc"),false)
	if mode=="player": c.set_origin(6,"Right","England","ST",22,78)
	return c

func facts(more := {}) -> Dictionary:
	return {"opponent":"Everton FC","gf":2,"ga":1,"goals":0,"assists":0,"minutes":90,"rating":6.6,"derby":false,"derby_name":"","red":false,"missed":false,"best":false,"played":true}.merged(more,true)

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	_relations()
	_sponsors()
	_captain()
	_script()
	_questions()
	_feed()
	_seasons()
	await _pitch()
	await _flow()
	print("Life: relations, personality, sponsors, purchases, captain, 50 questions, feed, effects on the pitch and the way through an interview passed")
	quit()

func _relations():
	var m = begin("manager")
	assert(not Life.active(m) and Life.bond(m)==0.0 and Life.market(m)==1.0 and not Life.has(m,"chef"))
	var c = begin()
	var life = Life.of(c)
	assert(is_equal_approx(life.fans,50.0) and life.followers>1000)
	Life.after(c,facts({"goals":3,"rating":9.4,"best":true}))
	assert(life.fans>53 and life.press>31 and life.posts.size()>=3 and life.log.size()==1)
	var fans = life.fans
	var mates = life.mates
	Life.after(c,facts({"red":true,"rating":4.5,"gf":0,"ga":3}))
	assert(life.fans<fans and life.mates<mates)
	# The top is hard to reach and nobody leaves the scale.
	for i in 400: Life.shift(c,{"fans":4.0,"mates":-4.0})
	assert(life.fans>90 and life.fans<=100 and life.mates>=0 and life.mates<12)
	assert(Life.label("fans",life.fans)=="Adored" and Life.label("mates",life.mates)=="On your own")
	assert(Life.market(c)>1.03)
	# Five answers make a personality.
	assert(Life.nature(life)=="")
	life.bold = 3
	life.calm = 2
	assert(Life.nature(life)=="bold")

func _sponsors():
	var c = begin()
	var life = Life.of(c)
	life.followers = 1500
	for i in 6:
		c.week = 3+i*3
		Life._knock(c,life)
	assert(life.offers.is_empty(),"Nobody asks an unknown player")
	life.followers = 9000000
	for i in 9:
		c.week = 3+i
		Life._knock(c,life)
	var kinds = life.offers.map(func(o): return o.kind)
	assert(kinds.size()>=3)
	for kind in kinds: assert(kinds.count(kind)==1)
	while Life.sign_deal(c,0): pass
	assert(life.deals.size()==Life.MOST)
	var deal = life.deals[0]
	var before = c.earnings
	Life._work(c,life,facts({"goals":deal.goal}))
	assert(deal.hit and c.earnings==before+life.deals.reduce(func(sum,d): return sum+d.pay,0)+life.deals.reduce(func(sum,d): return sum+(d.bonus if d.get("hit",false) else 0),0))
	for i in 25: Life._work(c,life,{})
	assert(life.deals.is_empty(),"Deals end")
	# Shopping needs money and happens once.
	c.earnings = 50000
	assert(not Life.buy(c,"coach") and Life.buy(c,"chef") and c.earnings==5000 and not Life.buy(c,"chef"))
	assert(Life.has(c,"chef") and not Life.has(c,"coach"))
	c.fitness = 60
	c.simulate()
	assert(c.fitness==64 or c.fitness>=74)
	c.earnings = 9000000
	var fans = life.fans
	for item in Life.SHOP: if not Life.has(c,item.id): assert(Life.buy(c,item.id))
	assert(life.fans>fans+10 and life.owned.size()==Life.SHOP.size())

func _captain():
	var c = begin()
	c.simulate()
	var life = Life.of(c)
	c.legacy.lifetime[c.squad()[9].id].apps = 30
	c.trust = 90
	life.mates = 80.0
	Life._armband(c,life)
	assert(Life.captain(c) and c.squad()[9].mail.any(func(m): return "captain" in m.title))
	assert(Press.occasions(c,facts()).has("captain"))
	life.mates = 20.0
	Life._armband(c,life)
	assert(not Life.captain(c))

# Everything in the script can happen, can be heard and has consequences.
func _script():
	Press._load()
	Box._load()
	assert(Press.pool.size()==59)
	var spoken = Box.index.lines.ask.map(func(r): return r.text)
	var source = FileAccess.get_file_as_string("res://career/press.gd")
	var ids = {}
	for q in Press.pool:
		assert(q.answers.size()==3 and q.ask in spoken,"Not recorded: "+q.ask)
		assert("\"%s\""%q.when in source,"Nothing leads to "+q.when)
		assert(not ids.has(q.id))
		ids[q.id] = true
		for tone in 3: assert(not Press.effects(q,tone).is_empty())
	for kind in Press.CASES: assert(Press.pool.any(func(q): return q.when==kind),kind)

func _questions():
	var c = begin()
	c.simulate()
	c.legacy.lifetime[c.squad()[9].id] = c.legacy.lifetime.get(c.squad()[9].id,{}).merged({"apps":12,"goals":3,"assists":1,"awards":0,"titles":0},true)
	var life = Life.of(c)
	var there = Press.occasions(c,facts({"goals":3,"gf":4,"derby":true,"best":true}))
	for name in ["hattrick","derby_win","derby_goal","motm","win"]: assert(name in there,name)
	assert("loss" not in there and "goalless" not in there)
	there = Press.occasions(c,facts({"gf":0,"ga":1,"rating":5.1,"cup":true,"over":true,"won":false,"europe":true}))
	for name in ["loss","bad","cup_out","europe"]: assert(name in there,name)
	# Big moments always bring a reporter, unless the setting says no.
	for i in 6:
		c.week = 4+i
		var list = Press.due(c,facts({"goals":3,"gf":3}),1)
		assert(list.is_empty() if life.asked.has("hat1") and life.asked.has("hat2") and list.is_empty() else list[0].when=="hattrick")
	assert(Press.due(c,facts({"goals":3}),2).is_empty())
	assert(Press.due(c,facts({"played":false,"goals":3})).is_empty(),"No interview after a simulated match")
	# Ordinary matches do so now and then.
	var often = 0
	for i in 60:
		c.week = 1+i%30
		c.season = 1+i/30
		if not Press.due(c,facts({"gf":1+i%3,"ga":i%2,"goals":int(i%4==0)})).is_empty(): often += 1
	assert(often>=6 and often<=34,"%d of 60"%often)
	var q = Press.pool.filter(func(x): return x.when=="heavy_loss")[0]
	var fans = life.fans
	var mates = life.mates
	Press.answer(c,q,2)
	assert(life.fans>fans and life.mates<mates and life.sharp==1)
	c.season = 1

func _feed():
	var c = begin()
	var life = Life.of(c)
	var kinds = {}
	for i in 90:
		c.week = 1+i%30
		Life.after(c,facts({"goals":i%4,"assists":i%2,"gf":i%5,"ga":(i*3)%5,"rating":4.8+(i%10)*.5,"derby":i%9==0,"derby_name":"the North London derby","minutes":0 if i%11==0 else 30 if i%13==0 else 90,
			"red":i%17==0,"missed":i%19==0,"best":i%5==0,"cup":i%6==0,"cup_name":"FA Cup","over":i%12==0,"won":i%24==0,"won_cup":i%48==0,"final":i%48==0}))
		for post in life.posts:
			assert("{" not in post.text and post.text.length()>3 and post.likes>0,post.text)
			kinds[post.by] = true
		assert(life.posts.size()<=Feed.KEEP)
	for by in ["fan","press","club","rival"]: assert(kinds.has(by),by)
	# Nothing is said twice in a row.
	var words = life.posts.map(func(p): return p.text)
	assert(words.slice(0,12).all(func(t): return words.slice(0,12).count(t)==1))
	c.week = 7
	var drafts = Feed.drafts(c)
	assert(drafts.size()>=3 and not Feed.posted(c))
	Feed.post(c,1)
	assert(Feed.posted(c) and Feed.post(c,0).is_empty() and life.posts[1].by=="you")

func _seasons():
	var c = begin()
	while c.season<3:
		c.years = 3	# under contract all the time
		c.simulate()
	var life = Life.of(c)
	assert(life.fans>25 and life.fans<99.5 and life.posts.size()>10,"fans %.1f posts %d"%[life.fans,life.posts.size()])
	c._save()
	var followers = life.followers
	assert(not c.save_error and c.resume("player") and Life.of(c).followers==followers)
	# A career from an older version simply starts to be noticed.
	c.squad()[9].erase("life")
	c.simulate()
	assert(Life.of(c).posts.size()>0)
	# An academy player is left in peace.
	var kid = begin()
	kid.set_origin(0,"Right","England","ST")
	kid.simulate()
	assert(Life.of(kid).posts.is_empty())
	# Damaged data does not stop the career.
	c.squad()[9].life = 3
	c.simulate()
	assert(Life.of(c) is Dictionary)

func _pitch():
	var g = preload("res://game/match.gd").new()
	g.configure("player",78,0)
	root.add_child(g)
	g.set_physics_process(false)
	g.box.set_process(false)
	g.kickoff(0)
	for i in 22: g.players[i].position = Vector3(-30 if i<11 else 42,0,i*2-20)
	g.players[5].position = Vector3(0,0,0)
	g.players[9].position = Vector3(10,0,8)
	g.players[8].position = Vector3(10,0,-8)
	g.give(5,Vector3.ZERO)
	# From how many places on the pitch does the pass go to the player?
	var chosen = {-1.0:0,0.0:0,1.0:0}
	for bond in chosen:
		g.bond = bond
		for x in range(-6,20):
			g.players[9].position = Vector3(x,0,8)
			chosen[bond] += int(g.receiver(5)==9)
	assert(chosen[1.0]>chosen[0.0] and chosen[0.0]>=chosen[-1.0] and chosen[1.0]>=chosen[-1.0]+2,str(chosen))
	g.players[9].armband()
	assert(is_instance_valid(g.players[9].band))
	g.queue_free()
	await process_frame

func _flow():
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	var c = a.career
	var at = c.Universe.ids.find("en.1")
	c.begin("player",at,c.Universe.lists[at].find("en.arsenal-fc"),false)
	c.set_origin(6,"Right","England","ST",24,82)
	c.trust = 90
	for i in 3: c.simulate()
	c.trust = 90
	c.fitness = 100
	Life.of(c).fans = 85.0
	while c.fixtures()[0][0]!=c.club_id: c.simulate()
	for key in ["hurt","suspension"]: c.squad()[9].erase(key)
	a.hub()
	for tab in ["Feed","Standing","Sponsors","Money"]:
		a.life_ui.open(a,tab)
		assert(a.page=="life")
	Life.of(c).fans = 85.0
	a.start_game("player",false,{})
	assert(a.game.get_child(0).has_node("Banner"),"A banner for a favourite")
	a.game.set_physics_process(false)
	a.game.stats[9].goals = 3
	a.game.stats[9].shots = 4
	a.game.home = 3
	a.game.finished.emit(3,0,3,0)
	assert(a.page=="result" and not a.talk.is_empty(),"Three goals bring a reporter")
	a.depart()
	assert(a.page=="interview" and a.interview.questions[0].when in ["hattrick","title","debut","drought_end","derby_win","derby_goal"])
	var life = Life.of(c)
	var said = life.calm+life.bold+life.sharp
	while a.page=="interview":
		a.interview._choose(a,0)
		a.interview.tick(a,.1)
		assert(a.interview.figure.model.talking>0)
		a.interview.next(a)
	if a.page=="paper": a.paper.finish(a)
	assert(a.page=="hub" and a.game==null and life.calm+life.bold+life.sharp>said)
	a.queue_free()
	await process_frame

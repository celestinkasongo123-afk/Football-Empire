extends SceneTree
# The standing at a club: books for each club, old careers, steps and gifts, the song, what the
# ground does for it, and clubs abroad that watch.
const Career = preload("res://career/career.gd")
const Legend = preload("res://career/legend.gd")
const Watch = preload("res://career/interest.gd")
const U = preload("res://career/universe.gd")
func _initialize(): call_deferred("run")

func begin(position := "ST", rating := 84):
	var c = Career.new()
	c.use_new_slot("player")
	c.begin("player",U.ids.find("en.1"),6,false)
	c.set_origin(2,"Right","England",position,23,rating)
	c.squad()[9].name = "Marlon Reed"
	c.trust = 85
	return c

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	_book()
	_steps()
	_old()
	_abroad()
	await _pages(a)
	print("Legend: books of clubs, steps, gifts once, old careers, songs, the ground, clubs abroad and their offers, and the pages passed")
	quit()

func _book():
	var c = begin()
	assert(Legend.level(c)==0 and Legend.list(c).is_empty())
	for n in 14: c.simulate()
	# The book of the season and the book of the club count the same matches.
	var rows: Array = c.Chronicle.of(c).rows.filter(func(r): return r.kind in ["league","cup"])
	var h: Dictionary = Legend.house(c)
	assert(h.apps==rows.size() and h.goals==rows.reduce(func(n,r): return n+r.goals,0) and h.assists==rows.reduce(func(n,r): return n+r.assists,0),str([h,rows.size()]))
	assert(h.years==[1] and Legend.level(c)==Legend.level_of(Legend.points(c,c.club)))
	# A season leaves its matches in the log, for the pages and for other books.
	while c.season==1: c.simulate()
	assert(int(c.season_log[-1].apps) > 15 and int(c.season_log[-1].apps) <= c.rounds())
	# Somewhere else the book is empty, and the old one stays.
	var old: String = c.club
	var had: int = Legend.points(c,old)
	c.week = 1
	c.signed = false
	c.budgets.fill(300000000)
	c.offers = [{"club":(c.club_id+3)%20,"wage":40000,"years":3,"bonus":100000,"fee":9000000,"fit":5}]
	assert(c.accept_offer(0) and c.club != old)
	assert(Legend.level(c)==0 and Legend.points(c,old) >= had and Legend.list(c)[0].club==old)

func _steps():
	var c = begin()
	c.Skills.of(c)
	var free: int = c.squad()[9].xp.free
	for i in Legend.STEPS.size()-1: assert(Legend.STEPS[i] < Legend.STEPS[i+1])
	for n in 30: Legend.count(c,{"goals":1,"assists":0,"ga":1})
	var at := Legend.level(c)
	assert(at==Legend.level_of(Legend.points(c,c.club)) and at==1 and c.squad()[9].xp.free==free+1)
	assert(Legend.song(c)=="" and not Legend.sing(c,1))
	for n in 160: Legend.count(c,{"goals":1,"assists":0,"ga":1})
	assert(Legend.level(c)==4 and c.squad()[9].xp.free==free+1+2+3+4)	# each gift once
	assert(c.squad()[9].mail.filter(func(m): return m.link=="Legend").size()==4)
	Legend.rise(c)
	assert(c.squad()[9].xp.free==free+10)
	assert(Legend.sing(c,2) and "Reed" in Legend.song(c) and "{" not in Legend.song(c) and not Legend.sing(c,9))
	for n in Legend.SONGS.size(): assert("{" not in Legend.verse(c,n))
	# A goalkeeper gets there with clean sheets, a striker does not.
	var g = begin("GK",80)
	for n in 20:
		Legend.count(c,{"ga":0})
		Legend.count(g,{"ga":0})
	assert(Legend.points(g,g.club)==20+40+8)

func _old():
	# A career from before the book: seasons, cups and the running season are found.
	var c = begin()
	for n in 10: c.simulate()
	var now: Dictionary = Legend.house(c).duplicate(true)
	c.season_log = [{"season":1,"club":"Aston Villa FC","rank":1,"goals":20,"assists":9,"pts":80,"wins":25,"draws":5,"losses":8,"skill":80,"target_met":true,"winner":"Aston Villa FC"}]
	c.squad()[9].erase("houses")
	c.legacy.lifetime[10].apps += 33
	var all := Legend.of(c)
	assert(all["Aston Villa FC"].apps==33)
	assert(all["Aston Villa FC"].goals==20 and Legend.trophies(c,"Aston Villa FC")==[1,0])
	assert(all[c.club].goals==now.goals and all[c.club].apps==now.apps and all[c.club].assists==now.assists,str([all[c.club],now]))
	c._save()
	var again = Career.new()
	again.slot = c.slot
	assert(again.resume("player") and Legend.of(again)==all)

func _abroad():
	var c = begin("ST",86)
	var key := ""
	for w in c.world:
		for n in c.world[w].rosters.size():
			var club := Watch.about(c,U.lists[U.ids.find(w)][n])
			assert(club.world==w and club.place==n and club.name==U.groups[U.ids.find(w)][n])
			if key=="" and Watch.strength(club) > 76: key = club.key
	assert(key!="" and Watch.about(c,c.registrations[2]).team==2 and Watch.about(c,"nobody").is_empty())
	# Only very good matches are heard of abroad, and never by more than a few.
	for n in 50:
		c.week = 4+n%30
		c.season = 1+n/30
		Watch.after(c,9.2,90,3)
	var out: Array = Watch.list(c).filter(func(w): return w.world!="")
	assert(out.size() >= 1 and out.size() <= Watch.ABROAD,str(out.size()))
	c = begin("ST",86)
	for n in 20:
		c.week = 4+n
		Watch.after(c,7.4,90,3)
	assert(Watch.list(c).all(func(w): return w.world==""))
	# Ready and able: a letter when the window opens, and terms.
	c.week = 12
	c.signed = false
	var club := Watch.about(c,key)
	c.world[club.world].budgets[club.place] = 900000000
	Watch.of(c).clubs[key] = {"heat":95.0,"since":[1,1]}
	assert(Watch.can_pay(c,Watch.about(c,key)))
	Watch.opened(c)
	if not Watch.terms(c,club).is_empty(): assert(c.squad()[9].mail.any(func(m): return m.link=="Interest") and Watch.of(c).clubs[key].offered)
	else: print("  no terms: ",U.assessment(c,club.world,club.place))

func _pages(a):
	a.career = begin()
	var c = a.career
	for tab in ["Your club","Standing"]:
		a.life_ui.open(a,tab)
		await process_frame
	for n in 110: Legend.count(c,{"goals":1,"assists":1,"ga":1})
	a.life_ui.open(a,"Your club")
	var songs: Array = a.canvas.get_children().filter(func(b): return b is Button and "Reed" in b.accessibility_name)
	assert(songs.size()==4)
	songs[3].pressed.emit()
	assert(Legend.house(c).song==3)
	# The song is there in a match at home, and nothing of it away.
	while c.fixtures()[0][0]!=c.club_id: c.simulate()
	c.fitness = 100
	a.start_game("player",false)
	assert(a.game.get_meta("song","")==Legend.song(c))
	a.game.moment.emit("goal",a.game.STAR)
	a.game.moment.emit("goal",15)
	a.matchday.sing(a.game,Legend.song(c))
	assert("sings" in a.game.message)
	a.leave()
	c.simulate()
	while c.fixtures()[0][0]==c.club_id: c.simulate()
	c.fitness = 100
	a.start_game("player",false)
	assert(not a.game.has_meta("song"))
	a.leave()
	# A club abroad in the list, with its offer.
	c = begin("ST",90)
	a.career = c
	var key := ""
	for w in c.world: for n in c.world[w].rosters.size(): if key=="":
		c.week = 1
		c.signed = false
		c.world[w].budgets[n] = 900000000
		if not U.terms(c,w,n).is_empty(): key = U.lists[U.ids.find(w)][n]
	assert(key!="")
	Watch.of(c).clubs[key] = {"heat":95.0,"since":[1,1]}
	a.interest_ui.open(a)
	a.first.pressed.emit()
	assert(a.page=="global")

extends SceneTree
const Youth = preload("res://career/youth.gd")

func _initialize():
	run.call_deferred()

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	_seasons()
	print("Youth world: three seasons of every youth competition with winners, fields, calendars, squads by age, call-ups, records, talents and saves passed")
	quit()

func _seasons():
	var c = preload("res://career/career.gd").new()
	var at = c.Universe.ids.find("en.1")
	c.begin("player",at,c.Universe.lists[at].find("en.arsenal-fc"),false)
	c.set_origin(0,"Right","England","ST",16,62)
	var seen = {}
	for year in 3:
		var season = c.season
		while c.season==season:
			c.years = maxi(2,c.years)
			c.simulate()
			if c.week==4:
				for t in Youth.edition(c).values(): _check(c,t)
		var now = Youth.edition(c,season)
		for key in now:
			var t = now[key]
			seen[key] = true
			assert(t.winner in t.clubs+t.get("order",[]),"%s has no winner in season %d"%[key,season])
			for line in t.lines: assert(line.goals+line.assists<=line.gf and line.stage!="",key)
	for key in Youth.CLUBS.keys()+Youth.NATIONS.keys(): assert(seen.has(key),"Never played: "+key)
	assert(Youth.edition(c,2).has("Olympic Football Tournament") and not Youth.edition(c,2).has("Toulon Tournament") and Youth.edition(c,1).has("Toulon Tournament"))
	assert(Youth.edition(c,1).has("U18 European Championship") and Youth.edition(c,2).has("U18 World Cup"))
	var p = c.squad()[9]
	assert(p.get("youth_caps",{}).get(18,[0])[0]>=4 and Youth.record(c).size()>30)
	assert(c.legacy.talents.size()==3 and c.legacy.talents[1].size()==3)
	assert(var_to_bytes(c.legacy.youth).size()<700*1024,"%d KB"%(var_to_bytes(c.legacy.youth).size()/1024))
	c._save()
	assert(not c.save_error and c.resume("player") and Youth.record(c).size()>30)
	var top = Youth.talents(c,20)
	for i in 19: assert(top[i].worth>=top[i+1].worth and top[i].age<=21)

func _check(c, t: Dictionary):
	assert(t.weeks.size()==Youth.steps(t),t.key)
	for i in t.weeks.size(): assert(t.weeks[i]<=c.rounds() and (i==0 or t.weeks[i]>t.weeks[i-1]),"%s %s"%[t.key,t.weeks])
	var clubs: Array = t.clubs
	for name in clubs: assert(clubs.count(name)==1,name)
	if t.nations:
		for name in clubs: assert(Youth.region(name)!="",name)
		if t.key.contains("World Cup"):
			assert(clubs.size()==36 and "England" in clubs)
			for region in Youth.WORLD: assert(clubs.filter(func(n): return Youth.region(n)==region).size()>=Youth.WORLD[region]-1,region)
	for name in [clubs[0],clubs[-1]]:
		var side = Youth.eleven(c,t,name)
		assert(side.size()==11 and side.map(func(p): return p.id).all(func(id): return side.map(func(p): return p.id).count(id)==1))
		for q in side: assert(q.age<=t.age and q.name!="" and q.rating>=40 and q.rating<=95)
	if t.span>t.pre and not t.groups.is_empty():
		for group in t.groups: assert(group.size() in [3,4,5])

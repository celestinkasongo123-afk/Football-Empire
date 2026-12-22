extends SceneTree
const U = preload("res://career/universe.gd")
func count_players(c):
	var players = {}
	var leagues = [c.rosters]
	for w in c.world.values(): leagues.append(w.rosters)
	for league in leagues:
		for squad in league:
			for p in squad:
				assert(not players.has(p.id))
				players[p.id] = true
	return players.size()

func _initialize():
	assert(OS.get_environment("FE_TEST")=="1")
	var c = preload("res://career/career.gd").new()
	c.begin("player",0,0,false)
	assert(count_players(c)==648)
	c.begin("player",3,0)
	c.set_origin(2,"Right","DR Congo","ST")
	c.customize("Travel Test",2,1,1,1)
	assert(preload("res://career/coach.gd").start(c,false))
	c.simulate()
	assert(count_players(c)==7956)
	var n = U.groups[U.ids.find("de.1")].find("Borussia Dortmund")
	assert(n>=0 and U.move(c,"de.1",n))
	assert(c.resume("player") and c.squad()[9].id==10 and c.club=="Borussia Dortmund")
	assert(not c.squad()[9].has("coach_review"))
	assert(c.world["en.1"].archive.size()==10 and c.legacy.lifetime[10].apps==1)
	for i in 3: c.simulate()
	assert(c.resume("player") and count_players(c)==7956)
	assert(c.world["en.1"].archive.size()>10 and c.legacy.lifetime[10].apps>1)
	print("648 fictional and 7956 imported-league players, Dortmund transfer and previous league progress passed")
	quit()

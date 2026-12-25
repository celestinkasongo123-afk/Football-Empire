extends SceneTree
const Cup = preload("res://career/cups.gd")
const U = preload("res://career/universe.gd")
func _initialize():
	assert(OS.get_environment("FE_TEST")=="1")
	var c = preload("res://career/career.gd").new()
	var i = U.ids.find("es.1")
	c.begin("player",i,U.lists[i].find("es.real-madrid-cf"),false)
	assert(preload("res://career/registrations.gd").take_over(c,8))
	c.cups[c.season] = {}	# a season with the tournaments of versions before 0.24.0
	c.simulate()
	var moved = false
	for key in ["de.1","it.1","fr.1","en.1"]:
		for n in c.world[key].rosters.size():
			if U.move(c,key,n):
				moved = true
				break
		if moved: break
	assert(moved and c.resume("player") and c.squad()[9].uid=="Q21621995")
	while c.week<6: c.simulate()
	# Control selection form in the expanded national talent pool.
	c.form = 9.5
	c.fitness = 100
	var f = Cup.fixture(c,"European Championship")
	assert(f.country=="France")
	var side = Cup.national_side(c,f.country,true)
	assert(side[9].uid=="Q21621995")
	assert(side.filter(func(p):return p.get("uid","")=="Q21621995").size()==1)
	c.simulate()
	c.simulate()
	c.form = 9.5
	c.fitness = 100
	assert(Cup.fixture(c,"World Cup").country=="France")
	c.simulate()
	assert(c.resume("player") and Cup.record(c).size()==2)
	print("Imported identity, transfer to ",c.club,", European Championship and World Cup passed")
	quit()

extends SceneTree
const Career = preload("res://career/career.gd")
const Dev = preload("res://career/development.gd")
func _initialize():
	call_deferred("run")

func run():
	assert(OS.get_environment("FE_TEST")=="1" and not FileAccess.file_exists("user://player.career"))
	var app = preload("res://main.tscn").instantiate()
	root.add_child(app)
	var c = app.career
	c.begin("player")
	for role in Dev.POSITIONS:
		c.set_origin(1,"Left","Nigeria",role)
		assert(c.resume("player") and c.squad()[9].position==role)
		assert(c.objective()>0 and c.squad()[9].finishing<c.squad()[9].potential)
	c.set_origin(1,"Left","Nigeria","CB")
	app.start_game("player")
	assert(app.game.controlled==9 and app.game.possession==8)
	assert(app.game.spot(9).x < -30)
	assert(app.game.slot_for(4)==Dev.PLACES[9])
	# Everyone lines up on the side their position names.
	var g2 = app.game
	for i in range(11,22):
		var side = {"LB":-1,"LW":-1,"RB":1,"RW":1}.get(g2.lineup[i].position,0)
		if side: assert(signf(g2.SHAPE[g2.slot_for(i)].z)==side)
	assert(g2.slot_for(19)==9 and g2.lineup[19].position=="ST")
	app.leave()
	c.begin("manager")
	app.start_game("manager")
	var g = app.game
	app.pause()
	assert(not g.can_replace(3))
	g.minute = 60
	var old_id = c.squad()[3].id
	var new_id = c.squad()[12].id
	g.stats[3].goals = 1
	assert(not g.replace(3,11,c.squad()[11]))
	assert(not g.can_replace(g.possession))
	assert(g.replace(3,12,c.squad()[12]))
	assert(g.stats.size()==22 and g.attributes.size()==22)
	assert(g.lineup[3].id==new_id and c.squad()[3].id==old_id)
	assert(not g.replace(4,12,c.squad()[12]) and not g.can_replace(3))
	g.stats[3].assists = 1
	g.stats[2].goals = 1
	c.advance(2,0,0,0,g.stats)
	assert(c.resume("manager"))
	assert(c.legacy.lifetime[old_id].minutes==60 and c.legacy.lifetime[old_id].goals==1)
	assert(c.legacy.lifetime[new_id].minutes==30 and c.legacy.lifetime[new_id].assists==1)
	assert(c.legacy.lifetime[new_id].clean==0 and c.legacy.lifetime[old_id].clean==1)
	assert(c.squad()[3].id==old_id)
	app.leave()
	print("Nine roles, live replacement rules, split minutes, contributions and save reload passed")
	quit()

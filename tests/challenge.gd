extends SceneTree
const Rules=preload("res://career/challenge.gd")
func _initialize(): call_deferred("run")

func capture(title):
	var path=OS.get_environment("FE_CAPTURE")
	if path=="": return
	for frame in 3: await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(path+"/"+title+".png")==OK)

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a=preload("res://main.tscn").instantiate()
	root.add_child(a)
	var c=a.career
	c.begin("player",12,0)
	c.set_origin(2,"Right","DR Congo","ST")
	for position in c.Development.POSITIONS:
		var row={"minutes":15,"completed":2,"reds":0,"interceptions":1,"tackles":0,"dribbles":1,"on_target":1,"goals":0,"assists":1,"chances":0,"saves":1}
		Rules.start(row,position)
		assert(row.challenge.target==1 and row.challenge.passes<=2)
		c.trust=60
		Rules.settle(c,row)
		Rules.settle(c,row)
		assert(c.trust==62)
		row=row.duplicate()
		row.reds=1
		Rules.start(row,position)
		Rules.settle(c,row)
		assert(c.trust==62)
	c.trust=80
	var before=c.squad()[9].challenge_hits
	a.start_game("player",false)
	assert(a.game.stats[9].challenge.target==2)
	await physics_frame
	await capture("objectives")
	var line=a.game.stats[9]
	line.completed=4
	line.passes=4
	line.on_target=2
	line.shots=2
	a.game.shots[0]=2
	line.rating=6.5
	a.game.over=true
	a.result(0,0,0,0)
	assert(line.challenge.bonus==2 and c.trust==82)
	await capture("report")
	assert(c.resume("player") and c.squad()[9].challenge_hits==before+2)
	c.simulate()
	assert(c.squad()[9].challenge_hits==before+2)
	print("Nine roles, cameo scaling, red cards, live HUD, full-time bonus, reload and simulation exclusion passed")
	quit()

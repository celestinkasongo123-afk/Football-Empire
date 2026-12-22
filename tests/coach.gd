extends SceneTree
const Coach=preload("res://career/coach.gd")
func _initialize(): call_deferred("run")
func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a=preload("res://main.tscn").instantiate()
	root.add_child(a)
	var c=a.career
	c.begin("player",12,0)
	assert(Coach.start(c,true) and not Coach.start(c,false))
	c.trust=30
	c.advance(0,0,0,0)
	assert(Coach.report(c).games.is_empty())
	c.trust=70
	c.advance(1,0,1,0)
	assert(c.resume("player") and Coach.report(c).hits==1)
	c.advance(0,1,0,0)
	c.advance(2,0,0,1)
	assert(c.resume("player") and Coach.report(c).bonus==6)
	a.club_ui.coach_review(a)
	var path=OS.get_environment("FE_CAPTURE")
	if path!="":
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(path+"/coach.png")==OK)
	assert(Coach.start(c,false))
	c.trust=99
	for i in 3: Coach.record(c,15,6.5,0,0)
	assert(c.trust==100 and Coach.report(c).bonus==1)
	print("Coach review, bench exclusion, reload, targets and trust cap passed")
	quit()

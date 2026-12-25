extends SceneTree
func _initialize():
	call_deferred("run")

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	var c = a.career
	c.begin("manager")
	c.begin("player",3,1)
	c.set_origin(0,"Right","DR Congo")
	assert(c.retire_to_management()==null)
	c.set_origin(2,"Right","DR Congo")
	c.customize("Jo Test",1,1,1,1)
	for i in 23: c.simulate()
	a.career = c.get_script().new()
	assert(a.career.resume("player") and a.career.week==24)
	a.club_ui.retirement(a)
	await process_frame
	var path = OS.get_environment("FE_CAPTURE")
	if path!="":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(path+"/retirement.png")
	a.club_ui.appoint(a)
	var m = a.career
	if path!="":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(path+"/appointed.png")
	assert(m.mode=="manager" and m.slot==1 and m.manager_name=="Jo Test")
	var book = m.legacy.duplicate()
	assert(book.office.background==0 and book.office.rep>=8)
	book.erase("office")
	assert(m.world==c.world and m.archive==c.archive and book==c.legacy)
	assert(m.squad()[9].id==c.next_id and m.squad()[9].age==18)
	m.simulate()
	assert(m.resume("manager") and m.week==25)
	assert(c.resume("player") and c.week==24 and c.squad()[9].id==10)
	assert(c.resume("manager") and c.week==1 and c.manager_name=="")
	print("Late reload, retirement, world continuity and independent saves passed")
	quit()

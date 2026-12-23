extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	for kind in ["player","manager"]:
		a.open_career(kind)
		if kind=="player":
			a.creator.name_field.text = "Original"
			a.creator.save()
		a.simulate()
		assert(a.career.manual_save())
		a.title()
		a.selection.choose(a,kind)
		assert(a.page=="saves")
		a.first.pressed.emit()
		assert(a.page=="select")
		a.selection.sides=[36,37]
		a.selection.confirm(a)
		if kind=="player":
			a.creator.leave()
			assert(a.career.slots(kind)==[0])
			a.selection.choose(a,kind)
			a.first.pressed.emit()
			a.selection.confirm(a)
			a.creator.name_field.text="New player"
			a.creator.save()
		assert(a.career.slot==1 and a.career.week==1 and a.career.league_id==3)
		assert(a.career.slots(kind)==[1,0] and not a.career.load_manual())
		a.title()
		a.selection.choose(a,kind)
		if kind=="player" and OS.get_environment("FE_CAPTURE")!="":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OS.get_environment("FE_CAPTURE")+"/saves.png")
		a.open_career(kind,0)
		assert(a.career.week==2 and a.career.league_id==3 and a.career.load_manual())
		if kind=="player": assert(a.career.squad()[9].name=="Original")
		a.open_career(kind,1)
		assert(a.career.week==1 and a.career.league_id==3)
	print("Independent new, cancel, resume and manual slots passed in both modes")
	quit()

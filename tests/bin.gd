extends SceneTree
# Deleting careers and bringing them back, several rounds in one go, and the way to the positions.
const Career = preload("res://career/career.gd")
const Bin = preload("res://career/bin.gd")
func _initialize(): call_deferred("run")

func buttons(a) -> Array: return a.canvas.find_children("*","Button",true,false).filter(func(b): return not b.is_queued_for_deletion())
func press(a, name: String) -> void:
	for b in buttons(a):
		if b.accessibility_name.begins_with(name) or b.text.begins_with(name):
			b.pressed.emit()
			return
	assert(false,"No button "+name+" among "+str(buttons(a).map(func(b): return b.accessibility_name)))

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	var U = a.selection.U
	for n in 3:
		a.career = Career.new()
		a.career.use_new_slot("player")
		a.career.begin("player",U.ids.find("en.1"),n)
		a.career.set_origin(2,"Right","England","AM",20,70)
		a.career.squad()[9].name = ["One","Two","Three"][n]+" Test"
		a.career._save()
	assert(a.career.manual_save())
	assert(Career.slots("player") == [2,1,0],str(Career.slots("player")))
	# Photographs belong to the career.
	DirAccess.make_dir_recursive_absolute(Bin.photos("player",1))
	var pic := FileAccess.open(Bin.photos("player",1)+"/p000001.webp",FileAccess.WRITE); pic.store_8(1); pic.close()
	a.selection.choose(a,"player")
	await process_frame
	var shown: Array = buttons(a).map(func(b): return b.text if b.text != "" else b.accessibility_name)
	assert(shown.filter(func(t): return t.begins_with("Delete save")).size() == 3,str(shown))
	# The question comes first, and "Keep it" holds the focus and changes nothing.
	press(a,"Delete save 02")
	await process_frame
	assert(Career.slots("player").size() == 3 and root.gui_get_focus_owner() and (root.gui_get_focus_owner().text+root.gui_get_focus_owner().accessibility_name).contains("Keep"))
	press(a,"Keep it")
	assert(a.page == "saves" and Career.slots("player").size() == 3)
	press(a,"Delete save 02")
	press(a,"Delete")
	assert(Career.slots("player") == [2,0] and Bin.list().size() == 1 and Bin.list()[0].slot == 1)
	assert(not DirAccess.dir_exists_absolute(Bin.photos("player",1)))
	# Back again, with its pictures.
	press(a,"Deleted careers")
	press(a,"Bring it back")
	assert(Career.slots("player") == [2,1,0] and Bin.list().is_empty() and FileAccess.file_exists(Bin.photos("player",1)+"/p000001.webp"))
	var c := Career.new(); c.slot = 1
	assert(c.resume("player") and c.squad()[9].name == "Two Test")
	# The place is taken in the meantime: it comes back into another one.
	assert(Bin.throw("player",2))
	var d := Career.new(); d.use_new_slot("player"); assert(d.slot == 2); d.begin("player",U.ids.find("en.1"),7); d._save()
	assert(Bin.restore(Bin.list()[0].id) == 3)
	c.slot = 3
	assert(c.resume("player") and c.squad()[9].name == "Three Test" and FileAccess.file_exists(Career.slot_path("player",3)+".manual"))
	# The career that is open right now can go as well, and is not written again by accident.
	a.career.slot = 0; assert(a.career.resume("player"))
	a.club_ui.saves(a)
	press(a,"Delete this career")
	press(a,"Delete")
	assert(0 not in Career.slots("player") and a.career.mode == "")
	a.title()
	assert(0 not in Career.slots("player"))
	# Only the last five stay.
	for n in 6:
		var e := Career.new(); e.use_new_slot("manager"); e.begin("manager",U.ids.find("en.1"),n); e._save()
		assert(Bin.throw("manager",e.slot))
	assert(Bin.list().size() == Bin.KEEP,str(Bin.list().size()))
	assert(not Bin.throw("player",77) and Bin.restore("../x") == -1 and Bin.restore("player_1_2") == -1)
	a.selection.choose(a,"manager")
	a.selection.deleted(a,"manager")
	press(a,"Bring it back")
	assert(Career.slots("manager").size() == 1)
	await _rounds(a)
	print("Bin: question, delete, bring back, pictures, checkpoints, open career, limit; several rounds; positions passed")
	quit()

func _rounds(a) -> void:
	a.career = Career.new()
	a.career.slot = 1
	assert(a.career.resume("player"))
	var c = a.career
	c.trust = 80
	c.squad()[9].age = 24
	a.hub()
	press(a,"Positions")
	assert(a.page in ["club","positions"] and a.club_ui.SECTIONS[5] == "Positions")
	a.hub("Results")
	press(a,"SIMULATE ON")
	assert(a.page == "onward")
	var week: int = c.week
	a.onward_ui.run(a,3)
	for i in 400:
		if a.onward_ui.left <= 0: break
		a.onward_ui.tick(a,.2)
	var done: int = a.onward_ui.rows.size()
	assert(done >= 1 and done <= 3 and c.week == week+done and (done == 3 or a.onward_ui.reason != ""),str([done,a.onward_ui.reason]))
	for row in a.onward_ui.rows: assert(row.score != "" and row.other != "" and (row.rating == 0.0 or row.rating >= 3.0))
	# An injury stops it.
	c.squad()[9].erase("hurt")
	a.onward_ui.run(a,20)
	a.onward_ui.tick(a,.2)
	c.squad()[9].hurt = {"name":"Hamstring strain","left":3,"of":3}
	a.onward_ui.before.hurt = false
	if a.onward_ui.left > 0: a.onward_ui.tick(a,.2)
	assert(a.onward_ui.left == 0 and a.onward_ui.reason != "",a.onward_ui.reason)
	# To the end of the season and not beyond it.
	c.squad()[9].erase("hurt")
	var season: int = c.season
	for turn in 60:
		if c.season != season: break
		a.onward_ui.run(a,c.rounds()-c.week+1)
		for i in 60:
			if a.onward_ui.left <= 0: break
			a.onward_ui.tick(a,.2)
		if a.onward_ui.reason == "The summer begins": break
	assert(c.season <= season+1)
	a.queue_free()
	await process_frame

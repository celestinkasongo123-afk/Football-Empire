extends SceneTree
const Registry = preload("res://career/registrations.gd")
const Alumni = preload("res://career/graduates.gd")
func _initialize(): call_deferred("run")
func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	var c = a.career
	c.begin("player",12,c.Universe.lists[12].find("be.rsc-anderlecht"))
	c.set_origin(0,"Right","DR Congo","ST")
	a.academy_ui.graduates(a)
	var protected_ids = []
	for roster in c.rosters:
		for p in roster:
			# Real players keep their place until they retire, from 33 on.
			if Registry.settled(p) and p.age<=30 and (p.rating>=78 or p.uid.left(1)=="Q"): protected_ids.append(p.id)
	for i in 6: c.simulate([3,0,2,0])
	a.Academy.promote(c)
	assert(not a.Academy.active(c))
	for i in c.rounds()-6: c.simulate()
	assert(c.resume("player") and c.season==2)
	var r = a.Academy.record(c)
	assert(r.apps==6 and r.graduates.size()>0)
	var marked = {}
	for lineup in c.rosters:
		for player in lineup:
			if player.has("graduate"):
				assert(player.age==18 and player.id!=10)
				marked[player.id] = player.name
	assert(marked.size()==r.graduates.size())
	for item in r.graduates:
		assert(marked[item.id]==item.name and item.apps>=5)
	for i in 6: c.simulate()
	assert(c.resume("player") and c.squad()[9].id==10)
	r = a.Academy.record(c)
	var rows = Alumni.report(c,r)
	var count = 0
	for row in rows:
		if row.senior:
			assert(row.debut.begins_with("S2") and row.senior<=6)
			count+=1
	assert(count>0)
	a.academy_ui.graduates(a)
	a.first.pressed.emit()
	var path = OS.get_environment("FE_CAPTURE")
	if path!="":
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(path+"/graduates.png")==OK)
	for i in c.rounds()-6: c.simulate()
	assert(c.season==3 and c.resume("player"))
	var alumni = a.Academy.record(c).graduates
	assert(alumni.size()>rows.size())
	var seen = {}
	for lineup in c.rosters:
		for p in lineup: seen[p.id]=true
	for id in protected_ids: assert(seen.has(id))
	for item in alumni: assert(seen.has(item.id))
	print("Two classes, protected identities and repeated rollover passed")
	print("Class size ",rows.size(),", senior debuts ",count,", promotion, rotation, identity and reload passed")
	quit()

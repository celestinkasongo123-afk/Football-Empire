extends SceneTree
const Grounds = preload("res://world/grounds.gd")
func _initialize(): call_deferred("run")
func capture(name):
	var path = OS.get_environment("FE_CAPTURE")
	if path=="": return
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(path+"/"+name+".png")==OK)

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	var c = a.career
	var u = c.Universe
	var mapped = 0
	for i in range(36,u.keys.size()):
		var profile = Grounds.profile(u.keys[i],a.selection.name_for(i))
		assert(profile.style in [1,2,3,4,5] and not profile.name.is_empty())
		if not profile.generated: mapped+=1
	assert(mapped==442)
	print("Club profiles ",u.keys.size()-36," mapped names ",mapped)
	a.options.venue = 0
	for venue in ["Lotto Park","Signal Iduna Park","Santiago Bernabéu","Anfield"]:
		var id = u.keys.find(Grounds.NAMES.find_key(venue))
		assert(id>=36)
		a.selection.sides = [id,37]
		a.start_game("quick",true)
		var arena = a.game.get_child(0)
		assert(arena.venue_name==venue and arena.capacity>0)
		if venue=="Santiago Bernabéu": assert(arena.colours[0].get_luminance()>.9)
		await capture(venue.replace(" ","_"))
		if venue=="Signal Iduna Park":
			for i in 4:
				a.tour_button.pressed.emit()
				assert(a.match_angle==(i+1)%4 and a.game.minute==0)
				if i==0: await capture("Yellow_Wall")
			a.hud()
			assert(a.page=="match" and a.game.cursor.visible)
		a.leave()
		await process_frame
	c.begin("player",12,u.lists[12].find("be.rsc-anderlecht"))
	c.set_origin(0,"Right","DR Congo","ST")
	var seen = {}
	for week in range(1,c.rounds()+1):
		for pair in a.Academy.games(c,week):
			assert(not seen.has(str(pair)))
			seen[str(pair)] = true
	assert(seen.size()==c.CLUBS.size()*(c.CLUBS.size()-1))
	while c.week<c.rounds()-2: c.simulate([3,0,1,0])
	for stage in 2:
		var week = c.week
		var f = a.Academy.fixture(c)
		assert(f.cup)
		a.hub()
		await capture("cup"+str(stage))
		a.start_game("player",true,f)
		assert(a.game.knockout and a.game.get_child(0).venue==7)
		assert(a.game.get_child(0).venue_name==(f.opponent if f.away else c.club)+" Academy")
		await capture("academy"+str(stage))
		if stage==0:
			a.result(0,0,0,0)
			assert(a.page=="shootout")
			for i in 6: a.shootout.record(i%2==0)
			a.result(0,0,0,0)
		else:
			a.game.home = 2
			a.result(2,0,1,0)
		a.leave()
		assert(c.resume("player") and c.week==week and not a.Academy.fixture(c).cup)
		assert(a.Academy.record(c).tables[1][c.club_id].played==week-1)
		c.simulate([1,0,0,0])
	assert(a.Academy.record(c).cups[1].champion==c.club)
	a.academy_ui.show(a)
	await capture("honours")
	a.academy_ui.calendar(a)
	await capture("calendar")
	var cup = a.Academy.record(c).cups[1]
	assert(cup.results[0][0][5]==[3,0])
	c.begin("player",0,0,false)
	c.set_origin(0,"Right","DR Congo","ST")
	var old = a.Academy.record(c)
	old.history = [{"season":1,"week":1}]
	assert(a.Academy.games(c,2)==c.fixtures(2))
	assert(old.calendar_from==2)
	c.begin("player",0,0,false)
	c.set_origin(0,"Right","DR Congo","ST")
	while c.week<c.rounds()-2: c.simulate([0,5,0,0])
	assert(not a.Academy.fixture(c).cup)
	c.simulate()
	c.simulate()
	assert(a.Academy.record(c).cups[1].champion!=c.club)
	c.begin("manager",3,0,false)
	while c.fixtures()[0][0]==c.club_id: c.simulate()
	a.start_game("manager",true)
	var host = u.keys[c.kit_id(c.opponent_id())]
	assert(a.game.get_child(0).venue_name==Grounds.NAMES[host])
	print("Away venue, legacy schedule, penalty record, missed qualification and simulated cup passed")
	print("Club grounds, U18 calendar, playable semifinal and final, reload and cup title passed")
	quit()

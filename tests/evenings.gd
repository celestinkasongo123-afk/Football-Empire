extends SceneTree
# The award nights from the hub to the photo wall: programme, front row, only the winner
# on the stage, handing over, speech, pictures, skipping, a prize without an evening.
const Prizes = preload("res://career/prizes.gd")
const Hall = preload("res://world/gala.gd")
const Life = preload("res://career/life.gd")

func _initialize():
	call_deferred("run")

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	var c = a.career
	var league = c.Universe.ids.find("en.1")
	c.begin("player",league,c.Universe.lists[league].find("en.arsenal-fc"),false)
	c.set_origin(2,"Right","England","ST",24,97)
	c.squad()[9].name = "Kit Marlow"
	while c.season==1: c.simulate()
	c.squad()[9].erase("unsigned")
	c.legacy.launch = 99
	# The evening opens by itself, before the summer and the new kits.
	a.hub()
	assert(a.page=="gala" and a.gala_ui.show_id=="league")
	a.set_process(false)
	await _evening(a,"league",["open","act","three","envelope","name","hand","speech","wall","close"])
	assert(a.page=="awards" and not Prizes.night(c,1,"league").open and Prizes.count_of(c,"en_boot")==1)
	var album = c.legacy.album.filter(func(r): return r.kind=="prize")
	assert(album.size()==1 and Prizes.own(c).any(func(w): return w.get("photo","")==album[0].file))
	assert(c.legacy.news.any(func(n): return n.get("kind","")=="prize" and n.get("photo","")==album[0].file),"The picture goes with the story")
	c.legacy.summer_seen = 99
	a.hub()
	assert(a.page!="gala","Once is enough")
	while c.week<2: c.simulate()
	a.hub()
	assert(a.page=="gala" and a.gala_ui.show_id=="uefa")
	# Leaving early opens the envelopes as well.
	a.gala_ui.finish(a)
	assert(a.page=="awards" and not Prizes.night(c,1,"uefa").open)
	while c.week<6: c.simulate()
	a.hub()
	assert(a.gala_ui.show_id=="ballon" and a.page=="gala")
	await _evening(a,"ballon",["open","act","list","three","envelope","name","hand","speech","wall","close"])
	assert(Prizes.count_of(c,"ballon")==1)
	for tab in a.awards_ui.TABS:
		a.awards_ui.show(a,tab)
		assert(a.page=="awards")
		await process_frame
	for i in 5:
		a.awards_ui._step(a,1)
		await process_frame
	for id in ["ballon","pfa","pfa_team","cruyff","club","foe","kanone","olimpia"]:
		a.awards_ui.show(a,"Awards",id)
		assert(a.awards_ui._groups(c)[a.awards_ui.group][1][a.awards_ui.chosen].id==id,id)
		await process_frame
	for i in a.awards_ui._groups(c).size():
		a.awards_ui._turn(a,1)
		await process_frame
	# A prize that comes with the post still gets its picture.
	while c.week<16 and not c.squad()[9].mail.any(func(m): return "\"prize " in m.id): c.simulate()
	var post = c.squad()[9].mail.filter(func(m): return "\"prize " in m.id)
	assert(post.size()>0)
	a.club_ui.open_mail(a,post[0]) if a.club_ui.has_method("open_mail") else a.gala_ui.picture(a,"fwa",1)
	assert(a.page=="gala" and a.gala_ui.solo and a.gala_ui._now().id=="wall",a.page)
	for i in 10: a.gala_ui.tick(a,.05)
	a.gala_ui._snap()
	a.gala_ui.advance()
	assert(a.page=="awards")
	# Nobody has to come: managers stay at home unless they are on a list.
	print("Programme, front row, one winner on the stage, speech, photo wall, skipping, pages and mail passed")
	quit()

func _evening(a, show, expected):
	var g = a.gala_ui
	var c = a.career
	var seen = []
	var guard = 0
	var fans = Life.of(c).fans
	var walked = false
	while a.page=="gala" and guard<6000:
		guard += 1
		var now = g._now()
		if now.id not in seen: seen.append(now.id)
		var up = g.finalists.filter(func(p): return p.position.y>-.2)
		match now.id:
			"act":
				# Small prizes: one person with a trophy, or nobody.
				var shown = g.winners.values().filter(func(p): return p!=null and p.visible)
				assert(shown.size()<=1 and up.is_empty())
				if shown.size()==1: assert(g.cups[now.act].visible and shown[0].position.distance_to(g.SPOT)<.01)
			"three","envelope": assert(up.is_empty() and g.finalists.size()==3,"The last three wait in the front row")
			"name": if up.size()==1: walked = true
			"hand","speech":
				assert(up.size()==1 and up[0]==g.finalists[0],"Only the winner is on the stage")
				assert(g.finalists.slice(1).all(func(p): return p.position.z>4.5))
				if now.id=="hand" and g.clock>6.4:
					var hands = (g.Poses.hand(up[0],0)+g.Poses.hand(up[0],1))*.5
					assert(hands.y>1.75 and g.hall.prize.global_position.distance_to(hands)<.5,"The prize is lifted")
					assert(g.host.position.distance_to(Hall.DESK)<.1,"The host is back at the desk")
		if now.id=="speech":
			assert(a.canvas.get_children().filter(func(n): return n.has_meta("speech") and not n.is_queued_for_deletion()).size()==3)
			g._say(0)
			assert(Life.of(c).fans>=fans)
			continue
		if now.id=="wall":
			for i in g.POSES.size():
				g.was = g.style
				g.style = i
				g.turn = 0.0
				for k in 12: g.tick(a,.05)
				var star = g.winners.wall
				var hands = (g.Poses.hand(star,0)+g.Poses.hand(star,1))*.5
				assert(g.cups.wall.global_position.distance_to(hands)<.95 and star.position.x>50,g.POSES[i][0])
			g._snap()
			g.advance()
			continue
		if now.id=="act" and guard%3==0: g.advance()	# somebody is in a hurry
		else: g.tick(a,.1)
		if guard%30==0: await process_frame
	assert(walked and seen==expected,str(seen))

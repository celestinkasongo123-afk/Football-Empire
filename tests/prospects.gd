extends SceneTree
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
	c.begin("player",12,c.Universe.lists[12].find("be.rsc-anderlecht"))
	c.set_origin(0,"Right","DR Congo","ST")
	c.customize("Junior",1,1,1,1)
	assert(c.offers.is_empty())
	var ui = a.academy_ui
	ui.mentors(a)
	await capture("mentors")
	a.first.pressed.emit()
	var r = a.Academy.record(c)
	assert(r.session.track==0)
	var before = c.squad()[9].finishing-c.squad()[9].rating
	var team = a.Academy.side(c,0)
	c.simulate([2,0,1,0])
	assert(c.resume("player"))
	ui.show(a)
	await capture("pathway")
	c.simulate([2,0,1,0])
	assert(c.squad()[9].finishing-c.squad()[9].rating==before+2)
	r = a.Academy.record(c)
	assert(r.completed==1 and not r.has("session"))
	ui.enrol(a,1)
	c.simulate([2,0,1,0])
	assert(a.Academy.trial_available(c))
	ui.trial(a)
	await capture("trial")
	a.first.pressed.emit()
	assert(a.game.minute==60 and a.game.second_half and not a.game.knockout)
	assert(a.game.lineup[9].id==10 and a.game.lineup[20].id!=10)
	var week = c.week
	var trust = c.trust
	await capture("training_ground")
	a.hud()
	a.game.set_physics_process(false)
	for i in 150: a.game._physics_process(1./60)
	await capture("practice_match")
	a.game.stats[9].completed = 5
	a.game.tackles.clear()	# no foul is being sorted out right now
	a.game.minute = 90
	a.game.delay = 0
	a.game.whistle.at_once()
	a.game._physics_process(1./60)
	assert(a.page=="result")
	a.result(0,0,0,0)
	assert(c.trust==trust+7 and r.trials[1].passed)
	a.leave()
	assert(c.resume("player") and not a.Academy.trial_available(c))
	assert(c.week==week and c.goals==0)
	r = a.Academy.record(c)
	for i in 8: c.simulate([2,0,1,0])
	assert(not r.last_session.passed and r.completed==1)
	assert(c.week==12 and c.offers.size()>0)
	ui.leaders(a)
	await capture("rankings")
	ui.scouts(a)
	await capture("scout")
	ui.show(a)
	await capture("breakthrough")
	var next = c.offers[0].club
	assert(c.accept_offer(0) and c.resume("player") and c.club_id==next)
	assert(c.squad()[9].id==10 and a.Academy.record(c).apps==11)
	var ids = []
	for p in team:
		if p.age==16: ids.append(p.id)
	for i in c.rounds()-11: c.simulate([3,0,2,0])
	assert(c.resume("player") and c.season==2 and c.club_id==next)
	assert(a.Academy.record(c).trials[1].passed)
	var winner = a.Academy.record(c).boots[1]
	assert(winner.id==10 and winner.goals==a.Academy.record(c).goals and winner.goals>=49)
	var second = a.Academy.side(c,0)
	for i in 11:
		if i==9: continue
		assert(second[i].age<18 and second[i].apps==0)
		if team[i].id in ids:
			assert(second[i].id==team[i].id and second[i].rating>team[i].rating)
		else: assert(second[i].id!=team[i].id)
	a.simulate()
	assert(a.page=="academy_sub")
	await capture("round")
	print("Senior trial, duplicate guard, saved evaluation and sim review passed")
	print("Mentor gain, missed target, academy transfer, cohort progression and intake passed")
	quit()

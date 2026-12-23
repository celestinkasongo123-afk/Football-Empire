extends SceneTree
const Cup = preload("res://career/cups.gd")
func _initialize(): call_deferred("run")
func capture(name):
	var path = OS.get_environment("FE_CAPTURE")
	if path=="": return
	for i in 3: await process_frame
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
	assert(not a.Academy.ready(c))
	a.hub()
	await capture("academy")
	a.first.pressed.emit()
	assert(a.page=="preview" and a.cup_fixture.academy)
	var g = a.game
	assert(g.lineup[9].id==10 and g.lineup.size()==22)
	for p in g.lineup: assert(p.age<18)
	a.hud()
	g.set_physics_process(false)
	for i in 180: g._physics_process(1.0/60)
	await capture("club")
	g.home=2
	g.away=1
	g.goals=1
	g.assists=1
	g.finished.emit(2,1,1,1)
	a.result(2,1,1,1)
	assert(c.week==2 and c.goals==0 and c.assists==0)
	await capture("result")
	a.leave()
	assert(c.resume("player"))
	var r = a.Academy.record(c)
	assert(r.apps==1 and r.goals==1 and r.assists==1 and r.merit==4)
	assert(r.tables[1][c.club_id].pts==3)
	for i in 5:
		c.train()
		c.simulate()
	assert(c.resume("player") and a.Academy.ready(c))
	assert(c.youth.size()==1 and c.squad()[9].age==16)
	for row in a.Academy.standings(c,1): assert(row.played==6)
	a.academy_ui.show(a)
	await capture("offer")
	a.academy_ui.show(a,true)
	await capture("table")
	a.academy_ui.show(a)
	a.first.pressed.emit()
	assert(a.page=="academy_sub" and a.Academy.active(c))
	await capture("contract")
	a.first.pressed.emit()
	assert(a.page=="academy" and a.Academy.active(c))
	var before = c.earnings
	var deal = a.Academy.terms(c,3)
	a.academy_ui.contract(a)
	for child in a.canvas.get_children():
		if child is Button and "Sign for three" in child.text:
			child.pressed.emit()
			break
	assert(c.earnings==before+deal.bonus and c.years==3 and c.wage==deal.weekly)
	assert(c.resume("player") and not a.Academy.active(c) and c.match_plan().minutes>0)
	assert(c.squad()[9].id==10 and a.Academy.record(c).apps==6)
	a.hub()
	await capture("promoted")
	c.simulate()
	assert(c.legacy.lifetime[10].apps==1)
	c.begin("player",0,0,false)
	c.set_origin(0,"Right","DR Congo","ST")
	for i in c.rounds(): c.simulate([3,0,1,0])
	assert(a.Academy.record(c).titles==[1] and c.squad()[9].age==17)
	for i in c.rounds(): c.simulate()
	assert(c.squad()[9].age==18 and not a.Academy.active(c))
	print("Academy title and automatic graduation passed")
	print("Academy match, separate table, simulated weeks, U18 call, promotion and first senior appearance passed")
	quit()

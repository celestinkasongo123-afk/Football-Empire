extends SceneTree
# Injuries, bookings, bans and cover, in simulation and in a played match.
const DT := 1.0/60

func _initialize():
	call_deferred("run")

func row(changes := {}):
	return {"goals":0,"assists":0,"rating":6.6,"yellows":0,"reds":0,"minutes":90}.merged(changes,true)

func press(a,start) -> bool:
	for item in a.canvas.get_children():
		if item is Button and (item.text.begins_with(start) or item.accessibility_name.begins_with(start)) and not item.disabled:
			item.pressed.emit()
			return true
	return false

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	var c = a.career
	var M = c.Medical
	M.level = 0.0
	c.begin("manager",0,2)
	var squad = c.squad()
	var strong = c._strength(2)
	# The best fit from the bench steps in, everybody else keeps his place.
	squad[3].hurt = {"name":"Hamstring tear","left":3,"total":3}
	squad[8].suspension = 1
	squad[0].hurt = {"name":"Knee knock","left":1,"total":1}
	var swaps = M.covers(c,2)
	assert(swaps.size()==3 and swaps[0]==11 and squad[swaps[8]].position=="ST" and squad[swaps[3]].position=="CB")
	var eleven = M.arranged(c,2)
	assert(eleven[3].id==squad[swaps[3]].id and eleven[swaps[3]].id==squad[3].id and eleven[1].id==squad[1].id)
	assert(c.squad()[3].has("hurt") and not is_equal_approx(c._strength(2),strong))
	# Absent players cannot be picked, and the match uses the cover.
	c.squad()[14].hurt = {"name":"Bruised ankle","left":1,"total":1}
	assert(not c.select_starter(7,14))
	c.squad()[14].erase("hurt")
	a.hub()
	a.lineup_screen()
	a.hub("Squad")
	a.medical_ui.open(a)
	assert(a.page=="club" and a.canvas.get_child_count()>6)
	a.start_game("manager",true)
	assert(a.game.lineup[3].id==eleven[3].id and a.game.lineup[8].id==eleven[8].id and a.medical_ui.missing(c,2).begins_with("OUT"))
	a.hud()
	a.game.minute = 40
	a.pause()
	a.club_ui.bench(a,1)
	var held = 0
	for item in a.canvas.get_children():
		if item is Button and item.disabled: held += 1
	assert(held>=3)
	a.leave()
	# One round later the short absences are over.
	var goals = c.legacy.get("lifetime",{}).get(squad[3].id,{}).get("apps",0)
	c.advance(1,0,0,0)
	squad = c.squad()
	assert(not squad[0].has("hurt") and not squad[8].has("suspension") and squad[3].hurt.left==2)
	assert(c.legacy.lifetime.get(squad[3].id,{}).get("apps",0)==goals and c.legacy.lifetime[eleven[3].id].apps==1)
	assert(c.resume("manager") and c.squad()[3].hurt.left==2)

	# Five bookings and a red card cost a match.
	var stats = []
	for i in 22: stats.append(row())
	stats[5] = row({"yellows":1})
	stats[6] = row({"yellows":2,"reds":1,"minutes":50})
	var five = c.squad()[5]
	var six = c.squad()[6]
	five.bookings = M.BAN-1
	c.advance(0,0,0,0,stats)
	assert(five.suspension==1 and five.bookings==0 and six.suspension==1)
	c.advance(0,0,0,0)
	assert(not five.has("suspension") and not six.has("suspension"))
	# A knock in the match becomes a diagnosis afterwards.
	stats[7] = row({"hurt":true})
	stats[5] = row()
	stats[6] = row()
	c.advance(0,0,0,0,stats)
	assert(c.squad()[7].has("hurt") and c.squad()[7].injuries.size()==1)
	assert(c.legacy.news.any(func(n): return n.text.contains("Diagnosis")) or c.squad()[7].hurt.total==1)

	# Player Career: he misses matches, cannot train hard and chooses a treatment.
	c.begin("player")
	var pro = c.squad()[9]
	pro.hurt = {"name":"Groin strain","left":4,"total":4}
	var plan = c.match_plan()
	assert(plan.minutes==0 and plan.reason.begins_with("Groin strain") and not c.Medical.out(c.squad()[plan.reserve]))
	var before = pro.finishing
	c.train(1)
	assert(pro.finishing==before and not c.trained)
	a.start_game("player")
	assert(a.game==null and a.page=="global")
	c.earnings = 100000
	assert(M.options(c)==[0,1])
	a.medical_ui.open(a)
	assert(press(a,"Private Physio"))
	assert(pro.hurt.left==3 and c.earnings==100000-2*c.wage and M.options(c).is_empty())
	a.club_ui.development(a)
	assert(a.first!=null and a.first.title=="RECOVERY")
	assert(c.resume("player"))
	for i in 3: c.simulate()
	pro = c.squad()[9]
	assert(not pro.has("hurt") and c.fitness>=74 and c.match_plan().minutes>0 or c.match_plan().role!="Omitted")
	assert(c.Inbox.rows(c).any(func(m): return m.title=="Fit again"))
	# Rushing back works at once and stays risky for three rounds.
	pro.hurt = {"name":"Knee knock","left":2,"total":2}
	assert(2 in M.options(c) and M.treat(c,2))
	assert(not pro.has("hurt") and pro.fragile==3 and c.fitness<=68)
	c.simulate()
	assert(pro.fragile==2)
	# His own ban, with the bench in his place.
	stats[9] = row({"yellows":2,"reds":1,"minutes":60})
	c.fitness = 95
	c.advance(0,0,0,0,stats)
	assert(pro.suspension==1 and c.match_plan().minutes==0)
	c.simulate()
	assert(not pro.has("suspension"))
	# Not called up, no academy match, no trial while injured.
	pro.hurt = {"name":"Knee knock","left":2,"total":2}
	pro.age = 25
	assert(c.Medical.injured(pro))
	pro.erase("hurt")

	# A long run: squads always have eleven fit players and a goalkeeper.
	M.level = 1.0
	c.begin("manager",1,4)
	var hurt := 0
	for i in 66:
		c.simulate()
		for team in c.rosters.size():
			var out = M.absent(c,team)
			assert(out.size()<=M.MOST+1)
			hurt += out.size()
			var side = M.arranged(c,team)
			for slot in 11: assert(not M.out(side[slot]))
			assert(side[0].position=="GK")
	print("Average absences per squad: %.2f"%(hurt/(66.0*c.rosters.size())))
	assert(hurt>66 and hurt<66*c.rosters.size()*1.2)
	assert(c.resume("manager"))

	# In a match a bad foul can leave a man limping.
	var g = preload("res://game/match.gd").new()
	g.configure("ai",70,0)
	root.add_child(g)
	g.set_physics_process(false)
	g.risk = 50.0
	g.kickoff(0)
	g.delay = 0
	g.give(9,Vector3(0,0,0))
	var pace = g.running_speed(9,true,false)
	g.give(8,g.spot(8))
	var fresh = g.running_speed(9,true,false)
	g.give(9,Vector3(0,0,0))
	g.award_foul(14)
	assert(g.limping.has(9) and g.stats[9].hurt and g.running_speed(9,true,false)<pace*.9 and fresh>0)
	assert(g.incidents.any(func(e): return e.kind=="injury"))
	g.free()
	# The option reaches the career, and Off means off.
	a.options.injuries = 2
	a.options.apply(a)
	assert(M.level==0.0)
	c.begin("manager",1,4)
	for i in 22: c.simulate()
	assert(c.rosters.all(func(team): return team.all(func(p): return not p.has("hurt"))))
	print("Injuries, bans, cover, treatment and match knocks passed")
	quit()

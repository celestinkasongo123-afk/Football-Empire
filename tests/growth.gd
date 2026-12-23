extends SceneTree
# How a created player improves: goals count everywhere, the limit can move, the
# option scales it and the result page shows it.
const Dev = preload("res://career/development.gd")

func _initialize():
	call_deferred("run")

func row(goals := 0, assists := 0):
	return {"goals":goals,"assists":assists,"rating":clampf(6.5+goals*.8+assists*.5,3,10),"yellows":0,"reds":0,"minutes":90,
		"tackles":0,"interceptions":0,"completed":10,"passes":12,"shots":goals,"on_target":goals,"chances":0,"dribbles":0}

func sheet(goals, assists := 0) -> Array:
	var out := []
	for i in 22: out.append(row())
	out[9] = row(goals,assists)
	return out

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	var c = a.career
	c.Medical.level = 0.0
	# More goals always teach more, minutes scale the rest, no minutes no lesson.
	for goals in 7: assert(Dev.lesson(90,goals+1,0,7.0)>Dev.lesson(90,goals,0,7.0))
	assert(Dev.lesson(0,3,0,9.0)==0.0 and Dev.lesson(20,0,0,6.5)<Dev.lesson(90,0,0,6.5))
	# An academy hat-trick is felt at once, and ten of them change a career.
	c.begin("player")
	c.set_origin(0,"Right","England","ST")
	assert(is_equal_approx(c.skill,60.0))
	c.simulate([3,1,3,0,sheet(3)])
	assert(c.skill>=60.8 and c.squad()[9].rating==roundi(c.skill))
	for i in 9: c.simulate([3,1,3,0,sheet(3)])
	print("Ten academy hat-tricks: %.1f"%c.skill)
	assert(c.skill>68 and c.skill<74 and c.resume("player") and c.skill>68)
	# A quiet player grows slowly.
	c.begin("player")
	c.set_origin(0,"Right","England","ST")
	for i in 10: c.simulate([1,1,0,0,sheet(0)])
	print("Ten quiet academy matches: %.1f"%c.skill)
	assert(c.skill>60.5 and c.skill<63.5)
	# Cup, international and trial matches count as well.
	c.begin("player")
	var before = c.skill
	c.learn(row(2,1))
	assert(c.skill>before+.5)
	# The option scales all of it.
	var gains = []
	for step in 3:
		a.options.growth = step
		a.options.apply(a)
		c.begin("player")
		before = c.skill
		c.learn(row(1))
		gains.append(c.skill-before)
	print("Normal, fast, slow: ",gains)
	assert(gains[1]>gains[0]*1.4 and gains[2]<gains[0]*.7)
	a.options.growth = 0
	a.options.apply(a)
	# At the limit it moves, slowly, and never past 99.
	c.begin("player")
	var pro = c.squad()[9]
	pro.potential = 80
	c.skill = 80.0
	for i in 12: c.learn(row(3))
	assert(pro.potential>80 and pro.potential<=84 and c.skill<=pro.potential)
	pro.potential = 99
	c.skill = 98.9
	for i in 40: c.learn(row(4))
	assert(pro.potential==99 and c.skill<=99)
	# The result page carries what the match brought.
	c.begin("player")
	a.start_game("player",true)
	a.hud()
	a.game.stats[9].goals = 2
	a.game.goals = 2
	a.result(2,0,2,0)
	assert(a.page=="result" and a.growth>.3)
	a.leave()
	print("Growth from matches, limits, options and the result page passed")
	quit()

extends SceneTree
# Attacks with a head: a quick break or patience, who goes into the box and who stays wide, time
# to look up, firm passes, beaten midfielders who run back, sides in front late on, and opponents
# who learn what you do.
var g
func _initialize(): call_deferred("run")

func fresh(kind := "ai", luck := 3) -> void:
	if g: g.free()
	g = preload("res://game/match.gd").new()
	g.duration_seconds = 100000.0
	g.configure(kind,74,0)
	root.add_child(g)
	g.set_physics_process(false)
	g.open_play()
	g.delay = 0
	g.sets.clear()
	seed(luck)
	g.flair.seed = luck
	g.minute = 30.0
	if kind == "ai": g.controlled = -1

func play(ticks: int) -> void:
	for n in ticks:
		if g.mode == "ai": g.controlled = -1
		g._physics_process(1/60.0)

## Our side with the ball at `at`, the others all in place in front of their box, or not at all.
func scene(who: int, at: Vector3, set_up: bool, kind := "ai") -> void:
	fresh(kind)
	for k in range(12,22): g.players[k].position = Vector3([36,37,37,36,31,30,30,26,14,26][k-12],0,[-16,-5,5,16,0,-8,9,-18,0,18][k-12]) if set_up else Vector3(-20-k%4,0,(k-16)*5)
	for j in range(1,11): if j != who: g.players[j].position = Vector3(at.x-14,0,g.SHAPE[g.slot_for(j)].z*.9)
	for k in 22: g.velocity[k] = Vector3.ZERO
	g.players[who].position = at
	g.facing[who] = Vector3.RIGHT
	g.give(who,at+Vector3(.4,0,0))
	g.last_touch = who
	g.turnover = 0.0
	g.assault.clear()
	g.mind.clear()
	g.assault.look()
	g.assault.look()

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	preload("res://game/controls.gd").install()
	await process_frame
	_tempo()
	_box()
	_wide()
	_looking()
	_firm()
	_back()
	_late()
	_habits()
	_whole()
	print("Attack: break or patience, the box, both wings, company and passes out wide, where attacks go, time to look, firm passes, the way back, late leads, habits and whole attacks passed")
	quit()

func _tempo():
	# Nobody between them and the goal: go. Everybody in place: wait for the others.
	scene(6,Vector3(10,0,0),false)
	assert(g.assault.quick(0) and g.assault.pace(6) == 1.0 and g.assault.ready(0) == 1.0)
	scene(6,Vector3(10,0,0),true)
	assert(not g.assault.quick(0) and g.assault.pace(6) < .7 and g.assault.ready(0) < .3,"%s %.2f %.2f"%[g.assault.quick(0),g.assault.pace(6),g.assault.ready(0)])
	assert(g.assault.early(6,Vector3(24,0,0),.01) and not g.assault.early(6,Vector3(24,0,0),.2) and not g.assault.early(6,Vector3(4,0,9),.01))
	# With them up there it goes on.
	for j in [6,7,8,9,10]: if j != 6: g.players[j].position = Vector3(27,0,(j-8)*9)
	g.assault.look()
	assert(g.assault.ready(0) > .8 and not g.assault.early(6,Vector3(24,0,0),.01))
	# And nobody waits for ever.
	scene(6,Vector3(10,0,0),true)
	for n in 30: g.assault.look()
	assert(g.assault.ready(0) > .9)
	# Right after winning it everybody is quick.
	scene(6,Vector3(10,0,0),true)
	g.turnover = 2.0
	g.assault.look()
	assert(g.assault.quick(0))

func _box():
	# Out wide and deep: near post, far post, the spot and the edge of the box. Through the
	# middle: two, one on each side. Somebody is out on the line, nobody is offside and nobody has two places.
	for row in [[Vector3(38,0,-24),4],[Vector3(24,0,2),2]]:
		var winger: int = g.at_slot(0,8)
		scene(winger,row[0],true)
		var names: Array = g.assault.names.values()
		var box := names.filter(func(n): return not n.begins_with("line"))
		assert(box.size() == row[1] and names.any(func(n): return n.begins_with("line")),str(names))
		for j in g.assault.spots:
			var to: Vector3 = g.assault.spots[j]
			assert(to.x <= g.offside_line(winger)+.1 and j != winger and j%11 != 0)
			assert(g.assault.names[j].begins_with("line") == (absf(to.z) > 20.0))
	# They really get there.
	var there := 0
	scene(g.at_slot(0,8),Vector3(36,0,-24),true)
	var who: int = g.at_slot(0,8)
	for t in 240:
		if g.possession != who: g.give(who,g.spot(who)+Vector3(.4,0,0))
		g.hold = .05
		g.players[who].position = Vector3(36,0,-24)
		g.velocity[who] = Vector3.ZERO
		for k in range(11,22): g.cooldown[k] = 1.0
		play(1)
	for j in range(1,11): there += int(j != who and g.spot(j).x > 34.0 and absf(g.spot(j).z) < 18.0)
	assert(there >= 2 and g.assault.arrived(0) > .5,"%d there, %.2f"%[there,g.assault.arrived(0)])
	# Parked buses send fewer, those who are behind late on send more.
	var many := {}
	for style in ["bus","balanced","gegen","counter"]:
		g.set_style(0,style)
		many[style] = g.assault._many(0,38.0)
	assert(many.bus < many.balanced and many.balanced < many.counter,str(many))

func _wide():
	# On the wing nobody is alone: one goes past, one offers the short way inside.
	for side: float in [-1.0,1.0]:
		var winger: int = g.at_slot(0,8 if side < 0 else 10)
		scene(winger,Vector3(26,0,side*25),true)
		assert(not g.assault.quick(0))
		var where := {}
		for j in g.assault.spots: where[g.assault.names[j]] = g.assault.spots[j]
		assert(where.has("line past") and where.has("line short"),str(where))
		assert(where["line past"].x > 29.0 and where["line past"].z*side > 28.0)
		assert(where["line short"].x < 24.0 and where["line short"].z*side < 16.0 and where["line short"].z*side > 8.0)
	# They all stand in the middle, somebody is alone out wide: that is where it goes.
	for side: float in [-1.0,1.0]:
		var free: int = g.at_slot(0,8 if side < 0 else 10)
		scene(6 if free != 6 else 7,Vector3(18,0,0),true)
		var on: int = g.possession
		for k in range(12,22): g.players[k].position = Vector3([34,35,35,34,27,27,28,24,21,24][k-12],0,[-9,-3,3,9,-4,0,5,-5,0,5][k-12])
		g.players[free].position = Vector3(23,0,side*24)
		var best: Dictionary = g.mind.pass_for(on)
		assert(best.to == free,"%s instead of %d"%[best,free])
	# Whoever waits out there leaves the shadow of the one in between.
	scene(6,Vector3(16,0,0),true)
	for k in range(12,22): g.players[k].position = Vector3(44,0,(k-17)*3)
	var open: float = g.assault._reached(6,g.spot(6),Vector3.RIGHT,22.0,1.0)
	assert(is_equal_approx(open,22.0),str(open))
	g.players[14].position = Vector3(19.3,0,13.5)
	assert(not is_equal_approx(g.assault._reached(6,g.spot(6),Vector3.RIGHT,22.0,1.0),22.0))
	# Left and right are as those who attack see them.
	var Matchday = preload("res://ui/matchday.gd").new()
	fresh()
	assert(Matchday.directions(g,0) == [0,0,0,0.0])
	for row in [[6,Vector3(30,0,-25),0,0],[6,Vector3(30,0,0),0,1],[6,Vector3(30,0,25),0,2],[17,Vector3(-30,0,-25),1,2],[17,Vector3(-30,0,25),1,0]]:
		fresh()
		g.players[row[0]].position = row[1]
		g.give(row[0],row[1]+g.forward(row[0])*.4)
		play(6)
		assert(g.lanes[row[2]][row[3]] > .05 and g.lanes[1-row[2]].max() == 0.0,"%s %s"%[row,g.lanes])
	g.lanes = [[1.0,1.0,1.0],[0.0,2.0,6.0]]
	for side in 2:
		var part: Array = Matchday.directions(g,side)
		assert(part[0]+part[1]+part[2] == 100)
	assert(Matchday.figures(g)[-1].slice(1) == [66,75,"%"] and Matchday.figures(g).size() == 14)

func _looking():
	# About a second to look up, less in a break, for good passers and for sides that live on it.
	scene(6,Vector3(0,0,0),true)
	for k in range(12,22): g.players[k].position.x = 30.0
	var mean := func(quick,style):
		g.set_style(0,style)
		g.assault.open[0] = quick
		var sum := 0.0
		for n in 300: sum += g.mind._glance(6)
		return sum/300
	var calm: float = mean.call(false,"balanced")
	assert(calm > .45 and calm < 1.0 and mean.call(true,"balanced") < calm*.8 and mean.call(false,"tiki") < calm*.85,str(calm))
	g.attributes[6].passing = 92.0
	g.attributes[6].control = 92.0
	assert(mean.call(false,"balanced") < calm*.95)

func _firm():
	# A ball that is hit firmly gets past somebody who would have reached the slow one.
	scene(6,Vector3(0,0,0),true)
	for k in range(12,22): g.players[k].position = Vector3(40,0,(k-16)*3)
	g.players[13].position = Vector3(12,0,4.2)
	var to := Vector3(24,0,0)
	assert(g.mind.spare(6,to,false,g.mind.FIRM) > g.mind.spare(6,to,false)+.3)
	# Two who can reach it are worse than one.
	g.players[14].position = Vector3(12,0,-4.2)
	g.mind.spare(6,to,false)
	assert(g.mind.more > .2)
	# And nobody plays it into a crowd without a price.
	assert(g.mind.crowd(6,Vector3(12,0,0)) > 1.2 and g.mind.crowd(6,Vector3(-20,0,0)) == 0.0)

func _back():
	# Midfielders who have been played past run to the place in front of their box.
	scene(6,Vector3(26,0,0),false)
	for k in range(12,16): g.players[k].position = Vector3(38,0,(k-13.5)*7)
	g.block.lines[1] = -38.0
	for k in range(16,19): g.players[k].position = Vector3(12,0,(k-17)*6)
	for k in range(16,19):
		var home: Vector3 = g.destination(k)
		if k in [g.chase[1],g.pressure[1]] or not g.slot_for(k) in [5,6,7]: continue
		assert(home.x > 29.0 and absf(home.z) < 13.0,"%d %s"%[g.slot_for(k),home])

func _late():
	# In front near the end nobody runs into a counter-attack. Behind they throw men forward.
	scene(17,Vector3(-10,0,0),false)
	for k in range(1,11): g.players[k].position = Vector3(-30-k%3,0,(k-5)*6) if k < 6 else Vector3(10,0,(k-8)*8)
	for k in range(12,22): if k != 17: g.players[k].position = Vector3(-12,0,(k-16)*6)
	g.give(17,Vector3(-10.4,0,0))
	g.last_touch = 17
	g.minute = 82.0
	g.turnover = 1.0
	g.assault.look()
	assert(g.assault.quick(1))
	g.home = 0
	g.away = 1
	assert(g.mentality(1) < 0)
	var many: int = g.assault._many(1,38.0)
	g.assault.look()
	assert(not g.assault.quick(1))
	g.home = 1
	g.away = 0
	assert(g.assault._many(1,38.0) != many)

func _habits():
	fresh("player")
	g.hardness = 2
	g.controlled = g.STAR
	var h = g.habits
	assert(h.awake() and not h.doubles())
	var me: int = g.STAR
	var attack := func(z):
		g.give(20,Vector3(-30,0,0))
		h.tick(1/60.0)
		g.players[me].position = Vector3(20,0,z)
		g.give(me,Vector3(20.4,0,z))
		for n in 40: h.tick(1/60.0)
	# Once or twice says nothing, five times on one side do.
	attack.call(24.0)
	assert(h.sure < .1 and h.lean(g.at_slot(1,6)) == 0.0)
	for n in 5: attack.call(24.0)
	assert(h.lane == 1 and h.sure > .6 and h.doubles() and h.lean(g.at_slot(1,6)) > 1.5 and h.lean(g.at_slot(0,6)) == 0.0 and h.told,"%.2f %s"%[h.sure,h.seen])
	# The second man comes.
	for k in range(12,22): g.players[k].position = Vector3(30,0,24-(k-12)*4)
	g.set_style(1,"balanced")
	play(1)
	assert(g.pressure[1] > 10,str(g.pressure))
	# On the other side nobody waits for you, and after a few times there they have lost the trail.
	attack.call(-24.0)
	assert(not h.doubles())
	for n in 4: attack.call([-24.0,0.0][n%2])
	assert(h.sure < .5,"%.2f %s"%[h.sure,h.seen])
	# Not on the easy levels, and not for a match without you.
	g.hardness = 1
	assert(not h.awake())
	g.hardness = 2
	fresh("ai")
	assert(not g.habits.awake())

## Whole attacks of a side against one that stands well: they pass, and they are not over at once.
func _whole():
	var passes := 0
	var seconds := 0.0
	for turn in 6:
		scene(6,Vector3(4,0,(turn-3)*4),true)
		seed(40+turn)
		g.flair.seed = 40+turn
		var count := [0]
		g.moment.connect(func(kind,_j): if kind in ["pass","through","cross"] and g.last_touch < 11: count[0] += 1)
		for t in 60*14:
			play(1)
			seconds += 1/60.0
			if g.last_touch >= 11 or g.shots[0] > 0 or g.breaks.waiting(): break
		passes += count[0]
	print("%d passes in six attacks, %.1f seconds each"%[passes,seconds/6])
	assert(passes >= 9 and seconds/6 > 3.0)

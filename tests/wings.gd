extends SceneTree
# The wing: which ball goes into the box, when somebody goes on instead, outside or inside,
# full-backs who wait for help, crosses that are fought for, and the page where it is decided.
const Plan := preload("res://career/wing_play.gd")
const Styles := preload("res://game/styles.gd")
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

## The right winger with the ball at `at`, team mates and opponents where they are put.
func scene(at: Vector3, mates: Dictionary, others: Dictionary, luck := 3) -> void:
	fresh("ai",luck)
	for j in range(1,11): g.players[j].position = Vector3(-20,0,(j-5)*4)
	for k in range(12,22): g.players[k].position = Vector3(-30,0,(k-16)*5)
	g.players[11].position = Vector3(50.5,0,1.5)
	for j in mates: g.players[j].position = mates[j]
	for k in others: g.players[k].position = others[k]
	for k in 22: g.velocity[k] = Vector3.ZERO
	g.players[10].position = at
	g.facing[10] = Vector3.RIGHT
	g.give(10,at+Vector3(.4,0,0))
	g.controlled = -1
	g.last_touch = 10
	g.turnover = 0.0
	g.assault.clear()
	g.mind.clear()
	g.wings.clear()
	g.exempt = true	# nobody is offside here

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	preload("res://game/controls.gd").install()
	await process_frame
	_ball()
	_on()
	_duel()
	_alone()
	_air()
	_plan()
	await _page()
	print("Wings: the best ball into the box, going on with grass ahead, the strong foot, full-backs who wait, crosses that are fought for, wishes and their page passed")
	quit()

func _ball():
	var at := Vector3(47,0,17)
	# Somebody free behind the line of the defenders gets it back along the grass.
	var wall := {12:Vector3(48.5,0,6),13:Vector3(48,0,2),14:Vector3(47.5,0,-3),15:Vector3(48,0,-7)}
	scene(at,{7:Vector3(37.5,0,3)},wall)
	var ball: Dictionary = g.wings.delivery(10)
	assert(ball.to == 7 and ball.kind == "back" and ball.sure > .5,str(ball))
	# With legs in between and a tall one at the far post it goes through the air.
	var legs := {12:Vector3(45,0,12.5),13:Vector3(43.5,0,12),14:Vector3(41.5,0,11.5),15:Vector3(46,0,10)}
	scene(at,{9:Vector3(44,0,-5)},legs)
	ball = g.wings.delivery(10)
	assert(ball.to == 9 and ball.kind == "high",str(ball))
	# From further out it is an early one.
	scene(Vector3(28,0,24),{9:Vector3(40,0,-3)},{})
	assert(g.wings.delivery(10).kind in ["early","low"])
	# A leg right in front of it, and it is worth less.
	var free: float = g.wings.shut(10,Vector3(41,0,-3))
	g.players[15].position = g.spot(10)+(Vector3(41,0,-3)-g.spot(10)).normalized()*1.4
	assert(free == 0.0 and g.wings.shut(10,Vector3(41,0,-3)) > .9)
	# Nobody there, nothing to hit it at. Nor from the middle or from our own half.
	scene(at,{},{})
	assert(g.wings.delivery(10).to == -1)
	scene(Vector3(30,0,2),{9:Vector3(42,0,-3)},{})
	assert(g.wings.delivery(10).to == -1)
	scene(Vector3(-10,0,26),{9:Vector3(42,0,-3)},{})
	assert(g.wings.delivery(10).to == -1)
	# What the side likes counts.
	scene(at,{9:Vector3(44,0,-5),7:Vector3(37.5,0,3)},wall)
	var plain: float = g.wings._liking(Plan.blend(Styles.ALL.balanced,{"delivery":"mixed"}),"back")
	assert(g.wings._liking(Plan.blend(Styles.ALL.balanced,{"delivery":"low"}),"back") > plain and g.wings._liking(Plan.blend(Styles.ALL.balanced,{"delivery":"high"}),"back") < plain)
	# It is played, as a cross with the swing of one, and counted.
	scene(at,{9:Vector3(44,0,-5)},legs)
	g.wings.deliver(10,g.wings.delivery(10))
	play(30)
	assert(g.stats[10].crosses == 1 and g.shipped.cross and g.lofted and g.wings.count(0,"high") == 1)
	# Nobody hits it into the arms of the goalkeeper any more, however fast the runner is.
	for speed: float in [0.0,4.0,8.0]:
		scene(Vector3(40,0,25),{9:Vector3(38,0,-4)},{})
		g.velocity[9] = Vector3(speed,0,0)
		g.pass_to(10,9,true,false,false,true)
		assert(g.lead_target.x <= 46.01 and absf(g.lead_target.z) <= 10.01,"%s"%g.lead_target)

func _on():
	# Down the line with nobody near: on with it, at speed. With somebody there it goes in.
	scene(Vector3(36,0,24),{9:Vector3(43,0,-4),7:Vector3(36,0,-2)},{14:Vector3(44,0,-2),15:Vector3(29,0,21)})
	g.wings.duel = {"by":10,"way":"outside","until":9.0}
	var ball: Dictionary = g.wings.delivery(10)
	assert(ball.to >= 0 and g.wings.road(10) > 8.0 and g.wings.goes_on(10,ball))
	g.assault.open[0] = false
	g.assault.up[0] = 1.0
	assert(g.assault.pace(10) > .95)
	g.players[15].position = Vector3(37.8,0,23.6)
	assert(g.wings.road(10) < 4.5 and not g.wings.goes_on(10,ball))
	# Whoever gets there finds a shot for somebody more often than not.
	var reached := 0
	var shots := 0
	for luck in 12:
		scene(Vector3(30,0,24),{9:Vector3(36,0,-3),7:Vector3(28,0,2),8:Vector3(33,0,-12)},{12:Vector3(37,0,-8),13:Vector3(38,0,-2),14:Vector3(38,0,4),15:Vector3(26,0,20)},luck)
		g.exempt = false
		var deep := 0.0
		for n in 360:
			play(1)
			if g.possession == 10: deep = maxf(deep,g.spot(10).x)
			if g.shots[0] > 0: break
			if g.possession > 10: break
		reached += int(deep > 38.0)
		shots += int(g.shots[0] > 0)
	assert(reached >= 7 and shots >= 4,"%d reached, %d shots"%[reached,shots])

func _duel():
	scene(Vector3(25,0,25),{},{})
	g.attributes[10].left = false
	assert(g.wings.natural(10) == 1.0)
	g.attributes[10].left = true
	assert(g.wings.natural(10) == -1.0)
	g.players[10].position.z = -25.0
	assert(g.wings.natural(10) == 1.0)
	# The strong foot decides most of it, what the side wants the rest.
	var count := func(left: bool, wish: String) -> int:
		scene(Vector3(25,0,25),{},{15:Vector3(29,0,24)})
		g.attributes[10].left = left
		g.plans[0] = Plan.blend(Styles.ALL.balanced,{"wingers":wish})
		var out := 0
		for n in 200:
			g.wings.duel = {}
			out += int(g.wings.way(10) == "outside")
		return out
	var own: int = count.call(false,"style")
	var other: int = count.call(true,"style")
	assert(own > other+50 and own > 110 and other < 90,"%d %d"%[own,other])
	assert(count.call(true,"line") > other+30 and count.call(false,"inside") < own-30)
	# Outside leads to the line, inside towards the box.
	g.wings.duel = {"by":10,"way":"outside","until":9.0}
	assert(absf(g.wings.aim(10).z) > 24.0)
	g.wings.duel.way = "inside"
	assert(absf(g.wings.aim(10).z) < 10.0)
	# Somebody comes round the back of a winger who goes inside, and can have it in their run.
	scene(Vector3(27,0,26),{4:Vector3(25,0,29),7:Vector3(24,0,12),6:Vector3(20,0,-4),9:Vector3(38,0,-3)},{12:Vector3(42,0,-10),13:Vector3(42,0,-3),14:Vector3(42,0,4),15:Vector3(31,0,22),16:Vector3(34,0,0),17:Vector3(33,0,-9),18:Vector3(33,0,8)})
	for k in range(19,22): g.players[k].position = Vector3(30,0,(k-20)*9)
	g.wings.duel = {"by":10,"way":"inside","until":9.0}
	g.assault.look()
	g.assault.look()
	assert(not g.assault.quick(0) and g.assault.past_outside and g.assault.names.values().has("line past"),str(g.assault.names))
	var past: int = g.assault.names.find_key("line past")
	assert(absf(g.assault.spots[past].z) > 29.0)
	g.players[past].position = Vector3(28,0,31)
	g.velocity[past] = Vector3(6,0,0)
	var give: Dictionary = g.mind.pass_for(10)
	assert(give.to == past and give.lead,str(give))
	# With you on the ball they go by where you run, whatever that is.
	g.controlled = 10
	for row in [[Vector3(4,0,-4),"inside"],[Vector3(6,0,0),"outside"],[Vector3.ZERO,"inside"]]:
		g.velocity[10] = row[0]
		g.wings.duel = {}
		assert(g.wings.way(10) == row[1])
	g.controlled = -1
	g.wings.duel = {"by":10,"way":"inside","until":9.0}
	# Told to stay, the full-backs do not go.
	g.plans[0] = Plan.blend(Styles.ALL.balanced,{"backs":"stay"})
	g.assault.look()
	for j in g.assault.names: assert(not (g.slot_for(j) in [1,4] and g.assault.names[j].begins_with("line")) or g.assault.names[j] == "line short",str(g.assault.names))

func _alone():
	# The full-back stays on their feet between the winger and the goal, for a while.
	scene(Vector3(27,0,26),{},{15:Vector3(30.5,0,25),14:Vector3(40,0,5),17:Vector3(33,0,10)})
	g.chase[1] = 15
	assert(g.wings.jockeys(15))
	var spot: Vector3 = g.wings.hold_up(15)
	assert(spot.distance_to(g.spot(10)) > 1.2 and spot.distance_to(Vector3(52.5,0,0)) < g.spot(10).distance_to(Vector3(52.5,0,0)))
	assert(not g.wings.helps(1))
	g.wings.stood[1] = 3.0
	assert(g.wings.helps(1) and not g.wings.jockeys(15))	# then help is there, and they go in
	g.wings.stood[1] = 0.0
	g.players[15].position = Vector3(25,0,25)
	assert(not g.wings.jockeys(15))	# already past
	g.players[10].position.z = 3.0
	assert(not g.wings.out_there(10) and not g.wings.jockeys(15))

func _air():
	# A cross that does not climb high is fought for as well: the marker goes to where it
	# comes down instead of back to their place.
	var fought := 0
	for luck in 10:
		scene(Vector3(40,0,16),{9:Vector3(42,0,0)},{13:Vector3(43.5,0,2.5),14:Vector3(44,0,-4)},luck)
		g.pass_to(10,9,true,false,false,true)
		for n in 90:
			play(1)
			if g.possession >= 0: break
			if g.air.contested:
				fought += 1
				break
	assert(fought >= 8,"%d of 10 crosses were fought for"%fought)

func _plan():
	# Every style says what it does, and wishes never change the style itself.
	for key in Styles.ORDER:
		var plan: Dictionary = Styles.ALL[key]
		assert(absf(plan.wingers) <= 1.0 and plan.delivery in ["mixed","early","high","low"],key)
		var before := var_to_str(plan)
		for row in Plan.ROWS:
			for choice in Plan.CHOICES[row]:
				var mixed: Dictionary = Plan.blend(plan,{row:choice[0]})
				for field in plan: assert(mixed.has(field))
				assert(choice[0] == "style" or Plan.WORDS.has("%s %s"%[row,choice[0]]),"%s %s"%[row,choice[0]])
		assert(var_to_str(plan) == before)
	fresh()
	g.set_style(0,"tiki",{"wingers":"line","delivery":"high","backs":"stay","focus":"right"})
	assert(g.plans[0].wingers == 1.0 and g.plans[0].delivery == "high" and not g.plans[0].overlap and g.plans[0].side == 1)
	# Another style in the middle of the match keeps them.
	g.set_style(0,"wing")
	assert(g.plans[0].side == 1 and g.plans[0].wingers == 1.0 and g.plans[1] == Styles.ALL.balanced)
	# The side that comes first gets more of the ball.
	scene(Vector3(10,0,0),{1:Vector3(14,0,-24),4:Vector3(14,0,24)},{})
	var right: float = g.mind._taste(10,4,Plan.blend(Styles.ALL.balanced,{"focus":"right"}),24.0,4.0,false)
	var left: float = g.mind._taste(10,1,Plan.blend(Styles.ALL.balanced,{"focus":"right"}),24.0,4.0,false)
	assert(right > left+.4,"%.2f %.2f"%[right,left])
	# A shot after a ball from out wide counts for the report, one from the middle does not.
	g.previous = 10
	g.shipped = {"by":10,"at":Vector3(40,0,22),"cross":true,"thrown":false}
	g.wings.chance(9)
	g.shipped.at = Vector3(30,0,3)
	g.wings.chance(9)
	assert(g.wings.count(0,"chance") == 1)

func _page():
	g.free()
	g = null
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	var c = a.career
	c.use_new_slot("manager")
	c.begin("manager",a.selection.U.ids.find("en.1"),8)
	c.Legacy.ready(c).launch = 99
	assert(Plan.of(c) == {"wingers":"style","delivery":"style","backs":"style","focus":"even"})
	a.tactics()
	a.wings_ui.open(a)
	assert(a.page == "wings" and a.first.has_focus())
	for key in Plan.ROWS:
		var seen := {}
		for n in Plan.CHOICES[key].size():
			a.wings_ui.step(a,key,1)
			seen[Plan.of(c)[key]] = true
			assert(a.first.text.begins_with(Plan.NAMES[key]),a.first.text)
		assert(seen.size() == Plan.CHOICES[key].size() and Plan.of(c)[key] == Plan.first(key))
		a.wings_ui.step(a,key,-1)
		assert(Plan.of(c)[key] == Plan.CHOICES[key][-1][0])
	# It is in the save, and in the next match.
	var wanted: Dictionary = Plan.of(c)
	assert(c.resume("manager") and Plan.of(c) == wanted)
	c.legacy.wings.focus = "nonsense"
	assert(Plan.of(c).focus == "even")
	c.legacy.wings.focus = wanted.focus
	a.start_game("manager")
	assert(a.game.wishes[0] == wanted and a.game.wishes[1].is_empty() and a.game.plans[0].delivery == wanted.delivery)
	assert(a.matchday.figures(a.game).size() == 14)
	a.game.queue_free()
	a.game = null
	# A player asks for two things and leaves the rest to the coach.
	c.use_new_slot("player")
	c.begin("player",a.selection.U.ids.find("en.1"),1)
	c.set_origin(2,"Right","England","ST",20,78)
	c.Legacy.ready(c).launch = 99
	Plan.step(c,"focus",1)
	Plan.step(c,"backs",1)
	assert(Plan.of(c) == {"wingers":"style","delivery":"style","backs":"go","focus":"even"})
	a.wings_ui.open(a)
	assert(a.page == "wings" and a.first.has_focus())
	a.free()

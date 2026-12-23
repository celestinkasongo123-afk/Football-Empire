extends SceneTree
# How often shots go in: by distance, match length, the Goals setting and from the spot.
const DT := 1.0/60
var g

func _initialize():
	call_deferred("run")

## Shots at the goalkeeper from `range_m`, in percent.
func rate(range_m: float, human: bool, n := 160, penalty := false) -> int:
	var goals := 0
	for k in n:
		g.kickoff(0)
		g.beyond = -1.0
		g.missed = false
		g.restart = -1
		g.message = ""
		var angle := 0.0 if penalty else randf_range(-.6,.6)
		var at := Vector3(52.5-range_m*cos(angle),0,range_m*sin(angle))
		for i in 22:
			g.players[i].event = ""
			g.energy[i] = .9
			if i not in [9,11]: g.players[i].position = Vector3(-40+i,0,-20+i*1.8)
		g.players[9].position = at
		g.facing[9] = (Vector3(52.5,0,0)-at).normalized()
		g.velocity[9] = g.facing[9]*4
		g.give(9,at+g.facing[9]*.5)
		g.controlled = 9 if human else 8
		g.penalty_kick = false
		g.players[11].position = g.keeper_position(11) if not penalty else Vector3(52.2,0,0)
		g.penalty_kick = penalty
		if human: g.aim = Vector3(.3,0,(-1.0 if g.spot(11).z > 0 else 1.0)*randf_range(.6,1.0))
		var before: int = g.home
		g.shoot(9)
		g.aim = Vector3.ZERO
		for f in 100:
			g.move_player(11,DT)
			if g.shot_age >= 0: g.shot_age += DT
			g.move_ball(DT)
			if g.home > before:
				goals += 1
				break
			if g.possession >= 0 or g.beyond > 0 or g.delay > 0: break
	return roundi(goals*100.0/n)

func run():
	preload("res://game/controls.gd").install()
	seed(21)
	var Match := preload("res://game/match.gd")
	g = Match.new()
	g.configure("player",74,0)
	root.add_child(g)
	g.set_physics_process(false)
	for i in 22:
		for key in ["pace","passing","finishing","defending","control","stamina"]: g.attributes[i][key] = 74.0
	g.duration_seconds = 180.0
	# A goalkeeper needs time to get anywhere, and better ones get further.
	assert(g.save_reach(11,0.0) < .7 and g.save_reach(11,.25) > g.save_reach(11,.1) and g.save_reach(11,.6) > .9)
	g.attributes[11].defending = 90.0
	assert(g.save_reach(11,.6) > 1.05)
	g.attributes[11].defending = 74.0
	var table := []
	for human in [true,false]:
		var row := []
		for metres in [8.0,14.0,24.0]: row.append(rate(metres,human))
		table.append(row)
		# Close chances are the good ones, long shots the exception.
		assert(row[0] > row[2]+8 and row[0] >= 22 and row[2] <= 36)
	assert(table[0][1] < 72 and table[1][1] < 40)
	print("Goals per hundred shots from 8, 14 and 24 m. You: ",table[0],"  computer: ",table[1])
	var spot := rate(11.0,true,200,true)
	print("Penalties scored: ",spot," %")
	assert(spot >= 55 and spot <= 95)
	# Longer matches are stricter, and so is the setting for fewer goals.
	var usual := rate(15.0,true,260)
	g.duration_seconds = 720.0
	var late := rate(15.0,true,260)
	g.duration_seconds = 180.0
	Match.strictness = -.55
	var more := rate(15.0,true,260)
	Match.strictness = .55
	var fewer := rate(15.0,true,260)
	Match.strictness = 0.0
	print("From 15 m: normal ",usual,", 12 minutes ",late,", more goals ",more,", fewer goals ",fewer)
	assert(late < usual-6 and more > usual+3 and fewer < usual-4)
	print("Scoring by distance, length and setting passed")
	quit()

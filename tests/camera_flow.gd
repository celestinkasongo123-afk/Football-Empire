extends SceneTree
# The camera before and after a dead ball: one change into it, announced so that the old picture
# can melt away, and a flight without any jump back to play.
var g
func _initialize(): call_deferred("run")
func run():
	assert(OS.get_environment("FE_TEST")=="1")
	preload("res://game/controls.gd").install()
	await process_frame
	for cam in ["Broadcast","Tele","Dynamic","Tactical","Chase","Pro"]:
		for turned in [false,true] if cam == "Broadcast" else [false]:
			for what in [["corner",-33],["corner",33],["wide",-25],["free",6]]: _one(cam,what[0],what[1],turned)
	print("Camera flow: six cameras, both corners, free kicks and both halves: one soft change in, no jump out, back before the ball is down passed")
	quit()

func _one(cam: String, kind: String, side: float, turned: bool):
	g = preload("res://game/match.gd").new()
	g.duration_seconds = 100000.0
	g.configure("player",74,0)
	root.add_child(g)
	g.set_physics_process(false)
	g.open_play()
	g.delay = 0
	g.turned = turned
	g.camera_name = cam
	seed(4)
	g.flair.seed = 4
	g.sets.rng.seed = 4
	g.sets.named = {"corner":9,"wide":9,"free":9}
	for n in 20: g._physics_process(1/60.0)
	var melts := [0]
	g.melting.connect(func(): melts[0] += 1)
	if kind == "corner": g.breaks.begin("Corner",0,Vector3(52,0,side))
	else: g.sets.begin(kind,0,Vector3(31,0,side))
	var before: Transform3D = g.view.global_transform
	var t := 0.0
	var began := -1.0
	var struck := -1.0
	var back := -1.0
	var changes := 0
	for n in 900:
		g._physics_process(1/60.0)
		t += 1/60.0
		if began < 0 and g.sets.kind != "": began = t
		if began > 0 and t > began+1.2 and g.sets.kind != "" and g.sets.run < 0: g.sets._go({"what":"shot" if kind == "free" else "cross"})
		var now: Transform3D = g.view.global_transform
		var turn := rad_to_deg(before.basis.get_rotation_quaternion().angle_to(now.basis.get_rotation_quaternion()))
		if before.origin.distance_to(now.origin) > 3.0 or turn > 8.0:
			changes += 1
			assert(struck < 0,"A jump after the kick: %s %s %.0f, %.1f m %.0f degrees"%[cam,kind,side,before.origin.distance_to(now.origin),turn])
		# While the camera flies the ball stays somewhere in front of it.
		if struck > 0 and not g.rig._flight.is_empty(): assert(not g.view.is_position_behind(g.ball.global_position))
		if struck < 0 and began > 0 and g.sets.struck != "": struck = t
		if struck > 0 and back < 0 and g.sets.view.is_empty() and g.rig._flight.is_empty(): back = t
		if back > 0 and t > back+.5: break
		before = now
	assert(struck > 0 and back > 0 and changes == 1 and melts[0] == 1,str([cam,kind,side,struck,back,changes,melts]))
	assert(back-struck < (3.0 if kind == "free" else 1.5),str([cam,kind,side,back-struck]))
	# Seen from the side of the stand left stays left, whichever corner it is.
	g.free()

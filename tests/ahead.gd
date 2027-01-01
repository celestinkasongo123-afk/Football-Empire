extends SceneTree
# The rest of a match without you, at any point, and the lift that good form gives.
const Sharp := preload("res://career/sharpness.gd")
var a
func _initialize(): call_deferred("run")

func wait(frames: int) -> void: for n in frames: await process_frame

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	_lift()
	a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	seed(4)
	for row in [["player","ST",0.0,7.9],["player","GK",20.0,6.5],["manager","",55.0,6.5],["quick","",60.0,6.5]]: await _match(row)
	await _back()
	print("Ahead: lift by form and fitness, whole and half matches that run by themselves for a striker, a keeper, a manager and an exhibition, the way back and the result passed")
	quit()

func _lift():
	assert(Sharp.of(6.9,100)==0 and Sharp.of(7.0,100)==1 and Sharp.of(8.0,100)==3 and Sharp.of(9.0,90)==5 and Sharp.of(10.0,100)==5)
	assert(Sharp.of(8.0,80)==1 and Sharp.of(9.0,80)==2 and Sharp.of(9.0,74)==0)
	var p := {"rating":98,"pace":70,"finishing":61.5,"name":"X"}
	var up := Sharp.lifted(p,3)
	assert(up.rating==99 and up.pace==73 and up.finishing==64.5 and p.rating==98)

func career(mode: String, position: String, form: float) -> void:
	var c = a.career
	c.use_new_slot(mode)
	c.begin(mode,a.selection.U.ids.find("en.1"),1)
	c.Legacy.ready(c).launch = 99
	if mode=="player":
		c.set_origin(2,"Right","England",position,20,78)
		c.form = form
		c.fitness = 95
		c.trust = 90

func _match(row: Array) -> void:
	var c = a.career
	if row[0]!="quick": career(row[0],row[1],row[3])
	var week: int = c.week
	var own: int = c.squad()[9].rating if row[0]!="quick" else 0
	a.start_game(row[0])
	if a.page!="match": a.hud()
	var g = a.game
	g.set_physics_process(false)
	g.duration_seconds = 600.0
	if row[0]=="player":
		var lift: int = Sharp.boost(c)
		assert(lift==(2 if row[3]>7 else 0) and g.lineup[g.STAR].rating==own+lift and c.squad()[9].rating==own,"%d %d"%[lift,own])
		assert(g.STAR==(0 if row[1]=="GK" else 9))
	for n in 400: g._physics_process(1/60.0)
	if row[2]>45: g.second_half = true
	g.minute = maxf(g.minute,row[2])
	a.pause()
	var found := false
	for b in a.canvas.get_children(): if b is Button and b.text=="Simulate the rest": found = true
	assert(found)
	a.ahead_ui.open(a)
	assert(a.page=="ahead" and g.ahead.on and g.mode=="ai" and a.get_viewport().disable_3d)
	var before: float = g.minute
	var began := Time.get_ticks_msec()
	var n := 0
	while a.page=="ahead" and n<20000:
		n += 1
		a.ahead_ui.rest = 0.0
		a.ahead_ui.tick(a,.03)
		if n%50==0: await process_frame
	assert(g.over and not g.ahead.on and g.mode==row[0] and g.duration_seconds==600.0 and not a.get_viewport().disable_3d)
	assert(g.minute>=90.0 and before<65.0,"%.1f"%g.minute)
	assert(not a.page in ["ahead","match"],a.page)
	if row[0]!="quick": assert(c.week==week+1)
	assert(g.incidents.filter(func(e): return e.kind in ["goal","own_goal"]).size()==g.home+g.away)
	if row[0]=="player": assert((g.STAR==0 or g.stats[g.STAR].passes>0) and g.stats[g.STAR].minutes>=90 and not g.stats[g.STAR].has("replaced"),"passes %d saves %d minutes %d reds %d %s"%[g.stats[g.STAR].passes,g.stats[g.STAR].saves,g.stats[g.STAR].minutes,g.stats[g.STAR].reds,g.stats[g.STAR].get("replaced","")])
	print("  %s %s from %d: %d-%d, %d+%d shots, %.1f s"%[row[0],row[1],before,g.home,g.away,g.shots[0],g.shots[1],(Time.get_ticks_msec()-began)/1000.0])
	a.leave()
	await wait(3)

func _back() -> void:
	# In and out at many moments, set pieces and cheers among them, and you play again.
	career("player","ST",6.5)
	a.start_game("player")
	if a.page!="match": a.hud()
	var g = a.game
	g.set_physics_process(false)
	var kinds := {}
	for n in 14:
		if g.over or g.minute>85: break
		a.ahead_ui.open(a)
		for k in 60+n*20: if not g.over: g.ahead.step()
		# Every other time back in the middle of a set piece or a stoppage.
		for k in 1200: if n%2 and not g.over and g.sets.kind=="" and not g.breaks.waiting(): g.ahead.step()
		if g.over: break
		kinds[g.sets.kind if g.sets.kind!="" else "break" if g.breaks.waiting() else "play"] = true
		a.ahead_ui.leave(a)
		assert(a.page=="match" and g.mode=="player" and (g.controlled==g.STAR or g.stats[g.STAR].reds) and not g.audio.muted and not g.players[3].asleep)
		for k in 30+n*5: if not g.over: g._physics_process(1/60.0)
	assert(kinds.size()>=2,str(kinds))
	# The farewell has its own script.
	a.cup_fixture = {"farewell":true}
	assert(not a.ahead_ui.allowed(a))
	a.cup_fixture = {}
	a.free()

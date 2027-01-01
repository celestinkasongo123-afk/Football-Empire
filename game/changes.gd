extends RefCounted
## Players who go off and players who come on. The computer decides for its side, in Kick Off
## and in Player Career for both. It waits until the ball is dead. Then there is a short
## scene at the line: the board goes up, one comes off and the other one runs on.
## Managers make their own changes, see match.replace().

const Athlete := preload("res://world/athlete.gd")
const MOST := 5
const TIMES := 3	# stops in play that each side may use
const DEF := ["RB","LB","CB"]
const MID := ["DM","CM","AM"]
const WAY := 2.0	# seconds until the first one is off

var g
var benches := [[],[]]	# {p, at}: a player and the place in the squad
var auto := [false,false]	# whether the computer changes this side
var used := [0,0]
var stops := [0,0]
var next := [99.0,99.0]	# minute of the next idea of each side
var queue := []	# {slot, row}, decided and waiting for a stop
var scene := {}	# while it is shown
var rng := RandomNumberGenerator.new()

func _init(game) -> void:
	g = game
	rng.randomize()

func bench(side: int, squad: Array, by_itself: bool) -> void:
	benches[side] = []
	for n in range(11,squad.size()):
		var p: Dictionary = squad[n]
		if p.is_empty() or p.has("hurt") or p.get("suspension",0) > 0: continue
		benches[side].append({"p":p,"at":n})
	auto[side] = by_itself
	next[side] = rng.randf_range(55,67)

func showing() -> bool: return not scene.is_empty()

func takes(i: int) -> bool: return showing() and scene.list.any(func(c): return c.slot == i)

## How much is left in the legs late in a match, from 1 down to about .85.
func legs(i: int) -> float:
	var since: float = g.minute-float(g.stats[i].get("on",0.0))
	return 1.0-clampf((since-50.0)*.0030*(1.0+(76.0-g.attributes[i].stamina)*.022),0.0,.20)

# ---- who ----

func tick() -> void:
	if g.extra_period == 0 and g.minute >= 88: return
	for side in 2:
		if not auto[side] or g.minute < next[side] or used[side] >= MOST or stops[side] >= TIMES or benches[side].is_empty(): continue
		if queue.any(func(c): return c.slot/11 == side): continue
		_think(side)
		next[side] = g.minute+rng.randf_range(7,14)

func _group(role: String) -> int: return 0 if role == "GK" else 1 if role in DEF else 2 if role in MID else 3

func _think(side: int) -> void:
	var many := mini(MOST-used[side],1 if rng.randf() < .45 else 2)
	if TIMES-stops[side] == 1 and rng.randf() < .4: many = mini(MOST-used[side],3)
	var tired := []
	for i in range(side*11+1,side*11+11):
		if i == g.STAR and (g.mode == "player" or g.ahead.on and g.ahead.mode == "player") or g.stats[i].reds or g.stats[i].has("replaced"): continue
		var group := _group(g.lineup[i].position)
		var wish: float = (1.0-legs(i))*7.0+g.stats[i].yellows*.8+(6.3-g.stats[i].rating)*.45+[0.0,-.35,.25,.50][group]+rng.randf()*.9
		if g.limping.has(i): wish += 9.0
		tired.append([wish,i])
	tired.sort_custom(func(a,b): return a[0] > b[0])
	var taken := []
	for pair in tired:
		if taken.size() >= many: break
		var best := -INF
		var pick := {}
		for row in benches[side]:
			if row in taken: continue
			var role: String = g.lineup[pair[1]].position
			var other: String = row.p.position
			var near := _group(role) == _group(other)
			if not near and not (role == "AM" and other in ["LW","RW","ST"] or other == "AM" and role in ["LW","RW"]): continue
			var value: float = row.p.rating+(7.0 if role == other else 0.0)+rng.randf()*3.0
			if value > best:
				best = value
				pick = row
		if pick.is_empty(): continue
		taken.append(pick)
		queue.append({"slot":pair[1],"row":pick})

# ---- at the line ----

## The ball is dead. True when somebody comes on now.
func start() -> bool:
	if queue.is_empty() or showing() or g.officials.showing(): return false
	var side: int = queue[0].slot/11
	var list := queue.filter(func(c): return c.slot/11 == side and not g.stats[c.slot].reds and not g.tackles.down(c.slot))
	queue = queue.filter(func(c): return c.slot/11 != side)
	if list.is_empty(): return false
	stops[side] += 1
	if not g.officials.on() or not g.players[list[0].slot].has_method("shove") or not g.officials.people[0].visible:
		for c in list: _swap(c)
		return false
	list = list.slice(0,3)
	scene = {"side":side,"list":list,"age":0.0,"cut":false,"hidden":[]}
	g.cutting.emit(.2,side)
	return true

## One step of the scene. False when it is over.
func play(dt: float) -> bool:
	if not showing(): return false
	scene.age += dt
	var t: float = scene.age-.22
	if t < 0: return true
	var s := 1.0 if g.turned else -1.0	# the side of the dugouts
	if not scene.cut: _set_up(s)
	var end: float = WAY+1.55
	if t > .5: for key in ["pass_ball","shoot","lob","tackle"]: if Input.is_action_just_pressed(key): scene.age = maxf(scene.age,end)
	for n in scene.list.size():
		var c: Dictionary = scene.list[n]
		var out = g.players[c.slot]
		var goal := Vector3(1.5+n*1.35,0,s*(33.6 if t < WAY-.25 else 36.4))
		_walk(out,goal,1.75 if t < WAY-.4 else 2.2,dt)
		out.applaud = move_toward(out.applaud,1.0 if t > .15 and t < WAY-.5 else 0.0,dt*5)
		if t < WAY-.35:
			# On the toes, ready to go.
			c.node.rotation.y = lerp_angle(c.node.rotation.y,atan2(0,s),minf(1,8*dt))
			c.node.wish = Vector3.ZERO
			c.node.locomotion(false,false)
			c.node.animate(0.0,dt,false)
		else: _walk(c.node,Vector3(-7.5-n*1.6,0,s*19.0),minf(6.2,2.0+(t-WAY+.35)*6.0),dt)
	var fourth = g.officials.people[scene.fourth]
	for arm in 2:
		fourth.arm_weight[arm] = 1.0
		fourth.arm_pose[arm] = [Vector3(.07,.25,-.07),Vector3(-.06,.24,-.02)]
	fourth.wish = Vector3.ZERO
	fourth.locomotion(false,false)
	fourth.animate(0.0,dt,false)
	if t > end-.2 and not scene.has("wiped"):
		scene.wiped = true
		g.cutting.emit(.2,scene.side)
	if t < end: return true
	finish()
	return false

func _walk(p, goal: Vector3, pace: float, dt: float) -> void:
	var gap: Vector3 = goal-p.position
	gap.y = 0
	var want := gap.normalized()*minf(pace,gap.length()*3.0) if gap.length() > .08 else Vector3.ZERO
	p.position += want*dt
	if want.length() > .3: p.rotation.y = lerp_angle(p.rotation.y,atan2(-want.x,-want.z),minf(1,7*dt))
	p.gaze = Vector3.INF
	p.wish = want
	p.locomotion(false,false)
	p.animate(want.length(),dt,false)

func _set_up(s: float) -> void:
	scene.cut = true
	scene.fourth = 2 if s > 0 else 1	# the assistant on that side holds the board
	g.officials.lent = scene.fourth
	for n in scene.list.size():
		var c: Dictionary = scene.list[n]
		var profile: Dictionary = c.row.p.duplicate(true)
		c.node = Athlete.new()
		g.add_child(c.node)
		g.dress(c.node,c.slot,profile.merged({"kit":g.kits[c.slot/11]},true))
		c.node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
		c.node.position = Vector3(-.75-n*1.25,0,s*34.75)
		c.node.rotation.y = atan2(0,s)
		var out = g.players[c.slot]
		out.position = Vector3(2.7+n*1.5,0,s*(30.3-n*.8))
		out.rotation.y = atan2(0,-s)
		out.event = ""
		for p in [c.node,out]:
			p.last_position = p.position
			p.reset_physics_interpolation()
	# Nobody stands in the picture.
	for i in 22:
		var p = g.players[i]
		if p.visible and not takes(i) and absf(p.position.x) < 9.0 and p.position.z*s > 24.0:
			p.visible = false
			scene.hidden.append(p)
	var fourth = g.officials.people[scene.fourth]
	fourth.position = Vector3(.45,0,s*35.3)
	fourth.rotation.y = atan2(0,s)
	fourth.last_position = fourth.position
	fourth.event = ""
	fourth.gaze = Vector3.INF
	g.officials.pace[scene.fourth] = Vector3.ZERO
	for n in 40: fourth.animate(0.0,1.0/60,false)	# out of the run they were in
	fourth.reset_physics_interpolation()
	if g.officials.flags.size() >= scene.fourth: g.officials.flags[scene.fourth-1].visible = false
	var first: Dictionary = scene.list[0]
	scene.board = _board(_number(g.lineup[first.slot]),_number(first.row.p))
	g.add_child(scene.board)
	scene.board.position = Vector3(.45,2.42,s*35.12)
	scene.board.rotation.y = PI if s > 0 else 0.0
	g.officials.view = {"at":Vector3(-2.4,1.75,s*27.6),"look":Vector3(.55,1.42,s*35.0),"fov":43.0}
	g.audio.react("clap",-4.0)

func _number(p: Dictionary) -> int: return int(p.get("shirt",p.get("number",0)))

func _board(out: int, on: int) -> Node3D:
	var node := Node3D.new()
	for part in [[Vector3(.78,.46,.05),Vector3.ZERO,"12161d"],[Vector3(.82,.05,.06),Vector3(0,.24,0),"ffcf2e"],[Vector3(.82,.05,.06),Vector3(0,-.24,0),"ffcf2e"]]:
		var box := MeshInstance3D.new()
		box.mesh = BoxMesh.new()
		box.mesh.size = part[0]
		box.position = part[1]
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(part[2])
		box.material_override = paint
		node.add_child(box)
	for side in 2:
		var digits := Label3D.new()
		digits.text = str([out,on][side])
		digits.font = preload("res://ui/style.gd").DISPLAY
		digits.font_size = 140
		digits.pixel_size = .0026
		digits.outline_size = 0
		digits.shaded = false
		digits.modulate = Color("ff4334") if side == 0 else Color("3bf07a")
		digits.position = Vector3(-.19+side*.38,0,.031)
		node.add_child(digits)
	return node

## At a kick-off nobody needs a scene. After half-time somebody new may be out there as well.
func quietly() -> void:
	finish()
	g.whistle.quiet = true	# at a kick-off it costs no time
	if g.extra_period == 0 and g.second_half and g.minute < 45.6:
		for side in 2:
			if auto[side] and used[side] == 0 and rng.randf() < .30: _think(side)
	for c in queue:
		if g.stats[c.slot].reds: continue
		if g.minute > 46.0: stops[c.slot/11] += 1 if c == queue[0] or c.slot/11 != queue[0].slot/11 else 0
		_swap(c)
	queue = []
	g.whistle.quiet = false

## Ends it, also when nobody wants to see it.
func finish() -> void:
	if not showing(): return
	var it := scene
	scene = {}
	if it.cut:
		if is_instance_valid(it.get("board")): it.board.queue_free()
		var fourth = g.officials.people[it.fourth]
		for arm in 2: fourth.arm_weight[arm] = 0.0
		if g.officials.flags.size() >= it.fourth: g.officials.flags[it.fourth-1].visible = true
		g.officials.lent = -1
		g.officials.view = {}
		for p in it.hidden: if is_instance_valid(p): p.visible = true
	for c in it.list: _swap(c)
	# The others had time to get where they are needed.
	if g.breaks.waiting():
		var t: int = g.breaks.taker
		if t >= 0:
			g.players[t].position = g.breaks._place()-g.breaks._place().normalized()*.3
			g.players[t].reset_physics_interpolation()
			g.velocity[t] = Vector3.ZERO
		g.breaks.age = minf(g.breaks.age,.6)
	g.update_camera(1.0)

func _swap(c: Dictionary) -> void:
	var slot: int = c.slot
	var side := slot/11
	benches[side].erase(c.row)
	used[side] += 1
	var old = g.players[slot]
	if c.has("node"):
		g.players[slot] = c.node
		old.queue_free()
		g.rig.forget()
	g.come_on(slot,c.row.p,c.row.at)
	if not c.has("node"): g.dress(old,slot,g.lineup[slot].merged({"kit":g.kits[side]},true)) if old.has_method("setup") else null
	var p = g.players[slot]
	p.position = g.heading_for(slot,true)
	p.position.y = 0
	if p.has_method("reset_physics_interpolation") and p.is_inside_tree(): p.reset_physics_interpolation()
	g.facing[slot] = g.forward(slot)
	p.rotation.y = atan2(-g.facing[slot].x,-g.facing[slot].z)

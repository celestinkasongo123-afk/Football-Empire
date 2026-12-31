extends Node
## Stands at the side of the pitch and photographs what happens: the strike, the
## save, the celebration, the ground before kick-off. The best pictures of a
## match go to the newspapers, the feed and the album of the career.
##
## Every picture is {image, kind, i, weight, minute}. `i` is the player on it.

const Lens := preload("res://world/lens.gd")
const FILM := 16	# pictures that are kept during one match
var game
var lens
var plans := []		# [seconds left, kind, player, weight]
var roll := []
var seen := {}
var last_strike := -1
var active := DisplayServer.get_name() != "headless"

func setup(match_node) -> void:
	game = match_node
	name = "Photographer"
	if not active: return
	lens = Lens.new()
	add_child(lens)
	lens.taken.connect(_taken)
	game.view.cull_mask &= ~Lens.HIDDEN
	for node in [game.cursor,game.spot_ring]: _mark(node)
	game.moment.connect(_moment)
	# The first picture also warms the camera up before it matters.
	_plan(1.2,"ground",-1,30)

func _mark(node) -> void:
	if node is VisualInstance3D: node.layers = Lens.MARKS
	for child in node.get_children(): _mark(child)

func _plan(wait: float, kind: String, i: int, weight: int) -> void:
	if i < 0 and kind != "ground" or i >= 0 and not game.players[i].visible: return
	plans.append([wait,kind,i,weight])

func _moment(kind: String, i: int) -> void:
	var star: bool = i == game.STAR and game.mode == "player"
	var own := i >= 0 and i < 11
	match kind:
		"shot": _plan(.05,"strike",i,34 if star else 22 if own else 14)
		"goal":
			# The strike that led to it is worth much more now.
			for picture in roll:
				if picture.kind == "strike" and picture.i == i and game.minute-picture.minute < 2.5 and not picture.get("goal",false):
					picture.weight += 60 if star else 46 if own else 20
					picture.goal = true
			_plan(1.25,"joy",i,100 if star else 70 if own else 38)
			_plan(2.25,"joy",i,92 if star else 60 if own else 30)
		"own_goal": _plan(.9,"sorrow",i,20)
		"save": _plan(.22,"save",i,46 if own else 26)
		"post": _plan(.5,"sorrow",i,24)
		"miss": _plan(.7,"sorrow",i,30 if star else 14)
		"red": _plan(.8,"card",i,64 if star else 50 if own else 34)
		"yellow": if own: _plan(.8,"card",i,26 if star else 12)
		"tackle": if star or own and seen.get("duel",0) < 1: _plan(.0,"duel",i,28 if star else 16)
		"skill": if star: _plan(.35,"dribble",i,32)
		"nutmeg","ankles","flick": if star: _plan(.30,"dribble",i,44)
		"corner","half": if game.mode == "player" and seen.get("portrait",0) < 2: _plan(.9,"portrait",game.STAR,26)

func _process(delta: float) -> void:
	if not active or game.mode == "quick": return
	for plan in plans: plan[0] -= delta
	if plans.is_empty() or plans[0][0] > 0 or not lens.busy.is_empty(): return
	var plan: Array = plans.pop_front()
	if plan[0] < -.35: return	# too late for this one
	# A computer that is busy enough only takes pictures while play has stopped.
	if not game.idle() and Engine.get_frames_per_second() < 42 and not OS.has_environment("FE_TEST"): return
	take(plan[1],plan[2],plan[3])

func take(kind: String, i: int, weight: int) -> void:
	if not active: return
	seen[kind] = seen.get(kind,0)+1
	var shot := frame_shot(kind,i)
	if shot.is_empty(): return
	lens.shoot({"kind":kind,"i":i,"weight":weight,"minute":game.minute},game.get_world_3d(),shot)

func _taken(tag, image: Image) -> void:
	var picture: Dictionary = tag
	picture.image = image
	roll.append(picture)
	if roll.size() > FILM:
		var worst := 0
		for n in roll.size(): if roll[n].weight < roll[worst].weight: worst = n
		roll.remove_at(worst)

## Where to stand for a picture. Looks for a place from which nobody covers the
## player, in front of the face or beside the strike.
func frame_shot(kind: String, i: int) -> Dictionary:
	if kind == "ground":
		var side := -1.0 if hash(str(game.get_meta("host",""))) % 2 else 1.0
		return {"from":Vector3(side*50,17.0,35.0),"at":Vector3(-side*10,1.5,-10),"fov":56.0,"focus":60.0,"room":600.0,"contrast":1.05}
	if kind == "farewell":
		var man: Node3D = game.players[i]
		return {"from":Vector3(3.6,1.1,8.2),"at":Vector3(0,2.05,0),"fov":34.0,"focus":8.4,"room":4.5}
	if kind == "trophy":
		var man: Node3D = game.players[i]
		return {"from":man.position+Vector3(1.4,.75,7.4),"at":man.position+Vector3(0,1.42,-.3),"fov":27.0,"focus":7.2,"room":2.4}
	var p: Node3D = game.players[i]
	var ball: Vector3 = game.ball.position
	var focus := p.position+Vector3.UP*1.0
	var tall := 2.5
	var spread := [0.0,.45,-.45,.85,-.85]
	match kind:
		"strike","dribble","duel":
			focus = (p.position*1.4+Vector3(ball.x,0,ball.z)*.6)/2.0+Vector3.UP*.98 if p.position.distance_to(ball) < 3.0 else focus
			tall = 2.9
			spread = [.75,-.75,1.15,-1.15,.35,-.35]
		"save":
			focus = p.position+Vector3.UP*.95
			focus = focus.lerp(Vector3(ball.x,clampf(ball.y,.5,2.0),ball.z),.3)
			tall = 3.0
			spread = [.4,-.4,.8,-.8,0.0]
		"joy","sorrow","card","portrait":
			tall = 2.35 if kind == "joy" else 1.55
			focus = p.position+Vector3.UP*(1.12 if kind == "joy" else 1.38)
			if p.pelvis.position.y < .7: focus.y -= .42	# down on the knees
	var best := {}
	var least := INF
	var facing := p.basis.z*-1.0
	facing.y = 0
	facing = facing.normalized()
	for angle: float in spread:
		for far: float in [9.0,13.0,18.0]:
			var from: Vector3 = p.position+facing.rotated(Vector3.UP,angle)*far
			from = Vector3(clampf(from.x,-58.5,58.5),1.15 if kind != "portrait" else 1.5,clampf(from.z,-36.2,36.6))
			var line := focus-from
			var away := line.length()
			if away < 5.0: continue
			var cost := absf(angle)*(1.4 if kind in ["joy","sorrow","card","portrait"] else .4)+absf(away-far)*.25+far*.02
			for k in game.players.size():
				var other: Node3D = game.players[k]
				if k == i or not other.visible: continue
				var spot := other.position+Vector3.UP
				var on := Geometry3D.get_closest_point_to_segment(spot,from,focus)
				var gap := Vector2(on.x-spot.x,on.z-spot.z).length()
				if from.distance_to(spot) < away-.4: cost += maxf(0,1.0-gap/(.75 if kind != "duel" else .5))*6.0
				if from.distance_to(spot) < 2.5: cost += 5.0
			# Goalposts and nets are in the way from behind the goal.
			if absf(from.x) > 52.5 and absf(from.z) < 5.5: cost += 2.0
			if cost < least:
				least = cost
				best = {"from":from,"at":focus,"fov":rad_to_deg(2.0*atan(tall*.5/away)),"focus":away,"room":1.1}
	return best

## The pictures worth printing, best first, no more than two of the same kind.
func harvest(count := 6) -> Array:
	var rows := roll.duplicate()
	rows.sort_custom(func(a,b): return a.weight > b.weight)
	var out := []
	for picture in rows:
		if out.filter(func(p): return p.kind == picture.kind).size() >= 2: continue
		out.append(picture)
		if out.size() >= count: break
	return out

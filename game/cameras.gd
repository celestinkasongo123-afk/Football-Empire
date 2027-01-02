extends RefCounted

# Match-local coordinates. Broadcast cameras keep +X to the right. Chase
# and Pro look upfield, so the same stick mapping can serve both of them.
const MODES := ["Broadcast", "Chase", "Tele", "Dynamic", "Pro", "Tactical"]
const KEEPER := "Keeper"	# from behind the own goal, for goalkeepers only
const SAMPLE_RATE := 30
const WINDOW := 6 * SAMPLE_RATE + 1
const ANGLES := 5
var zoom := 1.0:
	set(value):
		zoom = clampf(value, 0.75, 1.30)
var replay_speed := 0.65
# Training drills keep a fixed point, such as the goal, in the picture.
var anchor := Vector3.ZERO
var hold := 0.0
var closer := 1.0	# for a drill in which the feet matter
var _last := ""
var _target := Vector3.ZERO
# An operator starts and stops a pan gently. These are the speeds of the camera itself,
# of the point it looks at, and how far it looks ahead of play.
var _drift := Vector3.ZERO
var _sweep := Vector3.ZERO
var _lead := Vector3.ZERO

## Follows a goal like a weight on a soft spring: [new value, new speed].
static func glide(now: Vector3, goal: Vector3, speed: Vector3, rate: float, dt: float) -> Array[Vector3]:
	var gap := now-goal
	var pull := (speed+gap*rate)*dt
	var fade := exp(-rate*dt)
	return [goal+(gap+pull)*fade,(speed-pull*rate)*fade]

# Live play records animated transforms and secondary motion. AI, clock, scores, input,
# animation timers and RNG stay untouched while the caller pauses the match.
var _parts: Array[Node3D] = []
var _frames: Array[Array] = []
var _details: Array[PackedVector4Array] = []
var _live_details := PackedVector4Array()
var _reel_details: Array = []
var _visibility := PackedInt32Array()
var _live_mask := 0
var _head := 0
var _fraction := 0.0
var _live: Array[Transform3D] = []
var _live_view: Transform3D
var _live_fov: float
var _live_cursor: bool
var _live_mode: String
var _elapsed := 0.0
var _angle := 0
# What is being shown: pose and visibility per sample, oldest first, and the
# passes over it as [camera, first sample, last sample, speed].
var _reel: Array = []
var _reel_mask := PackedInt32Array()
var _passes: Array = []
var _pass := 0
var _goal := 1.0
var _turned := false	# whether the ends had been changed when this was recorded
var _live_turned := false

func cycle(game) -> void:
	if not _live.is_empty():
		_angle = (_angle + 1) % ANGLES
		_replay_view(game)
		return
	var list: Array = MODES
	if "gloves" in game and game.STAR == 0 and game.mode == "player": list = [KEEPER]+MODES
	game.camera_name = list[(list.find(game.camera_name) + 1) % list.size()]
	_frame(game, 1.0)

func update(game, dt: float) -> void:
	if not _live.is_empty():
		return
	var behind: bool = _last == KEEPER
	game.cursor.position = game.spot(game.controlled) + (Vector3.DOWN*6.0 if behind else Vector3.UP * 2.32)	# in the way when looking over their head
	_thin(game,.16 if behind and game.sets.view.is_empty() else 1.0)
	_frame(game, dt)
	# A one-second update requests a hard cut before kick-off.
	if dt > 0.25:
		return
	_fraction += dt * SAMPLE_RATE
	if _fraction >= 1.0:
		_fraction = fmod(_fraction, 1.0)
		_record(game)

func _frame(game, dt: float) -> void:
	var view: Camera3D = game.view
	# The ball already lies there and the places are not given out yet: the picture waits a moment.
	if "sets" in game and game.sets.kind != "" and game.sets.age == 0.0 and dt <= .25: return
	if "sets" in game and (not game.sets.view.is_empty() or not game.officials.view.is_empty()):
		# A dead ball has a place of its own to watch it from, and so has a card.
		var card: bool = not game.officials.view.is_empty()
		var shot: Dictionary = game.officials.view if card else game.sets.view
		var fresh := _last != ("card" if card else "set piece")
		if fresh:
			# The old picture melts into the new one, which still moves a little when it appears.
			if _last != "" and dt <= .25 and not melted and game.has_signal("melting"): game.melting.emit()
			melted = false
			var back: Vector3 = (shot.at-shot.look).normalized()
			view.position = shot.at if card or dt > .25 else shot.at+back*1.8+Vector3.UP*.5
			_target = shot.look
			if view.is_inside_tree(): view.reset_physics_interpolation()
		else:
			view.position = view.position.lerp(shot.at,1.0-exp(-3.2*dt))
			_target = _target.lerp(shot.look,1.0-exp(-5.0*dt))
		_flight = {}
		view.look_at(_target)
		view.fov = shot.fov/sqrt(zoom)
		_from = {"at":view.position,"look":_target,"fov":view.fov}
		_drift = Vector3.ZERO
		_sweep = Vector3.ZERO
		_last = "card" if card else "set piece"
		return
	melted = false
	var player: Vector3 = _follow(game,dt)
	var ball: Vector3 = game.ball.position
	var gap := ball - player
	var focus := ball.lerp(player, 0.38)
	focus.y = 0.65 + ball.y * 0.35
	var location: Vector3
	var fov := 48.0
	var response := 6.5
	var spread := maxf(0, gap.length() - 22)
	# Attacks need room in front of the ball. Close to a goal the picture gets tighter.
	var rush: Vector3 = (game.velocity[game.possession]*.55 if game.possession >= 0 else game.flight*.16) if "possession" in game and game.velocity.size() else Vector3.ZERO
	_lead = _lead.lerp(rush.slide(Vector3.UP).limit_length(4.2),1.0-exp(-2.2*dt))
	var near_goal := smoothstep(30.0,44.0,absf(ball.x))*smoothstep(26.0,12.0,absf(ball.z))
	var name: String = game.gloves.picture(game.camera_name) if "gloves" in game else game.camera_name
	# In the second half the television stays where it was while the pitch turns round.
	var half := Vector3(-1,1,-1) if "turned" in game and game.turned and name not in ["Chase","Pro",KEEPER] else Vector3.ONE
	player *= half
	ball *= half
	gap *= half
	focus *= half
	var lead := _lead*half
	match name:
		KEEPER:
			# Over the bar and past the goalkeeper up the pitch. The lens gets longer when the
			# ball is far away.
			var far := smoothstep(24.0,56.0,gap.length())
			var aside := clampf(gap.z/maxf(9.0,gap.x+9.0),-.9,.9)
			focus = player+Vector3(9.0,.55+far*.9,aside*lerpf(5.0,8.5,far))
			location = Vector3(maxf(player.x-5.4,-57.1),3.45,player.z*.86-aside*1.4)
			fov = lerpf(60.0,36.0,far)
			response = 9
		"Chase", "Pro":
			var pro: bool = game.camera_name == "Pro"
			# Cap the pan to keep the user in shot when the ball travels
			# behind the player or switches to the far wing.
			focus = player + Vector3(2.5, 0.95, 0) + gap.limit_length(12) * 0.16
			location = player + (Vector3(-5.2, 2.55, .35) if pro else Vector3(-10, 5.4, 0))
			location.x = maxf(location.x, -57)
			fov = 62 if pro else 58
			response = 10
		"Tele":
			# Long lens from the main stand. Compensate for the near touchline.
			focus += lead
			location = Vector3(focus.x * 0.79, 14.5 + spread * 0.55, 42)
			fov = clampf(28.5 - focus.z * 0.30 + spread * 0.4, 21, 60)
			if focus.z > 0:
				fov += focus.z * 0.85
			fov -= near_goal*3.0
		"Dynamic":
			# Track possession closely, pulling wider on a quick break.
			var pace: float = minf(1, game.flight.length() / 25)
			focus += game.flight.slide(Vector3.UP).limit_length(22) * 0.09 * half
			location = Vector3(focus.x * 0.88, 7.4 + pace * 3.2 + spread * 0.6, minf(41, focus.z + 17))
			fov = 45 + pace * 5 + minf(17, spread)
			response = 8.5
		"Tactical":
			focus = Vector3(focus.x * 0.23, 0, focus.z * 0.12)
			location = focus + Vector3(0, 77, 27)
			fov = 54
			response = 3.5
		_:
			# Low and with a longer lens, so that the players stand in front of the crowd and
			# not only on grass. Play on the near side is seen from a little higher up.
			focus += lead
			var close := smoothstep(4.0,30.0,focus.z)
			focus.z -= close * 4.5	# more of the pitch, less of the boards
			location = Vector3(focus.x * 0.88, 9.3 + close * 2.2 + spread * 0.5, minf(46.5, focus.z + 29.5))
			fov = 31.5 + close * 7.0 + minf(20, spread * 0.6)-near_goal*2.5
	if name not in ["Chase", "Pro", KEEPER]:
		if hold > 0:
			var shift := (anchor*half - focus) * hold
			focus += shift
			location += shift * Vector3(.8, 0, .55)
		# Back the virtual operator away as needed so a long pass doesn't
		# strand a player-career user off-screen, even at maximum zoom.
		var direction := location.direction_to(focus)
		var basis := Basis.looking_at(direction)
		var slope := tan(deg_to_rad(fov / (zoom*closer)) * 0.5)
		var pull := 0.0
		for point: Vector3 in [player, player+Vector3.UP*2.32, ball]:
			var offset := (point - location) * basis
			var vertical := absf(offset.y) / 0.81
			var horizontal := absf(offset.x) * (9.0 / 16) / 0.88
			pull = maxf(pull, maxf(vertical, horizontal) / slope + offset.z)
		location -= direction * pull
		location *= half
		focus *= half
	# From a dead ball back to play the camera travels, it does not jump. Nor does it when the
	# ball is suddenly somewhere else.
	if _last in ["set piece","card"] and dt <= .25: _take_off(location,focus)
	elif _last == name and dt <= .25 and _flight.is_empty() and _ends == ("turned" in game and game.turned) and view.position.distance_to(location) > 9.0:
		_from = {"at":view.position,"look":_target,"fov":view.fov}
		_take_off(location,focus)
	if not _flight.is_empty():
		_travel(view,location,focus,fov/(zoom*closer),dt)
		_last = name
		return
	# When the ends are changed the picture stays where it is, so the numbers have to jump.
	var ends: bool = "turned" in game and game.turned
	var cut: bool = _last != name or dt > 0.25 or ends != _ends
	_ends = ends
	if cut:
		view.position = location
		_target = focus
		_drift = Vector3.ZERO
		_sweep = Vector3.ZERO
		view.fov = fov/(zoom*closer)
	else:
		var place := glide(view.position,location,_drift,response*1.9,dt)
		view.position = place[0]
		_drift = place[1]
		var look := glide(_target,focus,_sweep,response*1.9,dt)
		_target = look[0]
		_sweep = look[1]
		view.fov = lerpf(view.fov, fov / (zoom*closer), 1.0-exp(-response*.6*dt))
	view.look_at(_target)
	if cut and view.is_inside_tree(): view.reset_physics_interpolation()
	_last = name

var _ends := false
var _who := -1	# whom the camera keeps in the picture
var _slip := Vector3.ZERO	# how far it is still behind after a change of player

## The place of the controlled player. After a change to somebody else it moves over there.
func _follow(game, dt: float) -> Vector3:
	var now: int = game.controlled
	var at: Vector3 = game.spot(now)
	if dt > .25 or _who < 0: _slip = Vector3.ZERO
	elif now != _who: _slip += game.spot(_who)-at
	_who = now
	_slip *= exp(-3.4*dt)
	if _slip.length_squared() < .01: _slip = Vector3.ZERO
	return at+_slip

## The next picture is a new one: a kick-off, behind the wipe or before the match.
func fresh_start() -> void:
	_last = ""
	_who = -1
	_flight = {}

var melted := false	# the change of picture has been announced already
var _from := {}	# the last picture of a dead ball
var _flight := {}	# the way back from it: at, look, fov, time and duration

func _take_off(location: Vector3, focus: Vector3) -> void:
	if _from.is_empty(): return
	var a: Vector3 = _from.at-_from.look
	var b: Vector3 = location-focus
	var turn := absf(angle_difference(atan2(a.x,a.z),atan2(b.x,b.z)))/PI
	_flight = _from.merged({"time":0.0,"span":clampf(.55+turn*.55+_from.at.distance_to(location)*.007,.6,1.5)})

## Round the play on an arc: direction, height and distance change evenly, and what the
## camera looks at is never lost on the way.
func _travel(view: Camera3D, location: Vector3, focus: Vector3, fov: float, dt: float) -> void:
	_flight.time += dt
	var t: float = clampf(_flight.time/_flight.span,0.0,1.0)
	t = t*t*t*(t*(t*6.0-15.0)+10.0)
	var a: Vector3 = _flight.at-_flight.look
	var b := location-focus
	var yaw := lerp_angle(atan2(a.x,a.z),atan2(b.x,b.z),t)
	var rise := lerpf(atan2(a.y,Vector2(a.x,a.z).length()),atan2(b.y,Vector2(b.x,b.z).length()),t)
	var far := exp(lerpf(log(maxf(1.0,a.length())),log(maxf(1.0,b.length())),t))
	_target = _flight.look.lerp(focus,t)
	view.position = _target+Vector3(sin(yaw)*cos(rise),sin(rise),cos(yaw)*cos(rise))*far
	view.position.y = maxf(view.position.y,1.2)
	view.fov = lerpf(_flight.fov,fov,t)
	view.look_at(_target)
	_drift = Vector3.ZERO
	_sweep = Vector3.ZERO
	if _flight.time >= _flight.span: _flight = {}

var _cloth := 1.0
var _cloth_side := -1

## The net and the crossbar between this camera and the pitch are hardly there.
func _thin(game, much: float) -> void:
	var own := 1 if "turned" in game and game.turned else -1	# which goal of the ground it is
	if is_equal_approx(_cloth,much) and own == _cloth_side: return
	var ground: Node = game.get_child(0)
	if own != _cloth_side: _fade(ground,_cloth_side,1.0)
	_cloth = much
	_cloth_side = own
	_fade(ground,own,much)

func _fade(ground: Node, side: int, much: float) -> void:
	if "nets" in ground and ground.nets.has(side): ground.nets[side].set_shader_parameter("fade",much)
	if "bars" in ground and ground.bars.has(side):
		var paint: StandardMaterial3D = ground.bars[side]
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if much < 1 else BaseMaterial3D.TRANSPARENCY_DISABLED
		paint.albedo_color.a = .26 if much < 1 else 1.0

func _pivots(node: Node3D) -> void:
	_parts.append(node)
	for child in node.get_children():
		if child is Node3D and not child is VisualInstance3D:
			_pivots(child)

func _pose() -> Array[Transform3D]:
	var pose: Array[Transform3D] = []
	pose.resize(_parts.size())
	for i in _parts.size():
		pose[i] = _parts[i].transform
	return pose

# Ten small vectors per figure keep the full finger rig out of the buffer.
# As with the transforms, a stored clip keeps references to immutable samples.
func _detail_pose(game) -> PackedVector4Array:
	var frame := PackedVector4Array()
	for athlete in game.players+game.officials.people:
		athlete.record_detail(frame)
	return frame

func _show_detail(game, a: PackedVector4Array, b: PackedVector4Array, blend: float) -> void:
	var offset := 0
	for athlete in game.players+game.officials.people:
		athlete.show_detail(a[offset].lerp(b[offset],blend),a[offset+1].lerp(b[offset+1],blend),
			a[offset+2].lerp(b[offset+2],blend),a[offset+3].lerp(b[offset+3],blend),
			a[offset+4].lerp(b[offset+4],blend),a[offset+5].lerp(b[offset+5],blend),
			[a[offset+6].lerp(b[offset+6],blend),a[offset+7].lerp(b[offset+7],blend),a[offset+8].lerp(b[offset+8],blend),a[offset+9].lerp(b[offset+9],blend)])
		offset += athlete.FRAME

func _visible_mask(game) -> int:
	var mask := 0
	for i in game.players.size():
		if game.players[i].visible:
			mask |= 1 << i
	for k in game.officials.people.size(): if game.officials.people[k].visible: mask |= 1 << (24+k)
	return mask

func _apply_mask(game, mask: int) -> void:
	for i in game.players.size():
		game.players[i].visible = bool(mask & (1 << i))
	for k in game.officials.people.size(): game.officials.people[k].visible = bool(mask & (1 << (24+k)))

func _valid() -> bool:
	for part in _parts:
		if not is_instance_valid(part):
			return false
	return not _parts.is_empty()

## Somebody else stands in a place now, so what was recorded is of no use any more.
func forget() -> void: _parts = []

func _record(game) -> void:
	if "turned" in game and game.turned != _turned:
		_turned = game.turned
		_frames.clear()
		_details.clear()
		_visibility.clear()
		_head = 0
	# Rebuilding a shirt/rig for a substitution invalidates prior joint IDs.
	if not _valid():
		_parts = [game.ball]
		if game.ball.get_child_count(): _parts.append(game.ball.get_child(0))
		for player in game.players+game.officials.people:
			_pivots(player)
		if "strings" in game.get_child(0): _parts.append_array(game.get_child(0).strings)
		_frames.clear()
		_details.clear()
		_visibility.clear()
		_head = 0
	if _frames.size() < WINDOW:
		_frames.append(_pose())
		_details.append(_detail_pose(game))
		_visibility.append(_visible_mask(game))
	else:
		_frames[_head] = _pose()
		_details[_head] = _detail_pose(game)
		_visibility[_head] = _visible_mask(game)
		_head = (_head + 1) % WINDOW

## Copy of the last `seconds` of play. Poses are never changed once recorded,
## so the reel only holds references and stays valid while the match goes on.
func clip(seconds: float) -> Dictionary:
	if not _valid() or _frames.size() < 2: return {}
	var count := mini(_frames.size(), roundi(seconds * SAMPLE_RATE) + 1)
	var out := {"frames": [], "details": [], "mask": PackedInt32Array(), "parts": _parts, "turned": _turned}
	for i in count:
		var at := (_head + _frames.size() - count + i) % _frames.size()
		out.frames.append(_frames[at])
		out.details.append(_details[at])
		out.mask.append(_visibility[at])
	return out

## Whether a kept clip still fits the players on the pitch. A substitution
## rebuilds a figure, and older clips of it cannot be shown any more.
func playable(reel: Dictionary) -> bool:
	return _live.is_empty() and _valid() and not reel.is_empty() and reel.frames.size() > 1 and is_same(reel.parts, _parts)

func start_replay(game, reel := {}, passes := []) -> bool:
	if not _live.is_empty() or _frames.size() < 2 or not _valid():
		return false
	if reel.is_empty(): reel = clip(99.0)
	elif not playable(reel): return false
	_reel = reel.frames
	_reel_details = reel.details
	_reel_mask = reel.mask
	_passes = passes.duplicate() if passes.size() else [[0, 0, _reel.size() - 1, 0.0]]
	_pass = 0
	_goal = signf(_reel.back()[0].origin.x)
	if "turned" in game:
		# Scenes from before half-time are shown the way they were.
		_live_turned = game.turned
		_turn(game,reel.get("turned",game.turned))
	_live = _pose()
	_live_details = _detail_pose(game)
	_live_mask = _visible_mask(game)
	_live_view = game.view.transform
	_live_fov = game.view.fov
	_live_mode = game.camera_name
	_live_cursor = game.cursor.visible
	game.camera_name = "Replay"
	_thin(game,1.0)
	game.cursor.visible = false
	game.spot_ring.visible = false
	_angle = _passes[0][0]
	_elapsed = _passes[0][1]
	playback(game, 0)
	return true

## Share of the whole replay shown so far.
func progress() -> float:
	var done := 0.0
	var total := 0.0
	for i in _passes.size():
		var length := float(_passes[i][2] - _passes[i][1])
		total += length
		if i < _pass: done += length
		elif i == _pass: done += _elapsed - _passes[i][1]
	return done / maxf(1, total)

func playback(game, delta: float) -> bool:
	if _live.is_empty():
		return false
	var cut: Array = _passes[_pass]
	var speed: float = cut[3] if cut[3] > 0 else replay_speed
	_elapsed += delta * SAMPLE_RATE * speed
	if _elapsed >= cut[2] and _pass < _passes.size() - 1:
		# Next camera.
		_pass += 1
		cut = _passes[_pass]
		_elapsed = cut[1]
		_angle = cut[0]
	var last: int = cut[2]
	_elapsed = clampf(_elapsed, 0, last)
	var i := floori(_elapsed)
	_apply_mask(game, _reel_mask[i])
	var before: Array = _reel[i]
	var after: Array = _reel[mini(i+1, last)]
	# Restart placements are cuts, not passes. Never tween through a reset.
	var blend := _elapsed - i
	if before[0].origin.distance_squared_to(after[0].origin) > 9:
		blend = 0
	for j in _parts.size():
		var a: Transform3D = before[j]
		var b: Transform3D = after[j]
		_parts[j].transform = a if a.origin.distance_squared_to(b.origin) > 9 else a.interpolate_with(b, blend)
	_show_detail(game,_reel_details[i],_reel_details[mini(i+1,last)],blend)
	_replay_view(game)
	return _elapsed < last or _pass < _passes.size() - 1

func _turn(game, on: bool) -> void:
	if game.turned == on: return
	game.turned = on
	for node in game.get_children(): if node.has_method("turn"): node.turn(on)

func _replay_view(game) -> void:
	var view: Camera3D = game.view
	_apply_mask(game, _reel_mask[floori(_elapsed)])
	# Frame the duel rather than the bare ball: everyone near it pulls the
	# focus, weighted by distance so the picture never jumps between players.
	var half := Vector3(-1,1,-1) if "turned" in game and game.turned else Vector3.ONE
	var goal_side := _goal*half.x
	var ball: Vector3 = game.ball.position*half
	var focus := Vector3(ball.x, maxf(ball.y, .85), ball.z)
	var total := 1.0
	for player: Node3D in game.players:
		if player.visible:
			var there: Vector3 = player.position*half
			var gap: float = Vector2(there.x - ball.x, there.z - ball.z).length()
			var weight := exp(-gap * gap / 14.0) * 1.4
			focus += (there + Vector3.UP * 1.02) * weight
			total += weight
	focus /= total
	var company := minf(1, (total - 1) / 1.4)
	var offset: Vector3
	match _angle:
		0:
			var pan := lerpf(-0.7, 0.7, progress())
			var reach := lerpf(10.5, 6.6, company)
			# Pitch-side operator: long grass, tall players, floodlights behind.
			offset = Vector3(sin(pan)*reach, -.12, cos(pan)*reach)
		1:
			offset = Vector3(10.5, 2.2, -5)
		3:
			# Behind the goal, low and to one side: the shot comes at the lens.
			var side := -1.0 if ball.z > 0.4 else 1.0
			focus = Vector3(lerpf(ball.x, goal_side*46.0, .35), maxf(.9, ball.y*.6+.5), ball.z*.8)
			offset = Vector3(goal_side*58.6, 2.5, side*4.6) - focus
		4:
			# Level with the edge of the area, from the main stand.
			focus = Vector3(lerpf(ball.x, goal_side*47.0, .45), maxf(1.0, ball.y*.7), ball.z*.75)
			offset = Vector3(goal_side*37.0, 5.2, 33.0) - focus
		_:
			offset = Vector3(-5, 19, 24)
	view.position = (focus + offset).clamp(Vector3(-59, 0, -39), Vector3(59, 50, 39))*half
	view.fov = [36, 38, 42, 42, 23][_angle] / zoom
	view.look_at(focus*half)
	# Nobody walks through the lens.
	for player: Node3D in game.players+game.officials.people:
		if player.visible and view.position.distance_to(player.position + Vector3.UP) < 3.4:
			player.visible = false

func stop_replay(game) -> void:
	if _live.is_empty():
		return
	for i in _parts.size():
		_parts[i].transform = _live[i]
	_show_detail(game,_live_details,_live_details,0.)
	_apply_mask(game, _live_mask)
	if "turned" in game: _turn(game,_live_turned)
	game.view.transform = _live_view
	game.view.fov = _live_fov
	game.cursor.visible = _live_cursor
	game.camera_name = _live_mode
	_live.clear()
	_live_details.clear()
	_reel_details = []
	_reel = []
	_reel_mask = PackedInt32Array()

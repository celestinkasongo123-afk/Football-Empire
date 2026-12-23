extends RefCounted

# Match-local coordinates. Broadcast cameras keep +X to the right. Chase
# and Pro look upfield, so the same stick mapping can serve both of them.
const MODES := ["Broadcast", "Chase", "Tele", "Dynamic", "Pro", "Tactical"]
const SAMPLE_RATE := 30
const WINDOW := 6 * SAMPLE_RATE + 1
var zoom := 1.0:
	set(value):
		zoom = clampf(value, 0.75, 1.30)
var replay_speed := 0.65
# Training drills keep a fixed point, such as the goal, in the picture.
var anchor := Vector3.ZERO
var hold := 0.0
var _last := ""
var _target := Vector3.ZERO

# Live play only records the animated transforms. AI, clock, scores, input,
# animation timers and RNG stay untouched while the caller pauses the match.
var _parts: Array[Node3D] = []
var _frames: Array[Array] = []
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

func cycle(game) -> void:
	if not _live.is_empty():
		_angle = (_angle + 1) % 3
		_replay_view(game)
		return
	game.camera_name = MODES[(MODES.find(game.camera_name) + 1) % MODES.size()]
	_frame(game, 1.0)

func update(game, dt: float) -> void:
	if not _live.is_empty():
		return
	game.cursor.position = game.spot(game.controlled) + Vector3.UP * 2.32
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
	var player: Vector3 = game.spot(game.controlled)
	var ball: Vector3 = game.ball.position
	var gap := ball - player
	var focus := ball.lerp(player, 0.38)
	focus.y = 0.65 + ball.y * 0.35
	var location: Vector3
	var fov := 48.0
	var response := 6.5
	var spread := maxf(0, gap.length() - 22)
	match game.camera_name:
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
			location = Vector3(focus.x * 0.79, 14.5 + spread * 0.55, 42)
			fov = clampf(34.0 - focus.z * 0.38 + spread * 0.4, 25, 60)
			if focus.z > 0:
				fov += focus.z * 0.85
		"Dynamic":
			# Track possession closely, pulling wider on a quick break.
			var pace: float = minf(1, game.flight.length() / 25)
			focus += game.flight.slide(Vector3.UP).limit_length(22) * 0.09
			location = Vector3(focus.x * 0.88, 7.4 + pace * 3.2 + spread * 0.6, minf(41, focus.z + 17))
			fov = 45 + pace * 5 + minf(17, spread)
			response = 8.5
		"Tactical":
			focus = Vector3(focus.x * 0.23, 0, focus.z * 0.12)
			location = focus + Vector3(0, 77, 27)
			fov = 54
			response = 3.5
		_:
			location = Vector3(focus.x * 0.88, 12.4 + spread * 0.6, minf(42, focus.z + 25.5))
			fov = 38 + minf(20, spread * 0.65)
	if game.camera_name not in ["Chase", "Pro"]:
		if hold > 0:
			var shift := (anchor - focus) * hold
			focus += shift
			location += shift * Vector3(.8, 0, .55)
		# Back the virtual operator away as needed so a long pass doesn't
		# strand a player-career user off-screen, even at maximum zoom.
		var direction := location.direction_to(focus)
		var basis := Basis.looking_at(direction)
		var slope := tan(deg_to_rad(fov / zoom) * 0.5)
		var pull := 0.0
		for point: Vector3 in [player, game.cursor.position, ball]:
			var offset := (point - location) * basis
			var vertical := absf(offset.y) / 0.81
			var horizontal := absf(offset.x) * (9.0 / 16) / 0.88
			pull = maxf(pull, maxf(vertical, horizontal) / slope + offset.z)
		location -= direction * pull
	var cut: bool = _last != game.camera_name or dt > 0.25 or view.position.distance_to(location) > 17
	var ease := 1.0 if cut else 1.0 - exp(-response * dt)
	view.position = view.position.lerp(location, ease)
	_target = _target.lerp(focus, ease)
	view.look_at(_target)
	view.fov = lerpf(view.fov, fov / zoom, ease)
	_last = game.camera_name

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

func _visible_mask(game) -> int:
	var mask := 0
	for i in game.players.size():
		if game.players[i].visible:
			mask |= 1 << i
	return mask

func _apply_mask(game, mask: int) -> void:
	for i in game.players.size():
		game.players[i].visible = bool(mask & (1 << i))

func _valid() -> bool:
	for part in _parts:
		if not is_instance_valid(part):
			return false
	return not _parts.is_empty()

func _record(game) -> void:
	# Rebuilding a shirt/rig for a substitution invalidates prior joint IDs.
	if not _valid():
		_parts = [game.ball]
		for player in game.players:
			_pivots(player)
		_frames.clear()
		_visibility.clear()
		_head = 0
	if _frames.size() < WINDOW:
		_frames.append(_pose())
		_visibility.append(_visible_mask(game))
	else:
		_frames[_head] = _pose()
		_visibility[_head] = _visible_mask(game)
		_head = (_head + 1) % WINDOW

func start_replay(game) -> bool:
	if not _live.is_empty() or _frames.size() < 2 or not _valid():
		return false
	_live = _pose()
	_live_mask = _visible_mask(game)
	_live_view = game.view.transform
	_live_fov = game.view.fov
	_live_mode = game.camera_name
	_live_cursor = game.cursor.visible
	game.camera_name = "Replay"
	game.cursor.visible = false
	game.spot_ring.visible = false
	_angle = 0
	_elapsed = 0
	playback(game, 0)
	return true

func progress() -> float:
	return _elapsed / maxf(1, _frames.size() - 1)

func playback(game, delta: float) -> bool:
	if _live.is_empty():
		return false
	var last := _frames.size() - 1
	_elapsed = clampf(_elapsed + delta * SAMPLE_RATE * replay_speed, 0, last)
	var i := floori(_elapsed)
	_apply_mask(game, _visibility[(_head + i) % WINDOW])
	var before := _frames[(_head + i) % WINDOW]
	var after := _frames[(_head + mini(i+1, last)) % WINDOW]
	# Restart placements are cuts, not passes. Never tween through a reset.
	var blend := _elapsed - i
	if before[0].origin.distance_squared_to(after[0].origin) > 9:
		blend = 0
	for j in _parts.size():
		var a: Transform3D = before[j]
		var b: Transform3D = after[j]
		_parts[j].transform = a if a.origin.distance_squared_to(b.origin) > 9 else a.interpolate_with(b, blend)
	for player in game.players:
		player.follow()
	_replay_view(game)
	return _elapsed < last

func _replay_view(game) -> void:
	var view: Camera3D = game.view
	_apply_mask(game, _visibility[(_head + floori(_elapsed)) % _visibility.size()])
	# Frame the duel rather than the bare ball: everyone near it pulls the
	# focus, weighted by distance so the picture never jumps between players.
	var ball: Vector3 = game.ball.position
	var focus := Vector3(ball.x, maxf(ball.y, .85), ball.z)
	var total := 1.0
	for player: Node3D in game.players:
		if player.visible:
			var gap: float = Vector2(player.position.x - ball.x, player.position.z - ball.z).length()
			var weight := exp(-gap * gap / 14.0) * 1.4
			focus += (player.position + Vector3.UP * 1.02) * weight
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
		_:
			offset = Vector3(-5, 19, 24)
	view.position = (focus + offset).clamp(Vector3(-56, 0, -39), Vector3(56, 50, 39))
	view.fov = [36, 38, 42][_angle] / zoom
	view.look_at(focus)
	# Nobody walks through the lens.
	for player: Node3D in game.players:
		if player.visible and view.position.distance_to(player.position + Vector3.UP) < 3.4:
			player.visible = false

func stop_replay(game) -> void:
	if _live.is_empty():
		return
	for i in _parts.size():
		_parts[i].transform = _live[i]
	for player in game.players:
		player.follow()
	_apply_mask(game, _live_mask)
	game.view.transform = _live_view
	game.view.fov = _live_fov
	game.cursor.visible = _live_cursor
	game.camera_name = _live_mode
	_live.clear()

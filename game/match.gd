extends Node3D

signal finished(home: int, away: int, goals: int, assists: int)

# All distances in metres, velocities in metres per second. Team 0 attacks east.
const SHAPE = [
	Vector3(-49,0,0), Vector3(-26,0,-25), Vector3(-32,0,-9),
	Vector3(-32,0,9), Vector3(-26,0,25), Vector3(-18,0,0),
	Vector3(-10,0,-13), Vector3(-10,0,13), Vector3(-3,0,-22),
	Vector3(-1,0,0), Vector3(-3,0,22)
]
const STAR = 9
const RADIUS = 0.11
const DURATION = 180.0

var audio = preload("res://game/audio.gd").new()
var flagged: Array[int] = []
var exempt := false
var lineup: Array = []
var style := -1
var shot_age := -1.0
var saves := [0, 0]
var fouls := [0, 0]
var pressure := [-1,-1]
var mode := "quick"
var rating := 70.0
var strategy := 0
var home := 0
var away := 0
var goals := 0
var assists := 0
var minute := 0.0
var stamina := 1.0
var controlled := STAR
var message := ""
var camera_name := "Broadcast"
var players: Array[Node3D] = []
var ball: Node3D
var view := Camera3D.new()
var cursor := MeshInstance3D.new()
var velocity: Array[Vector3] = []
var facing: Array[Vector3] = []
var energy: Array[float] = []
var cooldown: Array[float] = []
var chase := [0, 0]
var possession := -1
var previous := -1
var last_touch := -1
var target := -1
var flight := Vector3.ZERO
var hold := 0.0
var delay := 0.0
var notice := 0.0
var restart := -1
var second_half := false
var over := false
var aim := Vector3.ZERO
var shots := [0, 0]
var passes := [0, 0]
var time_on_ball := [0.0, 0.0]

func configure(kind: String, skill: float, tactic: int):
	mode = kind
	rating = skill
	strategy = tactic

func _ready():
	add_child(preload("res://world/stadium.gd").new())
	ball = preload("res://world/ball.gd").new()
	add_child(audio)
	add_child(ball)
	for i in 22:
		var player = preload("res://world/athlete.gd").new()
		add_child(player)
		if mode == "player" and i == STAR and lineup.size() > STAR:
			var profile: Dictionary = lineup[STAR]
			style = int(profile.get("style",0))
			player.setup(0, 10, int(profile.get("skin",0)), int(profile.get("hair",0)), int(profile.get("boots",0)))
		else:
			player.setup(i / 11, i % 11 + 1)
		players.append(player)
		velocity.append(Vector3.ZERO)
		facing.append(forward(i))
		energy.append(1.0)
		cooldown.append(0.0)
	var pointer := CylinderMesh.new()
	pointer.top_radius = 0.23
	pointer.bottom_radius = 0.0
	pointer.height = 0.34
	cursor.mesh = pointer
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("cdff25")
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cursor.material_override = mat
	cursor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cursor)
	add_child(view)
	view.current = true
	kickoff(0)
	update_camera(1.0)

func forward(i: int) -> Vector3:
	return Vector3.RIGHT if i < 11 else Vector3.LEFT

func spot(i: int) -> Vector3:
	return players[i].position

func ground() -> Vector3:
	return Vector3(ball.position.x, 0, ball.position.z)

func say(words: String, seconds := 1.5):
	message = words
	notice = seconds

func kickoff(team: int):
	for i in 22:
		var p: Vector3 = SHAPE[i % 11] * forward(i).x
		if i % 11 == STAR:
			p.x = (-0.6 if i / 11 == team else -10.0) * forward(i).x
		players[i].position = p
		facing[i] = forward(i)
		players[i].basis = Basis.looking_at(facing[i])
		velocity[i] = Vector3.ZERO
		cooldown[i] = 0.0
	delay = 0.0
	controlled = STAR
	last_touch = -1
	give(team * 11 + STAR, Vector3.ZERO)
	say("Kick off")
	audio.cue("whistle")

func give(i: int, point: Vector3):
	shot_age = -1.0
	flagged.clear()
	exempt = false
	previous = last_touch if last_touch >= 0 and i / 11 == last_touch / 11 and i != last_touch else -1
	last_touch = i
	possession = i
	hold = 0.0
	target = -1
	flight = Vector3.ZERO
	ball.position = point + Vector3.UP * RADIUS
	if i < 11 and mode != "player":
		controlled = i

func nearest(team: int, point: Vector3, exclude := -1) -> int:
	var best := INF
	var pick := -1
	for i in range(team * 11 + 1, team * 11 + 11):
		if i == exclude:
			continue
		var d := spot(i).distance_squared_to(point)
		if d < best:
			best = d
			pick = i
	return pick

func _physics_process(dt: float):
	if over:
		return
	if Input.is_action_just_pressed("camera"):
		camera_name = "Chase" if camera_name == "Broadcast" else "Broadcast"
		update_camera(1.0)
	notice -= dt
	if notice <= 0:
		message = ""
	if delay > 0:
		delay -= dt
		if delay <= 0 and restart >= 0:
			kickoff(restart)
			restart = -1
		update_camera(dt)
		return
	minute += dt * 90 / DURATION
	if minute >= 90:
		minute = 90
		over = true
		audio.cue("whistle")
		finished.emit(home, away, goals, assists)
		return
	if minute >= 45 and not second_half:
		second_half = true
		for i in 22:
			energy[i] = minf(1, energy[i] + 0.35)
		stop_play("Half time", 1)
		return
	var stick := Input.get_vector("left", "right", "up", "down")
	aim = Vector3(stick.x, 0, stick.y)
	if camera_name == "Chase":
		aim = Vector3(-stick.y, 0, stick.x)
	if mode != "player" and Input.is_action_just_pressed("switch") and possession != controlled:
		controlled = nearest(0, ground(), controlled)
	if shot_age >= 0:
		shot_age += dt
	for team in 2:
		var exclude := controlled if team == 0 and spot(controlled).distance_to(ground()) > 5 else -1
		chase[team] = nearest(team, ground() + flight.slide(Vector3.UP) * 0.25, exclude)
		pressure[team] = -1
		if mentality(team) > 0 and possession >= 0 and possession / 11 != team:
			pressure[team] = nearest(team, ground(), chase[team])
	if possession >= 0:
		time_on_ball[possession / 11] += dt
		hold += dt
		if hold > 1.0:
			exempt = false
		decide()
	for i in 22:
		move_player(i, dt)
	resolve_contacts()
	move_ball(dt)
	stamina = energy[controlled]
	update_camera(dt)

# The visitors adjust to the score late on. Home tactics remain under human control.
func mentality(team: int) -> int:
	if team == 0:
		return strategy
	return signi(home - away) if minute > 68 else 0

func decide():
	var i := possession
	if i == controlled:
		if Input.is_action_just_pressed("shoot"):
			shoot(i)
		elif Input.is_action_just_pressed("pass_ball") or Input.is_action_just_pressed("lob"):
			pass_to(i, receiver(i), Input.is_action_just_pressed("lob"))
		return
	if i < 11 and mode == "player" and Input.is_action_just_pressed("pass_ball"):
		pass_to(i, STAR, spot(i).distance_to(spot(STAR)) > 24)
		return
	if hold < 0.35:
		return
	var distance := spot(i).distance_to(forward(i) * 52.5)
	if distance < 17 or (distance < 23 + mentality(i/11) * 2 and hold > 1.3):
		shoot(i)
		return
	var opponent: int = chase[1 - i / 11]
	var pressured := spot(i).distance_to(spot(opponent)) < 3.3
	if pressured or hold > 3.0 or i % 11 == 0:
		var j := receiver(i)
		if pressured or i % 11 == 0 or (spot(j) - spot(i)).dot(forward(i)) > 1 or hold > 5:
			pass_to(i, j, spot(i).distance_to(spot(j)) > 27)

func receiver(i: int) -> int:
	var best := -INF
	var selected := -1
	var limit_x := offside_line(i)
	var team := i / 11
	for j in range(team * 11 + 1, team * 11 + 11):
		if i == j:
			continue
		if i != controlled and not exempt and spot(j).dot(forward(i)) > limit_x:
			continue
		var offset := spot(j) - spot(i)
		var score := offset.dot(forward(i)) * (0.5 + mentality(team) * 0.22) - absf(offset.length() - 14) * 0.55
		if i == controlled and aim.length() > 0.2:
			score += 40 * offset.normalized().dot(aim.normalized())
		for k in range((1-team)*11, (1-team)*11+11):
			var line := Geometry3D.get_closest_point_to_segment(spot(k), spot(i), spot(j))
			score -= maxf(0, 2.5 - line.distance_to(spot(k))) * 3
		if score > best:
			best = score
			selected = j
	return selected if selected>=0 else nearest(team,ground(),i)

func pass_to(i: int, j: int, lob: bool):
	passes[i / 11] += 1
	target = j
	var offset := spot(j) - ground()
	offset += velocity[j] * minf(0.7, offset.length() / 22)
	var speed := clampf(10 + offset.length() * 0.49, 11, 32)
	if i == STAR and style == 0:
		# Playmaker: zip ground passes through gaps and adjust the lead.
		speed *= 1.15
		if not lob:
			offset -= velocity[j] * 0.08
	var lift := 0.4
	if lob:
		var duration := clampf(offset.length() / 17, 1.0, 2.25)
		speed = offset.length() / duration * 1.06
		lift = duration * 4.9
	release(i, offset.normalized() * speed + Vector3.UP * lift)

func shoot(i: int):
	shot_age = 0.0
	shots[i / 11] += 1
	var side := randf_range(-3.4, 3.4)
	if i == controlled:
		var error := 0.18 if style == 1 and i == STAR else 0.55
		var keeper_z := spot(11).z
		if absf(aim.z) < 0.1:
			side = (-2.1 if keeper_z >= 0 else 2.1) + randf_range(-error, error)
		else:
			side = aim.z * 3.05 + randf_range(-error, error)
	elif absf(spot((1 - i/11) * 11).z) > 0.75:
		side = -signf(spot((1 - i/11) * 11).z) * randf_range(1.7, 3.7)
	var offset := forward(i) * 52.5 + Vector3.BACK * side - ground()
	var speed := 25.0 + (rating * 0.06 if i == controlled else 0.0)
	if i == STAR and style == 1:
		speed += 2.8
	var duration := maxf(0.15, offset.length() / speed)
	var lift := minf(8.0, randf_range(0.35, 1.65) / duration + 4.9 * duration)
	release(i, offset.normalized() * speed + Vector3.UP * lift)

func release(i: int, impulse: Vector3):
	audio.cue("kick")
	if not exempt:
		var line := offside_line(i)
		for j in range(i/11*11, i/11*11+11):
			if j != i and spot(j).dot(forward(i)) > line:
				flagged.append(j)
	exempt = false
	flight = impulse
	possession = -1
	cooldown[i] = clampf(impulse.length() / 40, 0.24, 0.48)

func destination(i: int) -> Vector3:
	var team := i / 11
	var attack := forward(i)
	var p := ground()
	if possession == i:
		return attack * 53
	if i % 11 == 0:
		# Delay reading a shot, then move laterally to its projected crossing.
		if shot_age >= 0 and flight.dot(attack) < -1:
			if shot_age < 0.22:
				return spot(i)
			var eta := clampf((spot(i).x-p.x)/flight.x, 0, 0.5)
			return Vector3(spot(i).x,0,clampf(p.z + eta * flight.z,-3.6,3.6))
		if possession < 0 and p.dot(attack) < -40 and absf(p.z) < 8:
			return p + flight.slide(Vector3.UP) * 0.15
		return -attack * 50 + Vector3.BACK * clampf(p.z * 0.42, -3, 3)
	if i == pressure[team]:
		return p - attack * 2.8
	if i == target or (chase[team] == i and (possession < 0 or possession / 11 != team)):
		return p + flight.slide(Vector3.UP) * 0.19
	var shape: Vector3 = SHAPE[i % 11] * attack.x
	var push := mentality(team) * 4.0
	var attacking := last_touch >= 0 and last_touch / 11 == team
	shape.x += p.x * 0.62 + attack.x * (push + (16.0 if attacking else 0.0))
	shape.z += p.z * 0.31
	if i % 11 >= 8 and attacking and p.dot(attack) > 25:
		shape.z *= 0.55
	if attacking and i % 11 >= 8 and possession >= 0:
		shape.x = attack.x * minf(shape.dot(attack),offside_line(i)-0.65)
	if not attacking and i % 11 <= 4:
		shape.z *= 0.72
		# Cover the corresponding forward while keeping the line compact.
		if shape.dot(attack) < -26:
			var winger: int = (1-team) * 11 + [10, 9, 9, 8][i%11-1]
			shape.z = lerpf(shape.z, spot(winger).z, 0.32)
		shape.x = attack.x * maxf(-44, shape.dot(attack))
	return shape

func move_player(i: int, dt: float):
	cooldown[i] -= dt
	var drive := aim if i == controlled else (destination(i) - spot(i)).limit_length()
	var sprint: bool = Input.is_action_pressed("sprint") if i == controlled else i == chase[i/11] or i == target
	sprint = sprint and energy[i] > 0.08 and drive.length_squared() > 0.1
	energy[i] = clampf(energy[i] + dt * (-0.078 if sprint else 0.037), 0, 1)
	var speed := 8.4 if sprint else 6.0
	if lineup.size()==22:
		speed += (float(lineup[i].rating)-70)*0.024
	if i == controlled:
		speed += (rating - 60) * 0.029
	if i == STAR and style == 2 and sprint:
		speed += 1.05
	if i == possession:
		speed *= 0.94
	velocity[i] = velocity[i].move_toward(drive * speed, 25 * dt)
	players[i].position += velocity[i] * dt
	var look := velocity[i] if velocity[i].length() > 0.4 else (ground() - spot(i) if i != possession else facing[i])
	if look.length_squared() > 0.001:
		var yaw := lerp_angle(players[i].rotation.y, atan2(-look.x, -look.z), minf(1, 13*dt))
		players[i].rotation.y = yaw
		facing[i] = -players[i].basis.z
	players[i].animate(velocity[i].length(), dt, cooldown[i] > 0.16)

func resolve_contacts():
	for i in 22:
		for j in range(i):
			var offset := spot(i) - spot(j)
			if offset.length_squared() < 0.64:
				var shift := offset.normalized() * (0.8 - offset.length()) * 0.5
				players[i].position += shift
				players[j].position -= shift
	for i in 22:
		players[i].position = spot(i).clamp(Vector3(-52,0,-33.8), Vector3(52,0,33.8))
		if possession < 0 or hold < 0.48 or possession / 11 == i / 11 or cooldown[i] > 0:
			continue
		var manual := i == controlled and Input.is_action_just_pressed("tackle")
		var reach := 2.05 if manual else (1.5 if i % 11 == 0 else 0.94)
		var relative := spot(i) - spot(possession)
		var trailing := relative.dot(facing[possession]) < -0.65
		var closing := (velocity[i] - velocity[possession]).dot(facing[possession])
		var reckless := i != controlled and closing > 4.5 and velocity[i].length() > 7.2
		if (manual or reckless) and relative.length() < 1.35 and trailing:
			award_foul(i)
			return
		if ground().distance_to(spot(i)) < reach:
			give(i, ground())

func award_foul(offender: int):
	var taker := possession
	var at := spot(taker)
	fouls[offender / 11] += 1
	var attack := forward(taker)
	var penalty := at.dot(attack) >= 36 and absf(at.z) < 20.16
	if penalty:
		at = attack * 41.5
	for i in 22:
		if i == taker:
			continue
		if penalty and i == (1 - taker / 11) * 11:
			players[i].position = -forward(i) * 52
		elif penalty and spot(i).dot(attack) > 32:
			players[i].position.x = attack.x * (31 - i % 5)
		elif i / 11 != taker / 11 and spot(i).distance_to(at) < 9.15:
			players[i].position = at + (spot(i)-at).normalized() * 9.2
		players[i].position = spot(i).clamp(Vector3(-52,0,-33.8), Vector3(52,0,33.8))
		velocity[i] = Vector3.ZERO
	players[taker].position = at - attack * 0.65
	velocity[taker] = Vector3.ZERO
	facing[taker] = attack
	last_touch = -1
	give(taker, at)
	delay = 1.25
	say("Penalty" if penalty else "Free kick", 2.0)
	audio.cue("whistle")

func move_ball(dt: float):
	var before := ground()
	var origin := ball.position
	if possession >= 0:
		var point := spot(possession) + facing[possession] * 0.77
		ball.position = ball.position.move_toward(point + Vector3.UP * RADIUS, dt * 13)
	else:
		flight.y -= 9.81 * dt
		flight *= exp(-0.065 * dt)
		ball.position += flight * dt
		if ball.position.y < RADIUS:
			ball.position.y = RADIUS
			flight.y = -flight.y * 0.53 if flight.y < -1.0 else 0.0
			flight = flight.move_toward(Vector3.ZERO, dt * 3.3)
	rebound(origin)
	var travel := ground() - before
	if travel.length_squared() > 0.00001:
		ball.rotate(Vector3.UP.cross(travel).normalized(), travel.length() / RADIUS)
	if absf(ball.position.x) > 52.5 or absf(ball.position.z) > 34:
		boundary()
	elif possession < 0:
		for i in 22:
			var keeper := i % 11 == 0 and spot(i).dot(forward(i)) < -36
			var reach := 1.15 if keeper else (0.59 if flight.length() > 24 else 0.96)
			if cooldown[i] <= 0 and ground().distance_to(spot(i)) < reach and ball.position.y < (2.25 if keeper else 1.12):
				if keeper and shot_age >= 0 and last_touch / 11 != i / 11:
					saves[i / 11] += 1
					say("SAVE!")
					if flight.length() > 18 and ground().distance_to(spot(i)) > 0.68:
						# Fingertip parry: the ball stays live for a follow-up.
						var side := 1 if ball.position.z > spot(i).z else -1
						flight = forward(i) * 4 + Vector3(0,2,side * 9)
						cooldown[i] = 0.38
						last_touch = i
						shot_age = -1.0
						audio.cue("kick")
						break
				if i in flagged:
					var other := nearest(1-i/11,ground())
					players[other].position = ground()
					last_touch = -1
					give(other,ground())
					delay = 1.0
					say("Offside")
					audio.cue("whistle")
				else:
					give(i, ground())
				break

func stop_play(text: String, team: int):
	delay = 2.0
	restart = team
	say(text, delay)

func boundary():
	var p := ground()
	var team := 1 - last_touch / 11
	var label := "Throw in"
	if absf(p.x) > 52.5:
		var defending := 1 if p.x > 0 else 0
		if absf(p.z) < 3.66 and ball.position.y < 2.44:
			home += defending
			away += 1 - defending
			if defending == 1:
				goals += int(last_touch == STAR)
				assists += int(previous == STAR and last_touch < 11)
			audio.cue("crowd")
			stop_play("GOAL!", defending)
			return
		if defending == team:
			p = -forward(team) * 47
			label = "Goal kick"
		else:
			p = Vector3(signf(p.x)*51,0,signf(p.z)*33)
			label = "Corner"
	else:
		p = p.clamp(Vector3(-51,0,-33), Vector3(51,0,33))
	var i := team * 11 if label == "Goal kick" else nearest(team, p)
	players[i].position = p
	facing[i] = -p.normalized()
	velocity[i] = Vector3.ZERO
	last_touch = -1
	give(i, p)
	exempt = true
	delay = 0.85
	say(label)

func update_camera(dt: float):
	cursor.position = spot(controlled) + Vector3.UP * 2.32
	var focus := ground().lerp(spot(controlled), 0.33)
	var location := Vector3(clampf(focus.x * 0.86,-47,47), 22, minf(38, focus.z + 28))
	view.fov = 48
	if camera_name == "Chase":
		focus = spot(controlled).lerp(ground(), 0.14)
		location = spot(controlled) + Vector3(-12,7,0)
		location.x = maxf(location.x,-57)
		view.fov = 64
	view.position = view.position.lerp(location, minf(1.0, dt * 5))
	view.look_at(focus)

# Record positions when the ball is played. Penalize only on reception.
func offside_line(i: int) -> float:
	var first := -INF
	var second := -INF
	var start := (1-i/11)*11
	for k in range(start,start+11):
		var depth := spot(k).dot(forward(i))
		if depth > first:
			second = first
			first = depth
		elif depth > second:
			second = depth
	return maxf(0.0,maxf(second,ground().dot(forward(i))))

# Sweep the ball centre against the three goal frame segments.
func rebound(origin: Vector3):
	if absf(ball.position.x)<51.7 or absf(ball.position.z)>4.5 or possession>=0:
		return
	var x := signf(ball.position.x)*52.5
	var a := Vector3(x,2.44,-3.66)
	var b := Vector3(x,2.44,3.66)
	for pair in [[a,b],[a,Vector3(x,0,-3.66)],[b,Vector3(x,0,3.66)]]:
		var near := Geometry3D.get_closest_points_between_segments(origin,ball.position,pair[0],pair[1])
		if near[0].distance_to(near[1]) < 0.17:
			var normal := (origin-Geometry3D.get_closest_point_to_segment(origin,pair[0],pair[1])).normalized()
			if flight.dot(normal) < 0:
				flight = flight.bounce(normal)*0.72
				ball.position = origin+normal*0.02
				audio.cue("kick")
				return

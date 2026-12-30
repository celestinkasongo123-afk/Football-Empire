extends "res://world/ball.gd"

const STEP := .36
const RELEASE := .32
var clock := 0.0
var when := 0.0
var side := 1.0
var roll := 0.0

func reset(player) -> void:
	clock = 0.0
	when = STEP
	side = player.kicking_leg*2-1
	roll = 0.0
	visible = false

func _guide(player,spot: Vector3,left: float,foot: int) -> void:
	player.touch_foot = foot
	player.touch_at = player.transform*spot
	player.touch_way = -player.basis.z
	player.touch_in = left

func dribble(player,delta: float,pace: float) -> void:
	visible = true
	clock += delta
	if clock >= when:
		when += STEP*ceilf((clock-when+.00001)/STEP)
		side = -side
	var left := when-clock
	var t := 1.0-left/STEP

	var lead := .54+.64*t*(1.0-t)
	var offset := side*lerpf(-.11,.11,smoothstep(0.0,1.0,t))
	var at := Vector3(offset,RADIUS+.012*sin(PI*t),-lead)
	if left < .105:
		if not player.touch_at.is_finite(): player.touch_foot = -1
		_guide(player,Vector3(.11*side,RADIUS,-.54),left+delta,player.touch_foot)
	roll = (clock*pace+lead-.54)/RADIUS
	_place(player,at)
	player.gaze = position

func shoot(player,delta: float,next_action: float) -> void:
	var active: bool = player.event == "strike"
	var t: float = player.elapsed+delta-player.HITS.strike if active else -next_action-RELEASE
	visible = (active and t < .26) or (not active and next_action <= .6)
	if not visible:
		player.gaze = Vector3.INF
		return
	var at := Vector3(side*.125,RADIUS,-.47)
	if t <= 0.0:
		roll = 0.0
		if active: _guide(player,at,delta-t,player.kicking_leg)
	else:
		at += Vector3(side*.64*t,4.6*t-4.905*t*t,-14.0*t)
		roll = -15.0*t
	_place(player,at)
	player.gaze = position

func _place(player,at: Vector3) -> void:
	transform = player.transform*Transform3D(Basis(Vector3.RIGHT,-roll),at)

extends "res://game/match.gd"

# Reuse the same players, flight, receiving, shot and keeper code as an exhibition.
signal session_complete(deliveries: int, scored: int)
const WIDTHS = [17,23,29,33]
const ATTEMPTS = 8
var attempt := 0
var deliveries := 0
var waiting := true
var seconds := 0.0
var delivered := false
var crosser := 8
var initial_completed := 0
var sent := false
var lone := false	# the same player crosses from both sides

func _ready():
	sets.enabled = false
	super()
	next_ball()

func next_ball():
	if attempt == ATTEMPTS:
		over = true
		session_complete.emit(deliveries,home)
		return
	if attempt:
		restart = -1
		for row in stats:
			row.reds = 0
			row.yellows = 0
		for player in players:
			player.visible = true
		energy.fill(1.0)
		kickoff(0)
		var zoom = rig.zoom
		rig = preload("res://game/cameras.gd").new()
		rig.zoom = zoom
	var side = -1 if attempt%2==0 else 1
	crosser = 8 if side<0 or lone else 10
	if lone and side>0: players[10].position = Vector3(-3,0,-22)
	players[crosser].position = Vector3(31,0,WIDTHS[attempt/2]*side)
	players[9].position = Vector3(39,0,0)
	players[13].position = Vector3(46,0,-10*side)
	facing[crosser] = (spot(9)-spot(crosser)).normalized()
	players[crosser].basis = Basis.looking_at(facing[crosser])
	give(crosser,spot(crosser))
	initial_completed = stats[crosser].completed
	attempt += 1
	waiting = true
	delivered = false
	sent = false
	seconds = 0
	message = ""
	update_camera(1.0)

# Keep the penalty area in shot, not only the player on the wing.
func update_camera(dt:float):
	rig.anchor = Vector3(50,.65,-2)
	rig.hold = .68
	super(dt)

func _physics_process(dt:float):
	if over:
		return
	if waiting:
		if not Input.is_action_just_pressed("lob") and Input.get_vector("left","right","up","down").length()<.2:
			if Input.is_action_just_pressed("camera"):
				rig.cycle(self)
			return
		waiting = false
	seconds += dt
	if seconds>=7.0 or (delay>0 and delay<=dt):
		next_ball()
		return
	super(dt)
	if lofted and last_touch==crosser and spin!=0:
		sent = true
	if sent and not delivered and stats[crosser].completed>initial_completed:
		deliveries += 1
		delivered = true
	if not lofted:
		sent = false

func staffed() -> bool: return false

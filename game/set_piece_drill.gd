extends "res://game/match.gd"
## Training ground: eight dead balls in a row against a full side, with the same
## wall, goalkeeper and ball as in a match.

signal session_complete(first: int, scored: int)
const ATTEMPTS := 8
const SPOTS := {
	"free":[[24.5,0],[22,-7],[24,8],[27,-3],[21,11],[26,-10],[28.5,4],[20,0]],
	"corner":[[0,1],[0,-1],[0,1],[0,-1],[0,1],[0,-1],[0,1],[0,-1]]}
var job := "free"
var attempt := 0
var first := 0	# shots on target, or corners met by a team mate
var pause := 0.0
var taken := false
var counted := false

func _ready():
	super()
	box.set_process(false)
	moment.connect(_note)
	next_ball()

func _note(kind: String, i: int) -> void:
	if counted or not taken: return
	if job == "corner":
		if kind == "shot" and i < 11: counted = true
	elif kind in ["goal","save","gather"]: counted = true
	if counted: first += 1

func next_ball():
	if attempt == ATTEMPTS:
		over = true
		session_complete.emit(first,home)
		return
	restart = -1
	for row in stats:
		row.reds = 0
		row.yellows = 0
	for player in players: player.visible = true
	energy.fill(1.0)
	kickoff(0)
	beyond = -1.0
	message = ""
	minute = 10
	var spot := Vector3(41.5,0,0)
	if job == "corner": spot = Vector3(52.1,0,33.6*SPOTS.corner[attempt][1])
	elif job == "free":
		var row: Array = SPOTS.free[attempt]
		spot = Vector3(52.5-sqrt(row[0]*row[0]-row[1]*row[1]),0,row[1])
	sets.clear()
	sets.begin(job,0,spot)
	attempt += 1
	taken = false
	counted = false
	pause = 0.0
	delay = .25

func _physics_process(dt: float):
	if over: return
	super(dt)
	if over or sets.kind != "": return
	taken = true
	pause += dt
	# A moment to see where it went, longer after a goal.
	if pause > (3.4 if message == "GOAL!" else 1.5 if sets.live <= 0 and beyond <= 0 else 5.5): next_ball()

func staffed() -> bool: return false

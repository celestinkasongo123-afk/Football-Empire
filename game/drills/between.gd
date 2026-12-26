extends "res://game/drills/session.gd"
## What all drills between the posts share: you stand in the goal in the west, the camera is
## behind you, and somebody in a bib wants to score.

const Gloves = preload("res://game/gloves.gd")
var stopped := 0	# saves so far
var firm := 0	# of them held
var had := [0,0,0,0]	# saves, punches, smothers and claims before this try
var since := 0.0

func _init():
	STAR = 0
	controlled = 0
	camera_name = Gloves.VIEW

func _ready():
	super()
	role_slot = 0

func _count() -> Array:
	var row: Dictionary = stats[0]
	return [int(row.saves),int(row.punches),int(row.smothers),int(row.claims)]

## Everything back to the start of a try. You only move when you are far out.
func _afresh() -> void:
	sets.clear()
	sets.view = {}
	gloves.clear()
	breaks.clear()
	delay = 0.0
	restart = -1
	had = _count()
	since = 0.0
	ball.visible = true
	if spot(0).distance_to(Vector3(-51,0,0)) > 2.5: set_down(0,Vector3(-51,0,0))
	if "event" in players[0]: players[0].event = ""

## Off target: that was nobody's work, and there is another one.
func _again(words: String) -> void:
	if phase != "live": return
	award(0,words)
	attempt -= 1
	phase = "after"
	rest = .9

func _step(dt: float) -> void: since += dt

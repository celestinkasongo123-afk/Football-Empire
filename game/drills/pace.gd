extends "res://game/drills/session.gd"
## Six lamps in a ring. Touch the one that is lit, forty seconds long.

const MIDDLE := Vector3(12,0,0)
const WIDE := 7.6
var lit := -1
var since := 0.0
var fastest := 99.0
var metres := 0.0

func _init():
	kind = "pace"
	crew = [9]
	limit = 40.0

func _build() -> void:
	for k in 6: gear.lamp(MIDDLE+Vector3(cos(TAU*k/6),0,sin(TAU*k/6))*WIDE)
	rig.anchor = MIDDLE+Vector3.UP*.65
	rig.hold = .9

func _turn() -> void:
	set_down(STAR,MIDDLE,MIDDLE+Vector3.RIGHT)
	_light()

func _light() -> void:
	var from := lit
	while lit == from or from >= 0 and gear.lamps[lit].at.distance_to(gear.lamps[from].at) < WIDE*1.1: lit = flair.randi()%6
	gear.light(lit)
	since = 0.0
	hide_ball(gear.lamps[lit].at)

func _step(dt: float) -> void:
	hide_ball(gear.lamps[lit].at)
	since += dt
	# Short breaks between two sprints bring more back than in a match.
	energy[STAR] = minf(fresh,energy[STAR]+.028*dt)
	if spot(STAR).distance_to(gear.lamps[lit].at) < 1.0:
		fastest = minf(fastest,since)
		audio.cue("bounce2")
		award(1,"",true)
		flash.text = "%.1f s"%since
		_light()

func boundary(): pass

func _end() -> void:
	facts = [["Fastest lamp","%.1f s"%fastest if fastest < 90 else "–"],["Metres",str(roundi(stats[STAR].distance))],["Sprinted","%d m"%roundi(stats[STAR].sprint_distance)]]
	super()

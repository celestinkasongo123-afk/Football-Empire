extends RefCounted
## The rest of the match without you. Nothing is made up: the same match goes on, many times
## faster and unseen, and the computer plays for you as well. You can come back at any time.

const LENGTH := 180.0	# a whole match is not longer than this while it runs by itself
const DT := 1.0/60.0

var g	# the match
var on := false
var mode := ""	# what the match was before
var _span := 0.0
var _pictures := true

func _init(game) -> void: g = game

func begin() -> void:
	if on or g.over: return
	on = true
	mode = g.mode
	_span = g.duration_seconds
	g.mode = "ai"
	g.duration_seconds = minf(_span,LENGTH)
	g.controlled = -1
	g.call_kind = ""
	g.footwork.clear()
	g.gloves.clear()
	g.audio.muted = true
	var man = g.get_node_or_null("Photographer")
	if man:
		_pictures = man.active
		man.active = false
	_sleep(g,true)

## Everything as it was. Called when you come back, and before the final whistle is reported.
func end() -> void:
	if not on: return
	on = false
	g.mode = mode
	g.duration_seconds = _span
	g.audio.muted = false
	g.highlight = ""
	g.footwork.clear()
	g.gloves.clear()
	var man = g.get_node_or_null("Photographer")
	if man: man.active = _pictures
	_sleep(g,false)
	if mode == "player" and not g.stats[g.STAR].reds: g.controlled = g.STAR
	else:
		var near: int = g.possession if g.possession > 0 and g.possession < 11 else g.nearest(0,g.ground(),0)
		g.controlled = near if near >= 0 else g.at_slot(0,g.CENTRE)
	g.rig.forget()
	g.update_camera(1.0)

## Players, referees and whoever warms up.
func _sleep(node: Node, yes: bool) -> void:
	for p in node.get_children():
		if "asleep" in p:
			p.asleep = yes
			if not yes: p.event = ""
		elif p.get_child_count() > 0: _sleep(p,yes)

## Plays on for that many milliseconds of computing. Returns whether something has happened
## that deserves a look: a goal or the break.
func run(budget: int) -> bool:
	var stop := Time.get_ticks_msec()+budget
	var goals: int = g.home+g.away
	var half: bool = g.second_half
	while on and not g.over and Time.get_ticks_msec() < stop:
		step()
		if g.home+g.away != goals or g.second_half != half: return true
	return false

func step() -> void:
	g.controlled = -1
	# Nobody watches them celebrate.
	g.delay = minf(g.delay,.25)
	g.play_step(DT)

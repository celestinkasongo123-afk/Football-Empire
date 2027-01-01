extends RefCounted
## The rest of the match without you. Nothing is made up: the same match goes on, many times
## faster and unseen, and the computer plays for you as well. You can come back at any time.

const LENGTH := 180.0	# a whole match is not longer than this while it runs by itself
const DT := 1.0/60.0

var g	# the match
var on := false
var mode := ""	# what the match was before
var _span := 0.0
var moments := false	# stops when something happens for the created player
var count := 0	# how many there have been
var since := -9.0	# minute of the last one
var _quiet := 0.0
var _played := 0.0
var _goals := 0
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

# ---- key moments ----

const PAUSE := 2.5	# minutes of the match between two of them
const ENOUGH := 1.1	# seconds after it is over
const LONGEST := 14.0	# seconds without the ball at their feet

func _guards() -> bool: return g.STAR == 0 or g.slot_for(g.STAR) <= 5

## What calls for the created player right now, or nothing.
func calls() -> String:
	if mode != "player" or g.over or g.stats[g.STAR].reds or g.tackles.down(g.STAR) or g.delay > 0.0 or g.breaks.waiting(): return ""
	if g.sets.kind != "": return "The ball is yours" if g.sets.team == 0 and g.sets.taker == g.STAR else "Penalty against you" if g.STAR == 0 and g.sets.kind == "penalty" and g.sets.team == 1 else ""
	if g.minute < since+PAUSE or g.minute >= g.whistle.limit()-.5 or g.sets.live > 0.0 or g.throw_in: return ""
	var ball: Vector3 = g.ground()
	if _guards():
		if g.possession >= 11 and ball.x < (-13.0 if g.STAR == 0 else -11.0) and (g.STAR == 0 or g.spot(g.STAR).distance_to(ball) < 27.0): return "They are coming"
	if g.STAR == 0: return ""
	var comes: bool = g.possession < 0 and g.target == g.STAR and g.last_touch >= 0 and g.last_touch < 11
	if (g.possession == g.STAR or comes) and g.spot(g.STAR).x > (20.0 if _guards() else 4.0): return "Your moment"
	return ""

func start() -> void:
	count += 1
	_quiet = 0.0
	_played = 0.0
	_goals = g.home+g.away

## True when the moment is over and the match can run on.
func past(dt: float) -> bool:
	if g.over: return false
	if g.home+g.away != _goals: return g.delay <= .6
	if g.sets.kind != "" and (g.sets.taker == g.STAR or g.sets.kind == "penalty"): return false
	_played += dt
	var i: int = g.possession
	if i == g.STAR and (g.STAR != 0 or not g.keeper_holds()): _played = 0.0
	var x: float = g.ground().x
	var done: bool = g.breaks.waiting() or g.delay > 0.0 or g.sets.kind != ""
	if _guards() and x < 0.0: done = done or i >= 0 and i < 11 and i != g.STAR or g.STAR == 0 and g.keeper_holds()
	else: done = done or i >= 11 or i >= 0 and i != g.STAR and x < 0.0
	_quiet = _quiet+dt if done else 0.0
	return _quiet > ENOUGH or _played > LONGEST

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
	if g.sets.kind != "" and g.sets.taker == g.controlled:
		# Now it is aimed by hand.
		g.sets._aim_first()
		g.sets._camera()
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
		if moments and calls() != "": return true
		if g.home+g.away != goals or g.second_half != half: return true
	return false

func step() -> void:
	g.controlled = -1
	# Nobody watches them celebrate.
	g.delay = minf(g.delay,.25)
	g.play_step(DT)

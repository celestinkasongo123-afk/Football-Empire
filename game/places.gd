extends RefCounted
## Where the created player plays, and moving to another position during a match.
##
## `role_slot` in match.gd decides about the spot on the pitch; whoever stood there takes
## the one that is left over. This remembers how long each position was played, because
## that is what somebody learns from.

const Roles = preload("res://career/roles.gd")
const WAIT := 6.0	# minutes between two changes
var g
var role := ""
var known := {}	# position to how well it is known, the ones that can be chosen
var since := 0.0
var spent := {}
var moved := -99.0
var less := 0.0

func _init(game): g = game

## `p` is the player as in the squad, `now` the position at kick-off.
func begin(p: Dictionary, now: String) -> void:
	role = now
	since = g.minute
	spent = {}
	known = {}
	for other in Roles.list(p): known[other] = Roles.know(p,other)
	if not known.has(now): known[now] = Roles.know(p,now)
	less = _less(now)

static func _less_of(much: float) -> float: return (100.0-much)*.07
func _less(where: String) -> float: return _less_of(known.get(where,100.0))

func active() -> bool: return (g.mode == "player" or g.ahead.on and g.ahead.mode == "player") and role != "" and g.STAR != 0

## The positions to choose from, the way they stand on the pitch.
func choices() -> Array: return Roles.LIST.filter(func(r): return known.has(r)) if active() else []

func why_not() -> String:
	if choices().size() < 2: return "No second position yet"
	if g.stats[g.STAR].reds: return "Sent off"
	if g.minute-moved < WAIT: return "Give it a few minutes"
	return ""

func move(to: String) -> bool:
	if to == role or not known.has(to) or why_not() != "": return false
	_close()
	role = to
	moved = g.minute
	g.role_slot = g.Development.role_slot(to)
	# Head and feet need a moment in a job that is not a habit yet.
	var now := _less(to)
	for id in ["passing","control","defending"]: g.attributes[g.STAR][id] = clampf(g.attributes[g.STAR][id]+less-now,1.0,99.0)
	less = now
	g.lineup[g.STAR].position = to
	g.say("You play as %s now"%Roles.words(to),2.4)
	return true

func _close() -> void:
	spent[role] = float(spent.get(role,0.0))+maxf(0.0,g.minute-since)
	since = g.minute

## Minutes in each position so far.
func book() -> Dictionary:
	var out := spent.duplicate()
	out[role] = float(out.get(role,0.0))+maxf(.1,g.minute-since)
	return out

## Somebody who is still learning sees on the little map where the coach wants them.
func guide() -> bool: return active() and float(known.get(role,100.0)) < Roles.HOME and g.possession != g.STAR and g.sets.live <= 0 and g.sets.kind == ""

func spot() -> Vector3: return g.station(g.STAR)

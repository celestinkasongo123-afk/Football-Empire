extends "res://game/drills/finishing.gd"
## Eight crosses to be met in the air. Somebody in a bib jumps along from the fifth on.

const WINGS := [-1,1,-1,1,1,-1,1,-1]
const SPOTS := [[41,2],[41,-2],[39,3],[42,-3],[41,1],[41,-1],[39,-3],[40,3]]
const MARKER := 14
var aloft := false
var heads := 0

func _init():
	kind = "heading"
	crew = [8,9,10,11,MARKER]
	attempts = 8

func _build() -> void:
	rig.anchor = Vector3(47,.65,0)
	rig.hold = .5

func _turn() -> void:
	var side: float = WINGS[attempt]
	server = 8 if side < 0 else 10
	set_down(8,Vector3(43,0,-26),Vector3(41,0,0))
	set_down(10,Vector3(43,0,26),Vector3(41,0,0))
	set_down(STAR,Vector3(SPOTS[attempt][0]-4,0,SPOTS[attempt][1]),spot(server))
	set_down(11,Vector3(50.6,0,0))
	var marked := attempt >= 4
	stats[MARKER].reds = 0 if marked else 1
	players[MARKER].visible = marked
	set_down(MARKER,Vector3(43,0,SPOTS[attempt][1]*.5) if marked else AWAY,spot(server))
	hand(server)
	_aim(1.1 if attempt < 4 else 1.7)
	attempt += 1

func _station(i: int) -> Vector3:
	if i in [8,10]: return spot(i)
	# The marker goes to where the ball comes down, a step too late.
	if i == MARKER: return landing+Vector3(1.5,0,0) if target == STAR and lofted else spot(STAR)+Vector3(1.9,0,0)
	return Vector3.INF

func running_speed(i: int, sprint: bool, cautious: bool) -> float:
	return super(i,sprint,cautious)*(.72 if i == MARKER else 1.0)

func high() -> bool: return true

func count_shot(i: int, range_m: float, chance: float, how: String) -> void:
	aloft = i == STAR and (header or volley)
	heads += int(i == STAR and header)
	super(i,range_m,chance,how)

func _score(inside: bool) -> float: return (10 if aloft else 3)+(5 if inside else 0)

func _title(inside: bool) -> String: return ("Header" if shot_kind == "header" else "Volley" if air else "Goal, but along the grass")+(", lit corner" if inside else "")

func _taken(i: int, from: int, passed: bool) -> void:
	if i == MARKER: _done("Cleared",0)
	else: super(i,from,passed)

func _end() -> void:
	facts = [["Goals","%d of 8"%home],["In the lit corner",str(corners)],["Headers",str(heads)]]
	_close()

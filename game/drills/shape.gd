extends "res://game/drills/session.gd"
## Shadow play. The whole team stands on the pitch, the ball goes from place to place, and
## everybody moves with it. Be where your position belongs before the ring shows it.
##
## The places are the ones the match uses, see match.gd::station, so whatever is learned
## here is true on Saturday.

const Roles = preload("res://career/roles.gd")
# Where the ball goes, and whether it is ours.
const SCENES := [[Vector3(-30,0,4),true],[Vector3(-18,0,-22),true],[Vector3(2,0,20),true],[Vector3(12,0,-24),true],[Vector3(26,0,21),true],[Vector3(34,0,-19),true],[Vector3(20,0,2),true],[Vector3(-8,0,0),true],
	[Vector3(-36,0,16),false],[Vector3(-28,0,-21),false],[Vector3(-15,0,3),false],[Vector3(4,0,-21),false],[Vector3(10,0,16),false],[Vector3(26,0,0),false],[Vector3(-38,0,-4),false],[Vector3(-4,0,24),false]]
const ROLL := 1.5	# seconds the ball is on its way
const HELP := .72	# part of the time without the ring
const CLOSE := 2.3
const NEAR := 5.0
const FAR := 9.0
var role := ""	# set before the start, otherwise the position of the player
var halo := 0
var lit := false
var ours := true
var from := Vector3.ZERO
var to := Vector3.ZERO
var age := 0.0
var time := 5.0	# seconds for this scene
var early := -1.0	# when the place was found
var bearer := -1
var last := -1
var exact := 0
var alone := 0
var apart := 0.0

func _init():
	kind = "shape"
	crew = [0,1,2,3,4,5,6,7,8,9,10,13,14,16,18,19,20]
	attempts = 10

func _build() -> void:
	if role == "": role = lineup[STAR].get("position","AM") if lineup.size() > STAR else "AM"
	role_slot = Development.role_slot(role)
	halo = gear.halo()
	rig.hold = .9

func _turn() -> void:
	if attempt == 0:
		to = Vector3(-4,0,0)
		_scene(to,true)
		block.clear()
		for i in crew: set_down(i,_place(i),to)
	attempt += 1
	# Something that asks for a real run, but not across the whole pitch.
	var best := -1
	var least := INF
	for tries_left in 40:
		var k := flair.randi()%SCENES.size()
		if k == last: continue
		_scene(SCENES[k][0],SCENES[k][1])
		var way := _place(STAR).distance_to(spot(STAR))
		var off := absf(way-13.0)+(4.0 if SCENES[k][1] == ours and last >= 0 else 0.0)
		if off < least:
			least = off
			best = k
	last = best
	from = to
	to = SCENES[best][0]
	ours = SCENES[best][1]
	_scene(to,ours)
	time = clampf(2.0+_place(STAR).distance_to(spot(STAR))/6.2,3.1,5.8)
	age = 0.0
	early = -1.0
	lit = false
	bearer = _carrier()
	_scene(from,ours)
	flash = {"text":"%d of %d    %s"%[attempt,attempts,"Your team has it" if ours else "They have it"],"good":ours,"age":0.0}

func _scene(at: Vector3, own: bool) -> void:
	ball.position = at+Vector3.UP*RADIUS
	possession = -1
	target = -1
	flight = Vector3.ZERO
	last_touch = 7 if own else 18

## The one who plays the ball there: whoever is nearest, but not the user.
func _carrier() -> int:
	var best := -1
	for i in crew:
		if i == STAR or i%11 == 0 or (i < 11) != ours: continue
		if best < 0 or _place(i).distance_to(to) < _place(best).distance_to(to): best = i
	return best

func _place(i: int) -> Vector3:
	if i%11 == 0: return Vector3(-forward(i).x*(47.0-clampf(ground().dot(forward(i))+20.0,0,20)*.35),0,ground().z*.10)
	return station(i)

func _station(i: int) -> Vector3:
	if i == bearer and phase == "live": return ground()-forward(i)*1.1
	return _place(i)

func _step(dt: float) -> void:
	age += dt
	var t := smoothstep(0.0,1.0,age/ROLL)
	var at := from.lerp(to,t)
	var high := 0.0 if from.distance_to(to) < 24 else sin(t*PI)*4.0
	_scene(at,ours)
	ball.position.y += high
	for i in crew: cooldown[i] = 1.0
	energy[STAR] = maxf(energy[STAR],fresh*.55)
	var want := _place(STAR)
	apart = spot(STAR).distance_to(want)
	if age > ROLL*.8 and apart < CLOSE+.8 and early < 0: early = age
	if apart > NEAR: early = -1.0
	# Towards the end the ring helps.
	var help := age > time*HELP
	if help != lit:
		lit = help
		gear.light(halo if help else -1)
	gear.shift(halo,want if help else Vector3(0,-30,0))
	rig.anchor = spot(STAR).lerp(ball.position,.30)+Vector3.UP*.6
	if age >= time: _judge()

func _judge() -> void:
	var points := 7 if apart < CLOSE else 4 if apart < NEAR else 2 if apart < FAR else 0
	var own := early >= 0 and early < time*HELP and points == 7
	exact += int(points == 7)
	if own:
		alone += 1
		points = 12
	gear.light(halo)
	gear.shift(halo,_place(STAR))
	audio.cue("bounce2" if points >= 7 else "bounce1")
	_done("Seen it early" if own else "Right there" if points == 7 else "Nearly" if points == 4 else "%d metres off"%roundi(apart),2 if points >= 7 else 1 if points > 0 else 0,points,1.35)

func boundary(): pass
func _gone(_goal: bool, _east: bool) -> void: pass

func _end() -> void:
	facts = [["In the right place","%d of %d"%[exact,attempts]],["Without the ring",str(alone)],["Position",Roles.words(role).capitalize()]]
	super()

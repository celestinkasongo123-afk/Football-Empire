extends Node3D

signal finished(home: int, away: int, goals: int, assists: int)

# All distances in metres, velocities in metres per second. Team 0 attacks east.
const SHAPE = [
	Vector3(-49,0,0), Vector3(-26,0,-25), Vector3(-32,0,-9),
	Vector3(-32,0,9), Vector3(-26,0,25), Vector3(-18,0,-3),
	Vector3(-7,0,-9), Vector3(-12,0,11), Vector3(-3,0,-22),
	Vector3(-1,0,0), Vector3(-3,0,22)
]
var raining := false
var STAR := 9	# where the created player is in the line-up: 0 for a goalkeeper
const CENTRE = 9	# pitch spot of the centre forward
const Development = preload("res://career/development.gd")
const Styles = preload("res://game/styles.gd")
const Pace = preload("res://game/pace.gd")
const Marks = preload("res://career/marks.gd")
const WingPlay = preload("res://career/wing_play.gd")

## Play style of each side, see styles.gd.
var plans: Array[Dictionary] = [Styles.ALL.balanced,Styles.ALL.balanced]
var plan_keys := ["balanced","balanced"]
var wishes: Array[Dictionary] = [{},{}]	# for the wings, see career/wing_play.gd
var since_loss := [99.0,99.0]	# seconds since each side lost the ball
var swarm := [-1,-1]	# third player pressing the ball
var contain := [false,false]	# drops off instead of going to the ball

func set_style(team: int, key: String, wing := {}) -> void:
	plan_keys[team] = key if Styles.ALL.has(key) else "balanced"
	if not wing.is_empty(): wishes[team] = wing
	plans[team] = WingPlay.blend(Styles.plan(key),wishes[team])

## Highlights for automatic replays: what happened and how long to let it play.
var highlight := ""
var highlight_wait := 0.0
var highlight_span := 0.0	# seconds between the shot and the end of the scene
var last_shot := -1

signal scene_ready(kind: String, span: float)
## Something worth hearing about: kind and the player it belongs to. Sound and
## commentary listen, nothing in the match depends on them.
signal moment(kind: String, i: int)
## The picture changes to another camera in this very step. What was shown before can fade out.
signal melting
## The picture is going to jump in so many seconds: to a set piece or back to the middle.
signal cutting(seconds: float, side: int)
var shot_kind := ""
var shot_from := 0.0	# metres to goal when the last shot was struck
var carried_from := Vector3.ZERO	# where the carrier got the ball
var solo := 0.0
var strikes := []	# goals of the created player: distance, kind and the run before
var parried := 99.0	# seconds since the last save
var beyond := -1.0	# seconds a narrow miss keeps flying before the goal kick
var missed := false

func feature(kind: String, wait: float, age := shot_age) -> void:
	# The frame matters more than where the ball went afterwards.
	highlight = "post" if highlight == "post" and kind == "miss" else kind
	highlight_wait = wait
	highlight_span = clampf(maxf(age,0.0)+wait+1.15,1.8,5.6)

func _count_down(dt: float) -> void:
	if highlight == "": return
	highlight_wait -= dt
	if highlight_wait > 0: return
	var kind := highlight
	highlight = ""
	scene_ready.emit(kind,highlight_span)
const RADIUS = 0.11
var duration_seconds := 180.0

var audio = preload("res://game/audio.gd").new()
var box = preload("res://game/commentary.gd").new()
var sets = preload("res://game/set_pieces.gd").new(self)
var footwork = preload("res://game/footwork.gd").new(self)
var tackles = preload("res://game/tackles.gd").new(self)
var officials = preload("res://game/officials.gd").new(self)
var breaks = preload("res://game/restarts.gd").new(self)
var air = preload("res://game/air.gd").new(self)
var craft = preload("res://game/craft.gd").new(self)
var manners = preload("res://game/manners.gd").new(self)
var tricks = preload("res://game/tricks.gd").new(self)	# skill moves
var whistle = preload("res://game/whistle.gd").new(self)	# the watch of the referee
var instinct = preload("res://game/instinct.gd").new(self)	# when the computer shoots
var mind = preload("res://game/mind.gd").new(self)	# and what it does with the ball otherwise
var helpers = preload("res://game/support.gd").new(self)	# those around the one on the ball
var ahead = preload("res://game/ahead.gd").new(self)	# the rest of it without you
var guard = preload("res://game/guard.gd").new(self)	# how well everybody defends
var wings = preload("res://game/wings.gd").new(self)	# what to do with the ball out there
var assault = preload("res://game/attack.gd").new(self)	# who goes into the box and who stays wide
var elements = preload("res://game/elements.gd").new(self)	# wind, rain, snow and what they do
var habits = preload("res://game/habits.gd").new(self)	# what the others have learnt about you
var block = preload("res://game/block.gd").new(self)	# how the side without the ball stands
var netting = preload("res://game/netting.gd").new(self)	# the cloth of the goals
var changes = preload("res://game/changes.gd").new(self)	# who goes off and who comes on
var places = preload("res://game/places.gd").new(self)	# the position of the created player
var gloves = preload("res://game/gloves.gd").new(self)	# the goalkeeper when that is the user
var ricochet = preload("res://game/ricochet.gd").new(self)
var grass: Node3D	# blades that fly up and tracks of slides
var flagged: Array[int] = []
var exempt := false
var lineup: Array = []
var kits = preload("res://game/kits.gd").pair(0,1)
var style := -1
var shot_age := -1.0
var saves := [0, 0]
var fouls := [0, 0]
var marks := PackedInt32Array()
var mark_timer := 0.0
var touch_timer := 0.0
var touch_velocity := Vector3.ZERO
var touch_span := 0.2	# seconds between the last touch and the next
var pressure := [-1,-1]
var mode := "quick"
var rating := 70.0
var strategy := 0
var home := 0
var away := 0
var goals := 0
var assists := 0
var minute := 0.0
var stamina := 1.0
var controlled := STAR
var message := ""
var rig = preload("res://game/cameras.gd").new()
var camera_name := "Broadcast"
var players: Array[Node3D] = []
var ball: Node3D
var view := Camera3D.new()
var cursor := MeshInstance3D.new()
var velocity: Array[Vector3] = []
var facing: Array[Vector3] = []
var energy: Array[float] = []
var cooldown: Array[float] = []
var chase := [0, 0]
var possession := -1
var previous := -1
var rated := 0	# whose rating is worked out next
var builder := -1	# who found the one that played the last pass
var sender := -1	# who played the ball that is on its way, even if somebody else touches it
var shipped := {}	# the pass on its way: by, at, far, cross, through, thrown
var last_touch := -1
var target := -1
var flight := Vector3.ZERO
const AIR_DRAG := 0.16
const ROLLING := 5.5	# on dry grass
var ROLL_DECEL := ROLLING	# in the weather of the day, see elements.gd
const SPRINT_TOUCH := .72
const RUN_TOUCH := .64
const PASS_RANGE := 64.0
var rolling_pass := false
var lofted := false
var landing := Vector3.ZERO
var hold := 0.0
var delay := 0.0
var notice := 0.0
var restart := -1
var knockout := false
var friendly := false	# no cards, and defenders who do not mind
var ease := 0.0	# great matches ask for goals in a short time
var fresh := 1.0	# how much energy the created player can have today
var perks := {}	# abilities of the created player, each 0 to 1
var friend := -1	# slot of the closest team mate
var bond := 0.0	# how much team mates look for the created player, -1 to 1
var carry := [0,0]	# goals of the first leg, own side first
var extra_period := 0
var second_half := false
var over := false
var aim := Vector3.ZERO
var shots := [0, 0]
var passes := [0, 0]
var time_on_ball := [0.0, 0.0]
var lanes := [[0.0,0.0,0.0],[0.0,0.0,0.0]]	# seconds with the ball in the last third: left, middle, right
var role_slot: int = Development.PLACES[STAR]
var stats: Array[Dictionary] = []

func slot_for(i: int) -> int:
	return Development.place(i,STAR,role_slot) if i < 11 else Development.PLACES[i-11]

## The player of a team who stands at a pitch spot.
func at_slot(team: int, slot: int) -> int:
	for i in range(team*11,team*11+11):
		if slot_for(i) == slot: return i
	return team*11

var attributes: Array[Dictionary] = []
var added_time := 0	# minutes on the board, see whistle.gd
var spin := 0.0
var dip := 0.0	# extra pull downwards of a ball struck with topspin
var unset := 0.0	# how little time the goalkeeper had to get ready for the shot, 0 to about a quarter
var crowded := 1.0	# headers under pressure from a marker are harder to place
var veil := 0.0	# seconds a goalkeeper sees a shot later, through a wall
var sliding := 0.0
var slide_player := -1
var lead_target := Vector3.ZERO
var through := false
var dribble_rival := -1
var turnover := 0.0
var penalty_kick := false
var throw_in := false
var header := false
var volley := false
# A call for the ball stays open until it is answered, refused or forgotten.
const CALL_TIME := 3.5
var call_kind := ""
var call_age := 0.0
var alert: Array[bool] = []
var loose_by := -1
var falling := 0.0
var spot_ring := MeshInstance3D.new()
var next_mark: MeshInstance3D
var used_reserves: Array[int] = []
var incidents: Array[Dictionary] = []

## What everybody wears depends on how cold it is.
func _chill() -> Dictionary: return {"chill":get_meta("weather").temp} if has_meta("weather") else {}

func dress(player,i,profile):
	profile = profile.merged(_chill())
	if mode=="player" and i==STAR and lineup.size()>STAR:
		player.setup(0, 1 if i == 0 else 10, int(profile.get("skin",0)), int(profile.get("hair",0)), int(profile.get("boots",0)),profile,i == 0)
	else:
		player.setup(i / 11, i % 11 + 1,-1,-1,-1,profile,i%11==0)

func change_kits(pair):
	kits = pair
	for i in players.size():
		var profile = lineup[i] if i<lineup.size() else {}
		dress(players[i],i,profile.merged({"kit":kits[i/11]},true))

func prepare_player(i: int, profile: Dictionary):
	var base := float(profile.get("rating", rating if i == STAR else 70))
	var attrs := {}
	for key in ["pace","passing","finishing","defending","control","stamina"]:
		attrs[key] = clampf(float(profile.get(key,base))+(LEVELS[hardness][0] if i >= 11 and staffed() else 0),1.0,99.0)
	attrs.left = profile.get("foot","Right") == "Left"
	if i == 0 and STAR == 0 and mode == "player":
		# The six abilities of a goalkeeper, see keeper.gd. They do not shoot with their dives.
		attrs.merge({"diving":attrs.finishing,"handling":attrs.control,"reflexes":attrs.defending,"positioning":attrs.stamina,"kicking":attrs.passing})
		attrs.finishing = clampf(attrs.passing-28.0,30.0,60.0)
		attrs.stamina = 76.0
	attributes.append(attrs)
	tricks.enrol(i,profile)
	var row := {"minutes":90, "shots":0, "on_target":0, "goals":0, "own_goals":0, "assists":0,
		"passes":0, "completed":0, "interceptions":0, "tackles":0, "saves":0, "aerials":0,
		"fouls":0, "yellows":0, "reds":0, "chances":0, "dribbles":0, "losses":0, "moves":0, "fooled":0, "floored":0, "megs":0, "weaker":0,
		"distance":0.0, "sprint_distance":0.0, "claims":0, "punches":0, "smothers":0, "fumbles":0, "pen_saves":0, "conceded":0, "worth":0.0, "pens":0, "pen_goals":0, "free_goals":0, "xg":0.0, "xa":0.0, "rating":6.0, "possession":0.0}
	row.merge(Marks.FRESH)
	stats.append(row)

func performance(i: int):
	# Every position is judged by its own work, see career/marks.gd.
	var row := stats[i]
	var value: float = Marks.rating(row,Marks.place(slot_for(i)),away if i < 11 else home,minute)
	if i%11 != 0: value += minf(1.8,row.saves*.3)
	if i % 11 == 0:
		# Hard saves count for more than easy ones, and nothing is worth as much as a clean sheet.
		var against: int = away if i == 0 else home
		row.conceded = against
		value += minf(2.7,row.saves*.13+row.worth*.80+row.claims*.05+row.punches*.05+row.smothers*.12)-row.fumbles*.2
		value += .55*clampf((minute-30.0)/60.0,0,1) if against == 0 else -against*.24
	row.rating = snappedf(clampf(value,1,10),0.1)
	if i == STAR and places.active(): row.places = places.book()

## Player of the match. A win counts for something, so does staying on.
func best() -> int:
	var pick := 0
	var top := -1.0
	for i in 22:
		var won := (home > away) if i < 11 else (away > home)
		var value: float = stats[i].rating+(0.45 if won else 0.0)+minf(0.0,(int(stats[i].minutes)-60)*0.01)
		if value > top:
			top = value
			pick = i
	return pick

func record_event(kind: String, i: int):
	incidents.append({"kind":kind, "player":i, "minute":ceili(minute), "label":whistle.label(), "second_half":second_half})
	if lineup.size()==22:
		incidents.back().name = lineup[i].get("name","Player %02d"%(i%11+1))

func gesture(i: int, action: String, side := 1.0):
	# Somebody whose leg is already coming through does not start again.
	if i == footwork.released and action in ["inside","outside","instep","cross","finesse"]: return
	if players[i].has_method("action"):
		players[i].action(action,side)

# Everything in this block only changes what is drawn. Results do not depend on it.
var cradled := -1
var gathers := 14.0	# how fast it goes into the hands, slower from the grass
var held := 0.0
var holder := -1
var flair := RandomNumberGenerator.new()
var skill_time := 0.0
var skill_rest := 0.0
var skill_by := -1

# A turn with the ball under the sole. Defenders who go in during it mostly miss,
# but it costs a little speed and cannot be repeated right away.
func spin_move(i: int) -> void:
	if velocity[i].length() >= 1.2: tricks.start(i,"roulette",facing[i])
var directing := 9.0

# A goalkeeper throws themselves as the shot arrives, saved or not.
func foresee(dt: float) -> void:
	for i in [0,11]:
		var p = players[i]
		if not "watch" in p: return
		var down: Array = p.DIVES+["claim","catch","scoop"]
		p.watch = 1.0 if ground().distance_to(-forward(i)*52.5) < 48 else 0.0
		p.cradle = cradled == i
		p.grab_weight = move_toward(p.grab_weight,0.0,dt*4)
		if stats[i].reds or possession >= 0 or flight.dot(forward(i)) > -5 or last_touch < 0 or last_touch/11 == i/11: continue
		var eta := (spot(i).x-ball.position.x)/flight.x
		if eta <= 0 or eta > .5: continue
		var at := ball.position+flight.rotated(Vector3.UP,spin*eta*0.5)*eta
		if rolling_pass: at.y = RADIUS
		else:
			at.y = maxf(RADIUS,ball.position.y+flight.y*eta-4.905*eta*eta)
			at += elements.drift(AIR_DRAG if lofted else .065,eta)
		var aside: float = players[i].basis.x.dot(at-spot(i))
		if absf(at.z) > 5.2 or at.y > 3.0 or absf(aside) > 3.4: continue
		p.grab = ball.position
		p.grab_weight = smoothstep(.34,.12,eta)
		if gloves.mine(i): continue	# the user decides
		if eta < .25 and shot_age >= 0 and p.event not in down:
			p.reach_height = clampf(at.y/2.3,0,1)
			if absf(aside) > .55: gesture(i,dive_for(at.y,shot_age+eta),-aside if gamble < 0 else aside)
			elif at.y > 1.75: gesture(i,"claim")
	directing -= dt
	if directing < 0:
		directing = flair.randf_range(14,30)
		for i in [0,11]:
			if players[i].event == "" and velocity[i].length() < .2 and ground().distance_to(spot(i)) > 55: gesture(i,"direct")

# Low shots from close by are blocked with the whole body.
func dive_for(height: float, flown: float) -> String:
	if height < .75 and flown < .55 and flair.randf() < .7: return "block" if flair.randf() < .5 else "smother"
	if height > 1.25 and flair.randf() < .6: return "fly"
	return "dive" if flair.randf() < .5 else "stretch"

# Saves and catches carry on with the movement that is already under way.
func save_gesture(i: int, kind: String, side := 1.0) -> void:
	var p = players[i]
	if "grab" in p:
		p.grab = ball.position
		p.grab_weight = 1.0
		if p.event in p.DIVES+["claim"] and p.elapsed < .8: return
		p.reach_height = clampf(ball.position.y/2.3,0,1)
		if kind == "dive": kind = dive_for(ball.position.y,shot_age)
		elif kind == "catch" and ball.position.y < .5: kind = "scoop"
	gesture(i,kind,side)

# The ball is drawn in the hands of a goalkeeper who caught it, while the match
# keeps it on the ground beside them.
func show_ball(dt: float) -> void:
	if possession != cradled or cradled >= 0 and not keeper_holds(): cradled = -1
	if cradled >= 0: holder = cradled
	held = move_toward(held,1.0 if cradled >= 0 else 0.0,dt*(gathers if cradled >= 0 else 6.0))
	if held >= 1 or cradled < 0: gathers = 14.0
	if possession >= 0 and possession%11 == 0 and "elapsed" in players[possession] and players[possession].event == "place" and players[possession].elapsed < 0.84:
		# At a goal kick it goes down on the grass first.
		holder = possession
		held = 1.0
	elif throw_in and possession >= 0:
		# Picked up from the grass first.
		holder = possession
		held = move_toward(held,1.0,dt*9)
	if possession >= 0 and "overhead" in players[possession]: players[possession].overhead = throw_in
	var skin: Node3D = ball.get_child(0) if ball.get_child_count() else null
	if skin == null: return
	if held <= 0 or holder < 0 or not players[holder].has_method("hands"):
		skin.position = Vector3.ZERO
		return
	var palms: Vector3 = players[holder].hands()
	palms.y = maxf(palms.y,RADIUS)
	skin.global_position = ball.position.lerp(palms,smoothstep(0,1,held))

# What the players around the ball see, and how much running is left in them.
func senses(i: int) -> void:
	var p = players[i]
	if not "gaze" in p: return
	p.gaze = Vector3.INF if i == possession and (throw_in or cradled == i) else ball.position
	if "response" in p: p.response.rain = raining
	p.tired = clampf((.55-energy[i])*1.5+(minute-60)*.008,0,1)
	if i != possession: p.overhead = false

var bound := PackedVector3Array()	# where everybody is going in this step
var bound_at := PackedInt32Array()
var steps := 0

func heading_for(i: int, fresh := false) -> Vector3:
	if bound.is_empty():
		bound.resize(22)
		bound_at.resize(22)
		bound_at.fill(-1)
	if fresh or bound_at[i] != steps:
		bound[i] = destination(i)
		bound_at[i] = steps
	return bound[i]

# Off the ball nobody sprints to a spot two steps away. The closer it is and the
# less urgent, the slower they get there.
func urgency(i: int) -> float:
	# The same place that move_player() has just worked out.
	if breaks.waiting(): return 1.0 if i == controlled else .62
	if i != controlled and i%11 != 0 and craft.calm(i/11):
		# Building up from the back is done at a jog, not at a sprint.
		if i == possession: return .66 if chase[1-i/11] < 0 or spot(chase[1-i/11]).distance_to(spot(i)) > 5.0 else 1.0
		if i != target and i != chase[i/11] and not craft.dashes(i) and not craft.offers_to(i) and not sets.hurry(i): return clampf(heading_for(i).distance_to(spot(i))/11.0,.27,.70)
	if i == possession and i != controlled and i%11 != 0: return assault.pace(i)
	if i == controlled or i%11 == 0 or i == possession or i == target or craft.dashes(i) or sets.hurry(i) or i == chase[i/11] or i == swarm[i/11] or i == pressure[i/11]: return 1.0
	var path := heading_for(i)-spot(i)
	var way := path.length()
	# Runs in attack and the race back in defence are never held back.
	var ahead := path.dot(forward(i))
	var ours := possession >= 0 and possession/11 == i/11 or possession < 0 and last_touch >= 0 and last_touch/11 == i/11
	if ours and ahead > 2.0 or not ours and ahead < -2.0: return 1.0
	return clampf(way/4.2,.27,1.0)

var watching: Array[bool] = []
# Players who are only adjusting their position keep facing the ball.
func faces_ball(i: int) -> bool:
	if watching.is_empty():
		watching.resize(22)
		watching.fill(false)
	var free: bool = i%11 != 0 and i != possession and i != controlled and i != target and i != chase[i/11] and i != swarm[i/11] and i != pressure[i/11] and i != slide_player
	watching[i] = free and velocity[i].length() < (3.9 if watching[i] else 3.1)
	return watching[i]

var party := 0.0
# Scorer first, the others after them. Kick-off puts everybody back in place.
func rejoice(dt: float) -> void:
	var scorer := last_touch
	if scorer < 0: return
	var grounded: bool = tackles.down(scorer)
	for i in tackles.floored.keys():
		tackles.floored[i] -= dt
		if tackles.floored[i] <= 0: tackles.floored.erase(i)
	var before := party
	party += dt
	if grounded:
		# Scored from the grass. Up first, then the celebration.
		party = minf(party,.4)
		delay += dt
		if not tackles.down(scorer) and not (players[scorer].get("celebration") is int and players[scorer].celebration >= 3): gesture(scorer,"celebrate")
	if party > .8 and highlight_wait > .05 and (Input.is_action_just_pressed("pass_ball") or Input.is_action_just_pressed("shoot")):
		# On to the replay, or straight back to the centre circle.
		highlight_wait = .01
		delay = minf(delay,.4)
	var side := signf(ball.position.x)
	var team := 0 if side > 0 else 1
	var own := scorer/11 != team
	var star = players[scorer]
	var style_of_joy: int = star.get("celebration") if "celebration" in star else 0
	var show: bool = "DANCES" in star and (star.DANCES.has(style_of_joy) or style_of_joy == star.KNEES)
	if show and not own and before < 1.0 and party >= 1.0: gesture(scorer,"celebrate")
	var flag := Vector3(side*46.5,0,27.0*(1 if spot(scorer).z >= 0 else -1))
	for i in 22:
		if stats[i].reds: continue
		var goal := spot(i)
		var pace := 0.0
		if i/11 == team and i%11 != 0 and not own:
			if i == scorer:
				goal = flag
				pace = 5.6 if not show or party < 1.0 else 0.0
				if grounded: pace = 0.0
				if show and style_of_joy == star.KNEES and party >= 1.0:
					# Sliding to a halt on the knees.
					goal = spot(i)+facing[i]*9
					pace = maxf(0,5.6-(party-1.0)*4.6)
			elif spot(i).distance_to(spot(scorer)) < 34:
				goal = spot(scorer)+(spot(i)-spot(scorer)).normalized()*(1.3+.25*(i%4))
				pace = 6.4 if i%3 else 5.2
		var way := goal-spot(i)
		var wish := way.normalized()*minf(pace,way.length()*2.5) if way.length() > .25 else Vector3.ZERO
		velocity[i] = velocity[i].move_toward(wish,11*dt)
		players[i].position += velocity[i]*dt
		if velocity[i].length() > .5:
			players[i].rotation.y = lerp_angle(players[i].rotation.y,atan2(-velocity[i].x,-velocity[i].z),minf(1,9*dt))
			facing[i] = -players[i].basis.z
		elif players[i].get("event") == "" and i/11 != team and party > .9+.35*(i%5) and party < 3.0:
			# The other side takes it badly, each in their own way.
			if i%11 == 0: gesture(i,"beaten")
			elif i%3 != 1: gesture(i,["disappointed","argue","relief"][i%3])
		if players[i].has_method("locomotion"): players[i].locomotion(false,false)
		senses(i)
		var gait := velocity[i].length()
		if i == scorer and show and style_of_joy == star.KNEES and party >= 1.0: gait = 0.0
		players[i].animate(gait,dt,false)

func configure(kind: String, skill: float, tactic: int):
	mode = kind
	rating = skill
	strategy = tactic

func _ready():
	moment.connect(whistle.note)
	moment.connect(habits.hear)
	alert.resize(22)
	alert.fill(true)
	marks.resize(22)
	marks.fill(-1)
	add_child(preload("res://world/stadium.gd").new())
	ball = preload("res://world/ball.gd").new()
	add_child(audio)
	add_child(ball)
	grass = preload("res://world/turf.gd").new()
	add_child(grass)
	for i in 22:
		var player = preload("res://world/athlete.gd").new()
		add_child(player)
		var profile: Dictionary = lineup[i] if i < lineup.size() else {}
		profile = profile.merged({"kit":kits[i/11]},true)
		prepare_player(i,profile)
		if mode == "player" and i == STAR and lineup.size() > STAR:
			role_slot = Development.role_slot(profile.get("position","AM"))
			style = int(profile.get("style",0))
		dress(player,i,profile)
		players.append(player)
		velocity.append(Vector3.ZERO)
		facing.append(forward(i))
		energy.append(clampf(float(profile.get("fitness",100))*0.01,0.45,1))
		cooldown.append(0.0)
	var pointer := CylinderMesh.new()
	pointer.top_radius = 0.23
	pointer.bottom_radius = 0.0
	pointer.height = 0.34
	cursor.mesh = pointer
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("cdff25")
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cursor.material_override = mat
	cursor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cursor)
	next_mark = MeshInstance3D.new()
	next_mark.mesh = pointer
	next_mark.scale = Vector3(.62,.62,.62)
	next_mark.top_level = true
	var pale := StandardMaterial3D.new()
	pale.albedo_color = Color(1,1,1,.62)
	pale.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	next_mark.material_override = pale
	next_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	next_mark.visible = false
	cursor.add_child(next_mark)
	# Shows where a pass to the controlled player is going to arrive.
	var ring := TorusMesh.new()
	ring.inner_radius = 0.62
	ring.outer_radius = 0.76
	ring.rings = 32
	ring.ring_segments = 4
	spot_ring.mesh = ring
	spot_ring.scale.y = 0.12
	spot_ring.material_override = mat
	spot_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spot_ring.visible = false
	add_child(spot_ring)
	add_child(view)
	view.current = true
	add_child(box)
	# Sixty steps a second, but as many pictures as the screen can show.
	for part: Node3D in [ball,view,cursor,spot_ring]+players: part.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	if staffed(): officials.arrive()
	else: breaks.on = false
	kickoff(0)
	update_camera(1.0)

## Nothing at stake for a moment: a goal is celebrated or the ball is being fetched.
func idle() -> bool: return delay > 0 or breaks.waiting()

## Matches have a referee, drills do not.
func staffed() -> bool: return true

## Whether the person at the keyboard plays whoever is nearest, and not one player only.
func team_can_switch() -> bool: return not ahead.on and mode != "player" or stats[STAR].reds > 0

## The first whistle, once the players are ready and the titles are gone.
var opened := false
## Who wears the armband on each side. The created player only if the manager says so.
func lead_out(star := false) -> void:
	for p in players:
		if p.has_method("release_band"): p.release_band()
	for side in 2:
		var pick := -1
		var most := -INF
		for i in range(side*11+1,side*11+11):
			if lineup.size() != 22 or i == STAR and mode == "player": continue
			var p: Dictionary = lineup[i]
			var weight: float = float(p.get("rating",60))+minf(8,maxf(0,float(p.get("age",24))-22))
			if weight > most:
				most = weight
				pick = i
		if side == 0 and star: pick = STAR
		if pick >= 0 and players[pick].has_method("armband"):
			players[pick].armband(Color("ffd23c") if kits[side].shirt.get_luminance() < .72 else Color("d8283c"))

## All square, with the first leg if there was one.
func level() -> bool: return home+carry[0] == away+carry[1]

func open_play() -> void:
	if opened: return
	opened = true
	officials.seen(true)
	audio.cue("whistle")
	moment.emit("kickoff",possession)

func forward(i: int) -> Vector3:
	return Vector3.RIGHT if i < 11 else Vector3.LEFT

func spot(i: int) -> Vector3:
	return players[i].position

func ground() -> Vector3:
	return Vector3(ball.position.x, 0, ball.position.z)

func say(words: String, seconds := 1.5):
	message = words
	notice = seconds

# The ball ends up in the net instead of hanging on the line.
func into_net(dt: float) -> void: netting.caught(dt)

func kickoff(team: int):
	sets.clear()
	rig.fresh_start()
	footwork.clear()
	tackles.clear()
	breaks.clear()
	air.reset()
	craft.clear()
	tricks.clear()
	instinct.clear()
	mind.clear()
	helpers.clear()
	assault.clear()
	wings.clear()
	guard.clear()
	ricochet.clear()
	gloves.clear()
	block.clear()
	changes.quietly()
	officials.gather()
	for i in 22:
		if stats[i].reds:
			continue
		var p: Vector3 = SHAPE[slot_for(i)] * forward(i).x
		if slot_for(i) == CENTRE:
			p.x = (-0.6 if i / 11 == team else -10.0) * forward(i).x
		players[i].position = p
		facing[i] = forward(i)
		players[i].basis = Basis.looking_at(facing[i])
		velocity[i] = Vector3.ZERO
		cooldown[i] = 0.0
	delay = 0.0
	controlled = STAR if mode == "player" else at_slot(0,CENTRE)
	if stats[controlled].reds: controlled = nearest(0,Vector3.ZERO)
	var taker := at_slot(team,CENTRE)
	if stats[taker].reds:
		taker = nearest(team,Vector3.ZERO)
		players[taker].position = -forward(taker) * 0.6
	last_touch = -1
	turnover = 0
	sliding = 0
	call_kind = ""
	loose_by = -1
	give(taker, Vector3.ZERO)
	say("Kick off")
	if is_inside_tree():
		# Everybody is put in place, nobody glides there.
		for part: Node3D in [ball]+players: part.reset_physics_interpolation()
	if opened:
		audio.cue("whistle")
		moment.emit("kickoff",taker)

func give(i: int, point: Vector3):
	if not footwork.swing.is_empty() and footwork.swing.by != i: footwork.swing = {}
	beyond = -1.0
	cradled = -1
	if loose_by >= 0:
		if loose_by / 11 != i / 11:
			stats[loose_by].losses += 1
		loose_by = -1
	falling = 0.0
	if last_touch >= 0 and i != last_touch:
		if last_touch / 11 != i / 11:
			since_loss[last_touch/11] = 0.0
			turnover = 3.8
			if possession >= 0:
				stats[i].tackles += 1
				stats[last_touch].losses += 1
				moment.emit("tackle",i)
			elif target >= 0:
				stats[i].interceptions += 1
				if shot_age < 0: moment.emit("intercept",i)
			elif shot_age >= 0 and i%11 != 0:
				stats[i].blocks += 1
				moment.emit("block",i)
		elif target >= 0:
			# A team mate who only gets a touch on the way has not played a pass.
			if sender >= 0 and sender/11 == i/11 and sender != i:
				stats[sender].completed += 1
				if shipped.get("by",-1) == sender: Marks.delivered(stats[sender],shipped,spot(i),forward(i))
			# Chest, thigh or foot. On the run a touch in stride is enough.
			var how := "chest" if arriving > 1.02 else "control" if arriving > 0.55 else "cushion" if arriving > 0.24 else "receive"
			if how != "receive" or velocity[i].length() < 3.0: gesture(i,how)
	dribble_rival = -1
	lofted = false
	rolling_pass = false
	through = false
	throw_in = false
	penalty_kick = false
	shot_age = -1.0
	spin = 0
	dip = 0.0
	veil = 0.0
	flagged.clear()
	exempt = false
	builder = previous if previous >= 0 and previous != i and target >= 0 and last_touch >= 0 and previous/11 == i/11 and i != last_touch else -1
	previous = last_touch if target >= 0 and last_touch >= 0 and i / 11 == last_touch / 11 and i != last_touch else -1
	last_touch = i
	sender = -1
	possession = i
	carried_from = point
	hold = 0.0
	touch_timer = 0.0
	touch_velocity = Vector3.ZERO
	mark_timer = 0.0
	target = -1
	flight = Vector3.ZERO
	ball.position = point + Vector3.UP * RADIUS
	if i < 11 and not ahead.on and (mode != "player" or stats[STAR].reds):
		controlled = i

func nearest(team: int, point: Vector3, exclude := -1) -> int:
	var best := INF
	var pick := -1
	for i in range(team * 11 + 1, team * 11 + 11):
		if i == exclude or stats[i].reds or tackles.floored.has(i):
			continue
		var d := spot(i).distance_squared_to(point)
		if d < best:
			best = d
			pick = i
	return pick

var tick := 1.0/60
var struck := -1	# who has just kicked the ball. The body shows it, if it does not already.
func _physics_process(dt: float):
	if over: return
	if Input.is_action_just_pressed("camera"):
		rig.cycle(self)
		update_camera(1.0)
	# For a goalkeeper time goes slower while a shot comes in, and faster when they want it.
	for n in gloves.steps(): play_step(gloves.stretch(dt))

## After half-time the teams change ends. On paper everybody goes on in the same direction,
## what turns is the ground, the television, the stick and the little map.
static var changes_ends := true
var turned := false

func turn_ends(on: bool) -> void:
	turned = on and changes_ends
	for node in get_children(): if node.has_method("turn"): node.turn(turned)

## A direction on the picture as one on the pitch.
func from_stick(stick: Vector2) -> Vector3:
	if upfield(): return Vector3(-stick.y,0,stick.x)
	return Vector3(-stick.x,0,-stick.y) if turned else Vector3(stick.x,0,stick.y)

## The stick follows the picture. These cameras look towards the other goal.
func upfield() -> bool: return camera_name in ["Chase","Pro","Keeper"]

func play_step(dt: float):
	if over:
		return
	tick = dt
	steps += 1
	_count_down(dt)
	officials.tick(dt)
	netting.tick(dt)
	whistle.tick(dt)
	manners.tick(dt)
	parried += dt
	notice -= dt
	if notice <= 0:
		message = ""
	if whistle.closing > 0:
		if whistle.farewell(dt): _finish()
		return
	if delay > 0:
		if message == "GOAL!":
			rejoice(dt)
			into_net(dt)
		else:
			for i in 22:
				if not stats[i].reds:
					# Whoever was moving comes to rest, nobody freezes.
					velocity[i] = velocity[i].move_toward(Vector3.ZERO,7*dt)
					players[i].position += velocity[i]*dt
					players[i].animate(velocity[i].length(),dt,false)
		sets.hop(dt)
		sets.linger(dt)
		show_ball(dt)
		if delay > .2 and delay-dt <= .2 and restart >= 0: cutting.emit(.2,-1)
		delay -= dt
		if delay <= 0 and restart >= 0:
			if whistle.after_goal():
				restart = -1
				end_half()
				return
			kickoff(restart)
			restart = -1
		update_camera(dt)
		return
	# After a foul people react before the free kick is set up.
	if tackles.aftermath(dt): return
	if breaks.waiting():
		var hand := Input.get_vector("left", "right", "up", "down")
		aim = from_stick(hand)
		breaks.tick(dt)
		if whistle.stops_here():
			end_half()
			return
		# The clock does not wait for a throw-in for long.
		if breaks.age > 1.0 and not officials.showing(): minute += whistle.pace(dt)
		return
	if sets.kind != "" and whistle.stops_here():
		sets.clear()
		end_half()
		return
	# The clock stands still while somebody aims.
	if sets.kind != "":
		var stand := Input.get_vector("left", "right", "up", "down")
		aim = from_stick(stand)
		if not sets.view.is_empty(): aim = sets.steer(stand)
		gloves.tick(dt)
		sets.tick(dt)
		cursor.visible = sets.view.is_empty() or sets.watching
		show_ball(dt)
		update_camera(dt)
		return
	minute += whistle.pace(dt)
	if whistle.blows(dt):
		end_half()
		return
	var stick := Input.get_vector("left", "right", "up", "down")
	aim = from_stick(stick)
	if not sets.view.is_empty(): aim = sets.steer(stick)
	if mode != "player" and Input.is_action_just_pressed("switch") and possession != controlled:
		controlled = maxi(1,craft.next_man())
	_show_next()
	air.look(dt)
	craft.tick(dt)
	elements.tick(dt)
	assault.tick(dt)
	wings.tick(dt)
	guard.tick(dt)
	habits.tick(dt)
	helpers.tick(dt)
	block.tick(dt)
	changes.tick()
	gloves.tick(dt)
	tricks.tick(dt)
	turnover -= dt
	sliding -= dt
	skill_time -= dt
	skill_rest -= dt
	if shot_age >= 0:
		shot_age += dt
	var support := mode == "player" and controlled == STAR and STAR != 0 and Input.is_action_pressed("switch") and possession >= 11
	for team in 2:
		since_loss[team] += dt
		var exclude := controlled if team == 0 and (support or spot(controlled).distance_to(ground()) > 5) else -1
		# Against a carrier the man ahead steps out, not the one chasing behind.
		var due := velocity[possession]*0.40 if possession >= 0 and possession/11 != team else flight.slide(Vector3.UP)*0.25
		chase[team] = nearest(team, ground()+due, exclude)
		if possession >= 0 and possession/11 != team and possession%11 != 0: chase[team] = block.steps_out(team,chase[team],exclude)
		if air.contested and air.eta > 0 and air.who[team] >= 0: chase[team] = air.who[team]
		pressure[team] = -1
		swarm[team] = -1
		contain[team] = false
		if possession >= 0 and possession / 11 != team:
			var plan: Dictionary = plans[team]
			var depth := ground().dot(forward(team*11))
			var hunting: bool = since_loss[team] < plan.counter
			var many: int = 3 if hunting else plan.press + maxi(0,mentality(team))
			# Teams that sit off wait goal-side until the ball comes near enough.
			contain[team] = not hunting and depth > plan.zone and mentality(team) <= 0
			# But not for ever. When nothing comes, two of them go and fetch it.
			sat[team] = sat[team]+dt if contain[team] and not keeper_holds() else maxf(0.0,sat[team]-dt*.2)
			if sat[team] > WAITS and not keeper_holds():
				contain[team] = false
				many = maxi(many,2)
				if sat[team] > WAITS+6.0: sat[team] = 0.0
				else: sat[team] += dt
			if keeper_holds():
				contain[team] = true
				many = 1
			if team == 0 and (mode != "player" or gloves.active()) and controlled >= 0 and Input.is_action_pressed("skill") and not keeper_holds():
				# You ask for help: the nearest team mate goes for the ball as well.
				contain[0] = false
				pressure[0] = nearest(0,ground(),controlled)
			elif (many > 1 and not contain[team] or team == 1 and habits.doubles() or wings.helps(team)) and not (team == 0 and support):
				pressure[team] = nearest(team, ground(), chase[team])
				if many > 2: swarm[team] = _third(team)
	listen(dt)
	footwork.look_ahead(dt)
	if possession >= 0:
		mark_timer -= dt
		if mark_timer <= 0:
			assign_marks(1 - possession/11)
			mark_timer = 0.25
		stats[possession].possession += dt
		time_on_ball[possession / 11] += dt
		if ground().dot(forward(possession)) > 17.5:
			var across: float = ground().z*forward(possession).x
			lanes[possession/11][0 if across < -11.3 else 2 if across > 11.3 else 1] += dt
		hold += dt
		if hold > 1.0:
			exempt = false
		if possession != controlled: footwork.let_go()
		if not footwork.swung(dt): decide()
	else: footwork.let_go()
	for i in 22:
		if not stats[i].reds:
			move_player(i, dt)
	resolve_contacts()
	footwork.duels(dt)
	foresee(dt)
	sets.follow(dt)
	move_ball(dt)
	show_ball(dt)
	show_target()
	stamina = energy[controlled]
	# One after the other, everybody about three times a second.
	rated = (rated+1)%22
	performance(rated)
	update_camera(dt)

# The visitors adjust to the score late on. Home tactics remain under human control.
## The referee has ended this part of the match. What comes next depends on the score.
func end_half() -> void:
	whistle.late = not whistle.last.is_empty()
	tricks.drop()
	breaks.clear()
	if not second_half:
		second_half = true
		elements.interval()
		minute = 45
		whistle.fresh()
		for i in 22: energy[i] = minf(1, energy[i] + 0.35)
		audio.cue("whistle2")
		moment.emit("half",-1)
		turn_ends(true)
		stop_play("Half time", 1)
		return
	if knockout and ((extra_period==0 and level()) or extra_period==1):
		minute = whistle.limit()
		extra_period+=1
		whistle.fresh()
		for i in 22:
			if not stats[i].reds: stats[i].minutes+=15
		audio.cue("whistle2")
		moment.emit("extra",-1)
		turn_ends(extra_period==2)
		stop_play("Extra time" if extra_period==1 else "Extra time • second half",extra_period-1)
		return
	for i in 22: performance(i)
	stats[best()].motm = true
	audio.cue("whistle3")
	moment.emit("full",-1)
	say("Full time",3.0)
	whistle.final()
	if whistle.closing <= 0: _finish()

func _finish() -> void:
	over = true
	ahead.end()
	finished.emit(home, away, goals, assists)

func mentality(team: int) -> int:
	if team == 0:
		return strategy
	return signi(home - away) if minute > 68 else 0

## Nobody of the other team stands in the way of a shot.
func clear_sight(i: int) -> bool:
	var way := forward(i)*52.5-spot(i)
	for k in range((1-i/11)*11+1,(1-i/11)*11+11):
		var gap := spot(k)-spot(i)
		if not stats[k].reds and gap.dot(way.normalized()) > 0 and gap.length() < 13 and gap.slide(way.normalized()).length() < 1.1+gap.length()*.07: return false
	return true

func decide():
	var i := possession
	if throw_in and hold > (6.0 if i == controlled else 0.7):
		pass_to(i,receiver(i),false)
		return
	if i == controlled:
		if gloves.mine(i) and cradled == i and hold < .55: return	# the button that caught it does not throw it away
		if tricks.on(i) and not tricks.yields(i): return
		if i%11 != 0 and not throw_in:
			var slot: int = tricks.asked()
			if slot >= 0 and tricks.favourite(i,slot): return
		if i%11 == 0 and hold > 8.0 and keeper_holds() and footwork.weighing.is_empty() and footwork.charging < 0:
			# Eight seconds in the hands are enough, the goalkeeper gets rid of it.
			keeper_play(i)
			return
		footwork.beckons(i,tick)
		if footwork.charge(i,tick) or footwork.weigh(i,tick): return
		if i%11 == 0 and keeper_holds() and footwork.asked("shoot"): footwork.pass_on(i,receiver(i,false,1.0,true),true)	# as far as it goes
		elif footwork.first_time("shoot"): footwork.shot(i,footwork._kind(),0.0,.14)
		elif Input.is_action_just_pressed("shoot"): footwork.charging = 0.0
		elif Input.is_action_just_pressed("skill"):
			if skill_rest <= 0: footwork.trick(i,aim)
		elif footwork.asked("tackle"):
			footwork.pass_on(i,receiver(i,true),false,true,false,false,.05 if footwork.first_time("tackle") else 0.0)
		elif not throw_in and Input.is_action_just_pressed("pass_ball"): footwork.begin_pass("pass_ball")
		elif not throw_in and Input.is_action_just_pressed("lob"): footwork.begin_pass("lob")
		elif footwork.asked("pass_ball") or footwork.asked("lob"):
			var high: bool = footwork.asked("lob")
			var hurry := .05 if not footwork.eager.is_empty() else 0.0
			var lead := high and Input.is_action_pressed("switch")
			if not (high and not lead and try_cross(i,hurry)):
				footwork.pass_on(i, receiver(i,lead), high, lead, Input.is_action_pressed("sprint"),false,hurry)
		else: return
		footwork.eager = {}
		return
	if tricks.on(i): return
	if i < 11 and mode == "player" and not stats[STAR].reds:
		if answer_call(i):
			return
	if throw_in: return
	if i % 11 == 0:
		keeper_play(i)
		return
	if instinct.takes(i): return
	if craft.play(i): return
	var plan: Dictionary = plans[i/11]
	if hold < 0.24 - (attributes[i].control - 70) * 0.004:
		return
	var distance := spot(i).distance_to(forward(i) * 52.5)
	# With more time on the clock teams work for a better chance.
	var picky := rigor(i)-1.0
	var early := 4.0 if i >= 11 and gloves.active() else 0.0	# somebody in goal wants to be busy
	if instinct.fair(i) and (distance < 18.5+early*.5-3.5*picky or (distance < 24.5+early-4.5*picky + mentality(i/11) * 2 + plan.shoot and hold > 1.3-early*.2+0.7*picky and clear_sight(i))):
		var keeper := (1 - i/11) * 11
		if spot(keeper).dot(forward(i)) < 46 and distance > 10:
			footwork.shot(i,"chip")
		else:
			footwork.shot(i,"finesse" if absf(spot(i).z) > 9 else "low" if distance < 17 and flair.randf() < .22 else "standard")
		return
	# Now and then somebody with a good strike tries it from far out.
	if distance < 30 and hold > .35 and assault.set_for[i/11] < 4.0 and attributes[i].finishing > 70 and absf(spot(i).z) < 17 and flair.randf() < tick*(attributes[i].finishing-66)*.055 and clear_sight(i):
		footwork.shot(i,"standard")
		return
	# Running, passing, a ball into the middle or getting rid of it, whatever is worth most.
	mind.choose(i)

func flagged_ahead(i: int, j: int) -> bool:
	return j == i or stats[j].reds or not exempt and ahead_of_line(i,j) or spot(i).distance_to(spot(j)) < 14

## Whether i sees that j is offside. The computer does not notice when somebody who is on
## the move is half a step too early. For you only those are chosen who are onside.
func ahead_of_line(i: int, j: int) -> bool:
	return spot(j).dot(forward(i)) > offside_line(i)+(.75 if i != controlled and craft.dashes(j) else 0.0)

# With a team mate on the ball, or a pass on its way to one, the usual kick
# buttons become calls. The call is remembered, so timing does not matter.
func listen(dt: float):
	if mode != "player" or stats[STAR].reds or possession == STAR or last_touch < 0 or last_touch >= 11 or possession >= 11 or target == STAR:
		call_kind = ""
		return
	call_age += dt
	if call_age > CALL_TIME:
		call_kind = ""
	for entry in [["pass_ball","feet"],["tackle","through"],["lob","cross"],["shoot","shoot"]]:
		if STAR == 0 and entry[0] != "pass_ball": continue	# a goalkeeper has other uses for them
		if Input.is_action_just_pressed(entry[0]):
			call_kind = entry[1]
			call_age = 0.0
			gesture(STAR,"call")
			say({"feet":"You call for the ball","through":"You call for it in space","cross":"You call for a high ball","shoot":"You shout: SHOOT!"}[call_kind],0.9)

# Whether a ball along the ground would reach `point` past every opponent.
func lane_open(i: int, point: Vector3) -> bool:
	var from := ground()
	var length := from.distance_to(point)
	for k in range((1-i/11)*11,(1-i/11)*11+11):
		if stats[k].reds: continue
		var near := Geometry3D.get_closest_point_to_segment(spot(k),from,point)
		var along := near.distance_to(from)
		# Opponents close more ground on a longer pass.
		if along > 0.3 and along < length-0.6 and near.distance_to(spot(k)) < 0.80+minf(1.2,along*0.055):
			return false
	return true

# The carrier plays the call as soon as it is on, and holds the ball for a
# moment while the lane opens or the caller gets back onside.
func answer_call(i: int) -> bool:
	if call_kind == "" or i == STAR:
		return false
	if call_kind == "shoot":
		return told_to_shoot(i)
	if bond < -.3 and call_age < .05 and flair.randf() < -bond*.45:
		# Nobody is in a hurry to help someone they do not get on with.
		call_kind = ""
		say("They look the other way",0.8)
		return false
	if i % 11 == 0:
		# The goalkeeper only gives it to you when it is safe.
		var rolled := keeper_margin(i,STAR,false)
		var over := keeper_margin(i,STAR,true)
		if hold < 0.5 or maxf(rolled,over) < 0.6: return false
		call_kind = ""
		pass_to(i,STAR,rolled < 0.6)
		return true
	if spot(STAR).dot(forward(i)) > offside_line(i)+0.15 and not exempt:
		say("Offside. Come back for the ball",0.5)
		# Keep the ball for the caller unless someone is about to win it.
		return spot(chase[1]).distance_to(spot(i)) > 2.2 and call_age < 2.0
	var point := spot(STAR)+runner_offset(STAR,minf(1.4,spot(i).distance_to(spot(STAR))/14.0))
	var distance := spot(i).distance_to(point)
	var open := lane_open(i,point)
	var hurried := spot(chase[1]).distance_to(spot(i)) < 2.6
	var kind := call_kind
	if kind == "feet" and not open and hold < 0.7 and call_age < 1.6 and not hurried:
		return true
	call_kind = ""
	match kind:
		# Driven along the ground when the lane is clear, over the top when not.
		"feet": footwork.pass_on(i,STAR,(not open and distance > 7) or distance > 32,false,open and distance > 17)
		"through": footwork.pass_on(i,STAR,not open and distance > 9,true)
		"cross": footwork.pass_on(i,STAR,true,false,false,absf(spot(i).z) > 12 and spot(STAR).x > 26)
	return true

# A team mate shoots when you shout for it: at once in range, or after carrying
# the ball closer while the call lasts.
func told_to_shoot(i: int) -> bool:
	if i % 11 == 0:
		call_kind = ""
		return false
	var goal := forward(i)*52.5
	var distance := spot(i).distance_to(goal)
	var angle := absf(spot(i).z)/maxf(1.0,52.5-spot(i).dot(forward(i)))
	if distance > 31 or angle > 2.4:
		# Out of range. He drives on and shoots if he gets there in time.
		return spot(chase[1]).distance_to(spot(i)) > 1.8
	# A first touch before the strike, unless the shout comes with the ball at his feet.
	if hold < 0.16 and call_age > 0.1: return true
	call_kind = ""
	var keeper := (1-i/11)*11
	var kind := "standard"
	if spot(keeper).dot(forward(i)) < 45 and distance > 12: kind = "chip"
	elif distance > 23: kind = "power"
	elif absf(spot(i).z) > 8: kind = "finesse"
	footwork.shot(i,kind)
	return true

# A small arrow over the one the switch button would pick.
func _show_next() -> void:
	if next_mark == null: return
	var pick: int = craft.next_man() if mode != "player" and mode != "ai" and controlled >= 0 and (possession >= 11 or possession < 0 and last_touch >= 11) and sets.kind == "" else -1
	next_mark.visible = pick >= 0
	if pick >= 0: next_mark.global_position = spot(pick)+Vector3.UP*2.22

func show_target():
	if controlled >= 0 and possession == controlled and not footwork.weighing.is_empty():
		# While the button is held: the one who would get it.
		var to: int = footwork.finds(controlled)
		spot_ring.visible = to >= 0
		if to >= 0: spot_ring.position = Vector3(spot(to).x,.03,spot(to).z)
		return
	var jumps: bool = controlled >= 0 and air.fights(controlled)
	spot_ring.visible = (target >= 0 and target == controlled or jumps) and possession < 0 and controlled < 11
	if spot_ring.visible:
		var at: Vector3 = air.at if jumps else landing if lofted else meeting_point(target)
		spot_ring.position = Vector3(at.x,0.03,at.z)

# First place on the ball's path that this player can reach in time.
func meeting_point(i: int) -> Vector3:
	var p := ground()
	if air.fights(i): return air.place(i)
	if lofted and (landing-p).dot(flight) > 0:
		return landing
	var way := flight.slide(Vector3.UP)
	var pace := way.length()
	if pace < 0.5:
		return p
	way /= pace
	var stopping := pace/ROLL_DECEL
	var reach := running_speed(i,energy[i] > 0.1,false)
	for step in range(1,28):
		var time := minf(step*0.12,stopping)
		var at := p+way*(pace*time-0.5*ROLL_DECEL*time*time)
		if spot(i).distance_to(at) < Pace.distance(velocity[i],(at-spot(i)).normalized()*reach,maxf(0,time-0.05),quickness(i),nimbleness(i)).dot((at-spot(i)).normalized())+0.7 or time >= stopping:
			return at.clamp(Vector3(-52,0,-33.6),Vector3(52,0,33.6))
	return p

func _third(team: int) -> int:
	var best := INF
	var out := -1
	for i in range(team*11+1,team*11+11):
		if i in [chase[team],pressure[team],controlled] or stats[i].reds: continue
		var gap := spot(i).distance_squared_to(ground())
		if gap < best:
			best = gap
			out = i
	return out if best < 400 else -1

## A goalkeeper with the ball inside the area cannot be challenged.
func keeper_holds() -> bool:
	return possession >= 0 and possession%11 == 0 and spot(possession).dot(forward(possession)) < -36 and absf(spot(possession).z) < 20.16

# How safe a ball from the goalkeeper to `j` is, in metres to spare. Opponents
# are given the time the ball needs to arrive.
func keeper_margin(i: int, j: int, high: bool) -> float:
	var from := ground()
	var length := from.distance_to(spot(j))
	var travel := loft_time(minf(length,PASS_RANGE)) if high else length/12.5
	var point := spot(j)+velocity[j]*minf(travel,1.2)*0.6
	var spare := 14.0
	for k in range((1-i/11)*11+1,(1-i/11)*11+11):
		if stats[k].reds: continue
		if not high:
			# Not along the ground past somebody who stands right there.
			if spot(k).distance_to(from) < 3.2 and (spot(k)-from).angle_to(point-from) < .9: spare = minf(spare,-1.0)
			var near := Geometry3D.get_closest_point_to_segment(spot(k),from,point)
			spare = minf(spare,near.distance_to(spot(k))-0.9-near.distance_to(from)/12.5*5.2)
		spare = minf(spare,spot(k).distance_to(point)-(2.4+travel*3.4 if not high else 2.2+travel*3.5))
	return spare

# Goalkeepers wait for a safe pass, look longer the more time goes by and
# only then kick it away from trouble.
func keeper_play(i: int) -> void:
	var team := i/11
	var plan: Dictionary = plans[team]
	if hold < 1.5: return
	# Plenty of room at first, less once everybody has had time to move.
	var need := 4.0 if hold < 3.0 else 2.2 if hold < 4.2 else 0.8
	var best := -INF
	var pick := -1
	var high := false
	for j in range(team*11+1,team*11+11):
		if stats[j].reds or not exempt and ahead_of_line(i,j): continue
		var length := ground().distance_to(spot(j))
		if length < 7: continue
		var rolled := keeper_margin(i,j,false) if length < 30 else -9.0
		var lofted_spare := keeper_margin(i,j,true) if length > 18 and length < 55 else -9.0
		var ahead := (spot(j)-spot(i)).dot(forward(i))
		if rolled > need:
			var value: float = minf(rolled,11)+ahead*0.04-absf(length-16)*0.06-plan.lob*0.35
			if value > best:
				best = value
				pick = j
				high = false
		if lofted_spare > maxf(1.5,need) and (hold > 2.4 or plan.lob > 0):
			var value: float = minf(lofted_spare,7)*0.8+ahead*0.04+plan.lob*0.35-1.5+(plan.target*0.2 if slot_for(j) == CENTRE else 0.0)
			if value > best:
				best = value
				pick = j
				high = true
	if pick >= 0:
		pass_to(i,pick,high)
	elif hold > 5.2:
		# Nobody is free. Aim long at whoever has the best chance to win it, away
		# from the middle.
		for j in range(team*11+1,team*11+11):
			var ahead := (spot(j)-spot(i)).dot(forward(i))
			if stats[j].reds or ahead < 24 or not exempt and ahead_of_line(i,j): continue
			var value := keeper_margin(i,j,true)+absf(spot(j).z)*0.08+ahead*0.03
			if value > best:
				best = value
				pick = j
		pass_to(i,pick if pick >= 0 else receiver(i),true)

func receiver(i: int, lead := false, stretch := -1.0, high := false) -> int:
	var best := -INF
	var selected := -1
	var limit_x := offside_line(i)
	var team := i / 11
	for j in range(team * 11 + 1, team * 11 + 11):
		if i == j or stats[j].reds or tackles.floored.has(j):
			continue
		if i != controlled and not exempt and spot(j).dot(forward(i)) > limit_x:
			continue
		var offset := spot(j) - spot(i)
		var plan: Dictionary = plans[team] if i != controlled else Styles.ALL.balanced
		var score: float = offset.dot(forward(i)) * (0.5 + mentality(team) * 0.22 + plan.forward) - absf(offset.length() - plan.reach) * 0.55
		# The pass button says how far: a tap to the next one, held to somebody far off.
		if stretch >= 0: score = offset.dot(forward(i))*.15-absf(offset.length()-(lerpf(20.0,50.0,stretch) if high else lerpf(11.0,38.0,stretch)))*(.55 if high else .75)
		if slot_for(j) in [1,4,8,10]: score += plan.wide+(craft.outside(j) if i != controlled else 0.0)
		elif slot_for(j) == CENTRE: score += plan.target
		if lead:
			score += offset.dot(forward(i))*0.45
		score += energy[j] * 1.5
		# Nobody gives it straight back to you near the goal, unless you have kept running.
		var again := previous == STAR and spot(i).dot(forward(i)) > 14 and not craft.dashes(STAR)
		if j == STAR and mode == "player" and i != controlled and again: score -= 3.0
		elif j == STAR and mode == "player" and i != controlled:
			# Team mates look for the player when they are free.
			score += clampf(spot(nearest(1-team,spot(j))).distance_to(spot(j))-2.0,0,4)*(1.6+bond*.9)+bond*2.4+(2.2 if i == friend else 0.0)
		if i == controlled and aim.length() > 0.2:
			score += 40 * offset.normalized().dot(aim.normalized())
		for k in range((1-team)*11, (1-team)*11+11):
			if stats[k].reds:
				continue
			var line := Geometry3D.get_closest_point_to_segment(spot(k), spot(i), spot(j))
			score -= maxf(0, 2.5 - line.distance_to(spot(k))) * 3
		if i != controlled and offset.length() < 28 and not lane_open(i,spot(j)+velocity[j]*0.5):
			score -= 11
		if score > best:
			best = score
			selected = j
	return selected if selected>=0 else nearest(team,ground(),i)

func perk(i: int, id: String) -> float:
	return perks.get(id,0.0) if i == STAR else 0.0

## Whether a ball that way comes off the weaker foot.
func weaker_side(i: int, direction: Vector3) -> bool: return direction.cross(facing[i]).y * (-1 if attributes[i].left else 1) > 0.25

# Aim dispersion increases with physical pressure, body angle, weaker foot and fatigue.
func dispersion(i: int, direction: Vector3, attribute: String) -> float:
	var stress := 0.0
	for j in range((1-i/11)*11,(1-i/11)*11+11):
		if not stats[j].reds:
			stress += maxf(0, 2.4 - spot(j).distance_to(spot(i))) * 0.24
	# Three around somebody are not three times as bad as one.
	if stress > .28: stress = .28+(stress-.28)*.25
	var turn := 1.0 - direction.dot(facing[i])
	var weak := weaker_side(i,direction)
	var difficulty := 1.0 + stress + turn*0.38 + (1-energy[i])*0.48 + (tricks.clumsy(i)*(1-.8*perk(i,"cool")) if weak else 0.0)
	if i == STAR and not perks.is_empty():
		if attribute == "passing":
			difficulty *= 1.0-.25*perk(i,"vision")
			if absf(spot(i).z) > 16 and spot(i).dot(forward(i)) > 20: difficulty *= 1.0-.30*perk(i,"cross")
		if minute >= 75 and home <= away: difficulty *= 1.0-.20*perk(i,"clutch")
	return difficulty * clampf(1.0 - (attributes[i][attribute]-70) * 0.017, 0.5, 1.8)

## `hurry` below zero kicks at once, otherwise the leg swings first.
func try_cross(i: int, hurry := -1.0) -> bool:
	if possession != i or throw_in: return false
	var runner := cross_target(i)
	if runner < 0:
		return false
	if hurry < 0: pass_to(i,runner,true,false,false,true)
	else: footwork.pass_on(i,runner,true,false,false,true,hurry)
	return true

## The best man in the box, or -1 when this is no place for a cross. `stretch` asks for the
## near post at 0 and for the far one at 1.
func cross_target(i: int, stretch := -1.0) -> int:
	if spot(i).dot(forward(i)) < (26.0 if i == controlled else plans[i/11].cross) or absf(spot(i).z) < 16: return -1
	var best := INF
	var runner := -1
	var line := offside_line(i)
	var focus := forward(i)*41.5
	# The computer waits until somebody has arrived in the box, but not at the corner flag.
	var least := 24.0 if i == controlled or spot(i).dot(forward(i)) > 45 else 32.0-minf(8.0,maxf(0.0,hold-.45)*12.0)
	if i == controlled:
		focus.z = aim.z*4
		if stretch >= 0: focus.z += signf(spot(i).z)*lerpf(3.0,-6.5,stretch)
	for j in range(i/11*11+1,i/11*11+11):
		var depth := spot(j).dot(forward(i))
		if i == j or stats[j].reds or depth < least or absf(spot(j).z)>15 or (depth>line and not exempt):
			continue
		var marker := nearest(1-i/11,spot(j))
		var cost := spot(j).distance_to(focus) - minf(5,spot(marker).distance_to(spot(j)))*0.55
		if cost < best:
			best = cost
			runner = j
	return runner

# Solve using exactly the drag, spin decay and gravity of the fixed-step integrator.
# Rotate an initial unit velocity to obtain the displacement per m/s of launch speed.
func loft(i: int, displacement: Vector3, crossing: bool):
	lofted = true
	var dt := 1.0/Engine.physics_ticks_per_second
	var duration := loft_time(displacement.length())
	var frames := ceili(duration/dt)
	spin = signf(ground().z)*forward(i).x*0.21 if crossing else 0.0
	var curl := spin
	var unit := Vector3.RIGHT
	var path := Vector3.ZERO
	var height := 0.0
	var down := 0.0
	var up_factor := 0.0
	var up := 1.0
	var drag := exp(-AIR_DRAG*dt)
	for frame in frames:
		unit = unit.rotated(Vector3.UP,curl*dt)*drag
		curl *= exp(-dt*0.3)
		path += unit*dt
		down = (down-9.81*dt)*drag
		height += down*dt
		up *= drag
		up_factor += up*dt
	var spread := minf(0.9,dispersion(i,displacement.normalized(),"passing") * displacement.length()*0.009)
	displacement += Vector3.UP.cross(displacement.normalized())*randf_range(-spread,spread)
	# The wind takes it along. Somebody who can pass allows for most of that.
	var carried: Vector3 = elements.drift(AIR_DRAG,duration)
	displacement -= carried*elements.allows(i)
	var planar := displacement.rotated(Vector3.UP,-Vector3.RIGHT.signed_angle_to(path,Vector3.UP))/path.length()
	var lift := (RADIUS-ball.position.y-height)/up_factor
	landing = ground()+displacement+carried
	gesture(i,"punt" if cradled == i else "cross" if crossing else "instep")
	release(i,planar+Vector3.UP*lift)

func loft_time(distance: float) -> float:
	return clampf(0.68 + distance/26, 0.94, 3.1)

# Predict the runner's displacement through their acceleration into a new stick direction.
func runner_offset(j: int, seconds: float) -> Vector3:
	var current := velocity[j]
	if j != controlled or aim.is_zero_approx():
		return current * seconds
	var cautious := Input.is_action_pressed("shield")
	var sprint := Input.is_action_pressed("sprint") and not cautious and energy[j] > 0.08
	return Pace.distance(current,aim*running_speed(j,sprint,cautious),seconds,quickness(j),nimbleness(j))

# Who among the opponents sees this pass coming. The others only stop a ball that
# runs straight into them.
func read_pass(i: int, speed: float):
	alert.fill(true)
	for k in range((1-i/11)*11+1,(1-i/11)*11+11):
		alert[k] = randf() < clampf(0.68+(attributes[k].defending-70)*0.012-(speed-14)*0.022,0.25,0.9)

func pass_to(i: int, j: int, lob: bool, lead := false, driven := false, crossing := false):
	if possession != i or i == j or j < 0 or stats[j].reds:
		return
	stats[i].passes += 1
	sender = i
	craft.passed(i,j)
	spin = 0.0
	passes[i / 11] += 1
	target = j
	through = lead
	var airborne := lob and not throw_in
	var offset := spot(j) - ground()
	var run := Vector3.ZERO
	if lead:
		# Play into the space the runner is heading for, or towards goal.
		var heading := aim.normalized() if j == controlled and aim.length() > 0.3 else forward(i)
		run = heading * clampf(offset.length()*0.32, 3.5, 9.5)
	elif crossing:
		run = (forward(i)*41.5 - spot(j)).limit_length(3.6)
	# Set the desired speed at reception. With constant rolling resistance,
	# launch speed and travel time follow from v² = u² - 2as.
	var arrival := 12.0 if driven else (7.0 if lead else 8.5)
	if i == STAR and style == 0:
		arrival += 1.5
	var speed := 0.0
	# Each estimate of travel time changes the distance to a moving receiver.
	for iteration in 6:
		var distance := minf(offset.length(), PASS_RANGE)
		speed = sqrt(arrival*arrival + 2.0*ROLL_DECEL*distance)
		var seconds := loft_time(distance) if airborne else 2.0*distance/(speed+arrival)
		if throw_in:
			speed = minf(17, speed)
			seconds = distance/speed
		var movement := runner_offset(j,seconds)
		# An established run takes priority over the default through-ball lane.
		var extra := run * maxf(0,1.0-movement.length()/maxf(1,run.length()))
		lead_target = (spot(j)+movement+extra).clamp(Vector3(-51,0,-33),Vector3(51,0,33))
		if crossing:
			# Not into the arms of the goalkeeper, and not past everybody.
			var deep := lead_target.dot(forward(i))
			if deep > 46.0: lead_target -= forward(i)*(deep-46.0)
			lead_target.z = clampf(lead_target.z,-10.0,10.0)
		offset = (lead_target-ground()).limit_length(PASS_RANGE)
	lead_target = ground()+offset
	shipped = {"by":i,"at":ground(),"far":offset.length(),"cross":crossing,"through":lead,"thrown":throw_in}
	if not throw_in:
		if crossing: stats[i].crosses += 1
		elif shipped.far >= Marks.LONG: stats[i].longs += 1
		if lead: stats[i].throughs += 1
	moment.emit("cross" if crossing else "through" if lead else "pass",j)
	if airborne:
		read_pass(i,12.0)
		loft(i,offset,crossing)
		if crossing: ricochet.cross(i)
		return
	rolling_pass = not throw_in
	read_pass(i,speed)
	var lift := 0.0
	if throw_in:
		gesture(i,"throw")
		# Thrown from behind the line, in play from the line on.
		ball.position.y = 1.85
		ball.position.z = clampf(ball.position.z,-33.9,33.9)
		lift = 2.0
	else:
		gesture(i,("bowl" if offset.length() < 24 else "hurl") if cradled == i else "instep" if driven else ("outside" if lead else "inside"))
	if weaker_side(i,offset.normalized()): stats[i].weaker += 1
	var error := dispersion(i,offset.normalized(),"passing") * (0.031 if driven else 0.018)
	var direction := offset.normalized().rotated(Vector3.UP,randf_range(-error,error))
	release(i, direction * speed + Vector3.UP * lift)

# Longer matches bring more chances. Goalkeepers and defences are stricter then,
# so that a 12 minute match does not end with four times the goals of a short one.
# The Goals setting shifts it: below zero for more goals, above for fewer.
static var strictness := 0.0
## Difficulty, 2 is what the abilities say. For the other side: points on every ability,
## pace, and how much harder its shots are. A part of the last goes to your own side.
static var hardness := 2
const LEVELS := [[-15,.93,.60],[-7,.965,.28],[0,1.0,0.0],[4,1.015,-.12],[8,1.03,-.24]]
var gamble := 0
const WAITS := 7.0	# seconds a team sits off before it loses patience
var sat := [0.0,0.0]

func rigor(i := -1) -> float:
	var tilt: float = 0.0 if i < 0 or not staffed() else LEVELS[hardness][2] if i >= 11 else -.6*LEVELS[hardness][2]
	return clampf(sqrt(duration_seconds/180.0),0.8,2.0)+strictness-ease-(.35 if friendly else 0.0)+tilt

# How far a goalkeeper gets to a shot. Right in front of them only the body is in
# the way. With time to react the whole dive counts.
func save_reach(i: int, flown: float) -> float:
	var late := rigor()-1.0
	var skill: float = (attributes[i].defending-74)*0.009
	# At a penalty they pick a side before the kick, and it may be the wrong one.
	if gamble < 0: return 0.62
	if gamble > 0: return lerpf(0.7,2.32+skill,smoothstep(0.05,0.36,flown))
	# Getting down takes longer than getting up.
	var low := .96 if shot_kind == "low" and ball.position.y < .7 else 1.0
	return lerpf(0.44+0.20*late+skill*0.4,0.96+1.0*late+skill,smoothstep(0.06,0.46,flown))*low*(1.0-unset)+spread(i)*(1.0-unset)

## Off the line and close to the shooter, arms and legs wide, they cover much more of the
## goal. Not when the ball goes over them.
func spread(i: int) -> float:
	if last_shot < 0 or last_shot/11 == i/11 or ball.position.y > 1.25 or shot_kind == "penalty": return 0.0
	var out := 52.5+spot(i).dot(forward(i))
	return (.14+(attributes[i].defending-74)*.006)*smoothstep(2.6,6.0,out)*smoothstep(13.0,6.0,shot_from-out)

func count_shot(i: int, range_m: float, chance: float, kind: String) -> void:
	stats[i].xg += chance
	stats[i].shots += 1
	wings.chance(i)
	if previous >= 0:
		stats[previous].chances += 1
		stats[previous].xa += chance
		if builder >= 0 and builder != i: stats[builder].openers += 1
	shot_age = 0.0
	last_shot = i
	shot_from = range_m
	solo = carried_from.distance_to(ground())
	shot_kind = kind
	ricochet.shot(i)
	moment.emit("shot",i)
	shots[i / 11] += 1

## One for every shot, also when it is stopped twice or goes in off the gloves. A touch by a
## team mate on the way counts for whoever shot.
func on_target(i: int) -> void:
	if stats[i].shots <= stats[i].on_target and shot_age >= 0 and last_shot >= 0 and last_shot/11 == i/11: i = last_shot
	stats[i].on_target = mini(stats[i].shots,stats[i].on_target+1)

func shoot(i: int, kind := "standard", push := 0.0):
	if possession != i or throw_in:
		return
	var look := forward(i)*52.5 - ground()
	var range_m := maxf(0.1,look.length())
	if weaker_side(i,look.normalized()): stats[i].weaker += 1
	var difficulty := dispersion(i,look.normalized(),"finishing")*crowded*(1.0+0.30*push*push)
	var timing: String = footwork.timed if i == controlled and not header and not volley else ""
	if timing != "": difficulty *= {"perfect":.76,"good":.88,"early":1.14}[timing]
	if range_m < 16.5 and not header: difficulty *= 1.0-.25*perk(i,"finisher")
	elif range_m > 20: difficulty *= 1.0-.20*perk(i,"long")
	if header: difficulty *= 1.0-.30*perk(i,"header")
	# Transparent chance estimate based on shot distance, opening angle and pressure.
	var chance := clampf(0.96*exp(-range_m/11.5)*maxf(0.1,look.normalized().dot(forward(i)))/difficulty,0.008,0.92)
	unset = instinct.surprise(i)
	gamble = 0
	if penalty_kick:
		unset = 0.0
		chance = 0.76
		gamble = 1 if randf() < 0.45 else -1
	count_shot(i,range_m,chance,"penalty" if penalty_kick else "header" if header else "volley" if volley else "rebound" if parried < 3.0 else kind)
	var side := randf_range(-3.4, 3.4)
	if i == controlled:
		var error := (0.06+range_m*0.072)*difficulty*(0.62 if style == 1 and i == STAR else 1.0)*(1.0+0.30*(rigor(i)-1.0))
		var keeper_z := spot(11).z
		if absf(aim.z) < 0.1:
			side = (-2.1 if keeper_z >= 0 else 2.1) + randf_range(-error, error)
		else:
			side = aim.z * 3.05 + randf_range(-error, error)
	elif absf(spot((1 - i/11) * 11).z) > 0.75:
		side = -signf(spot((1 - i/11) * 11).z) * randf_range(1.7, 3.7)
	elif i%11 != 0 and flair.randf() < instinct.placed(i):
		# Whoever can finish looks for a corner, the far one more often than the near one.
		side = (-signf(ground().z) if flair.randf() < .64 else signf(ground().z) if absf(ground().z) > .3 else 1.0)*randf_range(1.9,3.2)
	if i != controlled:
		# The computer misses too: distance, pressure and finishing spread the shot.
		side += randf_range(-1,1)*difficulty*(0.62+range_m*0.092)*(1.0+0.42*(rigor(i)-1.0))*(.76 if instinct.served(i) else 1.0)
	if kind == "power":
		side += randf_range(-1.15,1.15)*difficulty
	elif kind == "low":
		side += randf_range(-.9,.9)*difficulty*range_m/16.0
	elif kind == "finesse":
		var post := 3.15+range_m*.018	# far out even a curled one can go past the post
		side = clampf(side,-post,post)
	var offset := forward(i) * 52.5 + Vector3.BACK * side - ground()
	var speed := 25.0 + (rating * 0.06 if i == controlled else 0.0)
	if i == STAR and style == 1:
		speed += 2.8
	speed += (attributes[i].finishing - 70)*0.065
	if range_m > 20: speed += 1.2*perk(i,"long")
	speed += push*6.5
	if timing == "perfect":
		speed += 1.0
		say("Perfect contact",.7)
		moment.emit("sweet",i)
		footwork.feel(.5,.8,.14)
	if kind == "power":
		speed += 6.0
	elif kind == "low":
		speed += 2.0
	elif kind == "chip":
		speed = clampf(range_m / 1.55,6.0,20.0)
	elif kind == "finesse":
		speed *= 0.83
	if header:
		speed *= 0.64
	var duration := maxf(0.15, offset.length() / speed)
	# From further out more shots climb over the bar.
	var climb := maxf(0,randf_range(-1.1,1.0))*difficulty*(0.35+range_m*0.055)
	var rise := randf_range(0.35,1.65)+climb*0.62 if i == controlled else randf_range(0.30,1.75)+climb*1.25
	# All the power there is lifts the ball as well.
	rise += maxf(0,push-0.72)*randf_range(0.6,3.4)
	var lift := minf(9.0, rise / duration + 4.9 * duration)
	spin = 0
	if kind == "power":
		lift = minf(lift,2.4)
	elif kind == "low":
		# Hard and along the ground, under the arms of the goalkeeper.
		lift = minf(randf_range(.5,1.5)+climb*1.4,3.2)
	elif kind == "chip":
		lift = 4.85*duration + 0.5
	elif kind == "finesse":
		spin = (0.41 if side > 0 else -0.41)
		offset = offset.rotated(Vector3.UP,-0.5*spin*duration)
	if header or volley:
		lift = maxf(-1.5, lift - ball.position.y/duration)
	if not header and not volley:
		gesture(i,"finesse" if kind == "finesse" else "instep")
	release(i, offset.normalized() * speed + Vector3.UP * lift)

func release(i: int, impulse: Vector3):
	audio.cue("kick")
	penalty_kick = false
	throw_in = false
	if not exempt:
		var line := offside_line(i)
		for j in range(i/11*11, i/11*11+11):
			if j != i and spot(j).dot(forward(i)) > line:
				flagged.append(j)
	exempt = false
	flight = impulse
	possession = -1
	cradled = -1
	if "aim_yaw" in players[i]:
		# The body opens up towards where the ball goes.
		players[i].aim_yaw = facing[i].signed_angle_to(impulse.slide(Vector3.UP),Vector3.UP)
	cooldown[i] = clampf(impulse.length() / 40, 0.24, 0.48)
	if i == 0: gloves.rest = .9
	struck = i

# Match each available defender to one runner. Consider the most dangerous
# runners first and leave a defender in zone if the runner is too far away.
func assign_marks(team: int):
	marks.fill(-1)
	var start := team * 11
	var threats: Array[int] = []
	var goal := -forward(start) * 52.5
	var opponents := (1-team)*11
	for j in range(opponents+1,opponents+11):
		if j != possession and not stats[j].reds and spot(j).distance_to(goal) < 38:
			threats.append(j)
	threats.sort_custom(func(a,b): return spot(a).distance_squared_to(goal) < spot(b).distance_squared_to(goal))
	for runner in threats:
		var best := 15.0
		var marker := -1
		var point := spot(runner) + velocity[runner] * 0.4
		for i in range(start+1,start+11):
			if slot_for(i) > 7 or i in [controlled,chase[team],pressure[team]] or stats[i].reds or marks[i] >= 0:
				continue
			var cost := spot(i).distance_to(point) + (1-energy[i])*3
			if cost < best:
				best = cost
				marker = i
		if marker >= 0:
			marks[marker] = runner

func keeper_position(i: int) -> Vector3:
	var attack := forward(i)
	var p := ground()
	var goal := -attack * 52.5
	if cooldown[i] > 0 or penalty_kick:
		return spot(i)
	if cradled == i:
		# Up from the ground first, then out towards the edge of the area.
		return spot(i) if hold < 1.3 else -attack*39+Vector3.BACK*clampf(spot(i).z,-12,12)
	if shot_age >= 0 and flight.dot(attack) < -1:
		if shot_age-veil < 0.22 - (attributes[i].defending-70)*0.003:
			return spot(i)
		var eta := clampf((spot(i).x-p.x)/flight.x, 0, 0.5)
		var path := flight.rotated(Vector3.UP,spin*eta*0.5)
		return Vector3(spot(i).x,0,clampf(p.z + eta * path.z,-3.6,3.6))
	var early: Vector3 = craft.sweep(i)
	if early != Vector3.INF: return early
	if possession >= 0 and possession/11 != i/11 and p.dot(attack) < -31 and craft.alone(possession):
		# Nobody else left. Out to make themselves big, and down at the feet when close.
		var out := p+attack*51
		return -attack*51 + out.limit_length(minf(9.0,out.length()*0.52))
	if possession >= 0 and possession/11 != i/11 and p.dot(attack) < -39 and absf(p.z) < 11:
		# Out to narrow the angle, but never onto the striker's toes.
		var out := p+attack*51
		return -attack*51 + out.limit_length(minf(4.6,out.length()*0.40))
	if sets.live > 0 and sets.struck in ["corner","wide"] and shot_age < 0 and possession < 0:
		# Off the line only for a ball they are sure to reach.
		return landing if sets.brave and last_touch/11 != i/11 else -attack*51.4+Vector3.BACK*clampf(p.z*.12,-1.6,1.6)
	if possession < 0:
		if lofted and last_touch/11 != i/11 and landing.distance_to(goal) < 9 and (landing-p).dot(flight)>0:
			var time_left := p.distance_to(landing)/maxf(1,flight.slide(Vector3.UP).length())
			if spot(i).distance_to(landing) < time_left * 5.5 + 1.2:
				return landing
		if p.dot(attack) < -40 and absf(p.z) < 8:
			return p + flight.slide(Vector3.UP) * 0.15
	# On the line from the ball to the middle of the goal, so both corners are
	# equally far away.
	return -attack * 50.3 + Vector3.BACK * clampf(p.z * 2.2/maxf(2.2,(p+attack*52.5).dot(attack)), -2.7, 2.7)

# Towards goal, bending around the nearest opponent in the way.
func dribble_line(i: int) -> Vector3:
	var way := (forward(i)*51-spot(i)).normalized()
	if mind.who == i and mind.age < .5 and i != controlled and mind.way != Vector3.ZERO: return mind.course(i)
	var push := Vector3.ZERO
	for k in range((1-i/11)*11+1,(1-i/11)*11+11):
		if stats[k].reds: continue
		var gap := spot(k)-spot(i)
		var ahead := gap.dot(way)
		if ahead < 0.3 or ahead > 7.0: continue
		var aside := gap-way*ahead
		if aside.length() > 2.6: continue
		var turn := -aside.normalized() if aside.length() > 0.15 else Vector3(0,0,1 if spot(i).z < 0 else -1)
		push += turn*(1-ahead/7.0)*(1.4-aside.length()*0.35)
	var line := (way+push).normalized()
	# Stay on the pitch when the space is on the touchline side.
	if absf(spot(i).z) > 30 and signf(line.z) == signf(spot(i).z): line.z = 0
	return line*8.0

func destination(i: int) -> Vector3:
	var team := i / 11
	var attack := forward(i)
	var p := ground()
	if possession == i:
		return p + dribble_line(i)
	if i % 11 == 0:
		return keeper_position(i)
	if breaks.waiting() and breaks.kind in ["Offside","Free kick"] and i/11 != breaks.team and spot(i).distance_to(breaks.at) < 10.0:
		# Ten metres, please.
		return breaks.at+(spot(i)-breaks.at+forward(breaks.team*11)*.5).normalized()*10.8
	if sets.live > 0:
		var errand: Vector3 = sets.errand(i)
		if errand != Vector3.INF: return errand
	var plan: Dictionary = plans[team]
	if keeper_holds():
		if team == possession/11:
			# Offer short passes: centre-backs split, full-backs go wide and high.
			var place := slot_for(i)
			if place <= 5:
				var out: Vector3 = [Vector3.ZERO,Vector3(-27,0,-29),Vector3(-41,0,-17),Vector3(-41,0,17),Vector3(-27,0,29),Vector3(-26,0,0)][place]
				return out*attack.x
		elif chase[team] == i:
			return p - attack*(11.0 if plan.press > 1 else 17.0)
	if i == pressure[team]:
		# Right after losing it the second man goes for the ball as well.
		return p + attack*0.4 if since_loss[team] < plan.counter else p - attack * 2.8
	if i == swarm[team]:
		# The third shuts the nearest way out.
		var way_out := nearest(1-team,p,possession)
		return p.lerp(spot(way_out),0.55) if way_out >= 0 else p - attack*2.0
	if chase[team] == i and contain[team]:
		return p - attack*minf(9.0,4.0+(p.dot(attack)-plan.zone)*0.25)
	if air.fights(i): return air.place(i)
	if i == target and lofted and (landing-p).dot(flight)>0:
		return landing
	if craft.dashes(i): return craft.dash(i)
	if craft.offers_to(i): return craft.offer_at(i)
	if i == target:
		return meeting_point(i)
	if guard.jockeys(i): return guard.hold_up(i)
	if (chase[team] == i and (possession < 0 or possession / 11 != team)):
		if possession < 0: return p + flight.slide(Vector3.UP) * 0.19
		# Meet the runner on the way instead of following in their tracks.
		var path := velocity[possession]
		var apart := spot(i).distance_to(p)
		return p + path*clampf(0.10+(apart-1.2)/13.0,0.10,0.75)
	return station(i)+helpers.shift(i)

## Where the position of a player is at the moment, whatever else there is to do.
func station(i: int) -> Vector3:
	var team := i / 11
	var attack := forward(i)
	var p := ground()
	var plan: Dictionary = plans[team]
	var shape: Vector3 = SHAPE[slot_for(i)] * attack.x
	var push := mentality(team) * 4.0
	var attacking := last_touch >= 0 and last_touch / 11 == team
	shape.x += p.x * 0.62 + attack.x * (push + (16.0 if attacking else 0.0) + plan.line*(0.6 if attacking else 1.0))
	shape.z *= plan.width if attacking else plan.narrow
	shape.z += p.z * 0.31
	var slot := slot_for(i)
	if attacking and possession >= 0:
		# Fullbacks overlap wide carriers. The near midfielder offers a safe return lane.
		if slot in [1,4] and p.z*shape.z > 0 and absf(p.z) > 10 and energy[i] > 0.32 and mentality(team) >= 0 and plan.overlap:
			shape.z = signf(p.z)*28
			shape.x = attack.x*minf(p.dot(attack)+6,offside_line(i)-1)
		if slot in [6,7] and p.z*SHAPE[slot].z*attack.x > 0 and p.dot(attack) > 0:
			shape = p-attack*9-Vector3.BACK*signf(p.z)*7
		if slot >= 8 and turnover > 0 and energy[i] > 0.26:
			shape.x += attack.x*(8+plan.runs)
	if slot >= 8 and attacking and p.dot(attack) > 25:
		# The winger on the side of the ball keeps the pitch wide, the others come inside.
		shape.z = signf(shape.z)*27.0 if slot != CENTRE and p.z*shape.z > 0 and absf(p.z) < 20 else shape.z*0.55
	if attacking and slot >= 8 and possession >= 0:
		var last := offside_line(i)
		# The striker plays on the shoulder of the last man, the wingers a few steps behind.
		if p.dot(attack) > -24.0 and last-p.dot(attack) < 34.0: shape.x = attack.x*maxf(shape.dot(attack),last-(1.4 if slot == CENTRE else 6.0))
		shape.x = attack.x * minf(shape.dot(attack),last-0.65)
	if not attacking: return guard.stands(i,block.place(i,shape))
	if team == 0 and slot <= 4: shape.x += gloves.back_line*attack.x*4.5
	var part: Vector3 = assault.place(i)
	return part if part != Vector3.INF else shape

func running_speed(i: int, sprint: bool, cautious: bool) -> float:
	var speed := 8.4 if sprint else 6.0
	speed += (attributes[i].pace-70)*0.031
	speed *= 0.81 + 0.19*minf(1,energy[i]*1.8)
	if hardness != 2 and i >= 11 and staffed(): speed *= LEVELS[hardness][1]
	if minute > 50: speed *= 1.0-(1.0-changes.legs(i))*.5	# heavy legs towards the end
	if cautious:
		speed *= 0.58
	if i == controlled:
		speed += (rating - 60) * 0.029
	if i == STAR and style == 2 and (sprint or i == 0 and gloves.rushing):
		speed += 1.05
	if sprint: speed += .45*perk(i,"rocket")
	if i == possession:
		speed *= 0.94+.035*perk(i,"glue")
	speed *= tricks.boost(i)*elements.legs
	if limping.has(i):
		speed *= 0.82
	return speed

# Fast players leave the mark sooner, good technicians turn and stop on a smaller space.
func quickness(i: int) -> float:
	# Goalkeepers hardly run, but their first steps are short and explosive.
	return elements.grip*(1.0+(attributes[i].pace-70)*0.007)*(0.80+energy[i]*0.20)*(1.12 if i == controlled else 1.5 if i%11 == 0 else 1.0)

func nimbleness(i: int) -> float:
	# Whoever is at the controls feels every tenth of a second. With the ball it stays heavier.
	return elements.grip*(1.0+(attributes[i].control-70)*0.006)*(0.84+energy[i]*0.16)*((1.14 if i == possession else 1.26) if i == controlled else 1.5 if i%11 == 0 else 1.0)

## Where the computer steers. Whoever is running knows that they cannot stop or turn at
## once, so they aim ahead of their own momentum and slow down before they arrive.
func steer_to(i: int, place: Vector3) -> Vector3:
	var gap := place-spot(i)
	var way := gap.length()
	if way < 0.02: return Vector3.ZERO
	if i%11 == 0: return (gap*2.4-velocity[i]*0.10).limit_length()
	var along := gap/way
	var stray := velocity[i]-along*velocity[i].dot(along)
	return ((gap-stray*0.22).normalized()*minf(1.0,sqrt(2.0*10.0*way)/7.0*minf(1.0,way*4.0))).limit_length()

func move_player(i: int, dt: float):
	cooldown[i] -= dt
	if tackles.down(i) or gloves.busy(i):
		# On the grass: sliding, lying, getting up.
		velocity[i] = gloves.glide(dt) if gloves.busy(i) else tackles.glide(dt) if i == slide_player and sliding > 0 else velocity[i].move_toward(Vector3.ZERO,9*dt)
		players[i].position += velocity[i]*dt
		stats[i].distance += velocity[i].length()*dt
		if players[i].has_method("locomotion"): players[i].locomotion(false,false)
		senses(i)
		if "wish" in players[i]:
			players[i].wish = Vector3.ZERO
			players[i].wish_yaw = INF
		players[i].animate(velocity[i].length(),dt,false)
		return
	if tricks.on(i) and possession == i:
		tricks.steer(i,dt)
		return
	var assist := mode == "player" and i == controlled and i == STAR and i != 0 and possession != i and Input.is_action_pressed("switch") and aim.length_squared() < 0.01
	var drive := aim if i == controlled and not assist else steer_to(i,heading_for(i,true))
	if gloves.mine(i) and possession != i and target != i: drive = gloves.drive()
	if i == controlled and (i == target or air.fights(i)) and possession < 0:
		# Meet the pass: on its own with the stick released, otherwise by bending
		# the run towards it when both point roughly the same way.
		var path := meeting_point(i)-spot(i)
		var close := path.limit_length()
		if aim.length_squared() < 0.02:
			drive = close
		elif path.length() > 0.3 and aim.normalized().dot(path.normalized()) > 0.15:
			drive = aim.lerp(close.normalized()*aim.length(),0.55).limit_length(maxf(aim.length(),close.length()))
	if i == possession and drive.length_squared() > 0.02:
		# Nobody can turn away from a ball that is still rolling ahead of them.
		var ahead := ground()+touch_velocity*0.10-spot(i)
		if ahead.length() > 1.15:
			drive = drive.lerp(ahead.normalized()*drive.length(),clampf((ahead.length()-1.15)*1.3,0,0.85))
	# Keep supporting runs apart without steering a receiver away from a pass.
	if i!=controlled and i!=target and i!=possession and i!=chase[i/11] and i%11!=0:
		var space = Vector3.ZERO
		var first = (i/11)*11
		for j in range(first,first+11):
			if j==i or stats[j].reds: continue
			var gap = spot(i)-spot(j)
			if gap.length_squared()<6.25:
				space+=gap.normalized()*(1.0-gap.length()/2.5)
		drive = (drive+space*0.85).limit_length()
	var sprint: bool = Input.is_action_pressed("sprint") if i == controlled else i == chase[i/11] and not contain[i/11] or i == target or craft.dashes(i) or sets.hurry(i) or i == swarm[i/11] or i == pressure[i/11] and since_loss[i/11] < plans[i/11].counter + 1.0
	# Between a jog and a sprint: long runs to where they belong.
	var striding: bool = not sprint and block.hurries(i)
	sprint = sprint or striding
	var cautious := i == controlled and Input.is_action_pressed("shield")
	if gloves.mine(i) and possession != i: sprint = (sprint or gloves.rushing) and shot_age < 0
	sprint = sprint and not cautious and energy[i] > 0.08 and drive.length_squared() > 0.1
	var cost: float = elements.drain*(.45 if striding else 1.0)-.25*perk(i,"engine")-(.09*perk(STAR,"leader") if i < 11 else 0.0)
	energy[i] = clampf(energy[i] + dt * ((-0.078 + 0.0006*(attributes[i].stamina-70))*cost if sprint else 0.037), 0, fresh if i == STAR else 1.0)
	var haste := urgency(i)
	var speed := running_speed(i,sprint,cautious)*haste*(.93 if striding else 1.0)
	var calmly := lerpf(.5,1.0,smoothstep(.5,1.0,haste))
	if i == controlled and not breaks.waiting() and not air.fights(i) and Input.is_action_just_pressed("lob") and (possession >= 11 or possession < 0 and last_touch >= 11 and target != controlled):
		tackles.start_slide(i,true)
		if tackles.down(i): return
	if i%11 == 0 and shot_age >= 0 and last_touch/11 != i/11: speed *= (0.48 if veil <= 0 or last_touch != controlled else 0.42) if gamble == 0 else 0.0 # Shuffling across, the dive does the rest.
	var kicking: bool = footwork.busy(i)
	if kicking: speed *= 0.62 if footwork.swing.shot else 0.80
	if throw_in and i == possession:
		# Both feet stay behind the line until the ball is in play.
		drive = Vector3.ZERO
		if i == controlled and aim.length() > 0.3: facing[i] = facing[i].slerp(aim.normalized(),minf(1,8*dt)).normalized()
	velocity[i] = Pace.step(velocity[i],drive*speed,dt,quickness(i)*calmly,nimbleness(i)*calmly)
	var metres := velocity[i].length() * dt
	stats[i].distance += metres
	if sprint and velocity[i].length() > 6:
		stats[i].sprint_distance += metres
	players[i].position += velocity[i] * dt
	var look := velocity[i] if velocity[i].length() > 0.4 else (ground() - spot(i) if i != possession else facing[i])
	if cautious:
		if i == possession:
			look = spot(i) - spot(chase[1])
		else:
			look = ground()-spot(i)
	# Goalkeepers shuffle across with their eyes on the ball.
	if i%11 == 0 and i != possession and (i != controlled or gloves.mine(i)) and velocity[i].length() < 5 and ground().distance_to(spot(i)) < 45: look = ground()-spot(i)
	var watches := faces_ball(i)
	if watches: look = ground()-spot(i)
	if kicking and footwork.swing.motion != "heel": look = footwork.swing.way
	if tackles.going.has(i): look = ground()-spot(i)
	if look.length_squared() > 0.001:
		# A body needs a moment to come round, even on the spot.
		var turning := angle_difference(players[i].rotation.y,atan2(-look.x,-look.z))
		var most := (7.0 if watches else 10.0+2.0*float(i == controlled or i%11 == 0))*dt
		players[i].rotation.y += clampf(turning*minf(1,(6.5 if watches else 13.0)*dt),-most,most)
		facing[i] = -players[i].basis.z
	if players[i].has_method("locomotion"):
		players[i].locomotion(possession == i, cautious)
	senses(i)
	if "wish" in players[i]:
		players[i].wish = drive*speed
		players[i].wish_yaw = atan2(-look.x,-look.z) if look.length_squared() > 0.001 else INF
	players[i].animate(velocity[i].length(), dt, struck == i)
	if struck == i: struck = -1

# Bodies keep apart. Then the challenges for the ball, see tackles.gd.
func resolve_contacts():
	part_bodies()
	tackles.challenge(tick)

func part_bodies() -> void:
	for i in 22:
		if stats[i].reds:
			continue
		for j in range(i):
			if stats[j].reds:
				continue
			var offset := spot(i) - spot(j)
			# Whoever lies on the grass takes less room, others jump over them.
			var room := 0.8 if tackles.floored.is_empty() or not tackles.floored.has(i) and not tackles.floored.has(j) else 0.35
			# A wall stands shoulder to shoulder.
			if offset.length_squared() < room*room and not (sets.live > 0 and i in sets.wall and j in sets.wall):
				var shift := (offset.normalized() if offset.length_squared()>0.000001 else Vector3.RIGHT) * (room - offset.length()) * 0.5
				players[i].position += shift
				players[j].position -= shift
				footwork.bump(i,j,tick)
	for i in 22:
		# Not those who fetch the ball from behind the line or walk off for good.
		if not stats[i].reds and not (breaks.waiting() and i == breaks.taker) and not (throw_in and i == possession and breaks.on): players[i].position = spot(i).clamp(Vector3(-52,0,-33.8), Vector3(52,0,33.8))

# Nobody but the goalkeeper was left between the one brought down and the goal.
# Inside the area the penalty is enough.
func last_man(offender: int) -> bool:
	var at := spot(possession)
	var way := forward(possession)
	if offender%11 == 0 or at.dot(way) < 14 or at.dot(way) >= 36 or absf(at.z) > 17 or velocity[possession].dot(way) < 2.5: return false
	var goal := way*52.5
	for k in range(offender/11*11+1,offender/11*11+11):
		if k != offender and not stats[k].reds and spot(k).distance_to(goal) < at.distance_to(goal)+1.0 and absf(spot(k).z-at.z) < 16: return false
	return true

# Too late, and the man goes down. In a crowded area it happens a little sooner.
func mistimed(i: int, trailing: bool) -> bool:
	var risk_taken: float = .15+(.10 if trailing else 0.0)+(.02 if plans[i/11].counter > 1.0 else 0.0)-(attributes[i].defending-72)*.003
	if spot(possession).dot(forward(possession)) > 36 and absf(spot(possession).z) < 20.16: risk_taken *= 1.7
	# Nobody wants to be the last man who fouls, or to be booked twice.
	if last_man(i): risk_taken *= .3
	risk_taken *= 1.0-.4*perk(i,"thief")
	if standing(possession): risk_taken *= .4
	if stats[i].yellows: risk_taken *= .5
	return flair.randf() < risk_taken

func standing(i: int) -> bool:
	return hold > .8 and velocity[i].length() < 1.2 and skill_time <= 0 and not (i == controlled and Input.is_action_pressed("shield"))

# A challenge is a contest between defending and control. Shielding, a tackle
# from behind and close control protect the ball. A long touch exposes it.
func wins_ball(i: int, manual: bool, sliding_now: bool, trailing: bool) -> bool:
	if i % 11 == 0:
		return true
	var carrier := possession
	var chance: float = 0.44+(attributes[i].defending-attributes[carrier].control)*0.013
	if manual: chance += 0.20
	# Somebody who stands still with the ball in front of them is easy, unless they shield it.
	if standing(carrier): chance += 0.24
	chance += .13*perk(i,"thief")-.12*perk(carrier,"glue")
	if sliding_now: chance += 0.24
	if skill_time > 0 and skill_by == possession: chance -= .16*perk(possession,"trick")+0.26+maxf(0,attributes[possession].control-60)*0.007
	if trailing: chance -= 0.16
	if carrier == controlled and Input.is_action_pressed("shield"): chance -= 0.24
	var ahead := ground().distance_to(spot(carrier))
	if ahead > 0.95 and ground().distance_to(spot(i)) < ahead: chance += 0.24
	return randf() < clampf(chance,0.08,0.92)

## Chance that a foul hurts somebody. 0 outside career league matches.
var risk := 0.0
var limping := {}

## He plays on at reduced speed. The diagnosis follows after the match.
func injure(i: int) -> void:
	if limping.has(i): return
	limping[i] = true
	moment.emit("injury",i)
	stats[i].hurt = true
	record_event("injury",i)

## A foul in the middle of play. People react before the free kick is set up.
func foul(offender: int) -> void: tackles.whistle(offender)

## Foul and free kick at once.
func award_foul(offender: int):
	var victim := possession
	bring_down(offender,victim)
	var at := spot(victim)
	var what := book_foul(offender,victim)
	place_foul(offender,victim,what,at)
	announce_foul(offender,victim,what)

func bring_down(offender: int, victim: int) -> void:
	# Clipped from behind people fly forward, hit from the side they roll.
	var behind := (spot(offender)-spot(victim)).dot(facing[victim]) < -0.4
	gesture(victim,"tumble" if behind and velocity[victim].length() > 2.5 else "fall")

## Counts it and decides about cards. Everything is judged where it happened.
func book_foul(offender: int, victim: int) -> Dictionary:
	var painful := randf() < risk*(0.13 if slide_player == offender and sliding > 0 else 0.05)
	if painful: injure(victim)
	fouls[offender / 11] += 1
	var row := stats[offender]
	row.fouls += 1
	var card := ""
	# Book reckless challenges from behind and persistent offenders.
	if friendly: pass
	elif offender % 11 != 0 and (slide_player == offender and sliding > 0 or row.fouls >= (3 if row.yellows == 0 else 5) or velocity[offender].length()>7.2):
		row.yellows += 1
		card = "   /   Yellow card"
		record_event("yellow",offender)
		if row.yellows == 2: card = "   /   Sent off"
	elif last_man(offender): card = "   /   Sent off"
	var off := card.ends_with("Sent off")
	if off:
		row.reds = 1
		row.minutes = clampi(ceili(minute),1,90+15*extra_period)
		record_event("red",offender)
	var at := spot(victim)
	return {"card":card,"painful":painful,"off":off,"penalty":at.dot(forward(victim)) >= 36 and absf(at.z) < 20.16}

func announce_foul(offender: int, victim: int, what: Dictionary) -> void:
	var called: String = lineup[victim].get("name","Player") if lineup.size() == 22 else "Player"
	var who := called.get_slice(" ",called.get_slice_count(" ")-1)
	say(("Penalty" if what.penalty else "Free kick") + what.card + ("   /   %s hurt"%who if what.painful else ""), 2.6 if what.painful else 2.0)
	audio.cue("whistle")
	moment.emit("red" if stats[offender].reds else "yellow" if what.card != "" else "foul",offender)
	if what.penalty: moment.emit("penalty",sets.taker if sets.kind != "" else victim)

## Everybody goes to where a free kick or a penalty wants them. `lingered` when the pitch
## has already had its moment.
func place_foul(offender: int, victim: int, what: Dictionary, at: Vector3, lingered := false) -> void:
	var taker := victim
	if what.off:
		if lingered: officials.walk_off(offender)
		else: players[offender].visible = false
		if offender == controlled: controlled = nearest(0,at)
	sliding = -1
	var attack := forward(taker)
	var penalty: bool = what.penalty
	if lingered and breaks.on and not penalty and sets.fits(victim/11,at,false,false) == "":
		# Far from both goals somebody just takes it.
		for i in 22: if "event" in players[i] and i != offender and i != victim: players[i].event = ""
		breaks.begin("Free kick",victim/11,at,nearest(victim/11,at,victim) if what.painful or tackles.floored.has(victim) else victim)
		return
	if penalty:
		at = attack * 41.5
	for i in 22:
		if i == taker:
			continue
		if penalty and i == (1 - taker / 11) * 11:
			players[i].position = -forward(i) * 52
		elif penalty and spot(i).dot(attack) > 32:
			players[i].position.x = attack.x * (31 - i % 5)
		elif i / 11 != taker / 11 and spot(i).distance_to(at) < 9.15:
			players[i].position = at + (spot(i)-at).normalized() * 9.2
		players[i].position = spot(i).clamp(Vector3(-52,0,-33.8), Vector3(52,0,33.8))
		velocity[i] = Vector3.ZERO
	players[taker].position = at - attack * 0.65
	velocity[taker] = Vector3.ZERO
	facing[taker] = attack
	if lingered:
		for i in 22: if "event" in players[i]: players[i].event = ""
	last_touch = -1
	give(taker, at)
	delay = 0.45 if lingered else 1.25
	penalty_kick = penalty
	var kind: String = sets.fits(taker/11,at,false,penalty)
	if kind != "":
		# The specialist of the team takes it, not whoever was brought down.
		sets.begin(kind,taker/11,at)
		delay = 0.35 if lingered else 1.6 if what.painful or what.card != "" else 1.15

# How hard this ball is to kill: its speed against the receiver, its height,
# opponents nearby and the receiver's control. Returns the chance of a heavy touch.
func touch_risk(i: int, incoming: Vector3, height: float) -> float:
	var clash := (incoming-velocity[i]).slide(Vector3.UP).length()
	var stress := 0.0
	for j in range((1-i/11)*11,(1-i/11)*11+11):
		if not stats[j].reds:
			stress += maxf(0,2.2-spot(j).distance_to(spot(i)))
	# Who is at the controls gets to the ball faster, see nimbleness(). That must not cost the touch.
	var risk := clampf((clash-(11.6 if i == controlled else 10.5))/20.0,0,1)*0.42+clampf((height-0.4)/1.1,0,1)*0.15+minf(0.16,stress*0.06)
	risk += (70-attributes[i].control)*0.006
	if i == controlled and Input.is_action_pressed("shield"):
		risk *= 0.5
	return clampf(risk,0.008,0.5)

# A good first touch kills the ball beside the receiver, who then keeps it until
# someone takes it away. A heavy one runs a few metres loose.
var arriving := 0.0	# height of the ball that is being controlled
func receive(i: int):
	var incoming := flight.slide(Vector3.UP)
	var height := ball.position.y
	var clean := i%11 == 0 or randf() >= touch_risk(i,flight,height)
	var caught := i%11 == 0 and last_touch >= 0 and last_touch/11 != i/11
	arriving = height
	give(i,ground())
	arriving = 0.0
	if caught and keeper_holds(): cradled = i
	ball.position.y = height
	falling = minf(0,flight.y)*0.3
	if clean:
		if footwork.takes_along(i,incoming): return
		touch_velocity = incoming*0.16+velocity[i]*0.7
		touch_timer = 0.10
		return
	var bounce := (incoming.normalized()+velocity[i]*0.10+facing[i]*0.3).normalized().rotated(Vector3.UP,randf_range(-0.7,0.7))
	possession = -1
	loose_by = i
	rolling_pass = true
	flight = bounce*clampf(incoming.length()*0.34,3.2,6.0)
	cooldown[i] = 0.3
	if i == controlled:
		say("Heavy touch",0.8)

# Keeps a ball that came down out of the air falling while it is carried.
func settle_ball(dt: float):
	if ball.position.y <= RADIUS and falling >= 0:
		ball.position.y = RADIUS
		return
	falling -= 9.81*dt
	ball.position.y += falling*dt
	if ball.position.y < RADIUS:
		ball.position.y = RADIUS
		falling = -falling*0.32 if falling < -1.6 else 0.0

# A touch sets the ball rolling until the next footfall. Sprinting pushes it
# further ahead, which opens a longer window for a tackle. The carrier stays in
# charge of it through turns and only loses it to an opponent.
func carry_ball(dt: float):
	var i := possession
	if cradled == i or throw_in:
		var rest := spot(i)+facing[i]*0.34
		ball.position = ball.position.move_toward(Vector3(rest.x,RADIUS,rest.z),6*dt)
		touch_velocity = velocity[i]
		falling = 0.0
		return
	if tricks.on(i):
		tricks.carry(dt)
		return
	if footwork.busy(i):
		# The last touch sets the ball up beside the standing foot.
		var left: float = maxf(footwork.swing.left,dt)
		var place := spot(i)+velocity[i]*left*0.85+facing[i]*0.50
		touch_velocity = ((place-ground())/left).limit_length(11)
		ball.position += touch_velocity*dt
		touch_timer = 0.0
		settle_ball(dt)
		footwork.guide(i,ball.position+touch_velocity*maxf(0,left-dt),left,footwork.swing.way)
		return
	var shielding := i == controlled and Input.is_action_pressed("shield")
	var speed := velocity[i].length()
	touch_timer -= dt
	var offset := ground()-spot(i)
	# A cut or a stop needs another touch right away, once a foot can reach it.
	var wanted := velocity[i] if speed > 1.0 else Vector3.ZERO
	var astray := offset.length() < 1.3 and (touch_velocity-wanted).length() > 3.0 and touch_velocity.dot(wanted) < 0.88*touch_velocity.length()*wanted.length()
	var hasty := astray and touch_span-touch_timer > 0.07
	if hasty and touch_timer > 0.04: touch_timer = 0.04
	if touch_timer <= 0:
		# The faster the run, the longer the ball rolls between two touches.
		var sprint := speed > 6.25
		# In a turn they are short and quick.
		touch_timer = 0.15 if shielding else 0.22 if speed < 1.0 or astray else 0.50 if sprint else 0.36
		touch_timer *= 1.0 + (70-attributes[i].control)*0.004
		touch_span = touch_timer
		var stride := .46 if shielding else .58 if astray else (SPRINT_TOUCH if sprint else RUN_TOUCH)

		var foot := spot(i)-velocity[i]*dt+facing[i]*stride
		var pace := velocity[i] + (foot-ground()) / touch_timer
		touch_velocity = pace.limit_length(12.5)
		if speed > 1:
			touch_velocity += pace.normalized()*ROLL_DECEL*touch_timer*0.5
	elif touch_timer < 0.13 and speed > 0.8 and not shielding:
		var roll_time := touch_timer+dt
		var arrival := touch_velocity.move_toward(Vector3.ZERO,ROLL_DECEL*roll_time)
		var meet := ball.position+(touch_velocity+arrival)*(.5*roll_time)
		footwork.guide(i,meet,touch_timer,velocity[i])
	var next := touch_velocity.move_toward(Vector3.ZERO,ROLL_DECEL*dt)
	ball.position += (touch_velocity+next)*(0.5*dt)
	touch_velocity = next
	settle_ball(dt)

func move_ball(dt: float):
	var before := ground()
	var origin := ball.position
	if possession >= 0:
		carry_ball(dt)
	elif rolling_pass:
		var next := flight.move_toward(Vector3.ZERO, elements.rolling(ball.position)*dt)
		ball.position += (flight+next) * (0.5*dt)
		flight = next
		settle_ball(dt)
	else:
		if absf(spin) > 0.001:
			flight = flight.rotated(Vector3.UP,spin*dt)
			spin *= exp(-dt*0.3)
		flight.y -= (9.81+dip) * dt
		if ball.position.y > RADIUS+.05: flight += elements.push(AIR_DRAG if lofted else 0.065,dt)
		flight *= exp(-(AIR_DRAG if lofted else 0.065) * dt)
		ball.position += flight * dt
		if ball.position.y < RADIUS:
			spin *= 0.55
			dip = 0.0
			ball.position.y = RADIUS
			if lofted and flight.y < -1.0:
				# Inelastic turf contact also sheds tangential velocity.
				flight.x *= minf(.9,0.56*elements.skid)
				flight.z *= minf(.9,0.56*elements.skid)
			flight.y = -flight.y * (0.38 if lofted else 0.53) * elements.spring if flight.y < -1.0 else 0.0
			flight = flight.move_toward(Vector3.ZERO, dt * 3.3 * elements.roll)
	sets.hits_wall(origin)
	if possession < 0 and ricochet.meets(origin): pass
	rebound(origin)
	var travel := ground() - before
	if travel.length_squared() > 0.00001:
		ball.rotate(Vector3.UP.cross(travel).normalized(), travel.length() / RADIUS)
	if beyond > 0:
		# Over the bar or past the post, on its way to the boards.
		beyond -= dt
		netting.outside(origin)
		if absf(ball.position.x) > 57.5:
			ball.position.x = signf(ball.position.x)*57.5
			flight.x *= -0.15
		if beyond <= 0:
			missed = true
			out()
			missed = false
	elif (absf(ball.position.x) > 52.5 or absf(ball.position.z) > 34) and not (throw_in and possession >= 0):
		var close := shot_age >= 0 and shot_age < 3.0 and absf(ball.position.z) < 7.0 and ball.position.y < 4.4 and flight.length() > 7
		if close and absf(ball.position.x) > 52.5 and not (absf(ball.position.z) < 3.66 and ball.position.y < 2.44):
			beyond = 0.65
			feature("miss",0.5)
			moment.emit("miss",last_shot)
		else:
			out()
	elif possession < 0 and not gloves.first(origin) and not sets.duel() and not air.duel():
		for i in 22:
			if stats[i].reds:
				continue
			if gloves.mine(i) and gloves.hands(): continue	# see gloves.first()
			var strong := false
			var keeper := i % 11 == 0 and spot(i).dot(forward(i)) < -36 and absf(spot(i).z) < 20.16 and absf(ground().z) < 20.16 and ground().dot(forward(i)) < -36
			var shot := shot_age >= 0 and last_touch / 11 != i / 11
			var reach := 1.15 if keeper else (0.59 if flight.length() > 24 else 0.96)
			reach += ((attributes[i].defending if keeper else attributes[i].control) - 70) * 0.004
			reach += .20*perk(i,"reader")*float(target >= 0 and i/11 != target/11)+.22*perk(i,"header")*float(lofted)
			if keeper and shot: reach = save_reach(i,maxf(0,shot_age-veil))
			if i == target and lofted and flight.y < 0:
				reach += 0.35
			elif shot and not keeper and i%11 != 0 and flight.length() > 12:
				continue # Nobody stops a shot dead. Whoever is hit by it, see ricochet.gd.
			elif target >= 0 and i / 11 == target / 11 and i != target and flight.length() > 4.5 and not keeper:
				continue # Team mates let a pass run through to the player it is meant for.
			elif target >= 0 and i / 11 != target / 11 and not keeper:
				if not alert[i]: reach = 0.42
				elif spot(target).distance_to(ground()) < 1.5: reach -= 0.22 # The receiver's body is in the way.
			var aerial := target >= 0 and i / 11 == last_touch/11 and ball.position.y > 0.48 and flight.y < 1
			var strike := aerial and (Input.is_action_pressed("shoot") if i == controlled else spot(i).distance_to(forward(i)*52.5) < (24 if call_kind == "shoot" and i < 11 else 15))
			if cooldown[i] <= 0 and ground().distance_to(spot(i)) < reach and ball.position.y < (2.25 if keeper else (2.08 if strike else 1.12)):
				if keeper and lofted and flight.y < 0 and last_touch / 11 != i / 11:
					var rival := nearest(1-i/11,ground())
					if rival >= 0 and spot(rival).distance_to(ground()) < 2.1 and ball.position.y > 1.25:
						stats[i].punches += 1
						save_gesture(i,"claim")
						flight = forward(i)*13 + Vector3(0,5,6 if ball.position.z>0 else -6)
						lofted = false
						target = -1
						previous = -1
						flagged.clear()
						spin = 0
						last_touch = i
						cooldown[i] = 0.45
						break
					stats[i].claims += 1
					save_gesture(i,"claim" if ball.position.y > 1.55 else "catch")
				if keeper and shot_age >= 0 and last_touch / 11 != i / 11:
					saves[i / 11] += 1
					stats[i].saves += 1
					stats[i].worth += .20
					on_target(last_touch)
					var lateral := players[i].basis.x.dot(ground()-spot(i))
					save_gesture(i,"dive" if absf(lateral)>0.45 else "claim" if ball.position.y > 1.75 else "catch",lateral)
					audio.cue("save")
					say("SAVE!")
					strong = flight.length() > 15-5.0*elements.slick or ground().distance_to(spot(i)) > 0.5
					parried = 0.0
					moment.emit("save" if strong else "gather",i)
					if flight.length() > 18 and ground().distance_to(spot(i)) > 0.66:
						# Fingertip parry: the ball stays live for a follow-up.
						var side := 1 if ball.position.z > spot(i).z else -1
						# Pushed wide and out of the middle, away from a rebound.
						flight = forward(i) * 2.5 + Vector3(0,2,side * 11)
						if flair.randf() < .42 and absf(ball.position.z) > 1.1 and signf(ball.position.z) == side:
							# Round the post, for a corner.
							flight = -forward(i)*5.0+Vector3(0,1.5,side*12.5)
						elif flair.randf() < .5 and ball.position.y > 1.75:
							# Tipped over the bar.
							flight = -forward(i)*6.0+Vector3(0,5.5,side*2.0)
						feature("save",1.2)
						cooldown[i] = 0.38
						last_touch = i
						shot_age = -1.0
						spin = 0.0
						break
				if i in flagged:
					audio.cue("whistle")
					moment.emit("offside",i)
					if breaks.on:
						officials.offside(ground())
						flight *= 0.25
						breaks.begin("Offside",1-i/11,ground())
						return
					var other := nearest(1-i/11,ground())
					players[other].position = ground()
					last_touch = -1
					give(other,ground())
					delay = 1.0
					say("Offside")
				elif strike:
					var height := ball.position.y
					give(i,ground())
					ball.position.y = height
					header = height > 1.2
					volley = not header
					# With the back to goal the ball can only go overhead.
					var turned := facing[i].dot(forward(i)) < -0.1
					if header: air._show(i,"header")
					else: gesture(i,"scissor" if turned and height > .8 else "volley")
					if i != controlled:
						# A ball out of the air is hard to hit, harder still with somebody close.
						var guard := nearest(1-i/11,spot(i))
						crowded = (1.0 if header else 1.12)+.75*smoothstep(3.0,1.0,spot(guard).distance_to(spot(i)) if guard >= 0 else 9.0)
					shoot(i)
					crowded = 1.0
					header = false
					volley = false
				else:
					if ricochet.toe(i): break
					var stopped := keeper and shot_age >= 0 and last_touch / 11 != i / 11
					var age := shot_age
					receive(i)
					if stopped and strong: feature("save",0.45,age)
				break

func stop_play(text: String, team: int):
	tricks.drop()
	delay = 2.0
	restart = team
	say(text, delay)

func boundary():
	var p := ground()
	var team := 1 - last_touch / 11
	var label := "Throw in"
	if absf(p.x) > 52.5:
		var defending := 1 if p.x > 0 else 0
		if absf(p.z) < 3.66 and ball.position.y < 2.44 and not missed:
			home += defending
			away += 1 - defending
			if last_touch / 11 == defending:
				stats[last_touch].own_goals += 1
				record_event("own_goal",last_touch)
				moment.emit("own_goal",last_touch)
			else:
				# Also for somebody who turned in the shot of a team mate.
				if shot_age < 0 or last_shot != last_touch:
					stats[last_touch].shots += 1
					shots[last_touch/11] += 1
				on_target(last_touch)
				stats[last_touch].goals += 1
				if last_touch == STAR and (mode == "player" or ahead.on and ahead.mode == "player") and shot_age >= 0 and last_shot == STAR: strikes.append({"range":shot_from,"kind":shot_kind,"solo":solo,"minute":minute})
				if shot_age >= 0 and last_shot == last_touch:
					if shot_kind == "penalty": stats[last_touch].pen_goals += 1
					elif shot_kind == "free kick": stats[last_touch].free_goals += 1
				record_event("goal",last_touch)
				if previous >= 0:
					stats[previous].assists += 1
				party = 0.0
				moment.emit("goal",last_touch)
				if not tackles.down(last_touch) and not (players[last_touch].get("celebration") is int and players[last_touch].celebration >= 3): gesture(last_touch,"celebrate")
			goals = stats[STAR].goals
			assists = stats[STAR].assists
			moment.emit("net",-1)
			feature("goal",2.7)
			stop_play("GOAL!", defending)
			delay = 4.4
			notice = 4.4
			return
		if defending == team:
			p = -forward(team*11) * 47
			label = "Goal kick"
		else:
			p = Vector3(signf(p.x)*51,0,signf(p.z)*33)
			label = "Corner"
	else:
		p = p.clamp(Vector3(-51,0,-33), Vector3(51,0,33))
	restart_ball(label,team,p,team * 11 if label == "Goal kick" else nearest(team, p),0.85)
	say(label)

## The ball has left the pitch. Goals count at once, everything else takes its time.
func out() -> void:
	var p := ground()
	var within := absf(p.x) > 52.5 and absf(p.z) < 3.66 and ball.position.y < 2.44 and not missed
	if within or not breaks.on or last_touch < 0:
		boundary()
		return
	var team := 1-last_touch/11
	if tackles.recall(): return
	if absf(p.x) > 52.5:
		if (1 if p.x > 0 else 0) == team: breaks.begin("Goal kick",team,-forward(team*11)*47)
		else: breaks.begin("Corner",team,Vector3(signf(p.x)*51,0,signf(p.z)*33))
	else: breaks.begin("Throw in",team,p.clamp(Vector3(-51,0,-33),Vector3(51,0,33)))

## Play goes on from here. `wait` holds everybody for a moment.
func restart_ball(label: String, team: int, p: Vector3, i: int, wait := 0.0) -> void:
	var walked := spot(i).distance_to(p) < 1.6 and wait == 0.0
	if not walked:
		players[i].position = p
		facing[i] = -p.normalized() if label != "Offside" and label != "Free kick" else forward(i)
		players[i].rotation.y = atan2(-facing[i].x,-facing[i].z)
		if players[i].is_inside_tree(): players[i].reset_physics_interpolation()
	velocity[i] = Vector3.ZERO
	last_touch = -1
	give(i, p)
	exempt = label != "Offside" and label != "Free kick"
	if label == "Goal kick": gesture(i,"place")
	throw_in = label == "Throw in"
	if throw_in: held = 0.0
	if label == "Corner":
		moment.emit("corner",i)
		if sets.fits(team,p,true) != "": sets.begin("corner",team,Vector3(signf(p.x)*52.1,0,signf(p.z)*33.6))
	delay = wait if wait > 0 else 0.85 if label == "Goal kick" else 0.02

func update_camera(dt: float):
	if not ahead.on: rig.update(self,dt)

# Record positions when the ball is played. Penalize only on reception.
func offside_line(i: int) -> float:
	var first := -INF
	var second := -INF
	var start := (1-i/11)*11
	for k in range(start,start+11):
		if stats[k].reds:
			continue
		var depth := spot(k).dot(forward(i))
		if depth > first:
			second = first
			first = depth
		elif depth > second:
			second = depth
	return maxf(0.0,maxf(second,ground().dot(forward(i))))

# Sweep the ball centre against the three goal frame segments.
func rebound(origin: Vector3):
	if absf(ball.position.x)<51.7 or absf(ball.position.z)>4.5 or possession>=0:
		return
	var x := signf(ball.position.x)*52.5
	var a := Vector3(x,2.44,-3.66)
	var b := Vector3(x,2.44,3.66)
	for pair in [[a,b],[a,Vector3(x,0,-3.66)],[b,Vector3(x,0,3.66)]]:
		var near := Geometry3D.get_closest_points_between_segments(origin,ball.position,pair[0],pair[1])
		if near[0].distance_to(near[1]) < 0.17:
			var normal := (origin-Geometry3D.get_closest_point_to_segment(origin,pair[0],pair[1])).normalized()
			if flight.dot(normal) < 0:
				flight = flight.bounce(normal)*0.72
				ball.position = origin+normal*0.02
				audio.cue("post")
				if shot_age >= 0:
					feature("post",1.1)
					moment.emit("post",last_shot)
				return

# A live substitution changes the match lineup only. Keep the outgoing
# player's record attached to their slot until career ingestion at full time.
func can_replace(slot: int) -> bool:
	if mode != "manager" or over or minute < 1 or minute >= 89 or slot not in range(11):
		return false
	if stats[slot].reds or stats[slot].has("replaced") or used_reserves.size()>=5:
		return false
	return slot not in [possession,previous,last_touch,target,slide_player if sliding>0 else -1]

func replace(slot:int, reserve:int, incoming:Dictionary) -> bool:
	if not can_replace(slot) or reserve not in range(11,18) or reserve in used_reserves:
		return false
	if (slot==0)!=(incoming.position=="GK"):
		return false
	used_reserves.append(reserve)
	come_on(slot,incoming,reserve)
	players[slot].setup(0,incoming.number,-1,-1,-1,lineup[slot].merged({"kit":kits[0]},true).merged(_chill()),slot==0)
	return true

## Somebody else has this place from now on. Both keep the figures of their own minutes.
func come_on(slot: int, incoming: Dictionary, reserve: int) -> void:
	var elapsed := clampi(ceili(minute),1,89)
	var outgoing := stats[slot]
	outgoing.minutes = elapsed-int(outgoing.get("on",0))
	outgoing.profile = lineup[slot].duplicate()
	performance(slot)
	var old_name: String = lineup[slot].name
	lineup[slot] = incoming.duplicate(true)
	limping.erase(slot)
	prepare_player(slot,lineup[slot])
	stats[slot] = stats.pop_back()
	attributes[slot] = attributes.pop_back()
	stats[slot].replaced = outgoing
	stats[slot].reserve = reserve
	stats[slot].minutes = 90-elapsed
	stats[slot].on = elapsed
	energy[slot] = clampf(incoming.get("fitness",100)*0.01,0.45,1.0)
	cooldown[slot] = 0.0
	velocity[slot] = Vector3.ZERO
	if friend == slot: friend = -1
	record_event("substitution",slot)
	incidents.back().name = old_name+" → "+incoming.name
	say("Coming on    /    "+incoming.name,2.4)
	moment.emit("sub",slot)

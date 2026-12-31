extends RefCounted
## The referee and two assistants. The match decides what is a foul, a corner or offside.
## They follow play, show what was decided, and show the cards. Nothing here changes a
## result, so a drill or a test without them plays the same.

const Athlete := preload("res://world/athlete.gd")
const Pace := preload("res://game/pace.gd")
# Shirt, trim, shorts. The first one that nobody on the pitch wears is taken.
const KITS := [["15181f","d8e04a","15181f"],["f2e21c","15181f","15181f"],["e4572e","15181f","15181f"],["32c5d2","15181f","15181f"],["9be15d","15181f","15181f"]]
const LINE := 35.15	# where assistants run
const MOUTH := [Vector3(.105,-.150,-.175),Vector3(-.115,.215,-.105)]

var g	# the match
var people: Array = []	# referee, then the assistants of the far and the near side
var pace: Array[Vector3] = []
var signs := [{},{},{}]	# what somebody shows: {arms, left}
var cards := {}	# meshes
var show := {}	# {who, colours, left, step} while a card is being shown
var flags: Array[Node3D] = []
var beat := 0
var walkers := {}	# sent off, on the way to the tunnel -> speed
var view := {}	# camera for the moment of a card
var lent := -1	# the assistant who holds the board at a substitution
var rng := RandomNumberGenerator.new()

func _init(game) -> void:
	g = game
	rng.randomize()

func on() -> bool: return not people.is_empty()

## Three people in a colour that nobody else wears.
func arrive() -> void:
	var taken := []
	for kit: Dictionary in g.kits:
		taken.append(kit.get("shirt",Color("1751ff")))
		taken.append(kit.get("keeper",Color("ffde39")))
	var pick: Array = KITS[0]
	var most := -1.0
	for row: Array in KITS:
		var c := Color(row[0])
		var near := 9.0
		for t: Color in taken: near = minf(near,Vector3(c.r-t.r,c.g-t.g,c.b-t.b).length())
		if near > .55:
			pick = row
			break
		if near > most:
			most = near
			pick = row
	for k in 3:
		var p = Athlete.new()
		g.add_child(p)
		var who := 700000+rng.randi()%90000
		p.setup(0,2,-1,-1,-1,{"id":who,"age":rng.randi_range(32,46),"height_cm":rng.randi_range(174,190),"weight_kg":rng.randi_range(70,82),"pace":68,"beard":0,"boot":0,
			"kit":{"shirt":Color(pick[0]),"trim":Color(pick[1]),"shorts":Color(pick[2]),"socks":Color(pick[2]),"pattern":"sleeves","arms":Color(pick[1]),"collar":Color(pick[1]),"plain":true,"names":false}}.merged(g._chill() if g.has_method("_chill") else {}),false)
		p.name = ["Referee","AssistantFar","AssistantNear"][k]
		p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
		p.visible = false
		people.append(p)
		pace.append(Vector3.ZERO)
		if k > 0: _flag(p)
	for c in ["yellow","red"]:
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(.078,.112,.004)
		m.mesh = box
		var look := StandardMaterial3D.new()
		look.albedo_color = Color("ffd91c") if c == "yellow" else Color("e0182d")
		look.roughness = .5
		look.emission_enabled = true
		look.emission = look.albedo_color
		look.emission_energy_multiplier = .35
		m.material_override = look
		m.position = Vector3(0,-.375,-.01)
		m.visible = false
		people[0].elbows[1].add_child(m)
		cards[c] = m
	gather()

func _flag(p) -> void:
	var stick := MeshInstance3D.new()
	var rod := CylinderMesh.new()
	rod.top_radius = .008
	rod.bottom_radius = .008
	rod.height = .46
	rod.radial_segments = 6
	stick.mesh = rod
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("20242c")
	stick.material_override = dark
	stick.position = Vector3(0,-.48,0)
	var cloth := MeshInstance3D.new()
	var sheet := BoxMesh.new()
	sheet.size = Vector3(.004,.24,.27)
	cloth.mesh = sheet
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("ff5a1f")
	paint.emission_enabled = true
	paint.emission = Color("ff5a1f")
	paint.emission_energy_multiplier = .25
	cloth.material_override = paint
	cloth.position = Vector3(0,-.10,-.14)
	stick.add_child(cloth)
	p.elbows[1].add_child(stick)
	flags.append(stick)

## Everybody to their place for a kick-off.
func gather() -> void:
	if not on(): return
	signs = [{},{},{}]
	show = {}
	view = {}
	for c in cards: cards[c].visible = false
	_put(0,Vector3(-5.5,0,7.5))
	_put(1,Vector3(16,0,-LINE))
	_put(2,Vector3(-16,0,LINE))

func _put(k: int, at: Vector3) -> void:
	var p = people[k]
	p.position = at
	p.rotation.y = atan2(at.x,at.z)
	p.last_position = at
	p.last_yaw = p.rotation.y
	pace[k] = Vector3.ZERO
	if p.is_inside_tree(): p.reset_physics_interpolation()

func seen(yes: bool) -> void: for p in people: p.visible = yes

## For scenes outside of play: one of them at a place, looking somewhere, at a walk or still.
func stand(k: int, at: Vector3, look: Vector3, pace: float, step: float, fresh := false) -> void:
	if not on(): return
	var p = people[k]
	var way := look-at
	way.y = 0
	if fresh:
		p.event = ""
		p.position = at-way.normalized()*pace*step
		p.basis = Basis.looking_at(way)
		p.last_position = p.position
		p.last_yaw = p.rotation.y
		p.gait_speed = pace
		p.arm_weight = [0.0,0.0]
		p.gaze = Vector3.INF
	p.visible = true
	p.position = at
	p.rotation.y = atan2(-way.x,-way.z)
	p.wish = Vector3.INF
	p.locomotion(false,false)
	p.animate(pace,step,false)

# ---- what they show ----

## `kind`: "way" (an arm along `to`), "spot", "playon", "offside", "raise", "watch", "end".
func sign_of(k: int, kind: String, to := Vector3.ZERO, seconds := 1.7) -> void:
	if on(): signs[k] = {"kind":kind,"to":to.normalized(),"left":seconds,"all":seconds}

## The assistant of the half in which `at` lies.
func _side(at: Vector3) -> int: return 1 if at.x > 0 else 2

func free_kick(team: int, penalty := false) -> void: sign_of(0,"spot" if penalty else "way",g.forward(team*11),1.9)

func advantage() -> void: sign_of(0,"playon",Vector3.ZERO,1.5)

func offside(at: Vector3) -> void:
	sign_of(_side(at),"offside",Vector3.ZERO,2.4)
	sign_of(0,"raise",Vector3.ZERO,1.6)

## Throw-in, goal kick or corner: the flag says whose ball it is.
func ball_out(label: String, team: int, at: Vector3) -> void:
	if not on(): return
	var way: Vector3 = g.forward(team*11)
	var k := 1 if at.z < 0 else 2
	if label != "Throw in": k = _side(at)
	sign_of(k,"way",way if label == "Throw in" else Vector3(signf(at.x),-.55,0) if label == "Corner" else Vector3(0,0,-signf(people[k].position.z)),1.6)
	if label == "Throw in": sign_of(0,"way",way,1.2)

## Out with the card. `colours` in the order they are shown.
func caution(who: int, colours: Array) -> void:
	if on() and people[0].visible and who >= 0: show = {"who":who,"colours":colours,"step":-1,"left":0.0,"age":0.0}

## Play waits for this, but never for longer than it can take.
func showing() -> bool:
	if not show.is_empty() and (not people[0].visible or show.age > 9.0): hurry()
	return not show.is_empty()

func walk_off(i: int) -> void:
	if not on() or not g.players[i].has_method("shove"):
		g.players[i].visible = false
		return
	walkers[i] = 0.0
	g.players[i].event = ""
	g.players[i].stay_down = false
	g.gesture(i,"argue" if rng.randf() < .5 else "disappointed")

# ---- every step ----

func tick(dt: float) -> void:
	if not on() or dt <= 0: return
	beat += 1
	_leave(dt)
	if not people[0].visible: return
	if showing(): _card(dt)
	_referee(dt)
	for k in [1,2]: if k != lent: _assistant(k,dt)
	for k in 3: if k != lent: _arms(k,dt)

func _referee(dt: float) -> void:
	var here: Vector3 = people[0].position
	var ball: Vector3 = g.ground()
	var goal := here
	var speed := 5.6
	if showing():
		var gap: Vector3 = here-g.spot(show.who)
		gap.y = 0
		goal = g.spot(show.who)+(gap.normalized() if gap.length() > .1 else Vector3.BACK)*1.75
		speed = 7.0
	elif g.sets.kind != "":
		var ahead: Vector3 = g.forward(g.sets.team*11)
		var infield := -signf(g.sets.at.z) if absf(g.sets.at.z) > 1 else 1.0
		match g.sets.kind:
			"penalty": goal = ahead*43.5+Vector3(0,0,11.5)
			"corner": goal = ahead*40.5+Vector3(0,0,-infield*10.5)
			_: goal = g.sets.at+ahead*5.5+Vector3(0,0,infield*8.5)
	else:
		# Behind play and on the inside, near enough to see and never in the way.
		var side: int = g.possession if g.possession >= 0 else g.target if g.target >= 0 else maxi(0,g.last_touch)
		var ahead: Vector3 = g.forward(side)
		var infield := -signf(ball.z) if absf(ball.z) > 5 else (1.0 if here.z > ball.z else -1.0)
		var lead: Vector3 = g.velocity[g.possession]*.5 if g.possession >= 0 else g.flight.slide(Vector3.UP)*.35
		goal = ball+lead-ahead*7.5+Vector3(0,0,infield*8.0)
	goal = goal.clamp(Vector3(-46,0,-30),Vector3(46,0,30))
	goal.y = 0
	var gap := goal-here
	var far := gap.length()
	if far > 14 and _cut():
		_put(0,goal)
		return
	# Nobody runs for two metres.
	var want := Vector3.ZERO
	if far > (.5 if showing() or g.sets.kind != "" else 2.6 if pace[0].length() > .6 else 5.0): want = gap.normalized()*clampf(far*.9,1.5,speed)
	for i in 22:
		var near: Vector3 = here-g.spot(i)
		near.y = 0
		if g.players[i].visible and i != show.get("who",-1) and near.length() < 1.7 and near.length() > .01: want += near.normalized()*(1.7-near.length())*3.0
	var away := here-ball
	away.y = 0
	if away.length() < 3.0 and away.length() > .01 and not showing(): want += away.normalized()*(3.0-away.length())*2.4
	var look: Vector3 = g.spot(show.who) if showing() else ball
	_go(0,want.limit_length(7.2),look,dt,far > 13 and not showing())

# The picture has jumped to a set piece, so they are there as well.
func _cut() -> bool: return g.sets.kind != "" and not g.sets.view.is_empty()

func _assistant(k: int, dt: float) -> void:
	# Level with the last defender but one, or with the ball when that is further ahead.
	var side := 1 if k == 1 else -1	# the half they watch: +x on the far side, -x on the near one
	var i := 0 if side > 0 else 11	# somebody who attacks that way
	var line: float = g.offside_line(i)
	if g.sets.kind == "corner" and signf(g.sets.at.x) == side: line = 52.0
	var goal := Vector3(clampf(line,0,52)*side,0,-LINE if k == 1 else LINE)
	var gap: float = goal.x-people[k].position.x
	if absf(gap) > 12 and _cut():
		_put(k,goal)
		return
	var want := Vector3(clampf(gap*2.2,-7.4,7.4) if absf(gap) > .5 else 0.0,0,0)
	_go(k,want,g.ground(),dt,absf(gap) > 7)

func _go(k: int, want: Vector3, look: Vector3, dt: float, ahead: bool) -> void:
	var p = people[k]
	pace[k] = Pace.step(pace[k],want,dt,.85,.85)
	p.position += pace[k]*dt
	p.position.y = 0
	if k > 0: p.position.z = -LINE if k == 1 else LINE
	var way: Vector3 = pace[k] if ahead and pace[k].length() > 3 else look-p.position
	way.y = 0
	if way.length() > .2:
		var turning := angle_difference(p.rotation.y,atan2(-way.x,-way.z))
		p.rotation.y += clampf(turning*minf(1,7*dt),-7*dt,7*dt)
		p.wish_yaw = atan2(-way.x,-way.z)
	# The assistants are far away. They take turns with a new pose, the way is always smooth.
	if k > 0 and beat%2 != k-1: return
	p.wish = want
	p.gaze = look+Vector3.UP*.4
	p.locomotion(false,false)
	p.animate(pace[k].length(),dt if k == 0 else dt*2,false)

# ---- arms ----

func _arms(k: int, dt: float) -> void:
	var p = people[k]
	var goal := [0.0,0.0]
	var now: Dictionary = signs[k]
	if not now.is_empty():
		now.left -= dt
		if now.left <= 0: signs[k] = {}
	if k == 0 and showing() and show.step >= 0:
		goal[1] = 1.0
		p.arm_pose[1] = [Vector3(.05,.26,-.05),Vector3(.0,.25,-.02)]
	elif not now.is_empty():
		var t: float = now.all-now.left
		match now.kind:
			"way","spot":
				var to: Vector3 = p.basis.inverse()*(now.to if now.kind == "way" else Vector3(g.forward(0 if now.to.x > 0 else 11).x,-.42,0).normalized())
				# The arm that need not cross the chest. The flag stays in the right hand.
				var arm := 1 if k > 0 or to.x >= 0 else 0
				var up := .30 if k > 0 and now.to.y == 0 else .06
				goal[arm] = 1.0
				var line := Vector3(to.x*(arm*2-1),to.y+up,to.z).normalized()
				p.arm_pose[arm] = [line*.28,(line+Vector3(0,.05,0)).normalized()*.25]
				if k == 0 and t < .55:
					goal[1-arm] = 1.0
					p.arm_pose[1-arm] = MOUTH
			"playon":
				# Both arms swing forward: go on.
				var lift := smoothstep(0,.45,t)
				for arm in 2:
					goal[arm] = 1.0
					var line := Vector3(.10,lerpf(-1,.06,lift),-lerpf(.1,1,lift)).normalized()
					p.arm_pose[arm] = [line*.28,line*.25]
			"raise":
				goal[0] = 1.0
				p.arm_pose[0] = [Vector3(.05,.27,-.03),Vector3(0,.25,0)]
				if t < .55:
					goal[1] = 1.0
					p.arm_pose[1] = MOUTH
			"watch":
				# A look at the wrist, and the arm that says: finish it.
				goal[0] = 1.0
				p.arm_pose[0] = [Vector3(.10,-.12,-.21),Vector3(-.17,.10,-.10)]
			"end":
				# Up with both arms, then out to the middle.
				var out := smoothstep(1.0,1.4,t)
				for arm in 2:
					goal[arm] = 1.0
					var line := Vector3(.16,lerpf(1,.12,out),-lerpf(.05,1,out)).normalized()
					p.arm_pose[arm] = [line*.28,line*.25]
				if t < .5: p.arm_pose[1] = MOUTH
			"offside":
				# Straight up first, then out over the pitch.
				var out := smoothstep(1.1,1.45,t)
				var line := Vector3(.10,lerpf(1,.10,out),-lerpf(.05,1,out)).normalized()
				goal[1] = 1.0
				p.arm_pose[1] = [line*.28,line*.25]
	for arm in 2: p.arm_weight[arm] = move_toward(p.arm_weight[arm],goal[arm],dt*6.5)

func _card(dt: float) -> void:
	show.age += dt
	var who: int = show.who
	if show.step < 0:
		var gap: Vector3 = people[0].position-g.spot(who)
		gap.y = 0
		if gap.length() < 2.6 or show.age > 2.6:
			show.step = 0
			show.left = 1.35
			_draw_card()
			_close_up(who)
		return
	show.left -= dt
	if show.left > 0: return
	show.step += 1
	if show.step >= show.colours.size():
		for c in cards: cards[c].visible = false
		show = {}
		view = {}
		return
	show.left = 1.35
	_draw_card()

func _draw_card() -> void:
	g.moment.emit("card",show.who)
	for c in cards: cards[c].visible = c == show.colours[show.step]
	g.audio.cue("whistle") if show.step == 0 and show.get("late",false) else null

# Close to the two of them, from the side of the main stand.
func _close_up(who: int) -> void:
	var middle: Vector3 = (people[0].position+g.spot(who))*.5
	var line: Vector3 = g.spot(who)-people[0].position
	line.y = 0
	line = line.normalized() if line.length() > .1 else Vector3.RIGHT
	# Both from the side, a little over the shoulder of the referee. Of the two sides the
	# one with fewer people in the way.
	var best := INF
	for s: float in [1.0,-1.0]:
		var side := Vector3(-line.z,0,line.x)*s
		var at: Vector3 = middle+side*5.0-line*1.5
		var crowd := .4 if side.z < 0 else 0.0
		for i in 22:
			if i == who or not g.players[i].visible: continue
			var off: Vector3 = g.spot(i)-middle
			var along := off.dot(side)
			if along > .2 and along < 6 and absf(off.dot(line)) < 1.9: crowd += 1.0
		if absf(at.z) > 36 or absf(at.x) > 55: crowd += 9
		if crowd < best:
			best = crowd
			view = {"at":at+Vector3(0,1.7,0),"look":middle+Vector3(0,1.35,0),"fov":34.0}

## Ends it at once, for people who do not want to watch.
func hurry() -> void:
	for c in cards: cards[c].visible = false
	show = {}
	view = {}

# ---- off the pitch ----

func _leave(dt: float) -> void:
	for i in walkers.keys():
		var p = g.players[i]
		if not is_instance_valid(p) or not p.visible:
			walkers.erase(i)
			continue
		var s := -1.0 if g.turned else 1.0	# the tunnel has turned round as well
		var goal := Vector3(0,0,-38.0*s)
		var gap: Vector3 = goal-p.position
		gap.y = 0
		walkers[i] = move_toward(walkers[i],1.9,dt*1.6)
		if gap.length() < .8 or p.position.z*s < -36.6:
			p.visible = false
			walkers.erase(i)
			continue
		var want: Vector3 = gap.normalized()*walkers[i]
		p.position += want*dt
		p.rotation.y += clampf(angle_difference(p.rotation.y,atan2(-want.x,-want.z))*minf(1,4*dt),-4*dt,4*dt)
		p.gaze = Vector3.INF
		p.wish = want
		p.locomotion(false,false)
		p.animate(walkers[i],dt,false)

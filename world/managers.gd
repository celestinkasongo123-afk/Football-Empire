extends Node3D
## The two managers on the touchline. They wear suits, walk along the marked area in
## front of their dugout, follow the ball and live through everything that happens.
## They only watch: nothing here touches the match.

const Athlete = preload("res://world/athlete.gd")
const Suit = preload("res://world/suit.gd")
const PLACE := Vector3(7.7,0,-35.95)	# middle of the marked area
const ROOM := 3.0	# how far they walk to either side
# Arms: direction of the upper arm and of the forearm for the right side.
const ARMS := {"fold":[Vector3(.055,-.225,-.115),Vector3(-.235,.030,-.070)],"hip":[Vector3(.17,-.20,.07),Vector3(-.20,-.21,-.12)],"pocket":[Vector3(.085,-.255,.030),Vector3(.010,-.30,-.085)],
	"clap":[Vector3(.080,-.200,-.150),Vector3(-.120,.085,-.200)],"fists":[Vector3(.16,.05,-.16),Vector3(-.03,.24,-.09)],"up":[Vector3(.15,.235,-.05),Vector3(.03,.265,-.02)],"head":[Vector3(.20,.15,-.07),Vector3(-.24,.13,.05)],"shout":[Vector3(.12,-.06,-.22),Vector3(-.10,.20,-.16)]}
var game
var people := []
var minds := []	# what each of them is doing
var beat := 0

func setup(match_node, names: Array, own := {}) -> void:
	game = match_node
	name = "Managers"
	for side in 2:
		var who := absi(hash(["manager",names[side]]))
		var rng := RandomNumberGenerator.new()
		rng.seed = who
		var p = Athlete.new()
		add_child(p)
		p.at_ease = true
		p.setup(side,1,-1,-1,-1,{"id":who%900000+3000,"age":rng.randi_range(40,64),"height_cm":rng.randi_range(174,190),"weight_kg":rng.randi_range(74,94),"pace":50,"kit":{"suit":Suit.whole(own) if side == 0 and not own.is_empty() else Suit.taste(who%900000,false),"plain":true,"names":false}},false)
		p.position = PLACE*Vector3(-1 if side == 0 else 1,1,1)
		p.rotation.y = PI
		p.last_position = p.position
		p.last_yaw = PI
		people.append(p)
		minds.append({"pose":["fold","pocket","hip"][rng.randi()%3],"weight":1.0,"next":["fold","pocket","hip"][rng.randi()%3],"left":rng.randf_range(4,11),"to":p.position.x,"rng":rng,"mood":0.0})
	game.moment.connect(_moment)

func _do(side: int, pose: String, seconds: float, mirth := 0.0) -> void:
	var mind: Dictionary = minds[side]
	mind.next = pose
	mind.left = seconds
	mind.mood = mirth
	mind.to = people[side].position.x

func _moment(kind: String, i: int) -> void:
	var team := i/11 if i >= 0 else -1
	match kind:
		"goal","own_goal":
			var glad := team if kind == "goal" else 1-team
			_do(glad,"up" if minds[glad].rng.randf() < .55 else "fists",4.2,1.0)
			_do(1-glad,"head" if minds[1-glad].rng.randf() < .5 else "hip",5.0,-.6)
		"miss","post": if team >= 0: _do(team,"head",1.9,-.3)
		"save": if team >= 0: _do(team,"clap",2.2,.4)
		"red": if team >= 0: _do(team,"shout",3.6,-.8)
		"penalty": if team >= 0: _do(1-team,"shout",2.8,-.5)
		"yellow","offside": if team >= 0: _do(team,"shout",1.9,-.3)
		"corner","sub": if team >= 0: _do(team,"clap",2.0,.2)
		"kickoff","half","full":
			for side in 2: if minds[side].left < 1.0: _do(side,"clap",2.0,.2)

## They stay in front of their dugouts when the teams change ends.
func turn(on: bool) -> void:
	rotation.y = PI if on else 0.0
	reset_physics_interpolation()

func _process(dt: float) -> void:
	beat += 1
	for side in 2:
		var p = people[side]
		# Nobody looks at them all the time, so they move at half the rate, one after
		# the other, and not at all outside of the picture.
		if beat%2 != side: continue
		_live(side,minf(dt*2.0,.1),game.view.is_position_in_frustum(p.global_position+Vector3.UP))

func _live(side: int, dt: float, seen: bool) -> void:
	var p = people[side]
	var mind: Dictionary = minds[side]
	var rng: RandomNumberGenerator = mind.rng
	mind.left -= dt
	if mind.left <= 0:
		mind.left = rng.randf_range(5,13)
		mind.mood = 0.0
		mind.next = ["fold","fold","pocket","pocket","hip","shout"][rng.randi()%6]
		if mind.next == "shout": mind.left = 1.8
		elif rng.randf() < .55: mind.to = PLACE.x*(-1 if side == 0 else 1)+rng.randf_range(-ROOM,ROOM)
	# The arms change from one habit to the next.
	if mind.next != mind.pose:
		mind.weight = move_toward(mind.weight,0.0,dt*3.4)
		if mind.weight <= 0.0: mind.pose = mind.next
	else: mind.weight = move_toward(mind.weight,1.0,dt*3.0)
	var play: Vector3 = p.get_parent().global_transform.affine_inverse()*game.ball.position	# seen from this ground
	var way: float = mind.to-p.position.x
	var speed := 0.0
	var yaw := PI
	if absf(way) > .12:
		speed = 1.15
		p.position.x += signf(way)*minf(absf(way),speed*dt)
		yaw = -signf(way)*PI*.5
	else:
		# Turned a little towards the ball.
		var ball: Vector3 = play-p.position
		yaw = PI+clampf(atan2(ball.x,ball.z),-.75,.75)
	p.rotation.y = lerp_angle(p.rotation.y,yaw,1.0-exp(-5.0*dt))
	if not seen:
		p.last_position = p.position
		return
	p.gaze = play
	p.mirth = maxf(0.0,mind.mood)*mind.weight
	p.animate(speed,dt,false)
	var arms: Array = ARMS[mind.pose]
	var w: float = smoothstep(0.0,1.0,mind.weight)*(1.0 if speed == 0.0 else .35 if mind.pose == "pocket" else .0)
	if w > 0.0:
		for i in 2:
			var upper: Vector3 = arms[0]
			var lower: Vector3 = arms[1]
			match mind.pose:
				"clap": lower += Vector3(.06*absf(sin(p.breath_clock*4.4)),0,0)
				"up": upper += Vector3(0,.03*sin(p.breath_clock*5.0+i),0)
				"fold": lower += Vector3(0,.015*(i*2-1),-.012*(i*2-1))
				"shout":
					# One hand at the mouth, the other shows the way.
					if i == 0:
						upper = Vector3(.16,-.02,-.20)
						lower = Vector3(.10,.05+.05*sin(p.breath_clock*3.6),-.29)
			p._aim(i,upper,lower,w)
		if mind.mood < 0.0: p.head.rotation.x -= .20*w*absf(mind.mood)
		p.fist = lerpf(p.fist,.85 if mind.pose == "fists" else .15,w)
		p.talking = 1.0 if mind.pose == "shout" else 0.0
		p._finish(0.0)
	else: p.talking = 0.0

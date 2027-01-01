extends RefCounted
## What the weather does to the ball, to the grass and to the legs. Dry grass without wind
## leaves everything as it always was.

const PIXELS := 4	# of the map for every metre of ground
const WIDE := 560
const DEEP := 384

var g	# the match
var sky := {}	# see career/climate.gd
var wind := Vector3.ZERO	# metres a second at the height of a high ball, inside the ground
var clock := 0.0
var spring := 1.0	# how high the ball jumps, against dry grass
var skid := 1.0	# how much of its speed it keeps when it lands
var roll := 1.0	# how fast it stops
var grip := 1.0	# for starting, stopping and turning
var legs := 1.0	# top speed
var drain := 1.0	# what running costs
var slick := 0.0	# wet ball and gloves, 0 to 1
var map: Image	# red: trodden, green: puddles by rain, depth of the snow in snow
var fresh := false	# the map has changed since it was last shown
var before := []
var next := 0.0
var slips := 0

func _init(game) -> void: g = game

func set_sky(w: Dictionary) -> void:
	sky = w
	var wet: float = w.wet
	var cover: float = w.cover
	var soaked := smoothstep(.6,1.0,float(w.rain))
	var frozen := 1.0 if w.temp <= -2 and cover == 0.0 and wet == 0.0 else 0.0
	# Wet grass is quick, a white one is slow. Water only stops the ball where it stands.
	roll = 1.0-.16*smoothstep(.1,.7,wet)+.10*soaked+.72*cover
	spring = (1.0-.12*wet-.18*soaked)*(1.0-.50*cover)+.20*frozen
	skid = 1.0+.20*smoothstep(.2,.8,wet)-.14*soaked-.28*cover+.10*frozen
	grip = 1.0-.05*smoothstep(.2,.8,wet)-.05*soaked-.13*cover-.06*frozen
	legs = 1.0-.05*cover-.02*soaked
	drain = 1.0+.030*maxf(0.0,w.temp-26.0)+.16*cover+.08*soaked
	slick = clampf(maxf(float(w.rain),wet*.6)+.35*cover,0.0,1.0)
	# The stands keep part of it off.
	wind = Vector3(cos(w.way),0,sin(w.way))*w.wind*.78
	preload("res://world/drape.gd").wind = wind*.6	# down on the pitch
	g.ROLL_DECEL = g.ROLLING*roll
	g.raining = w.rain > 0.0
	map = null
	_draw_map(cover > 0.0 or wet >= .5)

## A dry pitch only needs to remember who has been where.
func _draw_map(uneven: bool) -> void:
	map = Image.create_empty(WIDE,DEEP,false,Image.FORMAT_RG8)
	fresh = true
	if not uneven: return
	var noise := FastNoiseLite.new()
	noise.seed = hash([sky.get("way",0.0),"ground"])
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = .022 if sky.cover > 0.0 else .034
	noise.fractal_octaves = 3
	var shape := noise.get_image(WIDE,DEEP,false,false,true)
	shape.convert(Image.FORMAT_R8)
	var bytes := shape.get_data()
	var both := PackedByteArray()
	both.resize(bytes.size()*2)
	for i in bytes.size(): both[i*2+1] = bytes[i]
	map.set_data(WIDE,DEEP,false,Image.FORMAT_RG8,both)
	fresh = true

static func pixel(at: Vector3) -> Vector2i: return Vector2i(roundi((at.x+70.0)*PIXELS),roundi((at.z+48.0)*PIXELS))

func _inside(p: Vector2i) -> bool: return p.x >= 0 and p.y >= 0 and p.x < WIDE and p.y < DEEP

## Water that stands on the grass there, 0 to 1. Only when it pours.
func puddle(at: Vector3) -> float:
	if map == null or sky.rain < .62: return 0.0
	var p := pixel(at)
	return smoothstep(.645,.76,map.get_pixelv(p).g)*smoothstep(.62,.8,float(sky.rain)) if _inside(p) else 0.0

## A boot, a slide or the ball has been there.
func tread(at: Vector3, much: float, wide := 0) -> void:
	if map == null: return
	var p := pixel(at)
	for x in range(-wide,wide+1): for y in range(-wide,wide+1):
		var q := p+Vector2i(x,y)
		if not _inside(q): continue
		var c := map.get_pixelv(q)
		if c.r >= .98: continue
		c.r = minf(1.0,c.r+much)
		map.set_pixelv(q,c)
		fresh = true

## While everybody is inside, falling snow covers most of the tracks, and the staff fork the wet places.
func interval() -> void:
	if map == null: return
	var keep: float = .45-.25*sky.snow if sky.cover > 0.0 else .6
	var bytes := map.get_data()
	for i in range(0,bytes.size(),2): bytes[i] = int(bytes[i]*keep)
	map.set_data(WIDE,DEEP,false,Image.FORMAT_RG8,bytes)
	fresh = true

func tick(dt: float) -> void:
	clock += dt
	if sky.is_empty(): return
	if map != null: _tracks()
	next -= dt
	if next > 0: return
	next = .2
	if grip < .96: _slips()

## What the wind adds to the speed of a ball in the air within a moment. `drag` as for the flight.
func push(drag: float, dt: float) -> Vector3:
	if wind == Vector3.ZERO: return Vector3.ZERO
	return wind*(1.0+.24*sin(clock*.73)+.14*sin(clock*1.9+1.3))*drag*dt

## How far it is carried in that time.
func drift(drag: float, seconds: float) -> Vector3: return wind*(seconds-(1.0-exp(-drag*seconds))/drag)

## How much of that somebody allows for.
func allows(i: int) -> float: return .55 if i == g.controlled else clampf(.55+(g.attributes[i].passing-68.0)*.013,.35,.92)

## Rolling friction where the ball is now.
func rolling(at: Vector3) -> float: return g.ROLL_DECEL*(1.0+1.5*puddle(at))

## How much less sure a pass is, in the terms of mind.arrives().
func trouble(far: float, high: bool) -> float:
	if sky.is_empty(): return 0.0
	return .045*maxf(0.0,wind.length()-2.5)*far/30.0 if high else .7*sky.cover*maxf(0.0,far-9.0)/14.0+.5*smoothstep(.62,1.0,float(sky.rain))*maxf(0.0,far-12.0)/14.0

func _tracks() -> void:
	# Everybody leaves a print about every step, the ball a line.
	var white: bool = sky.cover > 0.0
	for i in 22:
		if g.stats[i].reds or (g.steps+i)%9 != 0: continue
		var fast: float = g.velocity[i].length()
		if fast < .5: continue
		if g.tackles.floored.has(i) or g.slide_player == i and g.sliding > 0: tread(g.players[i].position,.75,2)
		else: tread(g.players[i].position+g.players[i].basis.x*(.12 if (g.steps/9+i)%2 == 0 else -.12),.72 if white else .16)
	if g.ball.position.y < .16 and g.ground().distance_squared_to(g.spot(g.possession) if g.possession >= 0 else Vector3.INF) > .01: tread(g.ball.position,.42 if white else .06)

func _slips() -> void:
	var loose := (1.0-grip)*4.2	# about a half on a white pitch
	if before.size() != 22: before = g.velocity.duplicate()
	for i in range(1,22):
		var was: Vector3 = before[i]
		var now: Vector3 = g.velocity[i]
		before[i] = now
		if i%11 == 0 or g.stats[i].reds or was.length() < 4.6 or g.cooldown[i] > 0 or g.tackles.down(i) or g.tricks.on(i): continue
		var turned := was.angle_to(now) if now.length() > .4 else 0.0
		if turned < .62 and was.length()-now.length() < 2.6: continue
		if g.flair.randf() > loose*(.012 if i == g.controlled else .019): continue
		_goes(i)

func _goes(i: int) -> void:
	slips += 1
	g.gesture(i,"stumble" if g.flair.randf() < .5 else "stumble2",1.0 if g.flair.randf() < .5 else -1.0)
	g.velocity[i] *= .45
	g.cooldown[i] = maxf(g.cooldown[i],.42)
	if g.grass != null: g.grass.spray(g.spot(i),g.facing[i],.5)
	tread(g.players[i].position,.6,1)
	if i == g.controlled: g.footwork.feel(.2,.3,.12)
	if g.possession == i and g.footwork.swing.is_empty() and g.flair.randf() < .45:
		# The foot is gone and the ball rolls on.
		g.release(i,g.facing[i]*4.2)
		g.target = -1
		g.rolling_pass = true
	g.moment.emit("skate",i)

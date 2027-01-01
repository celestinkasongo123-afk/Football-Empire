extends RefCounted
## Cloth has weight. The tail of the shirt, both legs of the shorts and both sleeves hang on
## springs: they stay behind when somebody starts, run ahead when they stop, swing out in a
## turn and lie in the wind. kit.gdshader moves the cloth by these five offsets.

enum {TAIL,LEFT_LEG,RIGHT_LEG,LEFT_ARM,RIGHT_ARM}
# Stiffness, damping, how much of the push counts, pull of the air, furthest way in metres.
const HANG := [[78.0,8.5,.26,.24,.060],[150.0,11.0,.16,.22,.034],[150.0,11.0,.16,.22,.034],[185.0,12.5,.15,.26,.032],[185.0,12.5,.15,.26,.032]]
## Of the air inside the ground, in metres a second. The same for everybody on the pitch.
static var wind := Vector3.ZERO

var at := PackedVector3Array()	# where the cloth hangs from
var pace := PackedVector3Array()	# how fast that moves
var off := PackedVector3Array()	# where the cloth is instead, in the world
var drift := PackedVector3Array()	# and how fast it gets there
var shown := PackedVector3Array()	# the same in the space of the body, for the shader
var live := 0.0	# how restless it all is, from 0 to 1
var awake := false

func _init() -> void:
	for list in [at,pace,off,drift,shown]: list.resize(5)

func still() -> void:
	awake = false
	live = 0.0
	for n in 5:
		pace[n] = Vector3.ZERO
		off[n] = Vector3.ZERO
		drift[n] = Vector3.ZERO
		shown[n] = Vector3.ZERO

func step(hooks: Array, back: Basis, delta: float, indoors := false) -> void:
	if delta <= 0.0: return
	if delta > .18 or not awake or hooks[0].distance_squared_to(at[0]) > 1.0:
		# Put somewhere else, not walked there.
		still()
		for n in 5: at[n] = hooks[n]
		awake = true
		return
	var steps := ceili(delta*58.0)	# one for each frame at 60
	var dt := delta/steps
	var soft := 1.0-exp(-22.0*delta)
	var fuss := 0.0
	var blows := Vector3.ZERO if indoors else wind
	for n in 5:
		var kind: Array = HANG[n]
		var speed: Vector3 = (hooks[n]-at[n])/delta
		var felt := pace[n].lerp(speed,soft)
		var push := ((felt-pace[n])/delta).limit_length(45.0)
		push.y *= .55	# the shoulders carry it
		at[n] = hooks[n]
		pace[n] = felt
		var air := (felt-blows).limit_length(11.0)
		var o := off[n]
		var v := drift[n]
		for k in steps:
			v += (-push*kind[2]-air*kind[3]-o*kind[0]-v*kind[1])*dt
			o += v*dt
		off[n] = o.limit_length(kind[4])
		drift[n] = v.limit_length(1.6)
		shown[n] = back*off[n]
		fuss += v.length()
	live = lerpf(live,clampf(fuss*.55+(pace[TAIL]-blows).length()*.055,0.0,1.0),1.0-exp(-9.0*delta))

## Five offsets as four small vectors, for the memory of a replay.
func pack(frame: PackedVector4Array) -> void:
	frame.append(Vector4(shown[0].x,shown[0].y,shown[0].z,live))
	for n in 3: frame.append(Vector4(shown[n+1].x,shown[n+1].y,shown[n+1].z,[shown[4].x,shown[4].y,shown[4].z][n]))

func unpack(a: Vector4, b: Vector4, c: Vector4, d: Vector4) -> void:
	shown[0] = Vector3(a.x,a.y,a.z)
	live = a.w
	shown[1] = Vector3(b.x,b.y,b.z)
	shown[2] = Vector3(c.x,c.y,c.z)
	shown[3] = Vector3(d.x,d.y,d.z)
	shown[4] = Vector3(b.w,c.w,d.w)

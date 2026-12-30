extends RefCounted

var reaction := Vector4.ZERO

var wear := Vector4.ZERO

var sample := ""
var rain := false
var exertion := 0.0
var landed := false
var sent := Vector4.INF
var marks := Vector2.ZERO

func advance(dt: float,run: float,tired: float,studio: bool) -> void:
	if studio and not sample.is_empty(): return

	var demand := 0.0 if studio else minf(1.0,run*run+.65*tired)
	exertion = lerpf(exertion,demand,1.0-exp(-dt*(.83 if demand > exertion else .23)))
	var heat := minf(1.0,exertion*1.36+.33*tired)
	wear.x = lerpf(wear.x,heat,1.0-exp(-dt*(.128 if heat > wear.x else .026)))
	wear.y = move_toward(wear.y,1.0 if rain else 0.0,dt*(.34 if rain else .048))

func inhale(phase: float) -> float:
	return (.5+.5*sin(phase))*exertion

func react(event: String,elapsed: float,talking: float,clock: float,air: float,dt: float) -> void:
	var target := Vector4(0.0,-.16*exertion,.22*air,.15*exertion)
	match event:
		"disappointed","beaten","sorry":
			target = Vector4(1.0,.85,.16,.06)
		"argue":
			target = Vector4(.28,-.92,.42+.25*sin(elapsed*18.0),.82)
		"call","direct","innocent":
			target = Vector4(0.0,.84,.62+.22*sin(elapsed*14.0),.1)
		"fall","hurt","tumble","slide":
			target = Vector4(.58,-.68,.06,1.0)
		"relief","catch","claim","scoop":
			target = Vector4(0.0,.48,.66,.08)*(1.0-smoothstep(.32,1.1,elapsed))
		"celebrate":
			target = Vector4(0.0,.85,0.0,.42)*(1.0-smoothstep(.35,1.55,elapsed))
		"strike","instep","cross","dive","volley","scissor","header","fly","stretch","lunge","finesse":
			target = Vector4(.08,-.63,.31,.79)
	if talking > 0.0:
		target.y += .36*talking*sin(3.4*clock)
		target.z = lerpf(target.z,.5+.46*sin(clock*12.8),talking)
	reaction = reaction.lerp(target,1.0-exp(-dt*(6.0 if event == "" else 13.0)))

func ground(event: String,elapsed: float,knees: Array,player_y: float,knee_slide: bool) -> void:
	if landed or elapsed < .12: return
	if not knee_slide and event not in ["slide","fall","hurt","tumble","dive","fly","stretch","smother","plunge","scissor","block"]: return

	var a: float = knees[0].global_position.y-player_y
	var b: float = knees[1].global_position.y-player_y
	if minf(a,b) > .145: return

	if knee_slide and maxf(a,b) > .145: return
	var transfer := (.47+.38*wear.y)*(.76 if event == "block" else 1.0)
	var contact := Vector2.ONE if knee_slide else Vector2(1.0-smoothstep(.02,.19,a-b),1.0-smoothstep(.02,.19,b-a))
	marks += (Vector2.ONE-marks)*transfer*contact
	wear.z = marks.x
	wear.w = marks.y
	landed = true

func apply(head: ShaderMaterial,skin: ShaderMaterial,kit: ShaderMaterial) -> void:

	var value := wear.snappedf(1.0/64.0)
	if value == sent: return
	sent = value
	var sheen := minf(.98,.18+.73*value.x+.77*value.y)
	for mat in [head,skin]:
		mat.set_shader_parameter("sweat",sheen)
		mat.set_shader_parameter("condition",value)
	kit.set_shader_parameter("condition",value)

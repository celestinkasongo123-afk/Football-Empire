extends Node3D
## What boots do to the grass: blades and soil fly up where somebody slides or strikes, and
## a slide leaves a track that slowly closes.

const TRACKS := 8
const LASTS := 40.0	# seconds until a track is gone
var sprays: Array[CPUParticles3D] = []
var next := 0
var tracks: Array[MeshInstance3D] = []
var ages: Array[float] = []
var track := -1
var begun := Vector3.ZERO
var fed := 0.0

func _ready() -> void:
	var blade := QuadMesh.new()
	blade.size = Vector2(.010,.034)
	var look := StandardMaterial3D.new()
	look.vertex_color_use_as_albedo = true
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.roughness = 1.0
	blade.material = look
	var tones := Gradient.new()
	tones.set_color(0,Color("3f6b1f"))
	tones.set_color(1,Color("5a3f22"))
	tones.add_point(.55,Color("6f9a35"))
	for i in 4:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = .82
		p.lifetime = .75
		p.amount = 34
		p.mesh = blade
		p.gravity = Vector3(0,-9.8,0)
		p.spread = 34.0
		p.angular_velocity_min = -500.0
		p.angular_velocity_max = 500.0
		p.damping_min = 1.0
		p.damping_max = 2.5
		p.scale_amount_min = .5
		p.scale_amount_max = 1.35
		p.color_initial_ramp = tones
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		sprays.append(p)
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float fresh = 0.;
uniform float long = 1.;
void fragment() {
	vec2 p = vec2(UV.x * 2. - 1., UV.y * long);
	float wild = fract(sin(dot(floor(p * vec2(9., 26.)), vec2(12.9, 78.2))) * 43758.5);
	float side = 1. - smoothstep(.35, 1., abs(p.x) + .30 * (wild - .5));
	float ends = smoothstep(0., .25, p.y) * smoothstep(0., .5, long - p.y);
	ALBEDO = mix(vec3(.075, .115, .028), vec3(.13, .085, .045), wild * .8);
	ROUGHNESS = 1.;
	SPECULAR = .1;
	ALPHA = side * ends * (.45 + .45 * wild) * fresh * .75;
}"""
	for i in TRACKS:
		var m := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(1,1)
		m.mesh = plane
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.render_priority = 1
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		tracks.append(m)
		ages.append(LASTS)

## Grass that flies up at a place, more of it for more force (0 to 1).
func spray(at: Vector3, way: Vector3, force: float) -> void:
	var p := sprays[next]
	next = (next+1)%sprays.size()
	p.position = Vector3(at.x,.03,at.z)
	p.direction = (way.slide(Vector3.UP).normalized()+Vector3(0,.9,0)).normalized()
	p.initial_velocity_min = .8+1.2*force
	p.initial_velocity_max = 1.8+3.2*force
	p.amount = roundi(10+28*force)
	p.restart()

## Called while somebody slides over the grass.
func skid(at: Vector3, way: Vector3, pace: float) -> void:
	if track < 0 or at.distance_to(begun) > 6.0 or ages[track] > .4:
		track = (track+1)%TRACKS
		begun = at
		fed = 0.0
		tracks[track].visible = true
	ages[track] = 0.0
	var m := tracks[track]
	var long := maxf(.12,at.distance_to(begun))
	m.position = Vector3((at.x+begun.x)*.5,.014,(at.z+begun.z)*.5)
	m.rotation.y = atan2(-way.x,-way.z)
	m.scale = Vector3(.40,1,long+.3)
	m.material_override.set_shader_parameter("long",long+.3)
	m.material_override.set_shader_parameter("fresh",1.0)
	fed -= get_physics_process_delta_time()
	if fed <= 0:
		fed = .11
		spray(at+way*.4,way,clampf(pace/9.0,.15,.9))

func _process(delta: float) -> void:
	for i in TRACKS:
		if not tracks[i].visible: continue
		var before := ages[i]
		ages[i] += delta
		if ages[i] >= LASTS: tracks[i].visible = false
		elif ages[i] > LASTS*.4 and int(ages[i]*4) != int(before*4): tracks[i].material_override.set_shader_parameter("fresh",smoothstep(LASTS,LASTS*.4,ages[i]))

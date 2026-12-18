extends Node3D
## Static geometry is assembled in metres, then batched by mesh.
const WHITE := Color("#f4fff5")
const NAVY := Color("#142339")
const STEEL := Color("#59708b")
const MINT := Color("#52efcb")
const RED := Color("#ff6645")
const HEIGHT := 0.016
var boxes: Array[Transform3D] = []
var colors: Array[Color] = []
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 1966
	_light()
	_grass()
	_pitch()
	_flush("Field")
	for side in [-1, 1]:
		_goal(side)
		_flush("Goal")
		_stand(Vector3(0,0,side*41), Vector3(0,0,side), 122)
		_stand(Vector3(side*61,0,0), Vector3(side,0,0), 82)

func _box(center: Vector3, size: Vector3, color: Color, yaw := 0.0) -> void:
	boxes.append(Transform3D(Basis(Vector3.UP, yaw).scaled_local(size), center))
	colors.append(color)

func _flush(title: String) -> void:
	var mesh := BoxMesh.new()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.94
	mesh.material = mat
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = mesh
	batch.instance_count = boxes.size()
	for i in boxes.size():
		batch.set_instance_transform(i, boxes[i])
		batch.set_instance_color(i, colors[i])
	var part := MultiMeshInstance3D.new()
	part.name = title
	part.multimesh = batch
	add_child(part, true)
	boxes.clear()
	colors.clear()

func _light() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-49,-36,0)
	sun.light_color = Color("#fff3de")
	sun.light_energy = 1.12
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 68
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_bias = 0.045
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#8ac9ff")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#ccddff")
	env.ambient_light_energy = 0.68
	var sky_node := WorldEnvironment.new()
	sky_node.environment = env
	add_child(sky_node)

func _grass() -> void:
	var field := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(130,88)
	field.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type spatial;
float grain(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(.1031,.1030,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
void fragment() {
	vec2 m = (UV-.5)*vec2(130.,88.);
	float cut = mod(floor(m.x/5.25),2.);
	float cross_cut = mod(floor(m.y/5.66),2.);
	float touch = smoothstep(0.,.1,max(abs(m.x)-52.55,abs(m.y)-34.05));
	float wear = 1.-smoothstep(.0,6.,length((abs(m)-vec2(52.5,0.))*vec2(1.6,.8)));
	float detail = (grain(floor(m*57.))-.5)*.145+(grain(floor(m*7.))-.5)*.05;
	vec3 grass = mix(vec3(.128,.417,.224),vec3(.19,.506,.278),cut);
	grass = mix(grass,vec3(.12,.35,.23),touch);
	grass = mix(grass,vec3(.46,.49,.26),wear*.48);
	ALBEDO = grass*(.87+detail*.68+.038*cross_cut);
	ROUGHNESS = 1.;
}
"""
	field.material_override = mat
	add_child(field)

func _stripe(a: Vector3, b: Vector3, width := 0.115) -> void:
	var d := b-a
	_box((a+b)*0.5+Vector3.UP*HEIGHT*0.5,Vector3(width,HEIGHT,d.length()+.01),WHITE,atan2(d.x,d.z))

func _arc(c: Vector3, r: float, start: float, sweep: float) -> void:
	var n := ceili(r*sweep*2.4)
	var a := c+Vector3(cos(start),0,sin(start))*r
	for i in range(1,n+1):
		var angle := start+sweep*i/n
		var b := c+Vector3(cos(angle),0,sin(angle))*r
		_stripe(a,b)
		a = b

func _pitch() -> void:
	_arc(Vector3.ZERO,9.15,0,TAU)
	_stripe(Vector3(0,0,-34), Vector3(0,0,34))
	_box(Vector3(0,.01,0),Vector3(.25,.02,.25),WHITE)
	for s: int in [-1,1]:
		var end := Vector3(52.5*s,0,0)
		var spot := Vector3(41.5*s,0,0)
		_box(spot+Vector3.UP*.01,Vector3(.25,.02,.25),WHITE)
		var angle := acos(5.5/9.15)
		_arc(spot,9.15,(0 if s<0 else PI)-angle,2*angle)
		_stripe(end-Vector3.BACK*34,end+Vector3.BACK*34)
		_stripe(Vector3(-52.5,0,34*s),Vector3(52.5,0,34*s))
		for area: Vector2 in [Vector2(16.5,20.16),Vector2(5.5,9.16)]:
			var edge := end - Vector3.RIGHT*s*area.x
			var wing := Vector3.BACK*area.y
			_stripe(edge-wing,edge+wing)
			_stripe(edge-wing,end-wing)
			_stripe(edge+wing,end+wing)
		for t: int in [-1,1]:
			var corner := end+Vector3.BACK*34*t
			_arc(corner,1,atan2(-t,-s)-PI/4,PI/2)
			_box(corner+Vector3.UP*.78,Vector3(.05,1.56,.05),WHITE)
			_box(corner+Vector3(s*.23,1.43,0),Vector3(.46,.29,.03),RED)

func _goal(side: int) -> void:
	var x := 52.5*side
	var back := x+side*2
	var mid := x+side
	var net := Color("#a5beba")
	_box(Vector3(x,2.5,0),Vector3(.12,.12,7.56),WHITE)
	for s: int in [-1,1]:
		var z := s*3.72
		_box(Vector3(x,1.25,z),Vector3(.12,2.5,.12),WHITE)
		_box(Vector3(mid,.05,z),Vector3(2,.1,.08),WHITE)
		_box(Vector3(back,1.25,z),Vector3(.055,2.5,.055),WHITE)
		for i in 13:
			_box(Vector3(x+side*i/6.,1.22,z),Vector3(.013,2.44,.013),net)
		for i in 16:
			_box(Vector3(mid,2.44*i/15,z),Vector3(2,.013,.013),net)
	for i in 46:
		var z := i*7.44/45-3.72
		_box(Vector3(back,1.22,z),Vector3(.013,2.44,.013),net)
		_box(Vector3(mid,2.44,z),Vector3(2,.013,.013),net)
	for i in 16:
		_box(Vector3(back,2.44*i/15,0),Vector3(.013,.013,7.44),net)
	for i in 13:
		_box(Vector3(x+side*i/6.,2.44,0),Vector3(.013,.013,7.44),net)

func _stand(center: Vector3, out: Vector3, span: int) -> void:
	var right := Vector3(out.z,0,-out.x)
	var yaw := atan2(out.x,out.z)
	var supporters := [Color("#1474d3"),Color("#144897"),WHITE,NAVY,STEEL,Color("#fca637"),RED]
	var seats := int(span/0.7)
	var blocks := roundi(span/12.)
	var length := float(span)/blocks
	for i in blocks:
		var board := center+right*((i+.5)*length-span*.5)-out*3.5
		var accent := [MINT,WHITE,RED][i%3] as Color
		_box(board+Vector3.UP*.55,Vector3(length,1.1,.2),NAVY,yaw)
		for j in 3:
			_box(board+Vector3.UP*(.31+j*.23)-out*.12,Vector3(length*(.9-.13*j),.09,.03),accent,yaw)
		_box(center+right*(i*length-span*.5)+out*16+Vector3.UP*7,Vector3(.45,14,.45),STEEL,yaw)
	_flush("Boards")
	for row in 18:
		var depth := row*.85
		var h := 1.1+row*.49
		var origin := center+out*depth
		_box(origin+Vector3.UP*h*.5,Vector3(span,h,.86),NAVY,yaw)
		for i in seats:
			var base := origin+Vector3.UP*h+right*((i+.5)*span/seats-span*.5)
			if i%20<2:
				_box(base,Vector3(.73,.04,.86),STEEL,yaw)
				continue
			if rng.randf()<.09:
				continue
			var tint: Color = supporters[rng.randi_range(0,6)]
			var torso := rng.randf_range(.55,.91)
			_box(base+Vector3.UP*torso*.5,Vector3(.47,torso,.38),tint,yaw)
			_box(base+Vector3.UP*(torso+.1),Vector3(.25,.26,.25),Color("#ffd2a1").darkened(rng.randf()*.75),yaw)
	_box(center+out*15.8+Vector3.UP*5.8,Vector3(span+32,14,.4),NAVY,yaw)
	_box(center+out*12+Vector3.UP*14,Vector3(span+33,1,10),NAVY,yaw)
	_box(center+out*7+Vector3.UP*14,Vector3(span+15,.13,.18),MINT,yaw)
	for i in blocks:
		_box(center+out*7+Vector3.UP*13.55+right*((i+.5)*length-span*.5),Vector3(length*.8,.32,.4),WHITE,yaw)
	_flush("Grandstand")

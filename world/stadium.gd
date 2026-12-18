extends Node3D
## Static geometry is assembled in metres, then batched by mesh.
const WHITE := Color("#f4fff5")
const NAVY := Color("#142339")
const STEEL := Color("#59708b")
const LIME := Color("#cbff40")
const BLUE := Color("#2154ec")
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
		for z: int in [-1,1]:
			_corner(Vector3(side*61,0,z*41), Vector3(side,0,z).normalized())
	_skyline()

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
	if title == "Skyline":
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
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
	env.background_color = Color("#b2d9fa")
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
	// Fade high-frequency grass grain as blades become subpixel.
	float pixel = max(length(dFdx(m)),length(dFdy(m)));
	float cut = smoothstep(-.012,.012,sin(m.x*.5983986));
	float cross_cut = mod(floor(m.y/5.66),2.);
	float touch = smoothstep(0.,.1,max(abs(m.x)-52.55,abs(m.y)-34.05));
	float wear = 1.-smoothstep(.0,6.,length((abs(m)-vec2(52.5,0.))*vec2(1.6,.8)));
	float blade = grain(floor(m*vec2(71.,33.)))-.5;
	float detail = blade*.31*(1.-smoothstep(.008,.04,pixel))
		+(grain(floor(m*10.))-.5)*.095*(1.-smoothstep(.065,.23,pixel));
	float variation = sin(m.x*3.1+sin(m.y*3.4))*sin(m.y*1.9+cos(m.x*4.));
	detail += variation*.012 + .011*cos(23.937*m.x);
	float spot = min(length(m),length(abs(m)-vec2(41.5,0.)));
	wear += .28*(1.-smoothstep(.0,2.,spot));
	vec3 grass = mix(vec3(.143,.394,.174),vec3(.225,.476,.216),cut);
	grass = mix(grass,vec3(.12,.35,.23),touch);
	grass = mix(grass,vec3(.46,.49,.26),wear*.48);
	ALBEDO = grass*(.865+detail+.064*cross_cut);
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
		var accent := [LIME,WHITE,RED][i%3] as Color
		if i % 3 == 1:
			_box(board+Vector3.UP*.55,Vector3(length,1.1,.2),BLUE,yaw)
			_sign(board+Vector3.UP*.55-out*.12,yaw,"FOOTBALL  EMPIRE",.94,WHITE)
		else:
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
			var tint: Color = supporters[rng.randi_range(0,6)].darkened(rng.randf_range(.08,.4))
			var torso := rng.randf_range(.55,.91)
			_box(base+Vector3.UP*torso*.5,Vector3(.47,torso,.38),tint,yaw)
			_box(base+Vector3.UP*(torso+.1),Vector3(.25,.26,.25),Color("#ffd2a1").darkened(rng.randf()*.75),yaw)
	_box(center+out*15.8+Vector3.UP*5.8,Vector3(span+32,14,.4),NAVY,yaw)
	_box(center+out*12+Vector3.UP*14,Vector3(span+33,1,10),NAVY,yaw)
	var lip := center+out*7+Vector3.UP*14
	_box(lip,Vector3(span+15,.13,.18),LIME,yaw)
	_box(lip+Vector3.UP*.38,Vector3(span+15,.32,.3),BLUE,yaw)
	_box(lip+Vector3.UP*1.8,Vector3(span+15,.15,.15),STEEL,yaw)
	var sections := blocks*3+4
	for i in sections:
		var a := lip + right*((float(i)/sections-.5)*(span+15))
		var b := a+right*(float(span+15)/sections)
		var top := a.lerp(b,.5)+Vector3.UP*1.8
		_beam(a,top,.13,WHITE)
		_beam(b,top,.13,WHITE)
		_beam(top,top+out*9-Vector3.UP*1.25,.09,STEEL)
	for i in blocks:
		_box(center+out*7+Vector3.UP*13.55+right*((i+.5)*length-span*.5),Vector3(length*.8,.32,.4),WHITE,yaw)
	_flush("Grandstand")

func _beam(start: Vector3, end: Vector3, width: float, tint: Color) -> void:
	var axis := end-start
	var basis := Basis.looking_at(axis).scaled_local(Vector3(width,width,axis.length()))
	boxes.append(Transform3D(basis,start.lerp(end,.5)))
	colors.append(tint)

func _sign(at: Vector3, yaw: float, caption: String, height: float, tint: Color) -> void:
	var label := Label3D.new()
	label.text = caption
	label.font_size = 64
	label.pixel_size = height/64.
	label.outline_size = 0
	label.double_sided = false
	label.modulate = tint
	label.position = at
	label.rotation.y = yaw+PI
	add_child(label)

func _corner(at: Vector3, out: Vector3) -> void:
	var right := Vector3(out.z,0,-out.x)
	var yaw := atan2(out.x,out.z)
	var screen := at+Vector3.UP*7+out*1.5
	_box(screen,Vector3(13.5,6,.9),NAVY,yaw)
	_box(screen-out*.5,Vector3(13,5.5,.18),BLUE,yaw)
	_box(screen-out*.62-Vector3.UP*2.4,Vector3(13,.25,.08),LIME,yaw)
	_sign(screen-out*.63+Vector3.UP*1.3,yaw,"F O O T B A L L",1.4,WHITE)
	_sign(screen-out*.63-Vector3.UP*.86,yaw,"EMPIRE",2.9,LIME)
	var mast := at+out*7.2
	for side: int in [-1,1]:
		_box(mast+right*side*1.65+Vector3.UP*11,Vector3(.48,22,.48),STEEL,yaw)
		_box(at+right*side*5.4+out*1.5+Vector3.UP*2,Vector3(.42,4,.42),STEEL,yaw)
	var panel := mast+Vector3.UP*22
	_box(panel,Vector3(8.8,3.8,.6),NAVY,yaw)
	for row in 4:
		for col in 10:
			var lamp := panel+right*(col-4.5)*.85+Vector3.UP*(row-1.5)*.87
			_box(lamp-out*.35,Vector3(.7,.72,.2),WHITE,yaw)
	_flush("Floodlight")

func _skyline() -> void:
	# Muted distant silhouettes keep contrast on the action.
	for ring in 2:
		var haze := Color("#93c2e4") if ring == 0 else Color("#7ca9d0")
		var radius := 225.0 if ring == 0 else 155.0
		for i in 64:
			var theta := TAU*(i+ring*.5)/64.
			var out := Vector3(sin(theta),0,cos(theta))
			var base := out*(radius+rng.randf_range(-9,9))
			var height := rng.randf_range(16.,33.)+ring*1.2
			var width := rng.randf_range(10.,24.)
			var tint := haze.lightened(rng.randf()*.19)
			var roof := base+Vector3.UP*height
			_box(base+Vector3.UP*height*.5,Vector3(width,height,12),tint,theta)
			_box(roof+Vector3.UP,Vector3(width*.6,2.,9),tint,theta)
			if i%3 == 0:
				_box(roof+Vector3.UP*4,Vector3(.4,8,.4),tint,theta)
			for floor_index in 5:
				_box(roof-out*6.1-Vector3.UP*(floor_index*2.8+1.8),Vector3(width*.9,1.15,.2),haze,theta)
	_flush("Skyline")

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

var sun := DirectionalLight3D.new()
var crowd := ShaderMaterial.new()
var supporters: Array[MultiMesh] = []
var quality := 2
var elapsed := 0.0
var skyline: MultiMeshInstance3D
var grass := ShaderMaterial.new()

const VENUES = ["Club default","Empire Park","Union Road","Riverside Ground","World Arena","Estadio del Sol","Training Centre","Academy Field"]
const WEATHER = ["Sunny","Overcast","Rain","Evening","Night"]
const ROWS = [0,18,14,8,25,20,0,4]
var profile := {}
var venue := 1
var venue_name := "Empire Park"
var club := "EMPIRE"
var host_side := 0
var colours := [BLUE,RED]
var fill := .91
var capacity := 0
var attendance := 0
var weather := 0
var environment := Environment.new()
var gradient := ShaderMaterial.new()
var rain: MultiMeshInstance3D
var extras: Array[Node3D] = []
var screens: Array[Label3D] = []
var away_crowd := ShaderMaterial.new()
var crowd_level := 2
var match_node
var score := Vector2i.ZERO
var cheers := Vector2.ZERO

func _ready() -> void:
	var game = get_parent()
	if game.has_method("ground"):
		match_node = game
		host_side = game.get_meta("host_side",0)
		club = str(game.get_meta("host","Empire")).to_upper()
		colours = [game.kits[host_side].shirt,game.kits[1-host_side].shirt]
		var options = game.get_parent().get("options")
		if options:
			venue = options.venue
			weather = options.weather
		if game.has_signal("session_complete"):
			venue = 6
		elif venue == 0:
			profile = game.get_meta("ground_profile",{})
			venue = profile.get("style",1+club.hash()%5)
			colours[0] = game.get_meta("home_colour",colours[0])
	venue_name = profile.get("name",VENUES[venue])
	rng.seed = club.hash()+venue
	fill = rng.randf_range(.67,.97) if venue < 6 else .24
	_crowd_material()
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
			if venue >= 6 or (not profile.is_empty() and venue!=3): continue
			_corner(Vector3(side*61,0,z*41), Vector3(side,0,z).normalized())
	if not profile.is_empty() and venue<6 and venue!=3:
		preload("res://world/arena.gd").new().build(self)
	if venue==7: preload("res://world/arena.gd").campus(self)
	_technical_area()
	_skyline()
	apply_quality(quality)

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
	if title == "Extras":
		extras.append(part)
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if title == "Skyline":
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		skyline = part
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	add_child(part, true)
	boxes.clear()
	colors.clear()

func _light() -> void:
	sun.rotation_degrees = Vector3(-49,-36,0)
	sun.light_color = Color("#fff3de")
	sun.light_energy = 1.12
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 68
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_bias = 0.045
	add_child(sun)
	var env := environment
	env.background_mode = Environment.BG_COLOR
	# A static backdrop avoids rebuilding sky reflections on Compatibility.
	var dome := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 320.
	sphere.height = 640.
	gradient.shader = Shader.new()
	gradient.shader.code = """
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform vec3 horizon : source_color;
uniform vec3 zenith : source_color;
void fragment() {
	float height = max(0.,(INV_VIEW_MATRIX * vec4(-VIEW, 0.)).y);
	ALBEDO = mix(horizon,zenith,pow(height,.53));
}
"""
	dome.mesh = sphere
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome.material_override = gradient
	add_child(dome)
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
	var mat := grass
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type spatial;
uniform bool detailed = true;
uniform bool fine = true;
uniform bool wet = false;
uniform bool rings = false;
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
	if (rings) {
		cut = smoothstep(-.025,.025,sin(length(m)*.74));
		cross_cut = 0.;
	}
	float touch = smoothstep(0.,.1,max(abs(m.x)-52.55,abs(m.y)-34.05));
	float wear = 1.-smoothstep(.0,6.,length((abs(m)-vec2(52.5,0.))*vec2(1.6,.8)));
	float detail = 0.;
	if (detailed) {
		float blade = fine ? grain(floor(m*vec2(71.,33.)))-.5 : 0.;
		detail = blade*.31*(1.-smoothstep(.008,.04,pixel))
			+(grain(floor(m*10.))-.5)*.095*(1.-smoothstep(.065,.23,pixel));
		float variation = sin(m.x*3.1+sin(m.y*3.4))*sin(m.y*1.9+cos(m.x*4.));
		detail += variation*.012 + .011*cos(23.937*m.x);
	}
	float spot = min(length(m),length(abs(m)-vec2(41.5,0.)));
	wear += .28*(1.-smoothstep(.0,2.,spot));
	vec3 grass = mix(vec3(.143,.394,.174),vec3(.225,.476,.216),cut);
	grass = mix(grass,vec3(.12,.35,.23),touch);
	grass = mix(grass,vec3(.46,.49,.26),wear*.48);
	ALBEDO = grass*(.865+detail+.064*cross_cut);
	if (wet) {
		ALBEDO *= vec3(.75,.86,.9);
		ROUGHNESS = .46 + .09*sin(m.y*2.+cos(m.x));
	} else { ROUGHNESS = 1.; }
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
	var palette := [Color("#1474d3"),Color("#144897"),WHITE,NAVY,STEEL,Color("#fca637"),RED]
	var tunnel := center.z < 0
	var kop := venue_name in ["Anfield","Signal Iduna Park"] and out.x>0
	var away_end := out.x<0 if venue_name in ["Anfield","Signal Iduna Park"] else out.x>0
	var team_color: Color = colours[int(away_end)]
	var rows: int = ROWS[venue]+profile.get("rows",0)
	if out.x<0: rows+=profile.get("end",0)
	if kop: rows = 35 if venue_name=="Signal Iduna Park" else 30
	if venue in [3,7] and !tunnel: rows = rows/2
	var fans: Array[Transform3D] = []
	var shirts: Array[Color] = []
	var seats := int(span/0.7)
	var blocks := roundi(span/12.)
	var length := float(span)/blocks
	for i in blocks:
		var board := center+right*((i+.5)*length-span*.5)-out*3.5
		if tunnel and absf(board.x)<10:
			continue
		var accent := [LIME,WHITE,RED][i%3] as Color
		if i % 3 == 1:
			_box(board+Vector3.UP*.55,Vector3(length,1.1,.2),BLUE,yaw)
			_sign(board+Vector3.UP*.55-out*.12,yaw,"FOOTBALL  EMPIRE",.94,WHITE)
		else:
			_box(board+Vector3.UP*.55,Vector3(length,1.1,.2),NAVY,yaw)
			for j in 3:
				_box(board+Vector3.UP*(.31+j*.23)-out*.12,Vector3(length*(.9-.13*j),.09,.03),accent,yaw)

	_flush("Boards")
	if not profile.is_empty() and venue<6 and venue!=3: return
	if rows == 0:
		_box(center+Vector3.UP*.52,Vector3(span,1.04,.12),STEEL,yaw)
		_box(center+Vector3.UP*1.04,Vector3(span,.09,.18),team_color,yaw)
		_flush("Fence")
		return
	for row in rows:
		var depth := row*.85
		var h := 1.1+row*.49
		var concrete := NAVY
		if not profile.is_empty():
			concrete = colours[0].darkened(.38)
			if (row+profile.stripe)%8==0: concrete = WHITE.darkened(.28)
		var origin := center+out*depth
		if tunnel and row < 5:
			var half := span*.5-2.75
			for side: int in [-1,1]:
				_box(origin+Vector3.UP*h*.5+Vector3.RIGHT*side*(2.75+half*.5),Vector3(half,h,.86),concrete)
		else:
			_box(origin+Vector3.UP*h*.5,Vector3(span,h,.86),concrete,yaw)
		for i in seats:
			var base := origin+Vector3.UP*h+right*((i+.5)*span/seats-span*.5)
			if tunnel and row < 5 and absf(base.x)<3.:
				continue
			if i%20<2:
				_box(base,Vector3(.73,.04,.86),STEEL,yaw)
				continue
			capacity += 1
			if rng.randf()>(.985 if kop else fill):
				continue
			var tint: Color = palette[rng.randi_range(0,6)]
			if rng.randf() < (.93 if kop else .48):
				tint = team_color
			shirts.append(tint.darkened(rng.randf_range(.09,.49)))
			var size := Vector3(rng.randf_range(.44,.59),rng.randf_range(.95,1.28),1.)
			fans.append(Transform3D(Basis(Vector3.UP,yaw+PI+rng.randf_range(-.27,.27)).scaled_local(size),base+Vector3.UP*size.y*.5))
	attendance += fans.size()
	_fill_stand(fans,shirts,away_end)
	var rear := center+out*rows*.85
	var roof_height := 5.2+rows*.49
	var covered := venue in [1,2,4] or tunnel
	var height := roof_height if covered else roof_height-3.2
	_box(rear+Vector3.UP*height*.5,Vector3(span+rows*1.7,height,.4),NAVY,yaw)
	_box(rear+Vector3.UP*(height-.25)-out*.23,Vector3(span+rows*1.7,.45,.1),team_color,yaw)
	if venue_name=="Santiago Bernabéu":
		for tier: int in [10,20]:
			var ribbon := center+out*(tier*.85-.5)+Vector3.UP*(tier*.49+1.)
			_box(ribbon,Vector3(span,.82,.45),WHITE,yaw)
			_box(ribbon-out*.24,Vector3(span,.32,.08),BLUE,yaw)
	_flush("Terrace")
	for i in blocks:
		var banner := center+right*((i+.5)*length-span*.5)+Vector3.UP*.66-out*.52
		if tunnel and absf(banner.x)<13: continue
		_box(banner,Vector3(length-.2,.94,.08),team_color,yaw)
		var ink := NAVY if team_color.get_luminance()>.57 else WHITE
		if i%2==0:
			var title := "AWAY END" if away_end else club.left(19)
			if kop: title = "THE KOP" if venue_name=="Anfield" else "SÜDTRIBÜNE"
			extras.append(_sign(banner-out*.07,yaw,title,.72,ink))
		else:
			for j in 2:
				_box(banner+Vector3.UP*(j-.5)*.44-out*.055,Vector3(length-.2,.18,.03),ink,yaw)
	_flush("Extras")
	if not covered: return
	var reach := minf(rows*.56,11.)
	var lip := rear-out*reach+Vector3.UP*roof_height
	_box(lip+out*reach*.5,Vector3(span+rows*1.7,.72,reach),NAVY,yaw)
	_box(lip,Vector3(span+15,.13,.18),LIME,yaw)
	_box(lip+Vector3.UP*.38,Vector3(span+15,.32,.3),team_color,yaw)
	_box(lip+Vector3.UP*1.8,Vector3(span+15,.15,.15),STEEL,yaw)
	var sections: int = blocks*3+4+profile.get("sections",0)
	if not profile.is_empty() and venue!=7:
		var previous := lip-right*(span+15)*.5+Vector3.UP*2
		for i in range(1,sections+1):
			var t := float(i)/sections
			var lift := 2.0
			if profile.roof==1: lift+=sin(t*PI)*6.
			if profile.roof==2: lift+=absf(sin(t*TAU))*4.
			var point := lip+right*((t-.5)*(span+15))+Vector3.UP*lift
			_beam(previous,point,.49,colours[0].lightened(.2))
			_beam(point,point+out*reach-Vector3.UP*(lift-.4),.14,WHITE)
			previous = point
	for i in sections:
		var a := lip + right*((float(i)/sections-.5)*(span+15))
		var b := a+right*(float(span+15)/sections)
		var top := a.lerp(b,.5)+Vector3.UP*1.8
		_beam(a,top,.13,WHITE)
		_beam(b,top,.13,WHITE)
		_beam(top,top+out*reach-Vector3.UP*1.25,.09,STEEL)
	for i in blocks:
		_box(lip-Vector3.UP*.48+right*((i+.5)*length-span*.5),Vector3(length*.8,.32,.4),WHITE,yaw)
	_flush("Grandstand")

func _beam(start: Vector3, end: Vector3, width: float, tint: Color) -> void:
	var axis := end-start
	var basis := Basis.looking_at(axis).scaled_local(Vector3(width,width,axis.length()))
	boxes.append(Transform3D(basis,start.lerp(end,.5)))
	colors.append(tint)

func _sign(at: Vector3, yaw: float, caption: String, height: float, tint: Color) -> Label3D:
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
	return label

func _corner(at: Vector3, out: Vector3) -> void:
	var right := Vector3(out.z,0,-out.x)
	var yaw := atan2(out.x,out.z)
	var screen := at+Vector3.UP*7+out*1.5
	_box(screen,Vector3(13.5,6,.9),NAVY,yaw)
	_box(screen-out*.5,Vector3(13,5.5,.18),BLUE,yaw)
	_box(screen-out*.62-Vector3.UP*2.4,Vector3(13,.25,.08),LIME,yaw)
	_sign(screen-out*.63+Vector3.UP*1.3,yaw,venue_name.to_upper(),minf(.99,19./venue_name.length()),WHITE)
	screens.append(_sign(screen-out*.63-Vector3.UP*.86,yaw,"0   –   0",2.65,LIME))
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

# An opaque silhouette mesh per supporter avoids alpha overdraw. The two
# intersecting planes stay legible when seen down the touchline.
func _crowd_material() -> void:
	crowd.shader = Shader.new()
	crowd.shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float clock = 0.;
uniform float excitement = 0.;
void vertex() {
	float height = VERTEX.y + .5;
	float phase = INSTANCE_CUSTOM.a*6.28;
	float wave = sin(clock*2.+phase);
	float jump = abs(sin(clock*6.4+phase*.35));
	float ripple = smoothstep(.84,1.,sin(clock*3.+dot(MODEL_MATRIX[3].xz,vec2(.2,.23))));
	VERTEX.y += height*ripple*.32*excitement;
	VERTEX.x += height*wave*(.07+excitement*.16);
	VERTEX.y += height*(wave*.02+jump*.26*excitement);
	if (height > .78) {
		COLOR.rgb = height>.97 ? vec3(.105,.084,.062) : INSTANCE_CUSTOM.rgb;
	} else {
		COLOR.rgb *= .6 + height*.6;
	}
}
void fragment() { ALBEDO = COLOR.rgb; }
"""

	away_crowd.shader = crowd.shader

func _fill_stand(fans: Array[Transform3D], shirts: Array[Color], away_end: bool) -> void:
	var silhouette := SurfaceTool.new()
	silhouette.begin(Mesh.PRIMITIVE_TRIANGLES)
	var section := [Vector2(0,.32),Vector2(.63,.5),Vector2(.77,.4),
		Vector2(.78,.16),Vector2(.82,.21),Vector2(.966,.2),Vector2(1,.12)]
	for axis: Vector3 in [Vector3.RIGHT,Vector3.BACK*.7]:
		for i in section.size()-1:
			var low: Vector2 = section[i]
			var high: Vector2 = section[i+1]
			var bottom := Vector3.UP*(low.x-.5)
			var top := Vector3.UP*(high.x-.5)
			for p: Vector3 in [bottom-axis*low.y,top-axis*high.y,top+axis*high.y,
					bottom-axis*low.y,top+axis*high.y,bottom+axis*low.y]:
				silhouette.add_vertex(p)
	silhouette.index()
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.use_custom_data = true
	batch.mesh = silhouette.commit()
	batch.instance_count = fans.size()
	# Interleave rows before using visible_instance_count so all blocks
	# remain populated as the user lowers crowd density.
	var index := 0
	for offset in 4:
		for i in range(offset,fans.size(),4):
			batch.set_instance_transform(index,fans[i])
			batch.set_instance_color(index,shirts[i])
			var complexion := Color("#e4ad85").darkened(rng.randf()*.68)
			complexion.a = rng.randf()
			batch.set_instance_custom_data(index,complexion)
			index += 1
	var stands := MultiMeshInstance3D.new()
	stands.multimesh = batch
	stands.material_override = away_crowd if away_end else crowd
	stands.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stands.extra_cull_margin = .55
	add_child(stands)
	supporters.append(batch)

func _rain() -> void:
	var drops := MultiMesh.new()
	drops.transform_format = MultiMesh.TRANSFORM_3D
	var streak := QuadMesh.new()
	streak.size = Vector2(.026,.38)
	drops.mesh = streak
	drops.instance_count = 9000
	for i in drops.instance_count:
		drops.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(rng.randf_range(-59,59),rng.randf_range(0,28),rng.randf_range(-38,38))))
	var mist := ShaderMaterial.new()
	mist.shader = Shader.new()
	mist.shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
void vertex() {
	float height = mod(MODEL_MATRIX[3].y-TIME*16.,28.);
	VERTEX.y += height-MODEL_MATRIX[3].y;
	VERTEX.x -= height*.12+UV.y*.045;
}
void fragment() {
	ALBEDO = vec3(.7,.83,.94);
	ALPHA = .33*(1.-UV.y);
}
"""
	rain = MultiMeshInstance3D.new()
	rain.multimesh = drops
	rain.material_override = mist
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)

func apply_quality(level: int) -> void:
	level = clampi(level,0,2)
	apply_visuals(level,level,level,level,level,weather)

func apply_visuals(level: int, shadow: int, density: int, turf: int, detail: int, conditions: int) -> void:
	quality = level
	weather = conditions
	crowd_level = density
	if not skyline:
		return
	sun.shadow_enabled = shadow > 0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if shadow < 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 47 if shadow < 2 else 68
	sun.rotation_degrees.x = [-49,-57,-59,-22,-73][weather]
	sun.light_energy = [1.12,.64,.58,1.18,.89][weather]
	sun.light_color = Color(["fff3de","e0e7f5","d1e4fa","ffc68b","e7efff"][weather])
	environment.background_color = Color(["cceafa","d4dee2","99abba","ffc294","202e52"][weather])
	gradient.set_shader_parameter("horizon",environment.background_color)
	gradient.set_shader_parameter("zenith",Color(["4385d5","8596a7","46576f","644f94","070918"][weather]))
	environment.ambient_light_energy = [.68,.91,.8,.64,.48][weather]
	grass.set_shader_parameter("detailed",turf > 0)
	grass.set_shader_parameter("fine",turf == 2)
	grass.set_shader_parameter("rings",venue==5 or (profile.is_empty() and venue==4))
	grass.set_shader_parameter("wet",weather == 2)
	if weather == 2 and rain == null:
		_rain()
	if rain:
		rain.visible = weather == 2
		rain.multimesh.visible_instance_count = [1600,4500,9000][level]
	skyline.visible = detail > 0
	skyline.multimesh.visible_instance_count = skyline.multimesh.instance_count if detail==2 else skyline.multimesh.instance_count/2
	var city := skyline.multimesh.mesh.material as StandardMaterial3D
	city.albedo_color = Color(["ffffff","d3dadf","97a8b7","e0adad","283657"][weather])
	for node in extras:
		node.visible = detail > 0
	for batch in supporters:
		batch.visible_instance_count = roundi(batch.instance_count*[.25,.62,1.][density])
	set_process(density > 0)
	if density == 0:
		cheers = Vector2.ZERO
		for material in [crowd,away_crowd]:
			material.set_shader_parameter("excitement",0.)

func set_atmosphere(value: float) -> void:
	if match_node:
		var current := Vector2i(match_node.home,match_node.away)
		if current != score:
			var goals := current-score
			score = current
			for screen in screens:
				screen.text = "%d   –   %d"%[score[host_side],score[1-host_side]]
			if crowd_level > 0 and (goals.x>0 or goals.y>0):
				cheers = Vector2(1,0) if goals[host_side]>0 else Vector2(0,1)
	if crowd_level > 0:
		crowd.set_shader_parameter("excitement",clampf(value+cheers.x-cheers.y*.85,0.,1.))
		away_crowd.set_shader_parameter("excitement",clampf(value+cheers.y-cheers.x*.85,0.,1.))

func _process(dt: float) -> void:
	elapsed += dt
	cheers = cheers.move_toward(Vector2.ZERO,dt*.28)
	crowd.set_shader_parameter("clock",elapsed)
	away_crowd.set_shader_parameter("clock",elapsed)

func _technical_area() -> void:
	# The player tunnel runs beneath the first five rows of the far stand.
	_box(Vector3(0,.015,-40.1),Vector3(5.5,.03,10),NAVY)
	_box(Vector3(0,3.14,-41.25),Vector3(5.5,.25,7.25),NAVY)
	_box(Vector3(0,1.5,-44.7),Vector3(5.5,3,.2),Color("#070915"))
	_box(Vector3(0,3.1,-37.55),Vector3(5.5,.75,.28),BLUE)
	_sign(Vector3(0,3.1,-37.39),PI,venue_name.to_upper(),.42,WHITE)
	for i in 5:
		_box(Vector3(0,2.98,-38.2-i*1.48),Vector3(3,.06,.13),WHITE)
	for side: int in [-1,1]:
		var tint: Color = colours[0 if side < 0 else 1]
		_box(Vector3(2.55*side,1.5,-41.25),Vector3(.28,3,7.25),NAVY)
		_box(Vector3(2.55*side,1.5,-37.55),Vector3(.35,3,.3),tint)
		_box(Vector3(2.4*side,.85,-41.25),Vector3(.1,.12,7.25),tint)
		_box(Vector3(2.1*side,.034,-40.1),Vector3(.11,.015,10),LIME)
		var bench := Vector3(7.7*side,0,-39)
		_box(bench+Vector3.UP*.065,Vector3(8.8,.13,2.3),STEEL)
		_box(bench+Vector3(0,1.1,-1),Vector3(8.8,2.2,.16),NAVY)
		_box(bench+Vector3.UP*2.16,Vector3(8.8,.17,2.25),tint)
		_box(bench+Vector3(0,2.16,1.13),Vector3(8.8,.055,.035),WHITE)
		for end: int in [-1,1]:
			_box(bench+Vector3(4.35*end,1,0),Vector3(.11,2,2.2),NAVY)
			_box(bench+Vector3(4.35*end,1,1.1),Vector3(.13,2,.13),tint)
			_stripe(bench+Vector3(4.6*end,0,1.2),bench+Vector3(4.6*end,0,3.8),.075)
		for j in 12:
			var seat := bench+Vector3((j-5.5)*.67,.56,-.22)
			_box(seat,Vector3(.54,.14,.58),tint)
			_box(seat+Vector3(0,.42,-.29),Vector3(.54,.84,.11),tint)
			_box(seat+Vector3(0,-.25,0),Vector3(.24,.42,.39),NAVY)
			_box(seat+Vector3(0,.87,-.29),Vector3(.34,.12,.11),WHITE)
			var mark := bench+Vector3((j-5.5)*.76,0,3.8)
			_stripe(mark-Vector3.RIGHT*.23,mark+Vector3.RIGHT*.23,.075)
	_flush("Dugouts")

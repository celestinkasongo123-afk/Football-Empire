extends Node3D
## Surroundings of the practice pitch: a belt of trees, the clubhouse, light
## masts and spare equipment. It stands in for the stands of a real stadium.
const GRASS := Vector2(330,300)
const TREES := 150
const STEEL := Color("7f8ea0")
const WALL := Color("e6e9ee")
const DARK := Color("141c2b")
const GLASS := Color("35506f")
var rng := RandomNumberGenerator.new()
var lamps: Array[Vector3] = []

## `stadium` supplies the batched box helpers, `tone` the club colour.
## `campus` names an academy ground, which has a small stand of its own and sets
## everything further back.
func build(stadium, tone: Color, seed_id: int, campus := "") -> void:
	name = "Training"
	rng.seed = seed_id
	_clubhouse(stadium,tone,campus)
	_masts(stadium,campus!="")
	if campus=="": _equipment(stadium,tone)
	_trees(0. if campus=="" else 13.)

func _clubhouse(s, tone: Color, campus: String) -> void:
	var at := Vector3(-6,0,-53 if campus=="" else -64)
	s._box(at+Vector3(0,2.1,0),Vector3(44,4.2,9),WALL)
	s._box(at+Vector3(-11,5.6,-.6),Vector3(20,3.0,7.4),WALL)
	s._box(at+Vector3(0,4.35,.4),Vector3(46,.34,10.6),DARK)
	s._box(at+Vector3(-11,7.2,-.2),Vector3(21.4,.3,9),DARK)
	s._box(at+Vector3(0,.35,4.56),Vector3(44,.7,.12),DARK)
	s._box(at+Vector3(-11,5.6,3.14),Vector3(18.6,1.9,.12),GLASS)
	for i in 9:
		s._box(at+Vector3(-20.3+i*2.33,5.6,3.24),Vector3(.12,1.9,.08),WALL)
	for i in 13:
		var x := -19.8+i*3.3
		if i in [6,7]: continue
		s._box(at+Vector3(x,2.3,4.56),Vector3(2.4,1.7,.12),GLASS)
		s._box(at+Vector3(x,2.3,4.66),Vector3(.09,1.7,.06),WALL)
	s._box(at+Vector3(1.6,1.6,4.58),Vector3(4.6,3.2,.14),tone.darkened(.15))
	s._box(at+Vector3(1.6,1.45,4.68),Vector3(3.6,2.7,.08),GLASS)
	s._box(at+Vector3(1.6,3.55,5.9),Vector3(6.4,.22,3.0),tone)
	for side: int in [-1,1]: s._box(at+Vector3(1.6+side*2.9,1.75,7.1),Vector3(.16,3.5,.16),WALL)
	s._box(at+Vector3(0,.03,9),Vector3(48,.06,8.6),Color("8f9399"))
	s._box(at+Vector3(12.6,3.62,4.62),Vector3(15.4,.95,.1),DARK)
	s._flush("Clubhouse")
	var words := "TRAINING CENTRE" if campus=="" else campus.to_upper()
	s._sign(at+Vector3(12.6,3.62,4.72),PI,words,minf(.78,24./words.length()),Color.WHITE)
	if campus!="":
		# The club name also stands on the roof, above the small stand in front.
		s._sign(at+Vector3(0,8.6,3),PI,words,minf(1.9,62./words.length()),tone.lightened(.25) if tone.get_luminance()<.35 else tone)

func _masts(s, wide: bool) -> void:
	for x: int in [-1,1]:
		for z: int in [-1,1]:
			var foot := Vector3(x*61.5,0,z*46.5) if wide else Vector3(x*36,0,z*43.5)
			s._box(foot+Vector3.UP*7.5,Vector3(.26,15,.26),STEEL)
			s._box(foot+Vector3.UP*.3,Vector3(.8,.6,.8),Color("5d6672"))
			s._box(foot+Vector3.UP*15,Vector3(3.6,.16,.2),STEEL)
			for i in 4:
				var lamp := foot+Vector3((i-1.5)*.95,15.1,-z*.24)
				s._box(lamp,Vector3(.72,.5,.34),DARK)
				s._box(lamp+Vector3(0,-.02,-z*.19),Vector3(.6,.38,.05),Color("fdf6de"))
				lamps.append(lamp-Vector3(0,.02,z*.3))
	s._flush("Masts")

func _equipment(s, tone: Color) -> void:
	# Spare goals stand behind the touchline, folded cones and a ball bag beside them.
	for spot: Array in [[Vector3(-26,0,-37.4),.12],[Vector3(17,0,-37.6),-.08],[Vector3(58.4,0,20),PI/2+.1]]:
		var yaw: float = spot[1]
		var right := Vector3(cos(yaw),0,-sin(yaw))
		var back := Vector3(-sin(yaw),0,-cos(yaw))
		var at: Vector3 = spot[0]
		s._box(at+Vector3.UP*2,Vector3(5,.09,.09),Color.WHITE,yaw)
		for side: int in [-1,1]:
			s._box(at+right*side*2.5+Vector3.UP,Vector3(.09,2,.09),Color.WHITE,yaw)
			s._beam(at+right*side*2.5+Vector3.UP*2,at+right*side*2.5+back*1.3+Vector3.UP*.05,.05,STEEL)
			s._box(at+right*side*2.5+back*.65+Vector3.UP*.05,Vector3(.07,.07,1.3),Color.WHITE,yaw)
		s._box(at+back*1.3+Vector3.UP*.05,Vector3(5,.07,.07),Color.WHITE,yaw)
	for i in 14:
		s._box(Vector3(-9+i*1.5,.11,-36.3+.22*sin(i*2.1)),Vector3(.2,.22,.2),Color("ff7a2a"),i*.7)
	for i in 6:
		# Free kick wall on wheels.
		var at := Vector3(57.3,0,-24+i*.62)
		s._box(at+Vector3.UP*.95,Vector3(.09,1.35,.46),tone,0)
		s._box(at+Vector3.UP*1.78,Vector3(.09,.27,.22),tone.lightened(.25),0)
		s._box(at+Vector3.UP*.12,Vector3(.6,.08,.5),DARK,0)
	s._flush("Equipment")

# One mesh of leaf cards around a few round boughs, repeated with its own size
# and tint, so the whole belt costs a single draw call.
func _trees(back: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var boughs := [[Vector3(0,7.4,0),2.7],[Vector3(1.5,5.8,.5),2.1],[Vector3(-1.4,5.6,-.6),2.2],[Vector3(.2,5.2,1.5),1.9],[Vector3(-.3,5.0,-1.6),1.9]]
	for bough: Array in boughs:
		for n in 16:
			# Even spread over the bough, tilted at random.
			var y := 1-2*(n+.5)/16.
			var turn := n*2.39996+rng.randf()
			var out := Vector3(cos(turn)*sqrt(1-y*y),y,sin(turn)*sqrt(1-y*y))
			var at: Vector3 = bough[0]+out*float(bough[1])*rng.randf_range(.55,.86)
			var side := out.cross(Vector3(rng.randf()-.5,rng.randf()-.5,rng.randf()-.5)).normalized()
			var up := (out*rng.randf_range(-.5,.5)+side.cross(out)).normalized()
			var half := rng.randf_range(1.15,1.6)
			# Low, inner leaves sit in the shade of the crown.
			var shade := clampf(.50+.085*(at.y-3.2),.45,1.)
			var normal := (at-Vector3(0,5.2,0)).normalized()
			tool.set_color(Color(shade,shade,shade,0))
			tool.set_normal((normal+Vector3.UP*.35).normalized())
			for c: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
				tool.set_uv(c)
				tool.add_vertex(at+side*(c.x-.5)*2*half+up*(c.y-.5)*2*half)
	for i in 6:
		var a := TAU*i/6.
		var b := TAU*(i+1)/6.
		tool.set_color(Color(.62,.45,.34,1))
		for c: Vector2 in [Vector2(a,0),Vector2(b,0),Vector2(b,1),Vector2(a,0),Vector2(b,1),Vector2(a,1)]:
			var r := lerpf(.27,.14,c.y)
			tool.set_uv(Vector2.ZERO)
			tool.set_normal(Vector3(cos(c.x),0,sin(c.x)))
			tool.add_vertex(Vector3(cos(c.x)*r,c.y*5.2,sin(c.x)*r))
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = tool.commit()
	batch.instance_count = TREES
	for i in TREES:
		# Two loose rows that keep clear of the clubhouse.
		var row := i%2
		var t := TAU*(i+rng.randf()*.8)/TREES
		var far := Vector2(cos(t),sin(t))
		var edge := 1./maxf(absf(far.x)/(72.+back+row*9.),absf(far.y)/(54.+back+row*9.))
		var at := far*(edge+rng.randf_range(-2.,3.))
		if at.y < -44 and absf(at.x+6) < 27: at.y = -64-back-row*6-rng.randf()*4
		var size := rng.randf_range(.92,1.45)
		var basis := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(size*rng.randf_range(.9,1.15),size,size*rng.randf_range(.9,1.15)))
		batch.set_instance_transform(i,Transform3D(basis,Vector3(at.x,-.1,at.y)))
		var green := Color("4f7a2c").lerp(Color("7c8c34"),rng.randf()*.8) if rng.randf()<.75 else Color("2f5a34")
		batch.set_instance_color(i,green)
	var node := MultiMeshInstance3D.new()
	node.name = "Trees"
	node.multimesh = batch
	var leaf := ShaderMaterial.new()
	leaf.shader = preload("res://world/shaders/leaves.gdshader")
	leaf.set_shader_parameter("leaves",preload("res://art/leaves.png"))
	node.material_override = leaf
	node.extra_cull_margin = 2.
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

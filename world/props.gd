extends RefCounted
## Small things people hold or wear in photographs: scarves, flags, phones,
## boards and boots. All of it is built from strips and boxes.

const SKIN := StandardMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

static func cloth(rough := .95) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = rough
	m.metallic_specular = .15
	return m

static func plain(tint: Color, rough := .6, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.roughness = rough
	if glow > 0:
		m.emission_enabled = true
		m.emission = tint
		m.emission_energy_multiplier = glow
	return m

## A bow tie: two folded wings and a knot.
static func bow(tint: Color) -> Node3D:
	var node := Node3D.new()
	var satin := plain(tint.lightened(.02),.42)
	satin.metallic_specular = .7
	satin.cull_mode = BaseMaterial3D.CULL_DISABLED
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for side in [-1.0,1.0]:
		# Rings from the knot outwards: half height and depth. The cloth bulges.
		var rings := []
		for i in 7:
			var t := i/6.0
			rings.append([side*(.006+.046*t),lerpf(.0085,.0235,pow(t,.8)),.005+.0065*sin(t*PI*.85),-.004*t])
		for i in 6:
			for k in 12:
				var at := func(r: Array, n: int) -> Vector3:
					var a := n*TAU/12
					return Vector3(r[0],sin(a)*r[1],r[3]*-1.0+cos(a)*r[2])
				var quad := [at.call(rings[i],k),at.call(rings[i+1],k),at.call(rings[i+1],k+1),at.call(rings[i],k+1)]
				for n in [0,1,2,0,2,3]: tool.add_vertex(quad[n])
	tool.index()
	tool.generate_normals()
	var wings := MeshInstance3D.new()
	wings.mesh = tool.commit()
	wings.material_override = satin
	node.add_child(wings)
	var knot := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = .0105
	ball.height = .026
	knot.mesh = ball
	knot.scale = Vector3(1,1,.82)
	knot.position = Vector3(0,0,-.003)
	knot.material_override = satin
	node.add_child(knot)
	return node

static func box(size: Vector3, tint: Color, rough := .6, glow := 0.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = plain(tint,rough,glow)
	return node

## A knitted band along a smooth line through `points`. `up` is the direction
## of its width. Colours change in blocks, both ends have fringes.
static func scarf(points: Array, up: Vector3, wide: float, tones: Array, blocks := 9) -> MeshInstance3D:
	var curve := Curve3D.new()
	for i in points.size():
		var before: Vector3 = points[maxi(0,i-1)]
		var after: Vector3 = points[mini(points.size()-1,i+1)]
		curve.add_point(points[i],-(after-before)*.17,(after-before)*.17)
	var long := curve.get_baked_length()
	var steps := maxi(24,int(long/.018))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := []
	for i in steps+1:
		var d := long*i/steps
		var at := curve.sample_baked(d,true)
		var on := curve.sample_baked(minf(long,d+.01),true)-curve.sample_baked(maxf(0,d-.01),true)
		var width_way := (up-on.normalized()*up.dot(on.normalized())).normalized()
		var normal := on.cross(width_way).normalized()
		rows.append([at,width_way,normal])
	for i in steps:
		var share := (i+.5)/steps
		var end := minf(share,1-share)*long
		var tone: Color = tones[int(share*blocks)%tones.size()]
		if end < .035 and i%3 == 0: continue	# fringes
		# Four facets across give the band some body.
		for k in 4:
			var lift := func(f: float) -> float: return .012*sin(f*PI)
			var a := k/4.0
			var b := (k+1)/4.0
			var shade := 1.0-.10*float(i%2)-.05*float(k%2)
			var corner := func(r: Array, f: float) -> Vector3: return r[0]+r[1]*(f-.5)*wide+r[2]*lift.call(f)
			for n: Array in [[i,a],[i,b],[i+1,b],[i,a],[i+1,b],[i+1,a]]:
				tool.set_color(Color(tone.r*shade,tone.g*shade,tone.b*shade))
				tool.set_normal((rows[n[0]][2]+rows[n[0]][1]*(n[1]-.5)*.7).normalized())
				tool.add_vertex(corner.call(rows[n[0]],n[1]))
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = cloth()
	return node

## Worn round the neck with both ends on the chest. Goes on the torso of an athlete.
static func neck_scarf(tones: Array, rng: RandomNumberGenerator) -> Node3D:
	var holder := Node3D.new()
	var loop := []
	for i in 9:
		var a := lerpf(-.55,TAU+.55,i/8.0)-PI*.5
		loop.append(Vector3(cos(a)*.108,.482+.016*sin(a)+.004*i/8.0,-.022+sin(a)*.112))
	holder.add_child(scarf(loop,Vector3(0,1,0),.090,tones,7))
	for side in [-1.0,1.0]:
		var low := .02+rng.randf()*.10
		holder.add_child(scarf([Vector3(side*.040,.490,-.140),Vector3(side*.066,.41,-.176),Vector3(side*.080,.25,-.190),Vector3(side*.083,low,-.180)],Vector3(1,0,0),.105,tones,6))
	return holder

## Stretched between two hands above the head, sagging a little.
static func held_scarf(left: Vector3, right: Vector3, tones: Array) -> MeshInstance3D:
	var way := right-left
	return scarf([left-way*.16-Vector3.UP*.10,left,left+way*.25-Vector3.UP*.022,left+way*.5-Vector3.UP*.034,left+way*.75-Vector3.UP*.022,right,right+way*.16-Vector3.UP*.10],Vector3.UP,.17,tones,9)

## A flag on a pole, blown to one side. The origin is the lower end of the pole.
static func flag(tones: Array, wide := 1.7, high := 1.05, turn := 0.0) -> Node3D:
	var holder := Node3D.new()
	var pole := MeshInstance3D.new()
	var rod := CylinderMesh.new()
	rod.top_radius = .014
	rod.bottom_radius = .018
	rod.height = 2.6
	pole.mesh = rod
	pole.position.y = 1.3
	pole.material_override = plain(Color("d8dbe0"),.5)
	holder.add_child(pole)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var point := func(u: float, v: float) -> Vector3:
		return Vector3(u*wide,2.56-v*high-.10*u*u-.05*sin(u*7.0+v*2.0),.16*u*sin(u*9.0+v*1.6+turn))
	for x in 28:
		for y in 12:
			var tone: Color = tones[0] if (y/4)%2 == 0 or tones.size() < 2 else tones[1]
			for n: Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
				tool.set_color(tone)
				tool.add_vertex(point.call((x+n.x)/28.0,(y+n.y)/12.0))
	tool.generate_normals()
	var sheet := MeshInstance3D.new()
	sheet.mesh = tool.commit()
	sheet.material_override = cloth(.8)
	holder.add_child(sheet)
	return holder

static func phone(lit := true) -> Node3D:
	var holder := Node3D.new()
	holder.add_child(box(Vector3(.074,.152,.009),Color("14161c"),.25))
	if lit:
		var glass := box(Vector3(.066,.140,.002),Color("b9d4ff"),.2,.9)
		glass.position.z = .0052
		holder.add_child(glass)
	return holder

extends RefCounted
const Boots := preload("res://world/footwear.gd")

# Width at the shoulder, pectoral depth, inward taper at the belt and
# leg development. Millimetres in bind space, indexed by Look.BUILD_NAMES.
const CUTS := [
	Vector4(10,8,10,4), Vector4(7,5,14,1), Vector4(9,9,5,8),
	Vector4(19,14,13,9), Vector4(21,17,7,12)]
static var cache := {}

static func _bell(height: float, centre: float, span: float) -> float:
	var t := (height-centre)/span
	return maxf(0.,1.-t*t)**2

static func _shirt(p: Vector3, cut: Vector4) -> Vector3:
	var x := absf(p.x)
	var side := signf(p.x)
	var y := p.y
	var trunk := 1.-smoothstep(.174,.258,x)
	var belt := _bell(y,1.058,.226)
	var hem := _bell(y,.893,.118)
	var back := smoothstep(-.03,.092,p.z)
	var front := smoothstep(.02,.126,-p.z)
	# Taper the flanks below the rib cage. The outer sleeve follows the
	# shoulder, while the collar and turned-in lining stay together.
	var width := cut.x*_bell(y,1.39,.197)*smoothstep(.075,.204,x)*(1.-smoothstep(.25,.392,x))
	width -= (belt*cut.z + hem*9.)*smoothstep(.02,.187,x)
	var pec := _bell(y,1.344,.121)*(.65+.35*_bell(x,.088,.083))
	var blade := _bell(y,1.37,.158)*_bell(x,.113,.107)
	var cap := _bell(y,1.412,.106)*_bell(x,.242,.088)
	width += cap*(.32*cut.x+2.0)
	var depth := cut.y*(.65*back*blade - front*pec)
	depth += front*(_bell(x,0.0,.042)*pec*4.0-_bell(x,.095,.084)*_bell(y,1.354,.077)*4.0)
	depth += (front-back)*(belt*cut.z*.67+hem*5.)
	var rise := (.52*cut.x)*_bell(y,1.49,.123)*_bell(x,.198,.144)
	return Vector3(side*width,rise,depth*trunk)*.001

static func _leg(p: Vector3, cut: Vector4, shorts: bool, sock: bool) -> Vector3:
	var y := p.y
	var side := signf(p.x)
	var x := absf(p.x)
	if sock:
		# A higher outer head and lower inner head of the calf. No change
		# where the sock meets the boot or bare knee.
		var calf := _bell(y,.338,.095)*(.45+.58*smoothstep(-.024,.06,p.z))
		var radial := Vector3((x-.189)*side,0,p.z+.002).normalized()
		return radial*calf*cut.w*.00062
	var centre := lerpf(.177,.112,smoothstep(.42,.803,y))
	var out := smoothstep(centre-.043,centre+.043,x)
	var quad := _bell(y,.65,.177)*(.61+.42*out)
	var knee := _bell(y,.551,.072)*(1.-out)
	var front := smoothstep(.014,.095,-p.z)
	if shorts:
		# Narrow the loose opening, keeping clearance for the thigh as it flexes.
		var lower := 1.-smoothstep(.633,.872,y)
		var width := (-7.+.48*cut.w)*lower*smoothstep(.105,.20,x)
		var depth := (front-smoothstep(-.03,.062,p.z))*lower*(5.-.62*cut.w)
		return Vector3(width*side,0,depth)*.001
	var radial := Vector3((x-centre)*side,0,p.z+.022).normalized()
	# Leave skin clearance where the cloth overlaps the thigh and shin.
	var clearance := 8.*smoothstep(.562,.645,y)+6.*(1.-smoothstep(.420,.478,y))
	var delta := radial*((quad*.72+knee*.4)*(.75+.25*front)*cut.w-clearance)*.001

	var below := 1.0-smoothstep(.4,.485,y)
	delta += Vector3(.01*side,-.092,.002)*below
	var cap := _bell(y,.531,.049)*_bell(x,.158,.041)
	var inner := _bell(y,.588,.052)*_bell(x,.1,.04)
	delta.z -= (.006*cap+.005*inner)*front
	return delta

static func _offset(p: Vector3, tag: Color, kit: bool, cut: Vector4) -> Vector3:
	if kit:
		match roundi(tag.r*50.)/5:
			0: return _shirt(p,cut)
			1: return _leg(p,cut,true,false)
			3:

				var axis := absf(p.x)-(.231-.125*p.y)
				var side := 1.0-smoothstep(.034,.058,absf(axis))
				var pad := _bell(p.y,.292,.112)*side*smoothstep(.022,.055,-p.z)
				return _leg(p,cut,false,true)+Vector3(0.0,0.0,-.0055*pad)
			4:

				var middle := Vector3(signf(p.x)*(.25-.16*p.y),p.y,.002)
				var inner := _bell(p.y,.452,.0025)
				return (middle-p)*(.045+.32*inner)
	elif tag.b < .5:
		return _leg(p,cut,false,false)
	return Vector3.ZERO
static func _lining(a: Array) -> void:
	var tags: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = a[Mesh.ARRAY_INDEX]

	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	for j in tags.size():
		if roundi(tags[j].r*50.0)/5 == 2: uv[j] = Vector2(pos[j].x,pos[j].z+.015)
	a[Mesh.ARRAY_TEX_UV2] = uv
	var edges := {}
	for i in range(0,indices.size(),3):
		if roundi(tags[indices[i]].r*50.0)/5 != 2: continue
		for j in 3:
			var x := indices[i+j]
			var y := indices[i+(j+1)%3]
			var edge := Vector2i(mini(x,y),maxi(x,y))
			if edges.has(edge): edges.erase(edge)
			else: edges[edge] = true
	var neighbours := {}
	var lowest := -1
	for edge: Vector2i in edges:
		for j in 2:
			var v := edge[j]
			if lowest < 0 or pos[v].y < pos[lowest].y: lowest = v
			if not neighbours.has(v): neighbours[v] = []
			neighbours[v].append(edge[1-j])
	if lowest < 0: return
	var ring := PackedInt32Array()
	var v := lowest
	var last := -1
	while ring.size() <= neighbours.size():
		if neighbours[v].size() != 2: return
		ring.append(v)
		var next: int = neighbours[v][int(neighbours[v][0] == last)]
		last = v
		v = next
		if v == lowest: break
	if v != lowest: return

	var centre := pos.size()
	for i in ring.size():
		indices.append_array(PackedInt32Array([ring[i],ring[(i+1)%ring.size()],centre]))
	a[Mesh.ARRAY_INDEX] = indices
	a[Mesh.ARRAY_VERTEX].append(Vector3(0.0,pos[lowest].y-.033,-.015))
	a[Mesh.ARRAY_NORMAL].append(Vector3.UP)
	a[Mesh.ARRAY_TANGENT].append_array(PackedFloat32Array([1,0,0,1]))
	a[Mesh.ARRAY_COLOR].append(Color(.2,0.0,0.0,0.0))
	a[Mesh.ARRAY_TEX_UV].append(a[Mesh.ARRAY_TEX_UV][lowest])
	a[Mesh.ARRAY_TEX_UV2].append(Vector2.ZERO)
	a[Mesh.ARRAY_BONES].append_array(PackedInt32Array([2,0,0,0]))
	a[Mesh.ARRAY_WEIGHTS].append_array(PackedFloat32Array([1,0,0,0]))

# Build once per physique. Every player still uses the same bind poses,
# bone lengths, print UVs, animation bank and gameplay collision dimensions.
static func mesh(source: Mesh, kit: bool, build: int, detailed := false) -> ArrayMesh:
	var key := Vector3i(int(kit),build,int(detailed))
	if cache.has(key): return cache[key]
	if detailed:
		var shaped := mesh(source,kit,build)
		var high := shaped.surface_get_arrays(0)
		# One reference sets the subdivision pattern for every build,
		# regardless of the order players are loaded.
		var template := mesh(source,kit,0)
		var layout = preload("res://world/surface_detail.gd").plan("kit" if kit else "limbs",template)
		layout.refine(high)
		if kit: Boots.detail(high)
		var fine := ArrayMesh.new()
		fine.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,high)
		cache[key] = fine
		return fine
	var arrays := source.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var tags: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var cut: Vector4 = CUTS[build]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	for i in points.size():
		var p := points[i]
		# Keep the waistband on the hips but let the openings turn with
		# the femurs. Transfer the hip share without changing total weight.
		if kit and roundi(tags[i].r*50.)/5 == 1 and p.y < .825:
			var follow := 1.-smoothstep(.672,.825,p.y)
			var hip := -1
			var thigh := -1
			for j in range(i*4,i*4+4):
				if bones[j]==0: hip = j
				if bones[j]==(19 if p.x<0 else 23): thigh = j
			if hip>=0 and thigh>=0:
				var give := weights[hip]*follow
				weights[hip] -= give
				weights[thigh] += give
		var shift := _offset(p,tags[i],kit,cut)
		if shift.is_zero_approx(): continue
		points[i] += shift
		var jac := Basis.IDENTITY
		for axis in 3:
			var step := Vector3.ZERO
			step[axis] = .0005
			jac[axis] += (_offset(p+step,tags[i],kit,cut)-shift)*2000.
		normals[i] = (jac.inverse().transposed()*normals[i]).normalized()
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	if kit:
		_lining(arrays)
		Boots.prepare(arrays)
	else:

		var coords := PackedVector2Array()
		coords.resize(points.size())
		for j in points.size(): coords[j] = Vector2(absf(points[j].x),points[j].y)
		arrays[Mesh.ARRAY_TEX_UV2] = coords
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	cache[key] = result
	return result

extends RefCounted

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
	var depth := cut.y*(.65*back*blade - front*pec)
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
	return radial*((quad*.72+knee*.40)*(.75+.25*front)*cut.w-clearance)*.001

static func _offset(p: Vector3, tag: Color, kit: bool, cut: Vector4) -> Vector3:
	if kit:
		match roundi(tag.r*50.)/5:
			0: return _shirt(p,cut)
			1: return _leg(p,cut,true,false)
			3: return _leg(p,cut,false,true)
	elif tag.b < .5:
		return _leg(p,cut,false,false)
	return Vector3.ZERO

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
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	cache[key] = result
	return result

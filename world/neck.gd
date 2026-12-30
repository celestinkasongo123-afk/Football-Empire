extends RefCounted

const ORIGIN := Vector3(0,1.664853,-.049658)
static var bindings := {}

static func reshape(p: Vector3) -> Vector3:
	var x := absf(p.x)
	var h := smoothstep(-112.0,-39.0,p.y)
	var rear := smoothstep(-40.0,16.0,p.z)
	var under := (1.0-smoothstep(-90.0,-36.0,p.y))*smoothstep(-65.0,-30.0,p.z)
	var blend := maxf(under,rear*(1.0-smoothstep(-68.0,-24.0,p.y)))*smoothstep(-143.0,-101.0,p.y)
	if blend <= 0.0: return Vector3.ZERO
	var centre := lerpf(23.0,8.0,h)
	var radial := Vector2(x,p.z-centre)
	var span := radial.length()
	if span < .001: return Vector3.ZERO
	var wide := 54.0+6.0*(1.0-smoothstep(-124.0,-68.0,p.y))
	var depth := 55.0+3.0*h
	var axis := radial/span
	var radius := 1.0/(axis/Vector2(wide,depth)).length()
	var arc := atan2(axis.x,-axis.y)
	var chord := (arc-lerpf(.43,1.48,h))/.24
	var muscle := 2.8*exp(-chord*chord)
	var pit := 1.65*exp(-pow((arc-1.8)/.38,2.0))
	var throat := 2.3*exp(-pow(x/10.0,2.0)-pow((p.y+99.0)/12.0,2.0))
	var shift := (clampf(radius-span,-8.0,6.0)*.75+muscle+throat-pit)*blend
	return Vector3(signf(p.x)*axis.x,0.0,axis.y)*shift

static func adjust(p: Vector3,normal: Vector3) -> Array:
	var delta := reshape(p)
	var jac := Basis.IDENTITY
	for j in 3:
		var step := Vector3.ZERO
		step[j] = .25
		jac[j] += (reshape(p+step)-reshape(p-step))*2.0
	return [delta*.001,(jac.inverse().transposed()*normal).normalized()-normal]

static func bind(arrays: Array,key: String) -> void:
	if not bindings.has(key):
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		for i in points.size():
			var p := (points[i]-ORIGIN)*1000.0
			if p.y >= -12.0 or p.z <= -67.0: continue
			var jaw := 1.0-smoothstep(-67.0,-12.0,p.z)
			var head := smoothstep(-99.0,-14.0,p.y+24.0*jaw)
			head = lerpf(head,1.0,1.0-smoothstep(-67.0,-40.0,p.z))
			var chest := (1.0-head)*(1.0-smoothstep(-141.0,-62.0,p.y))
			var offset := i*4
			bones[offset] = 4
			bones[offset+1] = 3
			bones[offset+2] = 2
			bones[offset+3] = 0
			weights[offset] = head
			weights[offset+1] = maxf(0.0,1.0-head-chest)
			weights[offset+2] = chest
			weights[offset+3] = 0.0
		bindings[key] = [bones,weights]
	arrays[Mesh.ARRAY_BONES] = bindings[key][0]
	arrays[Mesh.ARRAY_WEIGHTS] = bindings[key][1]

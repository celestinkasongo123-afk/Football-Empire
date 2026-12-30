extends RefCounted
## Adaptive refinement of a skinned surface. Keep original indices stable
## for hair roots, and share new edges across neighbouring triangles.
## Only the positions and tangent frames vary between shapes and expressions.
static var plans := {}
var edges := PackedVector2Array()
var indices := PackedInt32Array()
var channels := {}
var original := 0

static func plan(kind: String, reference: Mesh):
	if not plans.has(kind):
		var layout = new()
		layout._build(kind,reference.surface_get_arrays(0))
		plans[kind] = layout
	return plans[kind]

func _build(kind: String, source: Array) -> void:
	if kind == "face": preload("res://world/neck.gd").bind(source,kind)
	var pos: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = source[Mesh.ARRAY_TEX_UV]
	var faces: PackedInt32Array = source[Mesh.ARRAY_INDEX]
	original = pos.size()
	var mid := {}
	for f in range(0,faces.size(),3):
		for j in 3:
			var a := faces[f+j]
			var b := faces[f+(j+1)%3]
			var key := Vector2i(mini(a,b),maxi(a,b))
			if mid.has(key): continue
			# Leave eye, mouth interior and tiny expression loops intact.
			var threshold := .018 if kind == "limbs" else .035
			if kind == "limbs" and maxf(absf(pos[a].x),absf(pos[b].x))>.51: threshold = .007
			if kind == "face":
				if maxf(uv[a].x,uv[b].x) > .715: continue
				threshold = .004 if pos[a].z < -.12 and pos[b].z < -.12 else .008
			if pos[a].distance_squared_to(pos[b]) < threshold*threshold: continue
			mid[key] = original+edges.size()
			edges.append(Vector2(key))
	# Split only the marked edges. Rotate the triangle so the one marked
	# edge (or the one unsplit edge for a pair) is always in the same slot.
	for f in range(0,faces.size(),3):
		var a := faces[f]
		var b := faces[f+1]
		var c := faces[f+2]
		var x: int = mid.get(Vector2i(mini(a,b),maxi(a,b)),-1)
		var y: int = mid.get(Vector2i(mini(b,c),maxi(b,c)),-1)
		var z: int = mid.get(Vector2i(mini(c,a),maxi(c,a)),-1)
		match int(x>=0)+int(y>=0)+int(z>=0):
			0: indices.append_array(PackedInt32Array([a,b,c]))
			1:
				if x>=0: _one(a,b,c,x)
				elif y>=0: _one(b,c,a,y)
				else: _one(c,a,b,z)
			2:
				if z<0: _two(a,b,c,x,y)
				elif x<0: _two(b,c,a,y,z)
				else: _two(c,a,b,z,x)
			3: indices.append_array(PackedInt32Array([a,x,z,x,b,y,z,y,c,x,y,z]))
	for slot in [Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
		if source[slot]==null: continue
		var data = source[slot].duplicate()
		for pair in edges:
			data.append(data[int(pair.x)].lerp(data[int(pair.y)],.5))
		channels[slot] = data
	var bones: PackedInt32Array = source[Mesh.ARRAY_BONES].duplicate()
	var weights: PackedFloat32Array = source[Mesh.ARRAY_WEIGHTS].duplicate()
	for pair in edges:
		var mix_weights := {}
		for i in [int(pair.x)*4,int(pair.y)*4]:
			for slot in range(i,i+4):
				if weights[slot] <= 0.: continue
				var bone := bones[slot]
				mix_weights[bone] = mix_weights.get(bone,0.)+weights[slot]
		var order := mix_weights.keys()
		order.sort_custom(func(a,b): return mix_weights[a] > mix_weights[b])
		var total := 0.
		for j in mini(4,order.size()): total += mix_weights[order[j]]
		for j in 4:
			bones.append(order[j] if j<order.size() else 0)
			weights.append(mix_weights[order[j]]/total if j<order.size() else 0.)
	channels[Mesh.ARRAY_BONES] = bones
	channels[Mesh.ARRAY_WEIGHTS] = weights
	channels[Mesh.ARRAY_INDEX] = indices

func _one(a: int,b: int,c: int,x: int):
	indices.append_array(PackedInt32Array([a,x,c,x,b,c]))

func _two(a: int,b: int,c: int,x: int,y: int):
	indices.append_array(PackedInt32Array([a,x,c,x,y,c,x,b,y]))

func refine(arrays: Array, expression := false) -> void:
	var pos: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
	assert(pos.size()==original)
	if not expression:
		for slot in channels: arrays[slot] = channels[slot]
	var size := original+edges.size()
	pos.resize(size)
	normals.resize(size)
	tangents.resize(size*4)
	var i := original
	for pair in edges:
		var a := int(pair.x)
		var b := int(pair.y)
		var na := normals[a]
		var nb := normals[b]
		var chord := pos[b]-pos[a]
		var n := (na+nb).normalized()
		if n.is_zero_approx(): n = na
		# Cubic Hermite midpoint with both end tangents projected onto
		# their local planes. Bound bulge on sharp folds and thin eyelids.
		var bow := (nb*chord.dot(nb)-na*chord.dot(na))*.125
		pos[i] = (pos[a]+pos[b])*.5+bow.limit_length(.0016)*smoothstep(.15,.72,na.dot(nb))
		normals[i] = n
		var ta := a*4
		var tb := b*4
		var t := Vector3(tangents[ta],tangents[ta+1],tangents[ta+2])
		var u := Vector3(tangents[tb],tangents[tb+1],tangents[tb+2])
		if t.dot(u)>0.: t += u
		t = t.slide(n).normalized()
		if t.is_zero_approx(): t = n.cross(Vector3.UP if absf(n.y)<.9 else Vector3.RIGHT).normalized()
		tangents[i*4] = t.x
		tangents[i*4+1] = t.y
		tangents[i*4+2] = t.z
		tangents[i*4+3] = tangents[ta+3]
		i += 1
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = tangents

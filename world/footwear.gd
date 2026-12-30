extends RefCounted

const Contact := preload("res://world/boot_contact.gd")
const ANKLE := Vector3(.209197,.075385,-.017214)

const OUTLINE := [
	Vector4(67,-6,6,-60),Vector4(62,-18,18,-66),Vector4(51,-27,28,-69),
	Vector4(35,-32,35,-69),Vector4(12,-33,42,-69),Vector4(-8,-34,45,-68),
	Vector4(-35,-31,48,-66),Vector4(-57,-30,52,-66),Vector4(-76,-33,57,-67),
	Vector4(-98,-42,61,-69),Vector4(-118,-47,62,-69),Vector4(-138,-49,60,-69),
	Vector4(-154,-48,58,-69),Vector4(-170,-46,55,-67),Vector4(-184,-42,49,-64),
	Vector4(-196,-35,42,-61),Vector4(-206,-25,35,-59),Vector4(-213,-10,24,-56),
	Vector4(-216,2,14,-54)]
static var layers := []
var side := 1
var anchor := ANKLE
var bone := 25
var points := PackedVector3Array()
var normals := PackedVector3Array()
var tangents := PackedFloat32Array()
var colours := PackedColorArray()
var uv := PackedVector2Array()
var coords := PackedVector2Array()
var bones := PackedInt32Array()
var weights := PackedFloat32Array()
var indices := PackedInt32Array()
var triangles := PackedVector3Array()

static func prepare(a: Array) -> void:
	var tags: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var flat: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	for i in tags.size():
		var part := roundi(tags[i].r*50.0)/5
		if part != 5 and part != 6: continue
		var p := pos[i]
		var h := p.y-ANKLE.y
		if part == 6 and h < -.07:
			h = -Contact.STUD
			p.y = ANKLE.y+h
			pos[i] = p

		if part == 5: tags[i].r = .5 if p.x < 0.0 else .56
		tags[i].b = .5+5.0*h
		flat[i] = Vector2(absf(p.x)-ANKLE.x,p.z-ANKLE.z)
	a[Mesh.ARRAY_COLOR] = tags
	a[Mesh.ARRAY_VERTEX] = pos
	a[Mesh.ARRAY_TEX_UV2] = flat

static func detail(a: Array) -> void:
	if layers.is_empty():
		var builder = new()
		builder._build(a)
		layers = [builder.points,builder.normals,builder.tangents,builder.colours,
			builder.uv,builder.coords,null,null,null,null,builder.bones,builder.weights,builder.indices]
	var count: int = a[Mesh.ARRAY_VERTEX].size()
	for slot in range(Mesh.ARRAY_INDEX):
		if layers[slot] == null: continue

		a[slot] = a[slot].duplicate()
		a[slot].append_array(layers[slot])
	var added: PackedInt32Array = layers[Mesh.ARRAY_INDEX].duplicate()
	for i in added.size(): added[i] += count
	a[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX].duplicate()
	a[Mesh.ARRAY_INDEX].append_array(added)

func _build(a: Array) -> void:
	var tags: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var faces: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for foot in 2:
		side = foot*2-1
		anchor = ANKLE*Vector3(side,1.0,1.0)
		bone = 21+foot*4
		triangles.clear()

		for f in range(0,faces.size(),3):
			var v := faces[f]
			if roundi(tags[v].r*50.0)/5 != 5 or pos[v].x*side < 0.0: continue
			var local := (pos[v]-anchor)*1000.0
			if local.z > 0.0 or local.z < -175.0 or local.y < -48.0: continue
			for j in 3: triangles.append((pos[faces[f+j]]-anchor)*Vector3(side,1,1)*1000.0)
		_plate()
		_lace()

func _vertex(p: Vector3,n: Vector3,tag: int,shade := 1.0) -> void:
	var flip := Vector3(side,1.0,1.0)
	points.append(anchor+p*flip*.001)
	normals.append(n*flip)
	var t := n.cross(Vector3.FORWARD if absf(n.z) < .9 else Vector3.UP).normalized()*flip
	tangents.append_array(PackedFloat32Array([t.x,t.y,t.z,1.0]))
	uv.append(Vector2.ZERO)
	coords.append(Vector2(p.x,p.z)*.001)
	colours.append(Color(tag/50.0,0.0,.5+p.y*.005,shade))
	var bend := smoothstep(129.309,179.309,-p.z)
	bones.append_array(PackedInt32Array([bone,bone+1,0,0]))
	weights.append_array(PackedFloat32Array([1.0-bend,bend,0.0,0.0]))

func _quad(a: int,b: int,c: int,d: int) -> void:

	var out := (points[b]-points[a]).cross(points[c]-points[a]).dot(normals[a])
	if out < 0.0: indices.append_array(PackedInt32Array([a,b,c,c,d,a]))
	else: indices.append_array(PackedInt32Array([a,d,c,c,b,a]))

func _plate() -> void:

	for i in OUTLINE.size():
		var section: Vector4 = OUTLINE[i]
		var start := points.size()
		for j in 6:
			var edge := -1 if j < 3 else 1
			var k := j if j < 3 else 5-j
			var width := section.y if edge < 0 else section.z
			var slope := [Vector3(edge,.2,0),Vector3(edge,-.27,0),Vector3(0,-1,0)][k] as Vector3
			var inset := [3.5,0.0,3.0][k] as float
			var rise := [10.0-4.0*smoothstep(173.0,216.0,-section.x),3.0,0.0][k] as float
			var p := Vector3(width-edge*inset,section.w+rise,section.x)
			_vertex(p,slope.normalized(),31)
			if i > 0 and j > 0: _quad(start+j-7,start+j-1,start+j,start+j-6)

		if i > 0:
			var a := start-6
			if side > 0: indices.append_array(PackedInt32Array([a,start,start+5,start+5,a+5,a]))
			else: indices.append_array(PackedInt32Array([a,a+5,start+5,start+5,start,a]))
		if i == 0 or i == OUTLINE.size()-1:
			_quad(start,start+1,start+4,start+5)
			_quad(start+1,start+2,start+3,start+4)

func _surface(at: Vector2) -> Vector3:
	var top := -INF
	for i in range(0,triangles.size(),3):
		var a := triangles[i]
		var b := triangles[i+1]-a
		var c := triangles[i+2]-a
		var det := b.x*c.z-b.z*c.x
		if absf(det) < .0001: continue
		var d := at-Vector2(a.x,a.z)
		var u := (d.x*c.z-d.y*c.x)/det
		var v := (d.y*b.x-d.x*b.z)/det
		if u >= -.001 and v >= -.001 and u+v <= 1.001: top = maxf(top,a.y+u*b.y+v*c.y)
	assert(is_finite(top),"Missing boot surface at %s"%at)
	return Vector3(at.x,top,at.y)

func _eyelet(p: Vector3) -> void:
	var start := points.size()
	for i in 10:
		var rim := Vector3(sin(TAU*i/10.0),0.0,cos(TAU*i/10.0))
		for j in 2:
			_vertex(p+rim*(3.85 if j == 0 else 2.1)+Vector3.UP*(.9 if j == 0 else 1.45),Vector3.UP,27,.84)
	for i in 10:
		var a := start+i*2
		var b := start+((i+1)%10)*2
		_quad(a,a+1,b+1,b)

func _lace() -> void:

	var previous := PackedVector2Array()
	for i in 6:
		var row := PackedVector2Array()
		var centre := 6.0+sin(i*.65)*3.0
		for j in 2:
			var at := Vector2(centre+(j*2-1)*(15.0+i*.87),-143.0+i*16.5)
			row.append(at)
			_eyelet(_surface(at))
		if i > 0:
			for j in 2:
				var lift := 3.8 if (i+j)%2 == 0 else 1.8
				var start := points.size()
				for k in 11:
					var u := k/10.0
					var p := _surface(previous[j].lerp(row[1-j],u))
					p.y += 1.0+lift*sin(u*PI)
					var across := Vector3(.38,0.0,1.0 if j == 1 else -1.0).normalized()
					for t in 5:
						var angle := PI*t/4.0
						var normal := across*cos(angle)+Vector3.UP*sin(angle)
						_vertex(p+across*(2.15*cos(angle))+Vector3.UP*(1.1*sin(angle)),normal,26)
						var end := points.size()-1
						if k > 0 and t > 0: _quad(end-6,end-5,end,end-1)
		previous = row

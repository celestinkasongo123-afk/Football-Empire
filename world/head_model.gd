extends RefCounted

# Procedural head surface. All landmark coordinates are millimetres from
# the bottom of the chin, +Y up, -Z forward. No external model or texture.
var eyes: Array[Vector2i] = []
var sharp := false
var skin: Color
var hair: Color
var feature := 0
var style := 0
var vertices := PackedVector3Array()
var colors := PackedColorArray()
var normals := PackedVector3Array()
var indices := PackedInt32Array()

# Height, half-width, facial projection, back of skull.
const PROFILE := [
	Vector4(-1,1,64,-63),Vector4(4,29,89,-29),Vector4(11,42,98,-4),
	Vector4(19,52,101,12),Vector4(30,62,99,28),Vector4(43,68,101,44),
	Vector4(64,70,103,65),Vector4(87,74,105,81),Vector4(103,75,104,90),
	Vector4(115,74,104,94),Vector4(131,74,107,97),Vector4(149,75,104,99),
	Vector4(169,76,100,97),Vector4(185,74,93,92),Vector4(201,68,79,82),
	Vector4(216,57,64,68),Vector4(227,43,49,54),Vector4(235,28,30,33),
	Vector4(239,14,14,16),Vector4(240,0,0,0)
]

func _profile(y: float) -> Vector3:
	for i in range(1,PROFILE.size()):
		var b: Vector4 = PROFILE[i]
		if y <= b.x:
			var a: Vector4 = PROFILE[i-1]
			var t := inverse_lerp(a.x,b.x,y)
			var lo: Vector4 = PROFILE[maxi(0,i-2)]
			var hi: Vector4 = PROFILE[mini(PROFILE.size()-1,i+1)]
			var da := (b-lo)*((b.x-a.x)/(b.x-lo.x))
			var db := (hi-a)*((b.x-a.x)/(hi.x-a.x))
			var p := a+(b-a)*t*t*(3-2*t)+da*t*(t-1)*(t-1)+db*t*t*(t-1)
			var jaw: float = [0,-4,2,4][feature]
			return Vector3(p.y+jaw*_bump(0,y-43,1,30),p.z,p.w)
	return Vector3(0,0,0)

func _bump(x: float, y: float, w: float, h: float) -> float:
	return exp(-x*x/(w*w)-y*y/(h*h))

func _relief(x: float, y: float) -> float:
	var u := absf(x)
	var z := 5.0*_bump(u-41,y-89,22,14) # cheekbones
	z += 4.0*_bump(u-31,y-131,24,8) - 7.1*_bump(u-31,y-114,20,10)
	z += 13.0*_bump(u,y-99,8,26) + 17.0*_bump(u,y-81,11,8)
	z += 8.0*_bump(u-11,y-78,6,6) - 1.8*_bump(u,y-65,3,7)
	z += 4.2*_bump(u,y-49,23,12) - 2.1*_bump(u,y-31,18,5)
	return z

func _depth(x: float, y: float) -> float:
	return _profile_depth(_profile(y),x,y)

func _profile_depth(p: Vector3,x: float,y: float) -> float:
	var r := clampf(absf(x)/maxf(.1,p.x),0,1)
	var c := sqrt(1-r*r)
	return (p.z-p.y)*.5-(p.z+p.y)*.5*c - (10*r*r*c + _relief(x,y))*c

# A grid with shared vertices. Wrapped rows use periodic tangent differences
# so the lighting stays continuous across the back seam.
func _grid(w: int,h: int,wrap := false):
	var start := vertices.size()-w*h
	normals.resize(vertices.size())
	for j in h:
		for i in w:
			var n := start+j*w+i
			var left := n-1 if i>0 else (n+w-1 if wrap else n)
			var right := n+1 if i<w-1 else (n-w+1 if wrap else n)
			var down := n-w if j>0 else n
			var up := n+w if j<h-1 else n
			var normal := (vertices[up]-vertices[down]).cross(vertices[right]-vertices[left])
			normals[n] = normal.normalized() if normal.length_squared() > 1e-20 else Vector3.UP
			if j<h-1 and right != n:
				indices.append_array(PackedInt32Array([n,right,up,right,right+w,up]))

func _add(x: float,y: float,z: float,tint: Color):
	vertices.append(Vector3(x,y,z)*.001)
	colors.append(tint)

func _skull():
	var w := 100 if sharp else 32
	var h := 99 if sharp else 27
	for j in h:
		var y := lerpf(-1,239.98,float(j)/(h-1))
		var p := _profile(y)
		for i in w:
			var a := TAU*i/w
			var x := sin(a)*p.x
			var z := (p.z-p.y)*.5-(p.z+p.y)*.5*cos(a)
			var shade := .14*(1-smoothstep(6,30,y))
			if cos(a)>0:
				z = _profile_depth(p,x,y)
				shade += .14*_bump(absf(x)-31,y-115,22,13)
				shade += .085*_bump(x,y-70,16,5)
			var c := skin.darkened(shade)
			if sharp:
				# A small amount of pigmentation variation across the cheek.
				var mottling := .012*sin(x*1.83+y*2.4)*cos(y*4.13+x)
				var blush := .056*_bump(absf(x)-43,y-87,19,18) if cos(a)>0 else 0.0
				c = c.lerp(Color("b14431"),blush).darkened(mottling)
			if feature == 3:
				var beard := 27+38*pow(absf(sin(a)),3)+15*_bump(x,y-19,17,21)
				c = c.lerp(hair,.92*(1-smoothstep(beard-3,beard+3,y)))
			_add(x,y,z,c)
	_grid(w,h,true)

func _oval(at: Vector3,radii: Vector3,c: Color,detail := 8):
	var h := detail/2+1
	for j in h:
		var b := lerpf(-1.568,1.568,float(j)/(h-1))
		for i in detail:
			var a := TAU*i/detail
			var v := at + radii*Vector3(sin(a)*cos(b),sin(b),-cos(a)*cos(b))
			_add(v.x,v.y,v.z,c)
	_grid(detail,h,true)

# Anatomical surfaces following the actual facial relief below them.
func _features(side: int):
	var eye_start := vertices.size()
	var x0 := side*(31.5+sin(feature*2.0)*1.3)
	var w := 35 if sharp else 9
	var h := 14 if sharp else 4
	for j in h:
		var v := float(j)/(h-1)
		for i in w:
			var t := 2.0*i/(w-1)-1.0
			var x := x0+15.0*t
			var y := 114+side*t*(1.0+sin(feature*2.23)) + (1-t*t)*lerpf(-4.2,5.4,v)
			var radius := Vector2(x-x0,y-114.8).length()
			var tint := Color("d5cbb9")
			if radius<6.0: tint = Color("201e1c")
			if radius<5.3: tint = Color(["504338","53625a","4a3529","261811"][feature])
			if radius<3.1: tint = Color("171419")
			if j >= h-2: tint = Color("40261c") if sharp else tint.darkened(.2)
			elif j >= h-4 and sharp: tint = tint.darkened(.2)
			if j == 0: tint = skin.darkened(.29)
			_add(x,y,_depth(x,y)-1.7-3.7*(1-t*t),tint)
	_grid(w,h)
	if sharp:
		_oval(Vector3(x0-1.4,116.6,_depth(x0,116.6)-5.9),Vector3(.92,.84,.58),Color.WHITE)
	eyes.append(Vector2i(eye_start,vertices.size()))
	if sharp:
		# Lower eyelid.
		for j in 3:
			for i in w:
				var t := 2.0*i/(w-1)-1.0
				var x := x0+15*t
				var y := 114+side*t -(1-t*t)*(7.5-j*1.72)
				_add(x,y,_depth(x,y)-(2.4+j*1.52)*(1-t*t)-.8,skin.darkened(.06*j))
		_grid(w,3)
	for j in 3:
		for i in w:
			var t := 2.0*i/(w-1)-1.0
			var x := x0+22*t
			var y := 130+2*t*side-4.3*t*t+feature*.67 + (j-1)*(3.15-1.5*t*side)*(1.06-.6*absf(t))
			_add(x,y,_depth(x,y)-.85,hair.lightened(.04*j))
	_grid(w,3)
	if sharp:
		_oval(Vector3(side*8,75,_depth(8,75)-1),Vector3(3.4,1.5,1.7),skin.darkened(.68))
		if feature == 1:
			for i in 19:
				var x := side*(18+i*1.8)
				var y := 91+7*sin(i*2.4)
				_oval(Vector3(x,y,_depth(x,y)-.59),Vector3.ONE*(.65+.39*sin(i*3.28)),skin.darkened(.44),6)
	var ear := Vector3(side*75,96,1)
	_oval(ear,Vector3(10,23,14),skin,16 if sharp else 8)
	if sharp:
		_oval(ear+Vector3(side*4,1,-6),Vector3(5.8,15,10),skin.darkened(.27),12)
		_oval(ear+Vector3(side*5,-5,-10),Vector3(4.1,8,6),skin,10)

func _mouth():
	var w := 35 if sharp else 12
	for j in 7:
		for i in w:
			var t := 2.0*i/(w-1)-1
			var x := t*24
			var y := 48.4 + (j-3)*(1-t*t)*1.78
			y += 1.4*sin(absf(t)*PI*2.0)*(j/6.0) + t*t*(1.28+1.64*sin(feature*2.0))
			var z := _depth(x,y) - (1-t*t)*(3.0+sin(j*PI/3.0))-.79
			var lip := skin.lerp(Color("9a4b45"),.38).darkened(.17)
			if j==3: lip = skin.darkened(.8)
			if j==2: lip = lip.lightened(.11)
			_add(x,y,z,lip)
	_grid(w,7)
	if feature >= 2:
		for j in 4:
			for i in w:
				var t := 2.0*i/(w-1)-1
				var x := t*25
				var y := 56 + (j-1)*2.44-10*pow(t,4)+absf(t)*2.0
				_add(x,y,_depth(x,y)-2.3,hair.lightened(.045*j))
		_grid(w,4)

func _hair():
	if style == 3:
		return
	var w := 94 if sharp else 32
	var h := 26 if sharp else 10
	for j in h:
		var t := float(j)/(h-1)
		for i in w:
			var a := TAU*i/w
			var front := smoothstep(.03,.8,cos(a))
			var bottom := 64+42*smoothstep(-1,0,cos(a))+67*front+6*sin(a*3)*front
			var y := lerpf(bottom,240,t)
			var p := _profile(y)
			var margin := 2.1+3.9*front+5*smoothstep(.0,.5,t)
			var lift := 4.0*t
			var wave := .5+.31*sin(a*28+t*7)+.19*sin(a*41+t*10)
			if style == 1:
				var volume := front*smoothstep(.03,.54,t)
				lift += 18*t+(16+6*sin(a))*volume*(1-t)
				margin += 18*volume+wave*1.8
			if style == 2:
				lift += 14*t
				margin += 10*smoothstep(.0,.32,t)
			var x := sin(a)*(p.x+margin*(1-t))
			var z := (p.z-p.y)*.5-((p.z+p.y)*.5+margin*(1-t))*cos(a)
			_add(x,y+lift,z,hair.lightened(.11*wave).darkened(.1*(1-t)))
	_grid(w,h,true)
	if style == 2:
		var count := 62 if sharp else 18
		for i in count:
			var a := 2.39996*i
			var b := acos(1-(i+.5)/count)
			var loc := Vector3(76*sin(a)*sin(b),190+54*cos(b),-93*cos(a)*sin(b))
			var r := 18.0+4*sin(i*8.0)
			_oval(loc,Vector3(r,r*1.22,r),hair.lightened(.049*(1+sin(2.4*i))),10 if sharp else 6)

# Localized displacements keep the topology identical for each emotion.
# In relative mode a negative smile weight also gives a downturned mouth.
func _expressions() -> Array:
	var blink := PackedVector3Array()
	var smile := PackedVector3Array()
	var focus := PackedVector3Array()
	for shape in [blink,smile,focus]:
		shape.resize(vertices.size())
	for span in eyes:
		for i in range(span.x,span.y):
			var v := vertices[i]
			var lid := .113+(.0012+sin(feature*2.23)*.001)*(absf(v.x)-.0315)/.015
			blink[i] = Vector3(0,lid-v.y,.001)
	for i in vertices.size():
		var v := vertices[i]*1000
		if v.z > -50 or v.y > 156: continue
		var x := absf(v.x)
		var corner := _bump(x-23,v.y-49,13,15)
		var cheek := _bump(x-41,v.y-86,22,20)
		var brow := _bump(x-20,v.y-131,18,9)
		smile[i] = Vector3(signf(v.x)*corner*.004,.009*corner+.003*cheek,-.001*cheek)
		focus[i] = Vector3(-signf(v.x)*.002*brow,-.006*brow,.0015*corner)
	var shapes := []
	for delta in [blink,smile,focus]:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = delta
		var zero := PackedVector3Array()
		zero.resize(vertices.size())
		arrays[Mesh.ARRAY_NORMAL] = zero
		shapes.append(arrays)
	return shapes

func build(tone: Color, hairstyle: int, details: int, portrait: bool) -> ArrayMesh:
	skin = tone
	feature = clampi(details,0,3)
	style = hairstyle
	sharp = portrait
	hair = Color(["231b16","55311d","1a1210","30231f"][style])
	_skull()
	for side in [-1,1]:
		_features(side)
	_mouth()
	_hair()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_RELATIVE
	for expression in ["Blink","Smile","Focus"]:
		mesh.add_blend_shape(expression)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,_expressions())
	return mesh

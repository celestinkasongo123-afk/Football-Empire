extends Node3D
## Trophies made for this game, one design for each kind of competition. They are
## turned on a lathe from a list of radii and heights, with bent tubes as handles.
## The origin is the middle of the foot, one unit is a metre.

const METAL := preload("res://world/shaders/metal.gdshader")
const GOLD := Color("f2b63c")
const SILVER := Color("dfe5ee")
const NIGHT := Color("10131f")
const WOOD := Color("4a2616")

var kind := "cup"
var height := .6
var grip := .3	# where two hands hold it
var ribbon := []	# colours of the ribbons, none if empty
var metals := {}

static func make(what: String, colours := []) -> Node3D:
	var t = load("res://world/trophy.gd").new()
	t.kind = what
	t.ribbon = colours
	t.build()
	return t

func build() -> void:
	match kind:
		"Champions League": _star_cup()
		"Europa League": _facet_cup()
		"Copa Libertadores": _tower_cup()
		"CAF Champions League": _ring_cup(GOLD)
		"AFC Champions League": _ring_cup(SILVER)
		"World Cup": _globe()
		"nations": _urn()
		"league": _crown_cup()
		"award": _award()
		"ball": _ball()
		"boot": _boot()
		"glove": _glove()
		_: _loving_cup()

func _metal(tint: Color, rough := .2) -> ShaderMaterial:
	var key := [tint,rough]
	if metals.has(key): return metals[key]
	var m := ShaderMaterial.new()
	m.shader = METAL
	m.set_shader_parameter("tint",tint)
	m.set_shader_parameter("rough",rough)
	metals[key] = m
	return m

func _dull(tint: Color, rough := .5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.roughness = rough
	m.metallic_specular = .6
	return m

func _add(mesh: Mesh, material: Material, at := Transform3D.IDENTITY) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.transform = at
	add_child(node)
	return node

## Points are (radius, height) from bottom to top. Few sides give facets.
static func lathe(points: Array, sides := 48, flat := false) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Smooth curves through the points, corners where a point is given twice.
	for i in points.size()-1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i+1]
		if a.is_equal_approx(b): continue
		var before: Vector2 = points[i-1] if i > 0 else a
		var after: Vector2 = points[i+2] if i+2 < points.size() else b
		var slope := func(p: Vector2, q: Vector2) -> Vector2:
			var way := (q-p).normalized()
			return Vector2(way.y,-way.x)
		var na: Vector2 = (slope.call(before,a)+slope.call(a,b)).normalized() if not before.is_equal_approx(a) else slope.call(a,b)
		var nb: Vector2 = (slope.call(a,b)+slope.call(b,after)).normalized() if not after.is_equal_approx(b) else slope.call(a,b)
		for s in sides:
			var u := TAU*s/sides
			var v := TAU*(s+1)/sides
			var m := (u+v)*.5
			var put := func(p: Vector2, n: Vector2, angle: float):
				var way := m if flat else angle
				tool.set_normal(Vector3(cos(way)*n.x,n.y,sin(way)*n.x).normalized())
				tool.add_vertex(Vector3(cos(angle)*p.x,p.y,sin(angle)*p.x))
			put.call(a,na,u)
			put.call(b,nb,v)
			put.call(b,nb,u)
			put.call(a,na,u)
			put.call(a,na,v)
			put.call(b,nb,v)
	return tool.commit()

## Rounds a rough outline off, so that a few points are enough.
static func curve(points: Array, steps := 5) -> Array:
	var out := []
	for i in points.size()-1:
		var p0: Vector2 = points[maxi(0,i-1)]
		var p1: Vector2 = points[i]
		var p2: Vector2 = points[i+1]
		var p3: Vector2 = points[mini(points.size()-1,i+2)]
		for s in steps: out.append(p1.cubic_interpolate(p2,p0,p3,float(s)/steps))
	out.append(points.back())
	return out

## A bent bar through points in space, thinner towards both ends.
static func tube(points: Array, radius: float, sides := 14, steps := 6, taper := .35) -> ArrayMesh:
	var line := []
	for i in points.size()-1:
		var p0: Vector3 = points[maxi(0,i-1)]
		var p1: Vector3 = points[i]
		var p2: Vector3 = points[i+1]
		var p3: Vector3 = points[mini(points.size()-1,i+2)]
		for s in steps: line.append(p1.cubic_interpolate(p2,p0,p3,float(s)/steps))
	line.append(points.back())
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := []
	var side := Vector3.FORWARD
	for i in line.size():
		var way: Vector3 = (line[mini(i+1,line.size()-1)]-line[maxi(0,i-1)]).normalized()
		side = (side-way*side.dot(way)).normalized()
		var up := way.cross(side)
		var share := float(i)/(line.size()-1)
		var r := radius*lerpf(1.0,taper,pow(absf(share*2-1),3.0))
		var ring := []
		for s in sides+1:
			var angle := TAU*s/sides
			var n := side*cos(angle)+up*sin(angle)
			ring.append([line[i]+n*r,n])
		rings.append(ring)
	for i in rings.size()-1:
		for s in sides:
			for corner in [[i,s],[i+1,s],[i+1,s+1],[i,s],[i+1,s+1],[i,s+1]]:
				var v: Array = rings[corner[0]][corner[1]]
				tool.set_normal(v[1])
				tool.add_vertex(v[0])
	return tool.commit()

## A body from oval slices along X: [x, middle, half height, half width].
static func loft(slices: Array, sides := 22) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fine := []
	for i in slices.size()-1:
		for k in 4:
			var row := []
			for v in 4: row.append(cubic_interpolate(slices[i][v],slices[i+1][v],slices[maxi(0,i-1)][v],slices[mini(slices.size()-1,i+2)][v],k/4.0))
			fine.append(row)
	fine.append(slices.back())
	var at := func(row: Array, angle: float) -> Vector3: return Vector3(row[0],row[1]+sin(angle)*row[2],cos(angle)*row[3])
	for i in fine.size()-1:
		for s in sides:
			var u := TAU*s/sides
			var v := TAU*(s+1)/sides
			for corner in [[i,u],[i+1,v],[i+1,u],[i,u],[i,v],[i+1,v]]:
				var row: Array = fine[corner[0]]
				tool.set_normal(Vector3(0,sin(corner[1])*row[3],cos(corner[1])*row[2]).normalized())
				tool.add_vertex(at.call(row,corner[1]))
	return tool.commit()

static func star(size: float, deep: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := []
	for i in 10: rim.append(Vector3(cos(i*TAU/10+PI/2),sin(i*TAU/10+PI/2),0)*size*(1.0 if i%2 == 0 else .42))
	for side in [1.0,-1.0]:
		for i in 10:
			var a: Vector3 = rim[i]
			var b: Vector3 = rim[(i+1)%10]
			var tip := Vector3(0,0,deep*side)
			var n := (b-a).cross(tip-a).normalized()
			if n.z*side < 0: n = -n
			for v in ([a,tip,b] if side > 0 else [a,b,tip]):
				tool.set_normal(n)
				tool.add_vertex(v)
	return tool.commit()

func _mirrored(points: Array, radius: float, material: Material, taper := .35) -> void:
	for side in [-1.0,1.0]:
		_add(tube(points.map(func(p): return Vector3(p.x*side,p.y,p.z*side)),radius,14,6,taper),material)

func _foot(radius: float, tall: float, tint := NIGHT, plaque := GOLD) -> void:
	var r := radius
	_add(lathe([Vector2(0,0),Vector2(r,0),Vector2(r,0),Vector2(r,tall*.86),Vector2(r,tall*.86),Vector2(r*.95,tall),Vector2(r*.95,tall),Vector2(0,tall)]),_dull(tint,.32))
	_add(lathe([Vector2(r*1.004,tall*.30),Vector2(r*1.012,tall*.34),Vector2(r*1.012,tall*.62),Vector2(r*1.004,tall*.66)]),_metal(plaque,.3))

## Two bands of cloth that hang from the handles.
func _ribbons(at: Vector3, long: float) -> void:
	if ribbon.is_empty(): return
	for side in [-1.0,1.0]:
		for k in 2:
			var tool := SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
			for i in 9:
				var f := i/8.0
				var middle := Vector3(at.x*side+side*(.010+.034*f+.012*k)+.010*sin(f*7+k*2),at.y-long*f*(1-.16*k),at.z+.022*(k*2-1)+.014*sin(f*8+side+k))
				tool.set_normal(Vector3(0,0,1))
				tool.add_vertex(middle+Vector3(-.013,0,0))
				tool.set_normal(Vector3(0,0,1))
				tool.add_vertex(middle+Vector3(.013,0,.004))
			var cloth := _dull(ribbon[k%ribbon.size()],.75)
			cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
			_add(tool.commit(),cloth)

# ---- designs ----

## Continental cup: a slender silver body, wings instead of handles, and a belt of stars.
func _star_cup() -> void:
	height = .76
	grip = .36
	var silver := _metal(SILVER,.14)
	_add(lathe(curve([Vector2(0,0),Vector2(.105,0),Vector2(.112,.018),Vector2(.086,.045),Vector2(.040,.085),Vector2(.034,.12),Vector2(.060,.17),Vector2(.105,.27),Vector2(.132,.40),Vector2(.128,.52),Vector2(.105,.60),Vector2(.110,.67),Vector2(.142,.755),Vector2(.146,.76)])),silver)
	_add(lathe([Vector2(.146,.76),Vector2(.138,.752),Vector2(.100,.66),Vector2(.085,.60),Vector2(0,.58)]),_metal(Color("9aa3b3"),.35))
	_add(lathe([Vector2(.1305,.395),Vector2(.139,.405),Vector2(.139,.455),Vector2(.1305,.465)]),_metal(GOLD,.22))
	for i in 12:
		var angle := i*TAU/12
		_add(star(.020,.007),silver,Transform3D(Basis(Vector3.UP,-angle+PI/2),Vector3(cos(angle),0,sin(angle))*.1405+Vector3.UP*.430))
	# Wings that rise from the waist, open outwards and come back to the rim.
	_mirrored([Vector3(.100,.27,0),Vector3(.190,.31,0),Vector3(.262,.45,0),Vector3(.268,.62,0),Vector3(.215,.735,0),Vector3(.137,.725,0)],.0135,silver)
	_mirrored([Vector3(.122,.33,0),Vector3(.180,.40,0),Vector3(.212,.50,0),Vector3(.206,.60,0),Vector3(.166,.668,0),Vector3(.112,.66,0)],.0075,_metal(GOLD,.22))
	_ribbons(Vector3(.255,.46,0),.30)

## Eight flat sides that open upwards from a stone foot, with a twisted waist.
func _facet_cup() -> void:
	height = .66
	grip = .32
	_foot(.115,.085,Color("2b2f3a"),SILVER)
	var silver := _metal(SILVER,.16)
	_add(lathe([Vector2(.082,.085),Vector2(.066,.12),Vector2(.066,.12),Vector2(.052,.20),Vector2(.052,.20),Vector2(.092,.34),Vector2(.092,.34),Vector2(.128,.52),Vector2(.128,.52),Vector2(.150,.66)],8,true),silver)
	_add(lathe([Vector2(.150,.66),Vector2(.138,.655),Vector2(.116,.52),Vector2(0,.44)],8,true),_metal(Color("98a1b2"),.4))
	for k in 2: _add(lathe([Vector2(.098+k*.036,.348+k*.18),Vector2(.105+k*.036,.356+k*.18),Vector2(.107+k*.036,.372+k*.18),Vector2(.101+k*.036,.380+k*.18)],8,true),_metal(Color("ff9a3c"),.25))
	for i in 8:
		var angle := (i+.5)*TAU/8
		_add(tube([Vector3(cos(angle)*.054,.19,sin(angle)*.054),Vector3(cos(angle+.35)*.075,.28,sin(angle+.35)*.075),Vector3(cos(angle+.7)*.100,.365,sin(angle+.7)*.100)],.006),silver)
	if not ribbon.is_empty():
		_add(lathe([Vector2(.056,.196),Vector2(.064,.200),Vector2(.064,.226),Vector2(.058,.230)],24),_dull(ribbon[0],.7))

## A wooden tower with silver plates, a cup on top and a ball to crown it.
func _tower_cup() -> void:
	height = .92
	grip = .40
	var wood := _dull(WOOD,.38)
	for k in 3:
		var y := k*.10
		var r := .130-k*.014
		_add(lathe([Vector2(0,y),Vector2(r,y),Vector2(r,y),Vector2(r,y+.092),Vector2(r,y+.092),Vector2(r-.01,y+.10),Vector2(0,y+.10)]),wood)
		for i in 12:
			var angle := (i+k*.5)*TAU/12
			var plate := BoxMesh.new()
			plate.size = Vector3(.046,.056,.004)
			_add(plate,_metal(SILVER,.25),Transform3D(Basis(Vector3.UP,-angle+PI/2),Vector3(cos(angle),0,sin(angle))*(r+.001)+Vector3.UP*(y+.046)))
	var silver := _metal(SILVER,.16)
	_add(lathe(curve([Vector2(.070,.30),Vector2(.050,.33),Vector2(.034,.38),Vector2(.052,.43),Vector2(.108,.49),Vector2(.128,.58),Vector2(.118,.66),Vector2(.132,.70),Vector2(.134,.705)])),silver)
	_add(lathe(curve([Vector2(.134,.705),Vector2(.105,.73),Vector2(.045,.76),Vector2(.020,.785),Vector2(.014,.81)])),_metal(GOLD,.2))
	var ball := SphereMesh.new()
	ball.radius = .055
	ball.height = .11
	_add(ball,_metal(GOLD,.24),Transform3D(Basis(),Vector3(0,.862,0)))
	_mirrored([Vector3(.100,.49,0),Vector3(.176,.50,0),Vector3(.206,.585,0),Vector3(.178,.665,0),Vector3(.118,.675,0)],.011,silver)
	_ribbons(Vector3(.200,.56,0),.24)

## A bowl carried by three rings.
func _ring_cup(tint: Color) -> void:
	height = .64
	grip = .30
	_foot(.105,.07,NIGHT,tint)
	var metal := _metal(tint,.18)
	var other := _metal(SILVER if tint == GOLD else GOLD,.2)
	for k in 3:
		var ring := TorusMesh.new()
		ring.inner_radius = .083
		ring.outer_radius = .101
		ring.rings = 48
		_add(ring,[metal,other,metal][k],Transform3D(Basis(Vector3.UP,k*PI/3)*Basis(Vector3.RIGHT,PI/2*.92),Vector3(0,.165,0)))
	_add(lathe(curve([Vector2(.030,.24),Vector2(.036,.28),Vector2(.080,.33),Vector2(.130,.41),Vector2(.148,.52),Vector2(.152,.62),Vector2(.162,.64)])),metal)
	_add(lathe([Vector2(.162,.64),Vector2(.146,.62),Vector2(.138,.52),Vector2(0,.38)]),_metal(tint.darkened(.3),.4))
	_add(lathe([Vector2(.1475,.50),Vector2(.1555,.505),Vector2(.1570,.545),Vector2(.1500,.55)]),other)
	for i in 8:
		var angle := i*TAU/8
		_add(star(.017,.006),metal,Transform3D(Basis(Vector3.UP,-angle+PI/2),Vector3(cos(angle),0,sin(angle))*.158+Vector3.UP*.525))
	if not ribbon.is_empty(): _add(lathe([Vector2(.034,.255),Vector2(.045,.258),Vector2(.046,.285),Vector2(.038,.288)],24),_dull(ribbon[0],.7))

## Two bands of gold wind up to a globe with its lines of latitude.
func _globe() -> void:
	height = .42
	grip = .16
	var gold := _metal(GOLD,.2)
	_add(lathe(curve([Vector2(0,0),Vector2(.066,0),Vector2(.068,.012),Vector2(.060,.05),Vector2(.046,.09),Vector2(.034,.15),Vector2(.036,.22),Vector2(.050,.27),Vector2(.058,.30)])),gold)
	for k in 2: _add(lathe([Vector2(.0675-k*.004,.016+k*.022),Vector2(.0705-k*.004,.019+k*.022),Vector2(.0695-k*.004,.031+k*.022),Vector2(.0655-k*.004,.034+k*.022)]),_metal(Color("1f7a4d"),.35))
	for k in 3:
		var path := []
		for i in 7:
			var angle := k*TAU/3+i*.62
			var f := i/6.0
			path.append(Vector3(cos(angle),0,sin(angle))*(.058-.016*sin(f*PI))+Vector3.UP*(.045+.26*f))
		_add(tube(path,.010),gold)
	var ball := SphereMesh.new()
	ball.radius = .078
	ball.height = .156
	_add(ball,_metal(GOLD,.32),Transform3D(Basis(),Vector3(0,.342,0)))
	for k in 3:
		var ring := TorusMesh.new()
		var y := (k-1)*.042
		var r := sqrt(.078*.078-y*y)
		ring.inner_radius = r-.003
		ring.outer_radius = r+.003
		_add(ring,gold,Transform3D(Basis(Vector3.BACK,.32),Vector3(0,.342,0)+Basis(Vector3.BACK,.32)*Vector3.UP*y))

## Cup of nations: a plain, heavy urn.
func _urn() -> void:
	height = .60
	grip = .28
	_foot(.10,.06,NIGHT,SILVER)
	var silver := _metal(SILVER,.15)
	_add(lathe(curve([Vector2(.070,.06),Vector2(.046,.085),Vector2(.036,.12),Vector2(.070,.17),Vector2(.128,.26),Vector2(.148,.37),Vector2(.128,.47),Vector2(.094,.53),Vector2(.100,.575),Vector2(.124,.60)])),silver)
	_add(lathe([Vector2(.124,.60),Vector2(.114,.595),Vector2(.086,.53),Vector2(0,.50)]),_metal(Color("98a1b2"),.4))
	_mirrored([Vector3(.140,.33,0),Vector3(.196,.37,0),Vector3(.206,.46,0),Vector3(.170,.545,0),Vector3(.103,.55,0)],.012,silver)
	_add(lathe([Vector2(.146,.355),Vector2(.153,.362),Vector2(.152,.395),Vector2(.144,.402)]),_metal(GOLD,.22))
	_ribbons(Vector3(.200,.42,0),.24)

## League champions: silver with a golden crown.
func _crown_cup() -> void:
	height = .80
	grip = .34
	_foot(.125,.10,Color("1c4a35"),SILVER)
	var silver := _metal(SILVER,.15)
	var gold := _metal(GOLD,.18)
	_add(lathe(curve([Vector2(.090,.10),Vector2(.060,.125),Vector2(.036,.17),Vector2(.042,.22),Vector2(.092,.28),Vector2(.126,.38),Vector2(.132,.50),Vector2(.120,.58),Vector2(.128,.615)])),silver)
	_add(lathe(curve([Vector2(.128,.615),Vector2(.120,.64),Vector2(.088,.665),Vector2(.080,.67)])),silver)
	_add(lathe([Vector2(.1315,.44),Vector2(.139,.446),Vector2(.139,.478),Vector2(.1315,.484)]),gold)
	# The crown.
	_add(lathe([Vector2(.082,.665),Vector2(.092,.668),Vector2(.094,.70),Vector2(.084,.70)]),gold)
	for i in 8:
		var angle := i*TAU/8
		var out := Vector3(cos(angle),0,sin(angle))
		_add(tube([out*.090+Vector3.UP*.695,out*.102+Vector3.UP*.735,out*.086+Vector3.UP*.775],.008,10,5,.5),gold)
		var pearl := SphereMesh.new()
		pearl.radius = .013
		pearl.height = .026
		_add(pearl,silver,Transform3D(Basis(),out*.084+Vector3.UP*.786))
	_mirrored([Vector3(.112,.31,0),Vector3(.196,.33,0),Vector3(.224,.44,0),Vector3(.198,.555,0),Vector3(.124,.575,0)],.0125,gold)
	_ribbons(Vector3(.218,.40,0),.32)

## The old national cup with a lid.
func _loving_cup() -> void:
	height = .72
	grip = .32
	_foot(.118,.09,NIGHT,SILVER)
	var silver := _metal(SILVER,.17)
	_add(lathe(curve([Vector2(.084,.09),Vector2(.052,.115),Vector2(.030,.165),Vector2(.034,.20),Vector2(.080,.25),Vector2(.112,.34),Vector2(.118,.46),Vector2(.126,.51),Vector2(.128,.515)])),silver)
	_add(lathe(curve([Vector2(.130,.515),Vector2(.128,.53),Vector2(.098,.565),Vector2(.050,.595),Vector2(.022,.615),Vector2(.016,.64)])),silver)
	_add(lathe(curve([Vector2(.004,.635),Vector2(.020,.65),Vector2(.024,.675),Vector2(.012,.70),Vector2(.001,.72)])),_metal(GOLD,.2))
	for k in 2: _add(lathe([Vector2(.1135+k*.0045,.35+k*.10),Vector2(.120+k*.0045,.354+k*.10),Vector2(.120+k*.0045,.368+k*.10),Vector2(.1135+k*.0045,.372+k*.10)]),_metal(GOLD,.25))
	_mirrored([Vector3(.098,.29,0),Vector3(.168,.27,0),Vector3(.212,.36,0),Vector3(.196,.475,0),Vector3(.150,.515,0),Vector3(.120,.48,0)],.011,silver)
	_ribbons(Vector3(.205,.38,0),.28)

## Prizes for one player: a star on a slim column.
## The great prize: a golden football of panels, held by five leaves on a
## faceted rock. An original design.
func _ball() -> void:
	height = .36
	grip = .10
	var gold := _metal(Color("f4b93a"),.13)
	var deep := _metal(Color("b97c1e"),.34)
	# Rock in three broken rings.
	var rock := lathe([Vector2(0,0),Vector2(.098,0),Vector2(.104,.012),Vector2(.092,.036),Vector2(.076,.052),Vector2(.054,.066),Vector2(.050,.094),Vector2(.030,.108),Vector2(0,.108)],9,true)
	_add(rock,_metal(Color("c98f2c"),.42))
	for k in 5:
		var turn := Basis(Vector3.UP,k*TAU/5+.3)
		var leaf := []
		for i in 6:
			var t := i/5.0
			leaf.append(turn*Vector3(.026+.060*sin(t*PI*.62),.098+.092*t,0))
		_add(tube(leaf,.0085,8,4,.2),gold)
	var middle := Vector3(0,.232,0)
	var ball := SphereMesh.new()
	ball.radius = .092
	ball.height = .184
	ball.radial_segments = 48
	ball.rings = 24
	_add(ball,gold,Transform3D(Basis(),middle))
	# Twelve pentagons and the seams that run between them.
	var phi := (1.0+sqrt(5.0))*.5
	var tops := []
	for a in [-1.0,1.0]:
		for b in [-phi,phi]:
			tops.append_array([Vector3(0,a,b).normalized(),Vector3(a,b,0).normalized(),Vector3(b,0,a).normalized()])
	for top: Vector3 in tops:
		var side := top.cross(Vector3.UP if absf(top.y) < .9 else Vector3.RIGHT).normalized()
		var patch := CylinderMesh.new()
		patch.top_radius = .0285
		patch.bottom_radius = .0300
		patch.height = .006
		patch.radial_segments = 5
		patch.rings = 0
		_add(patch,deep,Transform3D(Basis(side,top,side.cross(top)),middle+top*.0895))
		for other: Vector3 in tops:
			if top.dot(other) < .4 or top.dot(other) > .99 or str(top) > str(other): continue
			var seam := []
			for i in 7: seam.append(middle+top.slerp(other,lerpf(.27,.73,i/6.0))*.0925)
			_add(tube(seam,.0016,6,2,0.0),deep)

func _award() -> void:
	height = .42
	grip = .18
	_foot(.066,.05,NIGHT,GOLD)
	_add(lathe([Vector2(.036,.05),Vector2(.018,.07),Vector2(.018,.07),Vector2(.026,.26),Vector2(.026,.26),Vector2(0,.265)],6,true),_metal(SILVER,.2))
	_add(star(.085,.028),_metal(GOLD,.2),Transform3D(Basis(),Vector3(0,.335,0)))

## Top scorer: a golden boot on a plinth, drawn with a few rounded shapes.
func _boot() -> void:
	height = .32
	grip = .14
	_foot(.10,.06,NIGHT,GOLD)
	var gold := _metal(GOLD,.22)
	# Slices from heel to toe: place, middle, half height and half width.
	_add(loft([[-.098,.106,.016,.012],[-.092,.116,.032,.024],[-.076,.130,.052,.031],[-.052,.136,.058,.034],[-.030,.128,.049,.034],[-.004,.116,.036,.036],
		[.030,.106,.026,.039],[.066,.100,.020,.038],[.098,.096,.014,.030],[.118,.093,.007,.015]]),gold)
	_add(loft([[-.100,.088,.004,.012],[-.080,.087,.005,.030],[-.030,.086,.005,.030],[.030,.084,.005,.040],[.086,.083,.005,.036],[.121,.084,.004,.014]]),_metal(SILVER,.3))
	_add(lathe([Vector2(0,.176),Vector2(.020,.180),Vector2(.026,.196),Vector2(.031,.194),Vector2(.032,.180)]),_metal(GOLD.darkened(.35),.4),Transform3D(Basis().scaled(Vector3(1.15,1,1)),Vector3(-.060,0,0)))
	for i in 6:
		var stud := CylinderMesh.new()
		stud.top_radius = .009
		stud.bottom_radius = .006
		stud.height = .018
		_add(stud,_metal(SILVER,.25),Transform3D(Basis(),Vector3(-.075+i*.034,.068,.014*(1 if i%2 else -1))))
	for i in 4: _add(tube([Vector3(-.016+i*.014,.146-i*.0052,-.018),Vector3(-.013+i*.014,.156-i*.0062,0),Vector3(-.016+i*.014,.146-i*.0052,.018)],.0035,8,4,.8),_metal(SILVER,.3))

## Best goalkeeper: an open glove.
func _glove() -> void:
	height = .36
	grip = .14
	_foot(.075,.055,NIGHT,GOLD)
	var gold := _metal(GOLD,.24)
	_add(tube([Vector3(0,.055,0),Vector3(0,.10,0),Vector3(0,.15,0),Vector3(0,.205,0)],.040,18,6,.80),gold)
	for i in 4: _add(tube([Vector3((i-1.5)*.020,.185,0),Vector3((i-1.5)*.027,.235,0),Vector3((i-1.5)*.031,.300-.012*absf(i-1.5),0)],.0135,12,5,.8),gold)
	_add(tube([Vector3(-.034,.13,0),Vector3(-.066,.17,.004),Vector3(-.078,.215,.006)],.0135,12,5,.8),gold)

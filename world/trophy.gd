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
var number := ""	# on the glass shirt

static func make(what: String, colours := [], digits := "") -> Node3D:
	var t = load("res://world/trophy.gd").new()
	t.kind = what
	t.number = digits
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
		"silver_ball": _ball(SILVER)
		"young": _young()
		"striker": _striker()
		"coach": _bench()
		"shield": _shield()
		"orb": _orb()
		"goal": _goal()
		"plate": _plate()
		"boy": _ball(GOLD,true)
		"foot": _print()
		"figure": _figure()
		"star": _star_prize()
		"africa": _drum()
		"tower": _pagoda()
		"crown": _crown()
		"maker": _maker()
		"amphora": _amphora()
		"shirt": _shirt()
		"statue": _statue()
		"loving": _long_cup()
		"cannon": _cannon()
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
func _ball(tint := Color("f4b93a"), slim := false) -> void:
	height = .36
	grip = .10
	var gold := _metal(tint,.13)
	var deep := _metal(tint.darkened(.42) if tint != Color("f4b93a") else Color("b97c1e"),.34)
	if slim:
		# The one for the young: the same ball on a plain ring.
		_foot(.072,.045,NIGHT,GOLD)
		_add(lathe(curve([Vector2(.040,.045),Vector2(.020,.066),Vector2(.018,.10),Vector2(.036,.135),Vector2(.052,.150)])),gold)
	else:
		# Rock in three broken rings.
		var rock := lathe([Vector2(0,0),Vector2(.098,0),Vector2(.104,.012),Vector2(.092,.036),Vector2(.076,.052),Vector2(.054,.066),Vector2(.050,.094),Vector2(.030,.108),Vector2(0,.108)],9,true)
		_add(rock,_metal(tint.darkened(.18),.42))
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

func _glass(tint := Color(.80,.90,1.0,.42)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = .05
	m.metallic_specular = 1.0
	m.rim_enabled = true
	m.rim = 1.0
	m.rim_tint = .1
	m.emission_enabled = true
	m.emission = Color(tint.r,tint.g,tint.b)*.20
	return m

## A flat outline with thickness and a bevel, facing the viewer.
static func slab(outline: PackedVector2Array, deep: float, bevel := .006) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	if Geometry2D.is_polygon_clockwise(outline): outline.reverse()
	var inner := Geometry2D.offset_polygon(outline,-bevel,Geometry2D.JOIN_MITER)
	var face: PackedVector2Array = inner[0] if inner.size() else outline
	var tri := Geometry2D.triangulate_polygon(face)
	for side in [1.0,-1.0]:
		for i in range(0,tri.size(),3):
			for k in ([0,2,1] if side > 0 else [0,1,2]):
				tool.set_normal(Vector3(0,0,side))
				tool.add_vertex(Vector3(face[tri[i+k]].x,face[tri[i+k]].y,side*deep*.5))
	var n := outline.size()
	# The bevel is laid from every edge of the outline to the nearest one of the face.
	var near := func(p: Vector2) -> Vector2:
		var best := face[0]
		for i in face.size():
			var q := Geometry2D.get_closest_point_to_segment(p,face[i],face[(i+1)%face.size()])
			if q.distance_squared_to(p) < best.distance_squared_to(p): best = q
		return best
	for i in n:
		var a := outline[i]
		var b := outline[(i+1)%n]
		var out := Vector2(b.y-a.y,a.x-b.x).normalized()
		for side in [1.0,-1.0]:
			var fa: Vector2 = near.call(a)
			var fb: Vector2 = near.call(b)
			var quad := [Vector3(a.x,a.y,side*(deep*.5-bevel)),Vector3(b.x,b.y,side*(deep*.5-bevel)),Vector3(fb.x,fb.y,side*deep*.5),Vector3(fa.x,fa.y,side*deep*.5)]
			for k in ([0,2,1,0,3,2] if side > 0 else [0,1,2,0,2,3]):
				tool.set_normal(Vector3(out.x,out.y,side*.9).normalized())
				tool.add_vertex(quad[k])
		var wall := [Vector3(a.x,a.y,deep*.5-bevel),Vector3(b.x,b.y,deep*.5-bevel),Vector3(b.x,b.y,-deep*.5+bevel),Vector3(a.x,a.y,-deep*.5+bevel)]
		for k in [0,1,2,0,2,3]:
			tool.set_normal(Vector3(out.x,out.y,0))
			tool.add_vertex(wall[k])
	return tool.commit()

## Young players: a flame of three blades that grows out of a stone.
func _young() -> void:
	height = .40
	grip = .16
	_foot(.070,.05,NIGHT,SILVER)
	var silver := _metal(SILVER,.14)
	for k in 3:
		var turn := Basis(Vector3.UP,k*TAU/3)
		var path := []
		for i in 7:
			var t := i/6.0
			path.append(turn*Vector3(.012+.050*sin(t*PI),.05+(.31-.05*k)*t,.018*sin(t*PI*2)))
		_add(tube(path,.015,14,6,.12),[silver,_metal(GOLD,.2),silver][k])
	var ball := SphereMesh.new()
	ball.radius = .026
	ball.height = .052
	_add(ball,_metal(GOLD,.16),Transform3D(Basis(),Vector3(0,.215,0)))

## Top scorers: a net that bulges, with the ball in it.
func _striker() -> void:
	height = .36
	grip = .12
	_foot(.085,.05,NIGHT,GOLD)
	var silver := _metal(SILVER,.2)
	for x in [-1.0,1.0]: _add(tube([Vector3(.092*x,.05,0),Vector3(.092*x,.20,0),Vector3(.092*x,.325,0)],.0075,12,3,0.0),silver)
	_add(tube([Vector3(-.097,.325,0),Vector3(0,.325,0),Vector3(.097,.325,0)],.0075,12,3,0.0),silver)
	var bulge := func(u: float, v: float) -> Vector3:
		return Vector3(u*.092,.055+v*.268,-.012-.075*exp(-((u-.25)*(u-.25)+(v-.62)*(v-.62))*3.4))
	for i in 9:
		var line := []
		var cross := []
		for k in 9:
			line.append(bulge.call(i/4.0-1.0,k/8.0))
			cross.append(bulge.call(k/4.0-1.0,i/8.0))
		_add(tube(line,.0016,6,2,0.0),silver)
		_add(tube(cross,.0016,6,2,0.0),silver)
	var ball := SphereMesh.new()
	ball.radius = .034
	ball.height = .068
	_add(ball,_metal(GOLD,.18),Transform3D(Basis(),bulge.call(.25,.62)+Vector3(0,0,.034)))

## Managers: a tactics board in silver on a bench of wood.
func _bench() -> void:
	height = .34
	grip = .12
	_add(slab(PackedVector2Array([Vector2(-.11,0),Vector2(.11,0),Vector2(.11,.035),Vector2(-.11,.035)]),.095),_dull(WOOD,.35))
	var plate := slab(PackedVector2Array([Vector2(-.105,.045),Vector2(.105,.045),Vector2(.118,.30),Vector2(.0,.335),Vector2(-.118,.30)]),.018,.004)
	_add(plate,_metal(SILVER,.18),Transform3D(Basis(Vector3.RIGHT,-.16),Vector3(0,0,.022)))
	var tilt := Basis(Vector3.RIGHT,-.16)
	for spot in [[-.055,.10],[.055,.10],[0,.145],[-.066,.195],[.066,.195],[0,.255]]:
		var dot := CylinderMesh.new()
		dot.top_radius = .0095
		dot.bottom_radius = .0095
		dot.height = .008
		_add(dot,_metal(GOLD,.2),Transform3D(tilt*Basis(Vector3.RIGHT,PI/2),tilt*Vector3(spot[0],spot[1],.010)+Vector3(0,0,.022)))
	_add(tube([tilt*Vector3(-.045,.106,.012)+Vector3(0,0,.022),tilt*Vector3(-.005,.18,.022)+Vector3(0,0,.022),tilt*Vector3(.052,.192,.012)+Vector3(0,0,.022)],.0028,8,5,0.0),_metal(GOLD,.2))

func _shield() -> void:
	height = .38
	grip = .14
	_foot(.080,.045,NIGHT,GOLD)
	var rim := PackedVector2Array()
	for p in curve([Vector2(0,.052),Vector2(.060,.095),Vector2(.092,.17),Vector2(.094,.255),Vector2(.100,.335),Vector2(.052,.345),Vector2(0,.372)],4): rim.append(p)
	for i in range(rim.size()-2,0,-1): rim.append(Vector2(-rim[i].x,rim[i].y))
	_add(slab(rim,.026,.006),_metal(SILVER,.16))
	var small := PackedVector2Array()
	for p in rim: small.append(Vector2(0,.215)+(p-Vector2(0,.215))*.76)
	_add(slab(small,.036,.005),_metal(GOLD,.2))
	_add(star(.040,.014),_metal(SILVER,.12),Transform3D(Basis(),Vector3(0,.225,.020)))

## The world has voted: a mirror ball in a silver cup that is cut at a slant.
func _orb() -> void:
	height = .38
	grip = .12
	_add(lathe([Vector2(0,0),Vector2(.062,0),Vector2(.062,0),Vector2(.064,.012),Vector2(.060,.055),Vector2(.060,.055),Vector2(0,.055)]),_dull(Color("0b0d14"),.12))
	var silver := _metal(Color("c9d2de"),.30)
	_add(lathe(curve([Vector2(.050,.055),Vector2(.038,.085),Vector2(.040,.14),Vector2(.056,.20),Vector2(.078,.255),Vector2(.083,.268)])),silver)
	_add(lathe([Vector2(.0835,.262),Vector2(.0875,.265),Vector2(.0875,.275),Vector2(.080,.277)]),_metal(Color("8ec5ff"),.15))
	var ball := SphereMesh.new()
	ball.radius = .079
	ball.height = .158
	ball.radial_segments = 48
	ball.rings = 24
	_add(ball,_metal(Color("e6edf7"),.05),Transform3D(Basis(),Vector3(0,.302,0)))
	for k in 3:
		var ring := TorusMesh.new()
		ring.inner_radius = .0785
		ring.outer_radius = .0810
		ring.rings = 48
		_add(ring,_metal(Color("6b7686"),.3),Transform3D(Basis(Vector3.UP,k*1.05)*Basis(Vector3.RIGHT,.5+k*.5),Vector3(0,.302,0)))

## The most beautiful goal: a ball that leaves its curve in the air.
func _goal() -> void:
	height = .38
	grip = .12
	_foot(.080,.05,NIGHT,GOLD)
	var gold := _metal(GOLD,.16)
	for k in 3:
		var path := []
		for i in 9:
			var t := i/8.0
			path.append(Vector3(cos(t*4.4+k*.16)*(.076-.010*k),.055+t*(.250-.012*k),sin(t*4.4+k*.16)*(.060-.008*k)))
		_add(tube(path,.0085-.002*k,10,5,.25),[gold,_metal(SILVER,.18),gold][k])
	var ball := SphereMesh.new()
	ball.radius = .044
	ball.height = .088
	_add(ball,_metal(SILVER,.10),Transform3D(Basis(),Vector3(cos(4.4)*.070,.325,sin(4.4)*.055)))

func _plate() -> void:
	height = .34
	grip = .12
	_foot(.085,.045,NIGHT,SILVER)
	var ring := lathe([Vector2(0,-.006),Vector2(.128,-.010),Vector2(.142,.004),Vector2(.142,.008),Vector2(.126,.002),Vector2(0,.004)],56)
	_add(ring,_metal(SILVER,.15),Transform3D(Basis(Vector3.RIGHT,PI/2-.14),Vector3(0,.188,0)))
	for i in 11:
		var spot: Vector2 = [Vector2(0,-.092),Vector2(-.076,-.046),Vector2(-.026,-.056),Vector2(.026,-.056),Vector2(.076,-.046),Vector2(-.052,.006),Vector2(0,-.006),Vector2(.052,.006),Vector2(-.062,.062),Vector2(0,.078),Vector2(.062,.062)][i]
		_add(star(.0135,.004),_metal(GOLD,.2),Transform3D(Basis(Vector3.RIGHT,-.14),Vector3(0,.188,0)+Basis(Vector3.RIGHT,-.14)*Vector3(spot.x,spot.y,.007)))

## For great careers: a footprint in a slab of stone.
func _print() -> void:
	height = .36
	grip = .12
	_foot(.090,.04,Color("4b4f58"),GOLD)
	var lean := Transform3D(Basis(Vector3.RIGHT,-.18),Vector3(0,0,.015))
	_add(slab(PackedVector2Array([Vector2(-.092,.04),Vector2(.092,.04),Vector2(.100,.30),Vector2(.060,.345),Vector2(-.070,.350),Vector2(-.100,.31)]),.036,.008),_dull(Color("8d8a84"),.7),lean)
	var sole := PackedVector2Array()
	for p in curve([Vector2(-.022,.080),Vector2(.004,.066),Vector2(.028,.086),Vector2(.026,.135),Vector2(.036,.185),Vector2(.046,.225),Vector2(.026,.256),Vector2(-.016,.262),Vector2(-.036,.235),Vector2(-.026,.185),Vector2(-.022,.135),Vector2(-.022,.080)],4): sole.append(p)
	sole.remove_at(sole.size()-1)
	_add(slab(sole,.012,.003),_metal(GOLD,.22),lean*Transform3D(Basis(),Vector3(0,0,.017)))
	for i in 5:
		var toe := SphereMesh.new()
		toe.radius = .0115-.0012*i
		toe.height = toe.radius*2
		_add(toe,_metal(GOLD,.22),lean*Transform3D(Basis().scaled(Vector3(1,1.25,.6)),Vector3(-.027+i*.0175,.288-.0022*i*i,.019)))

## Europe's best: a body in motion, nothing but a turn of silver.
func _figure() -> void:
	height = .52
	grip = .20
	_add(slab(PackedVector2Array([Vector2(-.085,0),Vector2(.085,0),Vector2(.085,.075),Vector2(-.085,.075)]),.13,.006),_dull(Color("0c0e14"),.12))
	var silver := _metal(Color("dbe3ee"),.10)
	# Standing leg, body, raised arm: one line. Then the free leg and the other arm.
	_add(tube([Vector3(.012,.07,.0),Vector3(.022,.15,.012),Vector3(.004,.235,.004),Vector3(-.016,.315,-.010),Vector3(-.006,.395,-.006),Vector3(.040,.470,.0),Vector3(.066,.520,.004)],.033,18,7,.18),silver)
	_add(tube([Vector3(.004,.235,.0),Vector3(-.050,.200,.040),Vector3(-.098,.165,.050),Vector3(-.132,.190,.030)],.024,16,7,.20),silver)
	_add(tube([Vector3(-.008,.390,.0),Vector3(-.060,.400,-.030),Vector3(-.102,.365,-.044)],.017,14,6,.22),silver)
	var skull := SphereMesh.new()
	skull.radius = .026
	skull.height = .060
	_add(skull,silver,Transform3D(Basis(Vector3.BACK,.3),Vector3(-.022,.448,-.010)))
	var ball := SphereMesh.new()
	ball.radius = .026
	ball.height = .052
	_add(ball,_metal(GOLD,.14),Transform3D(Basis(),Vector3(-.150,.222,.030)))

func _star_prize() -> void:
	height = .42
	grip = .16
	_foot(.066,.05,NIGHT,SILVER)
	_add(lathe([Vector2(.038,.05),Vector2(.014,.09),Vector2(.014,.09),Vector2(.020,.20),Vector2(.020,.20),Vector2(0,.205)],6,true),_metal(SILVER,.16))
	for k in 5:
		var angle := k*TAU/5+PI/2
		_add(star(.040,.016),_metal([SILVER,Color("a9c7ff")][k%2],.12),Transform3D(Basis(),Vector3(cos(angle)*.066,.305+sin(angle)*.066,0)))
	_add(star(.052,.026),_metal(GOLD,.14),Transform3D(Basis(),Vector3(0,.305,.006)))

## A drum with a zigzag belt, carried on three legs.
func _drum() -> void:
	height = .40
	grip = .18
	for k in 3:
		var turn := Basis(Vector3.UP,k*TAU/3)
		_add(tube([turn*Vector3(.090,.0,0),turn*Vector3(.050,.075,0),turn*Vector3(.052,.15,0)],.012,12,5,.3),_dull(WOOD,.35))
	_add(lathe(curve([Vector2(.042,.12),Vector2(.060,.15),Vector2(.092,.22),Vector2(.098,.30),Vector2(.088,.375)])),_metal(GOLD,.2))
	_add(lathe([Vector2(.088,.375),Vector2(.096,.378),Vector2(.096,.392),Vector2(.088,.396),Vector2(0,.40)]),_dull(Color("efe3cc"),.6))
	for i in 14:
		var a := i*TAU/14
		var b := (i+.5)*TAU/14
		var r := .0985
		for flip in [a,a+TAU/14]: _add(tube([Vector3(cos(flip)*r,.245,sin(flip)*r),Vector3(cos(b)*(r+.002),.315,sin(b)*(r+.002))],.0040,8,2,0.0),_metal([Color("1c8a4d"),Color("c7322b")][i%2],.35))

func _pagoda() -> void:
	height = .46
	grip = .18
	_foot(.080,.045,NIGHT,GOLD)
	for k in 4:
		var y := .045+k*.085
		var r := .062-k*.010
		_add(lathe([Vector2(r,y),Vector2(r*.92,y+.060),Vector2(r*.92,y+.060),Vector2(r*1.55,y+.056),Vector2(r*1.62,y+.066),Vector2(r*.90,y+.085)],8,true),_metal([GOLD,SILVER][k%2],.18))
	_add(tube([Vector3(0,.385,0),Vector3(0,.42,0),Vector3(0,.455,0)],.009,12,4,.1),_metal(GOLD,.16))

## Player of the season: a crown on a cushion of dark glass.
func _crown() -> void:
	height = .36
	grip = .11
	_add(lathe(curve([Vector2(0,0),Vector2(.080,0),Vector2(.086,.014),Vector2(.062,.050),Vector2(.034,.085),Vector2(.034,.13),Vector2(.066,.170),Vector2(.092,.188)])),_metal(SILVER,.14))
	_add(lathe([Vector2(.092,.188),Vector2(.070,.196),Vector2(0,.198)]),_dull(Color("3a1030"),.7))
	var gold := _metal(GOLD,.15)
	_add(lathe([Vector2(.080,.196),Vector2(.090,.198),Vector2(.092,.232),Vector2(.082,.234)]),gold)
	for i in 7:
		var angle := i*TAU/7
		var out := Vector3(cos(angle),0,sin(angle))
		_add(tube([out*.086+Vector3.UP*.228,out*.100+Vector3.UP*.285,out*.098+Vector3.UP*.335],.012,10,5,.55),gold)
		var pearl := SphereMesh.new()
		pearl.radius = .0125
		pearl.height = .025
		_add(pearl,_metal(SILVER,.08),Transform3D(Basis(),out*.098+Vector3.UP*.345))
		_add(star(.012,.005),_metal(Color("79b8ff"),.1),Transform3D(Basis(Vector3.UP,-angle+PI/2),out*.0935+Vector3.UP*.215))

## Playmakers: three paths that find each other.
func _maker() -> void:
	height = .38
	grip = .14
	_foot(.078,.05,NIGHT,GOLD)
	for k in 3:
		var turn := Basis(Vector3.UP,k*TAU/3)
		_add(tube([turn*Vector3(.030,.05,0),turn*Vector3(.086,.13,.02),turn*Vector3(.050,.22,-.02),turn*Vector3(.004,.285,0)],.011,12,7,.3),_metal([GOLD,SILVER,Color("7fd6c2")][k],.16))
	var ball := SphereMesh.new()
	ball.radius = .047
	ball.height = .094
	_add(ball,_metal(GOLD,.12),Transform3D(Basis(),Vector3(0,.328,0)))

## The players' own prize: a tall fluted vessel with a wreath instead of a lid.
func _amphora() -> void:
	height = .66
	grip = .24
	_foot(.086,.10,NIGHT,SILVER)
	var silver := _metal(SILVER,.13)
	_add(lathe(curve([Vector2(.060,.10),Vector2(.030,.128),Vector2(.026,.155),Vector2(.052,.20),Vector2(.088,.30),Vector2(.102,.42),Vector2(.092,.50),Vector2(.058,.555),Vector2(.052,.585),Vector2(.070,.612)])),silver)
	for i in 16:
		var angle := i*TAU/16
		var out := Vector3(cos(angle),0,sin(angle))
		_add(tube([out*.054+Vector3.UP*.205,out*.090+Vector3.UP*.30,out*.1035+Vector3.UP*.42,out*.093+Vector3.UP*.50],.0034,6,6,.3),silver)
	_add(lathe([Vector2(.1005,.375),Vector2(.1075,.38),Vector2(.1080,.43),Vector2(.1020,.435)]),_metal(GOLD,.2))
	for i in 11:
		var angle := i*TAU/11
		var out := Vector3(cos(angle),0,sin(angle))
		_add(tube([out*.060+Vector3.UP*.606,out*.083+Vector3.UP*.636,out*.066+Vector3.UP*.668],.0095,8,5,.1),_metal(GOLD,.16),Transform3D(Basis(Vector3.UP,.18*(i%2)),Vector3.ZERO))

## Team of the season: a shirt of glass with the number.
func _shirt() -> void:
	height = .34
	grip = .05
	_add(slab(PackedVector2Array([Vector2(-.12,0),Vector2(.12,0),Vector2(.12,.040),Vector2(-.12,.040)]),.10,.006),_dull(Color("0b0d13"),.12))
	var plate := MeshInstance3D.new()
	var half := [Vector2(.030,.316),Vector2(.066,.306),Vector2(.128,.262),Vector2(.104,.206),Vector2(.080,.222),Vector2(.076,.150),Vector2(.080,.042)]
	var outline := PackedVector2Array([Vector2(0,.296)])
	for p in half: outline.append(p)
	for i in range(half.size()-1,-1,-1): outline.append(Vector2(-half[i].x,half[i].y))
	plate.mesh = slab(outline,.030,.006)
	plate.material_override = _glass(Color(.78,.88,1.0,.50))
	add_child(plate)
	_add(tube([Vector3(-.030,.316,.013),Vector3(0,.297,.015),Vector3(.030,.316,.013)],.0035,8,4,0.0),_metal(SILVER,.1))
	for side in [1.0,-1.0]:
		var text := Label3D.new()
		text.text = number if number != "" else "11"
		text.font = load("res://art/Display.ttf")
		text.font_size = 160
		text.pixel_size = .00074
		text.outline_size = 0
		text.modulate = Color("f4f8ff")
		text.shaded = false
		text.double_sided = false
		text.position = Vector3(0,.172,side*.0165)
		text.rotation.y = 0.0 if side > 0 else PI
		add_child(text)

## The writers' prize: a slim figure that lifts a ball.
func _statue() -> void:
	height = .46
	grip = .16
	_foot(.066,.075,WOOD,GOLD)
	var bronze := _metal(Color("c08a4a"),.24)
	for x in [-1.0,1.0]:
		_add(tube([Vector3(.024*x,.075,.0),Vector3(.022*x,.135,.008),Vector3(.013*x,.205,0)],.0135,12,5,.30),bronze)
		_add(tube([Vector3(.030*x,.305,0),Vector3(.050*x,.345,.004),Vector3(.030*x,.395,.004)],.0085,10,5,.35),bronze)
	_add(tube([Vector3(0,.195,0),Vector3(0,.245,.003),Vector3(0,.300,0),Vector3(0,.318,0)],.031,16,5,.55),bronze)
	var skull := SphereMesh.new()
	skull.radius = .019
	skull.height = .044
	_add(skull,bronze,Transform3D(Basis(),Vector3(0,.345,-.004)))
	var ball := SphereMesh.new()
	ball.radius = .034
	ball.height = .068
	_add(ball,_metal(GOLD,.14),Transform3D(Basis(),Vector3(0,.425,.004)))

## Named after great scorers and goalkeepers: a cup with long, straight handles.
func _long_cup() -> void:
	height = .50
	grip = .18
	_foot(.082,.055,NIGHT,SILVER)
	var silver := _metal(SILVER,.13)
	_add(lathe(curve([Vector2(.058,.055),Vector2(.026,.082),Vector2(.022,.115),Vector2(.052,.150),Vector2(.082,.195),Vector2(.088,.26),Vector2(.090,.34),Vector2(.100,.372)])),silver)
	_add(lathe([Vector2(.100,.372),Vector2(.090,.366),Vector2(.080,.26),Vector2(0,.20)]),_metal(Color("98a1b2"),.4))
	for i in 20:
		var angle := i*TAU/20
		var out := Vector3(cos(angle),0,sin(angle))
		_add(tube([out*.050+Vector3.UP*.152,out*.083+Vector3.UP*.197,out*.089+Vector3.UP*.238],.0042,6,4,.3),silver)
	# The handles rise far above the rim before they come back.
	_mirrored([Vector3(.078,.185,0),Vector3(.128,.215,0),Vector3(.140,.33,0),Vector3(.146,.470,0),Vector3(.118,.492,0),Vector3(.106,.455,0),Vector3(.101,.375,0)],.0062,silver,.0)
	_add(lathe([Vector2(.0895,.272),Vector2(.0950,.276),Vector2(.0955,.318),Vector2(.0905,.322)]),_metal(GOLD,.2))

## A small cannon on two wheels.
func _cannon() -> void:
	height = .28
	grip = .10
	_add(slab(PackedVector2Array([Vector2(-.13,0),Vector2(.13,0),Vector2(.13,.040),Vector2(-.13,.040)]),.12,.006),_dull(WOOD,.3))
	var iron := _metal(Color("8f98a6"),.26)
	var gold := _metal(GOLD,.2)
	var aim := Transform3D(Basis(Vector3.BACK,-PI/2+.42),Vector3(-.055,.125,0))
	_add(lathe(curve([Vector2(0,-.016),Vector2(.014,-.014),Vector2(.016,0),Vector2(.036,.006),Vector2(.038,.05),Vector2(.032,.10),Vector2(.027,.17),Vector2(.026,.20),Vector2(.033,.210),Vector2(.033,.225)])),iron,aim)
	_add(lathe([Vector2(.033,.225),Vector2(.018,.226),Vector2(.017,.15),Vector2(0,.15)]),_dull(Color("06070a"),.8),aim)
	for y in [.03,.105,.17]: _add(lathe([Vector2(.036-.06*y,y),Vector2(.042-.06*y,y+.002),Vector2(.042-.06*y,y+.010),Vector2(.036-.06*y,y+.012)]),gold,aim)
	for z in [-1.0,1.0]:
		var wheel := TorusMesh.new()
		wheel.inner_radius = .046
		wheel.outer_radius = .058
		_add(wheel,gold,Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3(-.025,.098,.048*z)))
		for i in 8: _add(tube([Vector3(-.025,.098,.048*z),Vector3(-.025,.098,.048*z)+Vector3(cos(i*TAU/8),sin(i*TAU/8),0)*.05],.0040,6,2,0.0),gold)
		_add(slab(PackedVector2Array([Vector2(-.120,.045),Vector2(-.098,.045),Vector2(.006,.110),Vector2(-.030,.128)]),.014,.003),_dull(WOOD.lightened(.08),.4),Transform3D(Basis(),Vector3(0,0,.030*z)))

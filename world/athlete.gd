extends Node3D

# Joint origins and limb lengths in metres. Local forward is -Z.
var pelvis: Node3D
var torso: Node3D
var thighs: Array[Node3D] = []
var knees: Array[Node3D] = []
var shoulders: Array[Node3D] = []
var elbows: Array[Node3D] = []
var phase := 0.0
var strike := 0.0
var striking := false
var surface := SurfaceTool.new()
static var fabric: StandardMaterial3D

func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	parent.add_child(pivot)
	pivot.position = at
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	return pivot

func _finish(pivot: Node3D):
	var part := MeshInstance3D.new()
	part.mesh = surface.commit()
	part.material_override = fabric
	pivot.add_child(part)

# Stack elliptical cross-sections (height, half width, depth radius,
# optional displacement along Z) into a single mesh per articulated piece.
func _section(c: Color, rows: Array):
	const SIDES := 10
	surface.set_color(c)
	for r in range(1, rows.size()):
		for i in SIDES:
			for v in [0, 2, 1, 2, 3, 1]:
				var row = rows[r-1+(v>>1)]
				var a: float = TAU * (i + (v & 1)) / SIDES
				var z: float = row[3] if row.size() > 3 else 0.0
				var n := Vector3(sin(a),0,cos(a))
				surface.set_normal(n)
				surface.add_vertex(Vector3(n.x*row[1],row[0],z+n.z*row[2]))

func setup(team: int, number: int):
	if not fabric:
		fabric = StandardMaterial3D.new()
		fabric.vertex_color_use_as_albedo = true
		fabric.cull_mode = BaseMaterial3D.CULL_DISABLED
		fabric.roughness = 0.83
	var seed_id := number * 7 + team * 13
	phase = seed_id * 1.4
	var skin := Color(["a55b38","743f2e","ebae84","542f26","d48b58"][seed_id%5])
	var hair := Color(["241914","100e10","513025","201418","191317","c68d53"][seed_id%6])
	var keeper := number == 1
	var shirt := Color("1751ff" if team == 0 else "ff590c")
	var shorts := Color("edf3ff" if team == 0 else "182239")
	if keeper:
		shirt = Color("ffde39" if team == 0 else "45edb2")
		shorts = Color("182239")
	var trim := Color.WHITE if team == 0 and not keeper else Color("10172b")
	var boot := Color(["18192b","fffbea","d9ff4e","fa2860"][seed_id%4])
	pelvis = _joint(self, Vector3.UP * 0.92)
	_section(shorts,[[-.1,.17,.11],[0,.195,.133],[.12,.166,.115]])
	_finish(pelvis)
	torso = _joint(pelvis,Vector3.ZERO)
	_section(shirt,[[.08,.18,.123],[.23,.172,.112],[.44,.216,.134],[.55,.226,.113],[.60,.1,.09]])
	_section(trim,[[.58,.145,.106],[.61,.09,.092]])
	_section(skin,[[.6,.073,.076],[.72,.071,.07]])
	_section(skin,[[.64,.045,.05,-.064],[.69,.088,.101,-.026],[.79,.107,.117,-.018],[.88,.088,.087]])
	var top := .912 + .016 * (seed_id%4)
	_section(hair,[[.775,.093,.093,.022],[.828,.113,.131,-.016],[top-.032,.099,.117,-.016],[top,0,0]])
	_finish(torso)
	var label := Label3D.new()
	label.text = str(number)
	label.font_size = 80
	label.outline_size = 0
	label.modulate = trim
	label.pixel_size = .003
	label.position = Vector3(0,.36,.138)
	torso.add_child(label)
	for side in [-1,1]:
		var thigh := _joint(pelvis, Vector3(.101*side,0,0))
		thighs.append(thigh)
		_section(skin,[[-.46,.059,.066],[-.39,.074,.077],[-.18,.092,.10]])
		_section(shorts,[[-.245,.097,.108],[-.09,.105,.12],[.035,.094,.115]])
		_section(shirt,[[-.246,.098,.11],[-.225,.1,.111]])
		_finish(thigh)
		var shin := _joint(thigh,Vector3(0,-.425,0))
		knees.append(shin)
		_section(skin,[[-.105,.064,.069],[.018,.065,.069]])
		_section(shirt,[[-.42,.043,.052],[-.275,.047,.057,.01],[-.155,.069,.078,.015],[-.081,.065,.071,.006]])
		_section(trim,[[-.123,.069,.08,.012],[-.097,.068,.075,.009]])
		_section(boot,[[-.498,.056,.141,-.071],[-.45,.064,.144,-.071],[-.397,.05,.06]])
		_finish(shin)
		var arm := _joint(torso,Vector3(.218*side,.497,0))
		shoulders.append(arm)
		_section(skin,[[-.33,.046,.046],[-.14,.058,.06]])
		_section(shirt,[[-.18,.073,.078],[0,.08,.089],[.058,.048,.063],[.064,0,0]])
		_section(trim,[[-.194,.074,.079],[-.168,.074,.079]])
		_finish(arm)
		var hand := _joint(arm,Vector3(0,-.303,0))
		elbows.append(hand)
		_section(skin,[[-.29,.032,.032],[-.088,.051,.052],[.01,.047,.048]])
		var glove := .055 if keeper else .038
		_section(Color.WHITE if keeper else skin,[[-.4,.022,.035],[-.33,glove,glove*1.4],[-.258,.031,.033]])
		_finish(hand)
	animate(0,0,false)

func animate(speed: float, delta: float, kicking: bool):
	var run := clampf(speed / 7.6,0,1)
	var stride := clampf(speed / 2.8,0,1)
	phase += delta * lerpf(2.0, 8.2 + 6.0*run, stride)
	if kicking and not striking:
		strike = .38
	striking = kicking
	strike = maxf(0,strike-delta)
	var kick := sin(PI*strike/.38)
	pelvis.position.y = .913 + .004*sin(phase) + .055*stride*absf(sin(phase))
	torso.rotation = Vector3(-.05-.23*run,.24*sin(phase)*stride,.11*kick)
	for i in 2:
		var side := i*2-1
		var swing := side*sin(phase)*stride
		thighs[i].rotation = Vector3(.127 + .23*run + swing*(.43+.4*run),0,side*.078)
		knees[i].rotation.x = -.24 - maxf(0,side*cos(phase))*stride*(.52+.95*run)
		if i == 0:
			thighs[i].rotation.x = lerpf(thighs[i].rotation.x,1.24,kick)
			knees[i].rotation.x = lerpf(knees[i].rotation.x,-.08,kick)
		shoulders[i].rotation = Vector3(-.15-.36*run-.74*swing,0,side*(.18+.17*run+.47*kick))
		elbows[i].rotation.x = .29+run

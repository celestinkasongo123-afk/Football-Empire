extends Node3D

# Joint origins and limb lengths in metres. Local forward is -Z.
# Visual scale and stunt offsets never affect match heading or collision tests.
var body: Skeleton3D
var pelvis: Node3D
var torso: Node3D
var head: Node3D
var feet: Array[Node3D] = []
var thighs: Array[Node3D] = []
var knees: Array[Node3D] = []
var shoulders: Array[Node3D] = []
var elbows: Array[Node3D] = []
var phase := 0.0
var celebration := 0
var keeper := false
var kicking_leg := 0
var gait_speed := 0.0
var event := ""
var elapsed := 0.0
var lateral := 1.0
const DURATIONS := {
	"tackle": 0.46, "slide": 0.91, "dive": 0.88, "catch": 0.58,
	"celebrate": 1.85, "header": 0.54, "volley": 0.48, "throw": 0.78,
	"instep": .39, "finesse": .47, "inside": .34, "outside": .37, "cross": .46,
	"receive": .32, "control": .5, "fall": 1.26, "argue": 1.45,
	"disappointed": 1.64, "relief": 1.55, "jump": .62
}
var striking := false
var surface := SurfaceTool.new()
var vertex_cursor := 0
static var fabric: StandardMaterial3D

# Rest coordinates and bone names follow Godot's humanoid convention. The
# procedural IK targets remain plain nodes so they can also be inspected
# without waiting for a skeleton update from the renderer.
var pivots: Array[Node3D] = []
var suit := SurfaceTool.new()
var bone := 0
var parent_bone := 0
var seam := 0.0

func _joint(parent: Node3D, at: Vector3, joint_name: String, blend_length := 0.0) -> Node3D:
	var pivot := Node3D.new()
	parent.add_child(pivot)
	pivot.position = at
	pivot.name = joint_name
	parent_bone = pivots.find(parent)
	bone = body.add_bone(joint_name)
	seam = blend_length
	pivots.append(pivot)
	body.set_bone_parent(bone,parent_bone)
	body.set_bone_rest(bone,pivot.transform)
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	vertex_cursor = 0
	return pivot

func _finish(pivot: Node3D):
	var piece := surface.commit()
	suit.append_from(piece,0,body.get_bone_global_rest(bone))
	# Keep local kit swatches available for kit inspection.
	if pivot == pelvis or pivot == torso:
		var part := MeshInstance3D.new()
		part.mesh = piece
		part.visible = false
		pivot.add_child(part)

func _bind_row(y: float):
	var weight := .44*smoothstep(-seam,seam,y) * 2.0 if seam > 0 else 0.0
	surface.set_bones(PackedInt32Array([bone,maxi(0,parent_bone),0,0]))
	surface.set_weights(PackedFloat32Array([1.0-weight,weight,0,0]))

func _skin():
	body.reset_bone_poses()
	var kit_mesh := MeshInstance3D.new()
	kit_mesh.name = "Player"
	kit_mesh.mesh = suit.commit()
	kit_mesh.material_override = fabric
	kit_mesh.skin = body.create_skin_from_rest_transforms()
	kit_mesh.skeleton = NodePath("..")
	body.add_child(kit_mesh)
	suit.clear()

# Stack elliptical cross-sections (height, half width, depth radius,
# optional displacement along Z) into a single mesh per articulated piece.
func _section(c: Color, rows: Array, offset := Vector3.ZERO, sides := 12):
	if cinematic:
		sides *= 2
	else:
		sides = mini(sides,10)
	surface.set_color(c)
	for r in rows.size():
		var row: Array = rows[r]
		_bind_row(row[0]+offset.y)
		var before: Array = rows[maxi(0,r-1)]
		var after: Array = rows[mini(rows.size()-1,r+1)]
		var z: float = row[3] if row.size()>3 else 0.0
		var dz: float = (after[3] if after.size()>3 else 0.0) - (before[3] if before.size()>3 else 0.0)
		for i in sides:
			var a := TAU*i/sides
			var x := sin(a)
			var depth := cos(a)
			var tangent := Vector3(depth*maxf(.001,row[1]),0,-x*maxf(.001,row[2]))
			var up := Vector3(x*(after[1]-before[1]),after[0]-before[0],dz+depth*(after[2]-before[2]))
			surface.set_normal(tangent.cross(up).normalized())
			surface.add_vertex(offset+Vector3(x*row[1],row[0],z+depth*row[2]))
			if r>0:
				var n := vertex_cursor+i
				var next := vertex_cursor+(i+1)%sides
				for idx in [n-sides,n,next-sides,next-sides,n,next]:
					surface.add_index(idx)
		vertex_cursor += sides

func _oval(c: Color, centre: Vector3, x: float, y: float, z: float):
	_section(c,[[-y,0,0],[-.72*y,.7*x,.7*z],[0,x,z],[.72*y,.7*x,.7*z],[y,0,0]],centre,8)

var cinematic := false
static var head_meshes := {}

# The same blink clip runs on every portrait, independent of the player's
# current gait or the body pose. Match LOD samples the pulse directly.
static var eye_library: AnimationLibrary
var face: MeshInstance3D
var mood := Vector2.ZERO

func _blink_clip():
	if eye_library == null:
		var clip := Animation.new()
		clip.length = 8.6
		clip.loop_mode = Animation.LOOP_LINEAR
		var track := clip.add_track(Animation.TYPE_BLEND_SHAPE)
		clip.track_set_path(track,"Face:Blink")
		for time in [0.0,2.61,2.68,2.78,6.78,6.85,6.97,8.6]:
			clip.blend_shape_track_insert_key(track,time,1.0 if time in [2.68,6.85] else 0.0)
		eye_library = AnimationLibrary.new()
		eye_library.add_animation("blink",clip)
	var animation := AnimationPlayer.new()
	head.add_child(animation)
	animation.add_animation_library("",eye_library)
	animation.play("blink")

func _expression(delta: float, run: float):
	var target := Vector2(.04,.42*run+.31*guard_weight)
	match event:
		"celebrate": target = Vector2(1,-.58)
		"relief","catch": target = Vector2(.51,-.42)
		"argue","fall","slide": target = Vector2(-.54,.97)
		"disappointed": target = Vector2(-.86,-.64)
		"instep","finesse","volley","header","dive": target = Vector2(-.12,.91)
	mood = mood.lerp(target,1-exp(-9*delta))
	face.set_blend_shape_value(1,mood.x)
	face.set_blend_shape_value(2,mood.y)
	if not cinematic:
		var blink := maxf(0,1-absf(fposmod(breath_clock,13.2)-6.6)/.24)
		face.set_blend_shape_value(0,blink)

func _face(skin: Color, style: int, feature: int):
	head = _joint(torso,Vector3(0,.64,0),"Head")
	# Keep the skull proportions stable across different body masses.
	var skull_scale := lerpf(1.0,body.scale.y,.32)
	head.scale = Vector3.ONE*skull_scale/body.scale
	var key := Vector3i(skin.to_rgba32(),style,clampi(feature,0,3))
	face = MeshInstance3D.new()
	face.name = "Face"
	mood = Vector2.ZERO
	if not cinematic and head_meshes.has(key):
		face.mesh = head_meshes[key]
	else:
		face.mesh = preload("res://world/head_model.gd").new().build(skin,style,feature,cinematic)
		if not cinematic:
			head_meshes[key] = face.mesh
	face.material_override = fabric
	head.add_child(face)
	if cinematic: _blink_clip()

func _patch(c: Color, corners: Array):
	surface.set_color(c)
	_bind_row(0)
	surface.set_normal(Vector3.FORWARD)
	for i in range(2,corners.size()):
		var ab: Vector3 = corners[i-1]-corners[0]
		var ac: Vector3 = corners[i]-corners[0]
		for j in ([0,i-1,i] if ab.cross(ac).z>0 else [0,i,i-1]):
			surface.add_index(vertex_cursor)
			surface.add_vertex(corners[j])
			vertex_cursor += 1

# Sew adjacent panels into the same skinned surface. The angular seams
# follow each elliptical body ring, including sloped stripes on the torso.
func _panels(rows,base:Color,accent:Color,style:String,leg:=0,cut:=0):
	var count = 24 if leg==0 else 16
	var shadow = base.lerp(accent,.24)
	for i in count:
		var column = i-count/2
		var x = absf(column+.5)
		var outside = absf(column+.5+leg*4)
		for r in range(rows.size()-1):
			var tone = base
			if leg:
				match cut:
					0: if outside<1: tone = accent
					1: if outside<2 and r<2: tone = accent if r==0 else shadow
					2: if outside<2: tone = accent if outside<1 else shadow
					3: if r==1 or (outside<1 and r>=2): tone = accent
					4: if outside<3 and r<3: tone = accent if (i+r)%2 else shadow
			elif r<11:
				match style:
					"rails": if x<6 and (int(x)+1)%4<2: tone = accent
					"sash": if x<7 and column in [-1,0]: tone = accent
					"halves": if column>=0 and x<6: tone = accent
					"check": if x<6 and (i/2+r/2)%2: tone = accent if r<5 else shadow
					"pinstripe": if i%3==0: tone = shadow
					"arrows": if x<6 and (int(x)+10-r)%5<2: tone = accent if r<7 else shadow
					"racing": if column in [-4,-2]: tone = accent
					"fade": tone = base.lerp(accent,pow(1.0-r/11.0,3.0)*.85)
					"quarters": if x<6 and (column>=0)!=(r<6): tone = accent
					"ribs": if r%2==1: tone = shadow if r>3 else accent
			surface.set_color(tone)
			for j in 4:
				var k = r+j/2
				var row = rows[k]
				var angle = TAU*(i+j%2)/count
				if style=="sash": angle+=(row[0]-.32)*4.1
				if leg and cut==1: angle+=leg*row[0]*2.4
				var normal = Vector3(sin(angle),0,cos(angle))
				_bind_row(row[0])
				surface.set_normal(normal)
				surface.add_vertex(Vector3(normal.x*row[1],row[0],normal.z*row[2]))
			for n in [0,2,1,1,2,3]: surface.add_index(vertex_cursor+n)
			vertex_cursor+=4

func _kit(shirt: Color, trim: Color, pattern: String, rows: Array, badge):
	# Split only at colour boundaries to keep the shirt in one draw call.
	var start := 0
	var bands := []
	match pattern:
		"hoops": bands = [[2,3],[5,6],[8,9]]
		"band": bands = [[4,6]]
		"yoke": bands = [[9,rows.size()-1]]
	for band in bands:
		_section(shirt,rows.slice(start,band[0]+1))
		_section(trim,rows.slice(band[0],band[1]+1))
		start = band[1]
	if pattern in preload("res://game/kits.gd").CUTS:
		_panels(rows,shirt,trim,pattern)
	elif start < rows.size()-1:
		_section(shirt,rows.slice(start))
	if pattern == "stripe":
		# Follow the curved front, leaving the rear clear for the number.
		for i in range(1,rows.size()-1):
			for side in [-1,1]:
				var a: Array = rows[i-1]
				var b: Array = rows[i]
				_patch(trim,[Vector3(0,a[0],-a[2]-.002),Vector3(.05*side,a[0],-a[2]+.001),
					Vector3(.05*side,b[0],-b[2]+.001),Vector3(0,b[0],-b[2]-.002)])

	# Inlaid chevron and embroidered shield.
	for side in ([-1,1] if pattern == "chevron" else []):
		_patch(trim,[Vector3(.168*side,.544,-.091),Vector3(.09*side,.503,-.122),Vector3(.09*side,.48,-.128),Vector3(.168*side,.524,-.1)])
		_patch(trim,[Vector3(.09*side,.503,-.122),Vector3(0,.465,-.139),Vector3(0,.44,-.14),Vector3(.09*side,.48,-.128)])
	if badge==null:
		_patch(Color("ffdd64"),[Vector3(.065,.443,-.134),Vector3(.116,.443,-.124),Vector3(.112,.39,-.122),Vector3(.087,.377,-.13),Vector3(.065,.39,-.134)])
		_oval(shirt,Vector3(.089,.415,-.132),.013,.015,.006)
	for stripe in 3:
		var x := -.12 + stripe*.016
		_patch(trim,[Vector3(x,.392,-.122),Vector3(x+.01,.392,-.122),
			Vector3(x+.022,.412+stripe*.007,-.128),Vector3(x+.012,.412+stripe*.007,-.128)])

func _hand(skin: Color, side: int, trim: Color):
	var c := Color.WHITE if keeper else skin
	var w := 1.24 if keeper else 1.0
	_section(c,[[-.376,.013*w,.032*w],[-.359,.022*w,.045*w],[-.324,.025*w,.048*w],
		[-.294,.022*w,.042*w],[-.263,.026*w,.031*w]])
	if not cinematic:
		_oval(c,Vector3(0,-.376,0),.021*w,.044,.04*w)
	for i in (4 if cinematic else 0):
		var reach := .073 if i in [1,2] else .055
		var z := (i-1.5)*.02*w
		_section(c,[[-reach,.002,.004,-.008],[-reach+.007,.009*w,.009*w,-.008],
			[-.026,.011*w,.01*w,-.004],[.012,.011*w,.011*w]],Vector3(-side*.004,-.347,z),6)
	_oval(c,Vector3(-side*.016,-.331,-.046*w),.014*w,.041,.016*w)
	if keeper:
		_section(trim,[[-.3,.038,.053],[-.25,.038,.046]])


func setup(team: int, number: int, skin_index: int = -1, hair_index: int = -1, boots_index: int = -1,
		profile: Dictionary = {}, is_keeper: bool = number == 1):
	if pelvis:
		body.free()
		for joints in [thighs,knees,feet,shoulders,elbows]:
			joints.clear()
	if not fabric:
		fabric = StandardMaterial3D.new()
		fabric.vertex_color_use_as_albedo = true
		fabric.cull_mode = BaseMaterial3D.CULL_DISABLED
		fabric.roughness = 0.83
	event = ""
	striking = false
	last_position = position
	last_yaw = rotation.y
	guard_weight = 0.0
	dribble = 0.0
	turn = 0.0
	lean = 0.0
	direction = Vector2.UP
	locomotion(false,false)
	gait_speed = 0.0
	body = Skeleton3D.new()
	pivots.clear()
	suit.begin(Mesh.PRIMITIVE_TRIANGLES)
	add_child(body)
	var height := clampf(float(profile.get("height_cm",182)),145,220)
	var weight := clampf(float(profile.get("weight_kg",76)),40,140)
	# Body volume is approximately proportional to mass at equal density.
	var width := clampf(sqrt((weight/76.0)/(height/182.0)),.8,1.24)
	body.scale = Vector3(width,height/182.0,width)
	var accessory := int(profile.get("accessory",0))
	celebration = int(profile.get("celebration",0))
	kicking_leg = 0 if str(profile.get("foot","Right")).to_lower() == "left" else 1
	var seed_id := number * 7 + team * 13
	phase = seed_id * 1.4
	breath_clock = phase
	if skin_index < 0:
		skin_index = seed_id % 4
	if hair_index < 0:
		hair_index = (seed_id / 3) % 4
	if boots_index < 0:
		boots_index = (seed_id / 5) % 4
	var skin := Color(["f0b28d","d48b58","995438","542f26"][skin_index%4])
	keeper = is_keeper
	var kit: Dictionary = profile.get("kit",{})
	var shirt: Color = kit.get("shirt",Color("1751ff" if team == 0 else "ff590c"))
	var shorts: Color = kit.get("shorts",Color("edf3ff" if team == 0 else "182239"))
	var trim: Color = kit.get("trim",Color.WHITE if team == 0 else Color("10172b"))
	var socks: Color = kit.get("socks",shirt)
	var pattern: String = kit.get("pattern","chevron")
	if keeper:
		shirt = kit.get("keeper",Color("ffde39" if team == 0 else "45edb2"))
		shorts = Color("182239")
		socks = shirt
		trim = Color("10172b") if shirt.srgb_to_linear().get_luminance() > .18 else Color.WHITE
		pattern = "chevron"
	var sleeve_color := trim if pattern in ["sleeves","yoke","racing","quarters"] else shirt
	var cuff := shirt if sleeve_color == trim else trim
	var sock_ring := shirt if socks == trim else trim
	var boot := Color(["18192b","fffbea","d9ff4e","ff5644"][boots_index%4])
	pelvis = _joint(body, Vector3.UP * 0.92,"Hips")
	_section(shorts,[[-.1,.17,.11],[0,.195,.133],[.12,.166,.115]])
	_finish(pelvis)
	torso = _joint(pelvis,Vector3.ZERO,"Chest")
	var kits = preload("res://game/kits.gd")
	var badge = kits.flag(kit.country) if kit.has("country") else kits.crest(kit.get("badge_id",-1))
	_kit(shirt,trim,pattern,[[.065,.182,.126],[.089,.185,.13],[.12,.179,.12],[.14,.182,.124],
		[.195,.169,.112],[.24,.174,.116],[.29,.175,.117],[.36,.195,.123],[.426,.214,.133],
		[.469,.217,.128],[.515,.227,.115],[.545,.205,.099],[.563,.163,.092],[.597,.079,.076]],badge)
	_section(trim,[[.584,.113,.089],[.593,.099,.083],[.601,.076,.076],[.599,.064,.065]])
	_section(skin,[[.58,.079,.079],[.607,.062,.064],[.642,.056,.063],[.678,.059,.062],[.729,.066,.063]])
	_finish(torso)
	if badge:
		var patch = Sprite3D.new()
		patch.name = "ClubBadge"
		patch.texture = badge
		patch.pixel_size = 0.085/maxf(badge.get_width(),badge.get_height())
		patch.position = Vector3(.087,.417,-.131)
		patch.rotation.y = PI-.29
		patch.shaded = true
		patch.double_sided = false
		torso.add_child(patch)
	_face(skin,hair_index%4,int(profile.get("face",0)))
	var label := Label3D.new()
	label.text = str(profile.get("shirt",number))
	label.font_size = 80
	label.outline_size = 7
	var light := shirt.srgb_to_linear().get_luminance() > .18
	label.modulate = Color.BLACK if light else Color.WHITE
	label.outline_modulate = Color.WHITE if light else Color.BLACK
	label.pixel_size = .003
	label.position = Vector3(0,.36,.138)
	torso.add_child(label)
	var front := label.duplicate() as Label3D
	if pattern == "stripe":
		front.modulate = Color.BLACK if trim.srgb_to_linear().get_luminance() > .18 else Color.WHITE
		front.outline_modulate = Color.WHITE if front.modulate == Color.BLACK else Color.BLACK
	front.position = Vector3(0,.346,-.135)
	front.rotation.y = PI
	front.pixel_size = .0015
	if not kit.has("cut"): torso.add_child(front)
	for side in [-1,1]:
		var prefix := "Left" if side < 0 else "Right"
		var thigh := _joint(pelvis, Vector3(.101*side,0,0),prefix+"UpperLeg",.075)
		thighs.append(thigh)
		_section(skin,[[-.475,.005,.008],[-.463,.037,.044],[-.431,.054,.062],[-.385,.059,.067],
			[-.351,.068,.075],[-.282,.078,.092],[-.18,.088,.099]])
		var legs = [[-.245,.096,.104],[-.201,.094,.101],[-.155,.098,.108],[-.102,.102,.115],[-.035,.101,.121],[.035,.094,.115]]
		if kit.has("cut"):
			_panels(legs,shorts,trim if shorts==shirt else shirt,"",side,kit.cut)
		else: _section(shorts,legs)
		_section(trim if shorts == shirt else shirt,[[-.246,.098,.106],[-.231,.098,.107]])
		_finish(thigh)
		if kit.has("cut"):
			if side<0:
				front.name = "ShortsNumber"
				front.position = Vector3(0,-.151,-.116)
				front.pixel_size = .00099
				front.modulate = Color.BLACK if shorts.srgb_to_linear().get_luminance()>.18 else Color.WHITE
				front.outline_modulate = Color.WHITE if front.modulate==Color.BLACK else Color.BLACK
				thigh.add_child(front)
			elif badge:
				var seal = torso.get_node("ClubBadge").duplicate()
				seal.position = Vector3(0,-.152,-.116)
				seal.rotation.y = PI
				seal.pixel_size *= .86
				thigh.add_child(seal)
		var shin := _joint(thigh,Vector3(0,-.425,0),prefix+"LowerLeg",.062)
		knees.append(shin)
		_section(skin,[[-.105,.055,.061],[-.05,.052,.055],[-.003,.054,.063],[.025,.046,.046],[.041,0,0]])
		_section(socks,[[-.42,.037,.044],[-.377,.035,.041],[-.329,.036,.045,.003],[-.258,.047,.057,.01],
			[-.181,.059,.072,.015],[-.141,.063,.072,.014],[-.101,.06,.065,.008],[-.079,.056,.061,.005]])
		_section(sock_ring,[[-.111,.061,.067,.01],[-.098,.061,.067,.008]])
		_section(sock_ring,[[-.138,.064,.073,.014],[-.132,.064,.073,.014]])
		_finish(shin)
		var foot := _joint(shin,Vector3(0,-.41,0),prefix+"Foot",.021)
		feet.append(foot)
		_section(Color("252036"),[[-.087,0,0,-.071],[-.085,.062,.141,-.071],[-.067,.064,.143,-.071]])
		_section(boot,[[-.067,.062,.143,-.071],[-.049,.061,.144,-.071],[-.032,.059,.136,-.064],[-.017,.053,.104,-.04],[.008,.048,.068,-.01],[.026,.044,.051],[.027,.034,.036]])
		for stud in (4 if cinematic else 0):
			for stud_side in [-1,1]:
				_section(Color("abaeb9"),[[-.091,.007,.007],[-.082,.009,.009]],Vector3(.031*stud_side,0,.017-stud*.059),5)
		for lace in (4 if cinematic else 0):
			_oval(trim,Vector3(0,.006-lace*.007,-.074-lace*.018),.036,.005,.006)
		_finish(foot)
		var arm := _joint(torso,Vector3(.202*side,.496,0),prefix+"UpperArm",.085)
		shoulders.append(arm)
		var sleeve := sleeve_color if accessory == 3 else skin
		_section(sleeve,[[-.344,0,0],[-.325,.033,.032],[-.303,.041,.042],[-.258,.043,.045],[-.218,.05,.057],[-.161,.053,.06]])
		_section(sleeve_color,[[-.18,.061,.067],[-.107,.067,.077],[-.046,.072,.081],[.007,.073,.08],[.039,.061,.072],[.057,.038,.047],[.062,0,0]])
		_section(cuff,[[-.19,.061,.066],[-.176,.063,.069]])
		_section(sleeve_color.darkened(.22),[[-.174,.063,.068],[-.16,.065,.071]])
		_finish(arm)
		var hand := _joint(arm,Vector3(0,-.303,0),prefix+"LowerArm",.051)
		elbows.append(hand)
		_section(sleeve,[[-.29,.026,.029],[-.221,.03,.035],[-.167,.034,.041],[-.079,.045,.049],[-.043,.045,.045],[.002,.04,.043],[.022,.031,.031],[.033,0,0]])
		if accessory in [1,2]:
			_section(Color.WHITE if accessory == 1 else Color("141525"),[[-.284,.028,.032],[-.22,.032,.037]])
		_hand(skin,side,trim)
		_finish(hand)
	_skin()
	animate(0,0,false)

# Direction denotes local X. Positive dives go to the model's right.
func action(kind: String, direction := 1.0):
	if not DURATIONS.has(kind):
		return
	event = kind
	elapsed = 0.0
	lateral = -1.0 if direction < 0.0 else 1.0

var carrying := false
var guarding := false
var guard_weight := 0.0
var dribble := 0.0
var last_position := Vector3.ZERO
var last_yaw := 0.0
var direction := Vector2.UP
var turn := 0.0
var lean := 0.0
var breath_clock := 0.0

func locomotion(on_ball: bool, cautious: bool):
	carrying = on_ball
	guarding = cautious

func animate(speed: float, delta: float, kicking: bool):
	var local := basis.inverse()*(position-last_position)
	if local.length_squared() > .000001 and speed > .1:
		direction = direction.lerp(Vector2(local.x,local.z).normalized(),1-exp(-18*delta))
	var yaw_rate := angle_difference(last_yaw,rotation.y)/maxf(.001,delta)
	turn = move_toward(turn,clampf(yaw_rate/6,-1,1),delta*6)
	last_position = position
	last_yaw = rotation.y
	lean = lerpf(lean,clampf((speed-gait_speed)/1.5,-1,1),1-exp(-8*delta))
	gait_speed = move_toward(gait_speed,speed,25*delta)
	guard_weight = move_toward(guard_weight,1.0 if guarding else 0.0,delta*6)
	dribble = move_toward(dribble,1.0 if carrying else 0.0,delta*6)
	var run := clampf(gait_speed/8,0,1)
	var stride := smoothstep(.02,1.32,gait_speed)
	var cadence := lerpf(.73,2.28,pow(run,.72)) + .17*guard_weight + .08*dribble
	phase = fposmod(phase+delta*cadence*stride*TAU,TAU)
	breath_clock += delta*(2+run*3)
	if kicking and not striking and event == "":
		action("instep")
	striking = kicking
	var breath := sin(breath_clock)
	var sway := cos(phase)*stride
	var crouch := (1-stride)*.084 if keeper else 0.0
	crouch += guard_weight*.08
	# Compress on contact, extend into the flight phase.
	var rise := (.019+.039*run)*sin(phase)*sin(phase)
	pelvis.position = Vector3(.018*sway,.904+.005*breath+stride*(rise-.054*run)-crouch,0)
	pelvis.rotation = Vector3(0,.112*stride*sin(phase),-.025*sway)
	torso.rotation = Vector3(-.047-.21*run*absf(direction.y)-crouch*1.85-.096*lean,
		-.28*stride*sin(phase)+.22*turn+.43*dribble*guard_weight,.16*turn*run+.033*sway)
	head.rotation = Vector3(-torso.rotation.x*.86-.084*dribble,
		-torso.rotation.y+.16*sin(breath_clock*.5)*(1-stride)+.41*turn,0)
	for i in 2:
		var side := i*2-1
		_step(i,side,run,stride,cadence)
		var swing := side*sin(phase-.91)*stride
		shoulders[i].rotation = Vector3(-.15-.44*run+.79*swing*(-direction.y),0,
			side*(.15+.13*run+crouch*4+.36*guard_weight*dribble)+.21*direction.x*swing)
		elbows[i].rotation = Vector3(.30+run+.12*swing+crouch*5,0,-.05*side)
	if event != "":
		elapsed += delta
		var t: float = elapsed / DURATIONS[event]
		if t >= 1.0:
			event = ""
		else:
			_overlay(t)
	# Interpolating joint angles during the return from a kick can extend
	# a leg below the grass. Resolve the shortfall before skinning.
	if event in ["instep","finesse","inside","outside","cross","receive","control"]:
		var ankle := pelvis.transform*thighs[kicking_leg].transform*knees[kicking_leg].transform*feet[kicking_leg].position
		pelvis.position.y += maxf(0,.091-ankle.y)
	_expression(delta,run)
	for index in pivots.size():
		body.set_bone_pose(index,pivots[index].transform)

# Stance travels at ground speed. Recovery follows a smooth arc from toe
# off to heel strike. Solve sagittal flexion and lateral abduction together.
func _step(i: int, side: int, run: float, stride: float, cadence: float):
	var contact := lerpf(.58,.215,smoothstep(.1,.94,run))
	var cycle := fposmod(phase/TAU+.5*i+contact*.5,1.0)
	var progress := (cycle-contact)/(1-contact)
	var travel := minf(.395,gait_speed*contact/(2*cadence*body.scale.y))
	var reach := travel*(1.0-2*cycle/contact)
	var lift := 0.0
	var toe := 0.0
	if progress > 0:
		var recovery := sin(PI*progress)*stride
		reach = lerpf(-travel,travel,smoothstep(.1,.91,progress))
		lift = recovery*(.085+.32*run)*(.98+.29*cos(progress*PI))
		toe = -.92*recovery*(1-progress)*(.48+run)
	var forward := -reach*direction.y
	var across := side*(.052+.087*guard_weight-.035*stride)+reach*direction.x-pelvis.position.x
	# Keep the trailing foot on its own side when jockeying.
	across = side*maxf(-.035,side*across)
	if i == kicking_leg:
		forward += dribble*.11*stride*maxf(0,sin(PI*progress))
	var target := Vector3(across,.093+lift-pelvis.position.y,-forward)
	target.y -= (pelvis.basis*thighs[i].position).y
	target = pelvis.basis.inverse()*target
	var down := -target.y
	across = target.x
	forward = -target.z
	var vertical := Vector2(across,down).length()
	var length := clampf(Vector2(forward,vertical).length(),.19,.834)
	var hip := atan2(forward,vertical) + acos(clampf((.425*.425+length*length-.41*.41)/(.85*length),-1,1))
	var bend := acos(clampf((.425*.425+.41*.41-length*length)/(.85*.41),-1,1))-PI
	thighs[i].basis = Basis(Vector3.BACK,atan2(across,down))*Basis(Vector3.RIGHT,hip)
	knees[i].rotation.x = bend
	var ankle := pelvis.basis*thighs[i].basis*knees[i].basis
	feet[i].basis = ankle.inverse()*Basis.from_euler(Vector3(toe,-side*.1-.11*turn,0))

func _overlay(t: float):
	var w := smoothstep(0,.22,t)*(1.0-smoothstep(.64,1,t))
	var lift := sin(PI*t)
	match event:
		"instep", "finesse", "inside", "outside", "cross":
			# The match has already released the ball. Enter at contact,
			# extend into follow-through, then return to the gait.
			var inside := event in ["inside","finesse"]
			var side := kicking_leg*2-1
			var follow := smoothstep(0,.42,t)
			var power := .49 if event in ["inside","outside"] else 1.0
			w = 1.0-smoothstep(.37,1,t)
			var yaw := .67 if inside else (-.43 if event == "outside" else .04)
			var leg := thighs[kicking_leg]
			leg.rotation.x = lerpf(leg.rotation.x,.69+power*.77*follow,w)
			leg.rotation.z = lerpf(leg.rotation.z,-side*.126,w)
			knees[kicking_leg].rotation.x = lerpf(knees[kicking_leg].rotation.x,-.17-.46*follow*follow,w)
			feet[kicking_leg].rotation = feet[kicking_leg].rotation.lerp(Vector3(-.61,side*yaw,0),w)
			torso.rotation.y += side*power*(.36-.81*follow)*w
			torso.rotation.z += side*.22*w
			shoulders[1-kicking_leg].rotation.z -= side*.94*w
		"receive","control":
			var aerial := event == "control"
			thighs[kicking_leg].rotation.x = lerpf(thighs[kicking_leg].rotation.x,1.37 if aerial else .64,w)
			knees[kicking_leg].rotation.x = lerpf(knees[kicking_leg].rotation.x,-.94 if aerial else -.43,w)
			feet[kicking_leg].rotation.y = (kicking_leg*2-1)*.71*w
			torso.rotation.x += (.27 if aerial else -.18)*w
			head.rotation.x -= .37*w
		"fall":
			var push := smoothstep(.46,.72,t)
			pelvis.position.y = lerpf(pelvis.position.y,.17+.29*push,w)
			pelvis.rotation.x = -w*(1.46-.65*push)
			for i in 2:
				shoulders[i].rotation.x = lerpf(shoulders[i].rotation.x,1.31,w)
				elbows[i].rotation.x = lerpf(elbows[i].rotation.x,1.24-.8*push,w)
				thighs[i].rotation.x = lerpf(thighs[i].rotation.x,.14+1.08*push,w)
				knees[i].rotation.x = lerpf(knees[i].rotation.x,-.44-1.29*push,w)
		"argue","disappointed","relief":
			var downcast := event == "disappointed"
			head.rotation.x += (-.47 if downcast else .21)*w
			torso.rotation.x += (-.25 if downcast else .09)*w
			for i in 2:
				var arm := .1 if downcast else (.88 if event == "argue" else 2.22)
				shoulders[i].rotation.z = lerpf(shoulders[i].rotation.z,(i*2-1)*arm,w)
				elbows[i].rotation.x += w*(.61+.28*sin(TAU*t*3))
		"slide", "tackle":
			var slide := event == "slide"
			pelvis.position.y = lerpf(pelvis.position.y,.205 if slide else .663,w)
			pelvis.rotation.z = -.16*w
			torso.rotation.x = lerpf(torso.rotation.x,.54 if slide else -.24,w)
			for i in 2:
				var lead := i == kicking_leg
				var angle := (1.48 if slide else .92) if lead else (2.34 if slide else .62)
				thighs[i].rotation.x = lerpf(thighs[i].rotation.x,angle,w)
				knees[i].rotation.x = lerpf(knees[i].rotation.x,-.06 if lead else (-1.9 if slide else -1.43),w)
				feet[i].rotation.x = lerpf(feet[i].rotation.x,-.26,w)
				shoulders[i].rotation.z = lerpf(shoulders[i].rotation.z,(i*2-1)*1.03,w)
		"dive":
			pelvis.position.x = .46*lateral*w
			pelvis.position.y = lerpf(pelvis.position.y,.29+.67*(1-smoothstep(.18,.61,t)),w)
			pelvis.rotation.z = -lateral*w*1.48
			torso.rotation.x = lerpf(torso.rotation.x,-.12,w)
			for i in 2:
				shoulders[i].rotation = shoulders[i].rotation.lerp(Vector3(2.93,0,0),w)
				elbows[i].rotation.x = lerpf(elbows[i].rotation.x,.083,w)
				thighs[i].rotation.x = lerpf(thighs[i].rotation.x,.31*i,w)
				knees[i].rotation.x = lerpf(knees[i].rotation.x,-.48,w)
		"catch", "throw":
			var pitch := 1.11 if event == "catch" else lerpf(3.12,1.04,smoothstep(.3,.6,t))
			for i in 2:
				shoulders[i].rotation = shoulders[i].rotation.lerp(Vector3(pitch,(1-i*2)*-.18,0),w)
				elbows[i].rotation.x = lerpf(elbows[i].rotation.x,.66,w)
		"header", "volley", "jump":
			pelvis.position.y += lift*(.39 if event == "header" else .18)
			torso.rotation.x = lerpf(torso.rotation.x,.28-.73*smoothstep(.28,.59,t),w)
			head.rotation.x = -.22*w
			for i in 2:
				shoulders[i].rotation.z = lerpf(shoulders[i].rotation.z,(i*2-1)*1.16,w)
				thighs[i].rotation.x = lerpf(thighs[i].rotation.x,.42+.37*i,w)
				knees[i].rotation.x = lerpf(knees[i].rotation.x,-1.14,w)
				if event == "volley" and i == kicking_leg:
					thighs[i].rotation.x = lerpf(thighs[i].rotation.x,1.88,w)
					knees[i].rotation.x = lerpf(knees[i].rotation.x,-.16,w)
					torso.rotation.x = lerpf(torso.rotation.x,.35,w)
		"celebrate":
			head.rotation.x = .22*w
			torso.rotation.x = .08*w
			for i in 2:
				var arm := Vector3(-.16,0,(i*2-1)*.37)
				var elbow := .21
				if celebration == 1:
					arm = Vector3(0,0,(i*2-1)*(1.55+.15*sin(t*TAU)))
				elif i == 1:
					if celebration == 2:
						arm = Vector3(2.11+.54*sin(t*TAU*3),0,.3)
						elbow = .68
					else:
						# Orient the forearm from the elbow towards the right temple.
						var upper := Vector3(.143,.076,-.257).normalized()
						var lower := Vector3(-.284,.204,.102).normalized()
						var salute := Quaternion(Vector3.DOWN,upper)
						var forearm := Quaternion(Vector3.DOWN,salute.inverse()*lower)
						shoulders[i].quaternion = shoulders[i].quaternion.slerp(salute,w)
						elbows[i].quaternion = elbows[i].quaternion.slerp(forearm,w)
						continue
				shoulders[i].rotation = shoulders[i].rotation.lerp(arm,w)
				elbows[i].rotation.x = lerpf(elbows[i].rotation.x,elbow,w)

extends Node3D

# Joint origins and limb lengths in metres. Local forward is -Z.
# Visual scale and stunt offsets never affect match heading or collision tests.
# Sixteen plain pivots are posed by gait and action code. The remaining bones
# (spine, neck, clavicles, hands and toes) are derived from them every frame.
const Look := preload("res://world/athlete_look.gd")
const Kits := preload("res://game/kits.gd")
const Motion := preload("res://world/motion.gd")
const Suit := preload("res://world/suit.gd")
const HIP := .978
const THIGH := .4406
const SHIN := .4685
const ANKLE := .081
const REACH := .9035
const CLAVICLE := Vector3(.024,.4172,-.0314)
const ARM := Vector3(.1985,.3850,-.0263)
const THROAT := Vector3(0,.4955,-.0194)
const SKULL := Vector3(0,.1017,-.0362)

const DURATIONS := {
	"tackle": 0.46, "slide": 1.32, "dive": 1.95, "catch": 0.95,
	"celebrate": 1.85, "header": 0.72, "volley": 0.66, "throw": 0.85, "scissor": 1.80,
	"instep": .70, "finesse": .66, "inside": .42, "outside": .42, "cross": .74,
	"receive": .56, "control": .54, "fall": 2.45, "argue": 1.45,
	"disappointed": 1.64, "relief": 1.55, "jump": .62, "call": .95,
	"claim": 1.10, "hurl": 1.05, "direct": 7.4, "place": 2.05, "spin": .92,
	"approach": .7667, "stretch": 1.95, "block": 2.10, "scoop": 1.25, "bowl": 1.25, "punt": .95, "beaten": 2.6
}
# Actions played from a recording: clip, end of the blend in and start of the
# blend out as shares of the action, sideways travel that is kept.
const TAKES := {
	"instep":["instep",.09,.46,0.0], "approach":["approach",.16,.999,0.0], "cross":["cross",.09,.46,0.0], "finesse":["finesse",.10,.46,0.0],
	"inside":["inside",.14,.50,0.0], "outside":["inside",.14,.50,0.0],
	"receive":["receive",.20,.55,0.0], "control":["control",.18,.60,0.0],
	"volley":["volley",.10,.52,0.0], "scissor":["scissor",.05,.88,0.0], "throw":["throw",.06,.60,0.0],
	"slide":["slide",.08,.80,0.0], "fall":["fall",.05,.90,0.0], "dive":["dive",.05,.86,.34],
	"stretch":["stretch",.05,.86,.34], "block":["block",.06,.88,.42], "scoop":["scoop",.10,.76,0.0],
	"bowl":["bowl",.06,.66,0.0], "punt":["punt",.08,.55,0.0], "beaten":["beaten",.12,.86,0.0],
	"catch":["catch",.12,.70,0.0], "claim":["claim",.10,.74,0.0], "hurl":["hurl",.08,.62,0.0],
	"direct":["direct",.06,.93,0.0], "place":["place",.04,.88,0.0], "spin":["spin",.10,.86,0.0]
}
const KICKS := ["instep","finesse","inside","outside","cross","volley","punt"]
# Saves that end on the ground, and everything else that does.
const DIVES := ["dive","stretch","block"]
const LYING := ["slide","fall","dive","stretch","block","scissor"]
# Celebrations from a recording: clip and seconds.
const DANCES := {4:["dance",8.07],5:["hiphop",13.7]}
const KNEES := 3

var body: Skeleton3D
var pelvis: Node3D
var torso: Node3D
var head: Node3D
var feet: Array[Node3D] = []
var thighs: Array[Node3D] = []
var knees: Array[Node3D] = []
var shoulders: Array[Node3D] = []
var elbows: Array[Node3D] = []
var pivots: Array[Node3D] = []
var drives := PackedInt32Array()

var phase := 0.0
var celebration := 0
var keeper := false
var kicking_leg := 0
var gait_speed := 0.0
var event := ""
var elapsed := 0.0
var lateral := 1.0
var striking := false

# Portrait mode uses the full-resolution head and a blink track.
var cinematic := false
# Stands like somebody who watches, not like somebody who is about to run.
var at_ease := false
var face: MeshInstance3D
var beard: MeshInstance3D
var outfit: MeshInstance3D
var hair: MeshInstance3D
var look := {}
var strip := {}
var number_text := ""
var mood := Vector2.ZERO
static var eye_library: AnimationLibrary
static var rests: Array[Transform3D] = []

func _joint(parent: Node3D, at: Vector3, joint_name: String) -> Node3D:
	var pivot := Node3D.new()
	parent.add_child(pivot)
	pivot.position = at
	pivot.name = joint_name
	pivots.append(pivot)
	drives.append(Look.BONES.find(joint_name))
	return pivot

func _dress(part_name: String, mesh: Mesh, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	part.mesh = mesh
	part.material_override = material
	part.skin = Look.binds()
	# Print and hairline edges need more detail than silhouettes alone suggest.
	part.lod_bias = 2.6
	body.add_child(part)
	part.skeleton = NodePath("..")
	return part

func _blink_clip() -> void:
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
	body.add_child(animation)
	animation.add_animation_library("",eye_library)
	animation.play("blink")

func _expression(delta: float, run: float) -> void:
	# x: pleasure, y: effort, plus how far the mouth opens.
	var target := Vector2(.36 if cinematic else .10,.34*run+.31*guard_weight)
	var open := .07*run
	match event:
		"celebrate":
			# A grin that shows the upper teeth. Wider looks like a mask.
			target = Vector2(.92,-.4)
			open = .20
		"relief","catch","claim","scoop":
			target = Vector2(.6,-.3)
			open = .06
		"argue":
			target = Vector2(-.3,1)
			open = .24
		"fall","slide":
			target = Vector2(-.3,1)
			open = .14
		"disappointed","beaten":
			target = Vector2(-.6,-.5)
			open = .04
		"instep","finesse","volley","scissor","header","dive","stretch","block","cross","punt","throw":
			target = Vector2(-.1,1)
			open = .10
	if mirth > 0:
		target = target.lerp(Vector2(.92,-.4),mirth)
		open = lerpf(open,.20,mirth)
	if talking > 0:
		# Syllables of different length, never wide open.
		open = talking*(.03+.13*absf(sin(own_clock*8.3))*(.55+.45*sin(own_clock*3.1+1.0)))
	mood = mood.lerp(target,1-exp(-9*delta))
	shout = lerpf(shout,open,1-exp(-10*delta))
	face.set_blend_shape_value(1,maxf(0,mood.x))
	face.set_blend_shape_value(2,maxf(0,mood.y))
	face.set_blend_shape_value(3,shout)
	if beard:
		for shape in 3: beard.set_blend_shape_value(shape+1,face.get_blend_shape_value(shape+1))
	if not cinematic:
		var blink := maxf(0,1-absf(fposmod(breath_clock,13.2)-6.6)/.24)
		face.set_blend_shape_value(0,blink)

func setup(team: int, number: int, skin_index: int = -1, hair_index: int = -1, boots_index: int = -1,
		profile: Dictionary = {}, is_keeper: bool = number == 1) -> void:
	profile = Look.likeness(profile)
	if body:
		remove_child(body)
		body.free()
		for joints in [thighs,knees,feet,shoulders,elbows,pivots]:
			joints.clear()
		drives.clear()
	event = ""
	striking = false
	last_position = position
	last_yaw = rotation.y
	guard_weight = 0.0
	dribble = 0.0
	turn = 0.0
	lean = 0.0
	fist = .3
	watch = 1.0
	grab_weight = 0.0
	reach_height = .6
	cradle = false
	overhead = false
	shielding = false
	hoist = -1.0
	joy = 0.0
	applaud = 0.0
	greet = 0.0
	aloft = 0.0
	mirth = 0.0
	talking = 0.0
	head_turn = 0.0
	gaze = Vector3.INF
	tired = 0.0
	cradle_weight = 0.0
	aim_yaw = 0.0
	forward_weight = 1.0
	flutter = 0.0
	mood = Vector2.ZERO
	shout = 0.0
	direction = Vector2.UP
	locomotion(false,false)
	gait_speed = 0.0

	var height := clampf(float(profile.get("height_cm",182)),145,220)
	var weight := clampf(float(profile.get("weight_kg",76)),40,140)
	# Body volume is approximately proportional to mass at equal density.
	var width := clampf(sqrt((weight/76.0)/(height/182.0)),.8,1.24)
	body = Skeleton3D.new()
	body.name = "Body"
	# The scanned build is slightly heavier than the 76 kg reference.
	body.scale = Vector3(width*.955,height/182.0,width*.955)
	add_child(body)
	if rests.is_empty():
		for index in Look.BONES.size():
			rests.append(Look.local_rest(index))
	for bone in Look.BONES:
		body.add_bone(bone)
	for index in Look.BONES.size():
		body.set_bone_parent(index,Look.PARENTS[index])
		body.set_bone_rest(index,rests[index])
	body.reset_bone_poses()
	pelvis = _joint(body,Vector3.UP*HIP,"Hips")
	torso = _joint(pelvis,Vector3(0,.09,0),"Chest")
	head = _joint(torso,THROAT+SKULL,"Head")
	# Keep the skull proportions stable across different body masses.
	head.scale = Vector3.ONE*lerpf(1.0,body.scale.y,.32)/body.scale
	for side in [-1,1]:
		var prefix := "Left" if side < 0 else "Right"
		thighs.append(_joint(pelvis,Vector3(.1137*side,0,0),prefix+"UpperLeg"))
		knees.append(_joint(thighs[-1],Vector3(0,-THIGH,0),prefix+"LowerLeg"))
		feet.append(_joint(knees[-1],Vector3(0,-SHIN,0),prefix+"Foot"))
		shoulders.append(_joint(torso,Vector3(ARM.x*side,ARM.y,ARM.z),prefix+"UpperArm"))
		elbows.append(_joint(shoulders[-1],Vector3(0,-.2654,0),prefix+"LowerArm"))

	var accessory := int(profile.get("accessory",0))
	# Everybody has a favourite, unless their profile names one.
	celebration = int(profile.get("celebration",[0,1,2,3,1,2,3,4,1,5][Look.identity(profile,0)%10] if profile.has("uid") or profile.has("id") else 0))
	kicking_leg = 0 if str(profile.get("foot","Right")).to_lower() == "left" else 1
	var seed_id := number*7+team*13
	_character(Look.identity(profile,seed_id),height,weight,float(profile.get("pace",profile.get("attributes",{}).get("pace",70))))
	phase = seed_id*1.4
	breath_clock = phase
	var who := Look.identity(profile,seed_id)
	if skin_index < 0:
		skin_index = Look.tone_for(profile,who)
	# The career editor offers more styles than the original save fields hold.
	hair_index = int(profile.get("cut",hair_index))
	boots_index = int(profile.get("boot",boots_index))
	if boots_index < 0:
		boots_index = posmod(who/5,Look.BOOTS.size())
	keeper = is_keeper
	look = Look.resolve(who,skin_index%4,hair_index,profile)
	strip = _strip(team,profile.get("kit",{}))
	number_text = str(profile.get("shirt",number))
	var feature := clampi(int(profile.get("beard",profile.get("face",Look.whiskers_for(who,int(profile.get("age",26)))))),0,Look.WHISKERS.size()-1)
	var surname := str(profile.get("name","")) if strip.names else ""
	match int(profile.get("print_name",0)):
		1: surname = surname.strip_edges().get_slice(" ",0)
		2: surname = ""
	var fabric := Look.kit_material(strip,boots_index,number_text,surname)
	if profile.has("boot_tone"):
		fabric.set_shader_parameter("boot",Color(Look.BOOT_COLOURS[int(profile.boot_tone)%16]))
		fabric.set_shader_parameter("boot_accent",Color(Look.BOOT_COLOURS[int(profile.get("boot_accent",1))%16]))
	if strip.has("suit"):
		var wool := Suit.material(strip.suit,look)
		for key in Suit.parts(strip.suit):
			var part := _dress(key.capitalize().replace(" ",""),Look.mesh(key),wool)
			if key == "suit": outfit = part
	else: outfit = _dress("Kit",Look.mesh("kit"),fabric)
	var shine := .26 if cinematic else .55
	face = _dress("Face",Look.sculpt("face" if cinematic else "head",look.face,profile.get("pulls",[])),Look.head_material(look,feature,shine))
	beard = null
	if Look.WHISKERS[feature].has("length"):
		beard = _dress("Beard",Look.beard_mesh(face.mesh,Look.beard_layers(feature,cinematic)),Look.beard_material(look,feature))
		beard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# From the stands the painted shadow is enough.
		if not cinematic: beard.visibility_range_end = 26.0
	var sleeve: Color = strip.get("arms",strip.shirt if strip.pattern not in Look.CONTRAST_SLEEVES else strip.trim)
	var limbs := Look.limb_material(look,accessory,sleeve,shine)
	limbs.set_shader_parameter("hands_only",strip.has("suit"))
	if profile.get("spectator",false):
		limbs.set_shader_parameter("trousers",true)
		limbs.set_shader_parameter("trouser_color",strip.shorts)
	_dress("Limbs",Look.mesh("limbs"),limbs)
	if keeper:
		_dress("Gloves",Look.mesh("gloves"),fabric)
	var style: Dictionary = Look.STYLES[look.hair]
	hair = MeshInstance3D.new()
	hair.name = "Hair"
	if style.has("mesh"):
		hair.mesh = Look.mesh("hair_"+style.mesh)
		hair.material_override = Look.hair_material(look)
	elif style.has("fur"):
		var long: bool = style.fur.length_top > .02
		hair.mesh = Look.scalp_mesh(cinematic,(20 if long else 12) if cinematic else (6 if long else 4))
		hair.material_override = Look.hair_material(look)
		hair.extra_cull_margin = .1
	head.add_child(hair)
	if style.has("extra"):
		var extra := MeshInstance3D.new()
		extra.name = "Locks"
		extra.mesh = Look.mesh(style.extra)
		extra.material_override = Look.lock_material(look)
		head.add_child(extra)
	var band := int(profile.get("headband",0))
	if band > 0:
		var elastic := MeshInstance3D.new()
		elastic.name = "Headband"
		elastic.mesh = Look.mesh("headband")
		elastic.material_override = Look.headband_material([Color.WHITE,Color.WHITE,Color("16181f"),strip.shirt,Color("d2202f")][clampi(band,0,4)])
		# Longer hair is worn under the band, not through it.
		if style.has("mesh") or style.has("extra"): elastic.scale = Vector3(1.09,1,1.10)
		head.add_child(elastic)
	if strip.has("suit"):
		if Suit.whole(strip.suit).neck == 0:
			var bow := preload("res://world/props.gd").bow(Suit.colours(strip.suit).tie)
			bow.position = Vector3(0,.4560,-.1080)
			torso.add_child(bow)
	elif not keeper and kit_neck() == 2:
		var fold := MeshInstance3D.new()
		fold.name = "Polo"
		fold.mesh = Look.mesh("polo")
		fold.material_override = Look.collar_material(strip.collar,strip.accent if strip.accent != strip.collar else strip.shirt,1+posmod(int(strip.club),3))
		fold.position = THROAT+SKULL
		if not cinematic: fold.visibility_range_end = 30.0
		torso.add_child(fold)
	if cinematic:
		_blink_clip()
	animate(0,0,false)

func kit_neck() -> int:
	return int(strip.get("neck",0))

# Resolved colours for this shirt, including keeper strips and legible inks.
func _strip(team: int, kit: Dictionary) -> Dictionary:
	var out := {"shirt":kit.get("shirt",Color("1751ff" if team == 0 else "ff590c")),
		"shorts":kit.get("shorts",Color("edf3ff" if team == 0 else "182239")),
		"trim":kit.get("trim",Color.WHITE if team == 0 else Color("10172b")),
		"pattern":kit.get("pattern","chevron"),"club":int(kit.get("club",team if kit.is_empty() else -1)),
		"names":bool(kit.get("names",true)),"plain":bool(kit.get("plain",false)),"cut":int(kit.get("cut",-1))}
	# National shirts wear the flag, clubs their own badge when there is one.
	out.mark = Kits.flag(kit.country) if kit.has("country") else Kits.crest(int(kit.get("badge_id",-1)))
	out.socks = kit.get("socks",out.shirt)
	if kit.has("suit"): out.suit = kit.suit
	out.maker_rect = Kits.makers()[posmod(int(kit.get("maker",out.club)),6)].rect
	var backer: Dictionary = Kits.brand(int(kit.get("sponsor",out.club)))
	out.sponsor_rect = backer.rect
	out.sponsor_sheet = backer.sheet
	if int(kit.get("arm_sponsor",-1)) >= 0: out.arm_rect = Kits.brand(int(kit.arm_sponsor)).rect
	if int(kit.get("shoulder_sponsor",-1)) >= 0 and not keeper: out.shoulder_rect = Kits.brand(int(kit.shoulder_sponsor)).rect
	if not keeper:
		for field in ["weave_ink","accent","arms","collar","gauge","cuff","piping","weave","loud","raglan","neck","arm_both"]:
			if kit.has(field): out[field] = kit[field]
	if keeper:
		out.shirt = kit.get("keeper",Color("ffde39" if team == 0 else "45edb2"))
		out.shorts = Color("182239")
		out.socks = out.shirt
		out.trim = Color("10172b") if out.shirt.srgb_to_linear().get_luminance() > .18 else Color.WHITE
		out.pattern = "chevron"
	out.ink = Look.ink(out.shirt,out.trim)
	# Prints on a central stripe or band sit on the trim colour instead.
	out.chest_ink = Look.ink(out.trim,out.shirt) if out.pattern == "band" else Look.ink(out.weave_ink,out.shirt) if out.pattern == "twin" and out.has("weave_ink") else Look.ink(out.shirt,out.trim)
	if out.has("weave_ink"):
		# One ink for sponsor and maker. It has to read on both colours of a loud
		# design, or it gets a keyline that follows the letters.
		var ground: Color = out.weave_ink if out.pattern == "twin" else out.shirt
		var under: Color = out.weave_ink if out.pattern not in ["splinters","centre"] else out.shirt
		var clear := func(c: Color) -> float: return minf(Look.contrast(c,ground),Look.contrast(c,under)*1.15)
		var inks := [kit.get("print",out.chest_ink),Color.WHITE,Color("0b0d18")]
		if clear.call(inks[0]) < 3.4: inks.sort_custom(func(a,b): return clear.call(a) > clear.call(b))
		out.chest_ink = inks[0]
		if clear.call(inks[0]) < 5.5 and out.get("loud",false):
			out.keyline = Color("0b0d18") if inks[0].get_luminance() > .4 else Color.WHITE
	elif out.pattern in ["halves","quarters"] or (out.pattern in ["stripe","sash"] and out.club < 0):
		# These prints lie across both colours and must read on each of them.
		var worst := func(c: Color) -> float: return minf(Look.contrast(c,out.shirt),Look.contrast(c,out.trim))
		var options := [Color.WHITE,Color("0b0d18"),Color("f4c542")]
		options.sort_custom(func(a,b): return worst.call(a) > worst.call(b))
		# Two strong colours can leave no ink that reads on both of them.
		out.plain_print = out.pattern in ["halves","quarters"] and worst.call(options[0]) < 2.4
		out.chest_ink = Look.ink(out.shirt,out.trim) if out.plain_print else options[0]
	return out

# Direction denotes local X. Positive dives go to the model's right.
var band: MeshInstance3D

## The captain's armband on the left sleeve.
func armband(tint := Color("ffd23c")) -> void:
	if not is_instance_valid(band):
		band = MeshInstance3D.new()
		var ring := CylinderMesh.new()
		ring.top_radius = .0615
		ring.bottom_radius = .0585
		ring.height = .055
		ring.cap_top = false
		ring.cap_bottom = false
		ring.radial_segments = 20
		ring.rings = 1
		band.mesh = ring
		var m := StandardMaterial3D.new()
		m.roughness = .7
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		band.material_override = m
		band.position = Vector3(0,-.150,0)
	if band.get_parent() == null: shoulders[0].add_child(band)
	band.material_override.albedo_color = tint

## Seconds an action takes for this player.
func length(kind: String) -> float:
	if kind == "celebrate":
		if DANCES.has(celebration): return DANCES[celebration][1]
		if celebration == KNEES: return 2.6
	return DURATIONS[kind]

# ---- personal style ----
# Nobody runs like the next player. The numbers below come from the person, their
# build and their pace, and stay the same for a whole career.
var reach := 1.0	# length of the stride
var swing := 1.0	# how far the arms travel
var elbow := 0.0	# extra bend of the arms
var flare := 0.0	# arms held away from the body
var posture := 0.0	# leaning back or forward
var twist := 1.0	# turning of the shoulders
var heel := 1.0		# how high the heels come up
var chin := 0.0		# head carried high or low
var steps := 0.0	# share of the plain solved gait
var bound := .2		# long springy strides instead of quick ones
var uneven := 0.0	# one arm works more than the other
var grip := .4		# loose or closed hands
var splay := 0.0	# feet turned out
var inward := 0.0	# arms crossing in front of the chest, or swinging wide
var drive_up := 0.0	# knees carried high or low
var calm := "idle"	# how they stand and wait
var own_clock := 0.0
# Set by the match: what they look at, and how tired they are.
var gaze := Vector3.INF
var tired := 0.0
var head_turn := 0.0

func _character(who: int, height: float, weight: float, pace: float) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("walk%d"%who)
	var g := func(wide: float) -> float: return clampf(dice.randfn(0,1),-1.9,1.9)*wide
	var tall := (height-182)/10.0
	var heavy := (weight-(height-106))/9.0
	var quick := (pace-70)/18.0
	reach = clampf(1+.045*tall-.035*quick+g.call(.075),.80,1.18)
	swing = clampf(1.05-.10*heavy+g.call(.34),.40,1.70)
	elbow = clampf(.06*quick+g.call(.34),-.62,.62)
	flare = clampf(.05+.05*heavy+g.call(.10),-.10,.32)
	posture = clampf(.20+.020*tall+.012*quick+g.call(.12),-.06,.42)
	twist = clampf(1+g.call(.40),.30,1.80)
	heel = clampf(1+.05*quick+g.call(.12),.74,1.24)
	chin = g.call(.08)
	steps = clampf(g.call(.30),0,.55)
	bound = clampf(.16+.12*tall+g.call(.34),0,.90)
	uneven = g.call(.18)
	grip = clampf(.38+g.call(.30),0,.95)
	splay = g.call(.085)
	inward = g.call(.24)
	drive_up = clampf(.03*quick+g.call(.075),-.14,.16)
	calm = "restless" if dice.randf() < .45 else "idle"
	own_clock = dice.randf()*100

func action(kind: String, side := 1.0) -> void:
	if not DURATIONS.has(kind):
		return
	event = kind
	elapsed = 0.0
	aim_yaw = 0.0
	lateral = -1.0 if side < 0.0 else 1.0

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
var fist := .3
var flutter := 0.0
var shout := 0.0
var roll := [0.0,0.0]

func locomotion(on_ball: bool, cautious: bool) -> void:
	carrying = on_ball
	guarding = cautious

# How ready a goalkeeper stands, how far the ball sits in their arms and where a
# kick goes relative to the way the player faces.
var watch := 1.0
var cradle := false
var overhead := false	# a throw-in waiting to be taken
var shielding := false	# standing in a wall
var shield_weight := 0.0
# Celebrating with a trophy: carried before the chest (0) or held up high (1), and
# the arms in the air of everybody else.
var hoist := -1.0
var joy := 0.0
var applaud := 0.0	# clapping hands in front of the chest
var greet := 0.0	# one arm up, waving to the stands
var aloft := 0.0	# lying in the air, thrown up by others
var mirth := 0.0	# how much they beam
var talking := 0.0
var cradle_weight := 0.0
var aim_yaw := 0.0
# The ball a goalkeeper stretches for, how much the arms follow it, and how high
# the save is from the ground (0) to the bar (1).
var grab := Vector3.ZERO
var grab_weight := 0.0
var reach_height := .6
var forward_weight := 1.0
var blend_a: Array[Quaternion] = []
var blend_b: Array[Quaternion] = []

func animate(speed: float, delta: float, kicking: bool) -> void:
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
	var idle := 1.0-stride
	var cadence := lerpf(.73,2.28,pow(run,.72)) + .17*guard_weight + .08*dribble
	# Jockeying keeps the solved steps. Some players mix a little of them in.
	forward_weight = move_toward(forward_weight,1-guard_weight,delta*5)
	var natural := smoothstep(0,1,forward_weight)*(1-steps*stride)
	if cinematic or at_ease: natural *= stride
	var gait: Array = Motion.gaits(gait_speed/body.scale.y) if natural > .002 else []
	# The angle between facing and moving picks sidesteps and backward steps.
	var off := absf(atan2(direction.x,-direction.y))/(PI*.25)
	if off < .22 or gait_speed > 6.5: off = 0.0
	if natural > .002:
		var length: float = gait[3]
		if off > 0:
			var sector := mini(int(off),3)
			var one: float = Motion.clip(Motion.ROUND[sector]).span if sector > 0 else length
			length = lerpf(one,Motion.clip(Motion.ROUND[sector+1]).span,off-sector)
		else: length = lerpf(length,Motion.clip("run").span,bound*smoothstep(4.0,6.5,gait_speed))
		length *= maxf(.35,stride)*body.scale.y*reach
		cadence = lerpf(cadence,clampf(gait_speed/length,.45,2.6),natural)
	phase = fposmod(phase+delta*cadence*stride*TAU,TAU)
	breath_clock += delta*(2+run*3)
	if kicking and not striking and event == "":
		action("instep")
	striking = kicking
	if natural < .998: _solved(run,stride,cadence)
	if natural > .002: _recorded(natural,stride,run,gait,off,delta)
	_carry(delta)
	fist = lerpf(fist,.05 if keeper else grip*(.75+.5*run),1-exp(-6*delta))
	if event != "":
		# Someone who has to run again gets up faster.
		var hurry := smoothstep(1.2,3.5,gait_speed) if (event in LYING or event in ["claim","catch","scoop"]) and elapsed > .45 else 0.0
		elapsed += delta*(1+1.5*hurry)
		var t: float = elapsed/length(event)
		if t >= 1.0:
			event = ""
		else:
			_overlay(t)
	# Interpolating joint angles during the return from a kick can extend
	# a leg below the grass. Resolve the shortfall before skinning.
	if event not in LYING and not (event == "celebrate" and celebration == KNEES):
		var lowest := INF
		for i in 2:
			lowest = minf(lowest,(pelvis.transform*thighs[i].transform*knees[i].transform*feet[i].position).y)
		pelvis.position.y += maxf(0,ANKLE-lowest)
	_expression(delta,run)
	_finish(run)

# Joint angles worked out from speed and phase alone.
func _solved(run: float, stride: float, cadence: float) -> void:
	var idle := 1.0-stride
	var breath := sin(breath_clock)
	var sway := cos(phase)*stride
	# Portraits settle their weight onto alternate legs. In a match the hips
	# stay centred so that every completed action returns to the same stance.
	var settle := sin(breath_clock*.21)*idle if cinematic and not keeper else 0.0
	var crouch := idle*.095 if keeper else 0.0
	crouch += guard_weight*.10
	# Compress on contact, extend into the flight phase.
	var rise := (.020+.044*run)*sin(phase)*sin(phase)
	pelvis.position = Vector3(.018*sway+.026*settle,HIP-.018+.003*breath+stride*(rise-.050*run)-crouch-.006*absf(settle),0)
	pelvis.rotation = Vector3(-.075*run*absf(direction.y),.150*stride*sin(phase),-.040*sway-.030*settle)
	torso.rotation = Vector3(-.035-.20*run*absf(direction.y)-crouch*1.9-.100*lean+.010*breath,
		-.36*stride*sin(phase)+.22*turn+.36*dribble*guard_weight,.17*turn*run+.050*sway+.045*settle)
	head.rotation = Vector3(-(torso.rotation.x+pelvis.rotation.x)*.84-.10*dribble*run,
		-(torso.rotation.y+pelvis.rotation.y)*.9+.16*sin(breath_clock*.5)*idle+.41*turn,-(torso.rotation.z+pelvis.rotation.z)*.7)
	for i in 2:
		var side := i*2-1
		_step(i,side,run,stride,cadence,settle)
		var swing := side*sin(phase-.91)*stride
		var forward := maxf(0,swing)
		shoulders[i].rotation = Vector3(-.03-.36*run+(.52+.46*run)*swing*(-direction.y)+crouch*3.2+.012*breath,
			side*(.16*idle+.34*run+crouch*1.5),
			side*(.105+.14*run+crouch*3.0+.36*guard_weight*dribble+.020*breath*idle)+.21*direction.x*swing)
		elbows[i].rotation = Vector3(.26+1.02*run+(.10+.34*run)*forward+crouch*5.4,0,0)

func _mix(other: Array[Quaternion], w: float) -> void:
	for i in Motion.JOINTS: blend_a[i] = blend_a[i].slerp(other[i],w)

func _ankle(i: int) -> float:
	return (pelvis.transform*thighs[i].transform*knees[i].transform*feet[i].position).y

# Blends the recorded stance and gaits, then gives them the player's own style.
func _recorded(w: float, stride: float, run: float, gait: Array, off: float, delta: float) -> void:
	if blend_a.is_empty():
		blend_a.resize(Motion.JOINTS)
		blend_b.resize(Motion.JOINTS)
	var hips := Vector3.ZERO
	var at := phase/TAU
	var middle: Array = []
	if stride > .002:
		var sector := mini(int(off),3)
		var left := direction.x < 0
		var beat := at+(.5 if left else 0.0)
		if sector == 0:
			hips = Motion.sample(gait[0],at*gait[0].count,true,false,blend_a)
			if gait[2] > .002:
				hips = hips.lerp(Motion.sample(gait[1],at*gait[1].count,true,false,blend_b),gait[2])
				_mix(blend_b,gait[2])
			var spring := bound*smoothstep(4.0,6.5,gait_speed)
			if spring > .01 and off == 0:
				var leap := Motion.clip("run")
				hips = hips.lerp(Motion.sample(leap,at*leap.count,true,false,blend_b),spring)
				_mix(blend_b,spring)
			middle = [gait[0].mean,gait[1].mean,gait[2]]
		else:
			var one := _around(sector)
			hips = Motion.sample(one,beat*one.count,true,left,blend_a)
		if off > 0:
			var two := _around(sector+1)
			hips = hips.lerp(Motion.sample(two,beat*two.count,true,left,blend_b),off-sector)
			_mix(blend_b,off-sector)
	if stride < .998:
		var flip := kicking_leg == 0
		# A goalkeeper drops into the set position when play comes near.
		var still: Array[Quaternion] = blend_b if stride > .002 else blend_a
		var relaxed: Dictionary = Motion.clip("guard" if keeper and watch > .5 else calm)
		var rest := Motion.sample(relaxed,(breath_clock+own_clock)*15,true,flip,still)
		rest = Vector3(0,rest.y,0)
		if stride > .002:
			hips = rest.lerp(hips,stride)
			for i in Motion.JOINTS: blend_a[i] = blend_b[i].slerp(blend_a[i],stride)
		else: hips = rest
	if w > .998:
		pelvis.position = hips
		for i in Motion.JOINTS: pivots[i].quaternion = blend_a[i]
	else:
		pelvis.position = pelvis.position.lerp(hips,w)
		for i in Motion.JOINTS: pivots[i].quaternion = pivots[i].quaternion.slerp(blend_a[i],w)
	var worn := tired*run
	if stride > .05 and not middle.is_empty() and off == 0:
		# Swing every joint a little more or less around the middle of the gait,
		# then put the lower foot back to the height it had.
		var low := minf(_ankle(0),_ankle(1))
		var k := w*stride
		var slow: Array[Quaternion] = middle[0]
		var fast: Array[Quaternion] = middle[1]
		var share: float = middle[2]
		var strides := lerpf(1.0,reach*(1-.06*worn),k)
		var lifts := lerpf(1.0,heel*(1-.08*worn),k)
		pivots[1].quaternion = slow[1].slerp(fast[1],share).slerp(pivots[1].quaternion,lerpf(1.0,twist,k))
		for i in 2:
			var n := 3+i*5
			thighs[i].quaternion = slow[n].slerp(fast[n],share).slerp(thighs[i].quaternion,strides)
			knees[i].quaternion = slow[n+1].slerp(fast[n+1],share).slerp(knees[i].quaternion,lifts)
			# A high knee drive only shows on the leg that swings forward.
			var ahead := maxf(0,-(thighs[i].basis*Vector3.DOWN).z)*k
			thighs[i].basis = Basis(Vector3.RIGHT,drive_up*ahead*2)*thighs[i].basis
			knees[i].basis = knees[i].basis*Basis(Vector3.RIGHT,-drive_up*ahead*1.6)
			var arm := swing*(1+uneven*(i*2-1))
			shoulders[i].quaternion = slow[n+3].slerp(fast[n+3],share).slerp(shoulders[i].quaternion,lerpf(1.0,arm*(1-.25*worn),k))
			elbows[i].quaternion = slow[n+4].slerp(fast[n+4],share).slerp(elbows[i].quaternion,lerpf(1.0,arm*(1-.10*worn),k))
		pelvis.position.y += low-minf(_ankle(0),_ankle(1))
	var k2 := w*(.35+.65*stride)
	for i in 2:
		var side := i*2-1
		shoulders[i].basis = Basis.from_euler(Vector3(0,side*inward*run*w,side*flare*k2))*shoulders[i].basis
		elbows[i].basis = elbows[i].basis*Basis(Vector3.RIGHT,elbow*k2*(1 if not keeper or watch < .5 else 0))
		feet[i].basis = feet[i].basis*Basis(Vector3.UP,-side*splay*w)
	# Lean the whole body into turns and into a change of speed.
	var tilt := Transform3D(Basis.from_euler(Vector3(-.09*lean*stride,0,.15*turn*run)*w),Vector3.ZERO)
	pelvis.transform = tilt*pelvis.transform
	torso.basis = torso.basis*Basis.from_euler(Vector3(-.05*dribble*run+posture*(.12+.88*run)-.12*worn,.20*turn,.05*turn*run)*w)
	_look_around(delta)
	head.basis = Basis.from_euler(Vector3(-.20*dribble*stride-posture*(.10+.62*run)+chin-.12*worn,.30*turn*(1-absf(head_turn))+head_turn*.78,0)*w)*head.basis
	torso.basis = torso.basis*Basis(Vector3.UP,head_turn*.22*w)
	for i in 2:
		var sole := pelvis.basis*thighs[i].basis*knees[i].basis*feet[i].basis
		var height := _ankle(i)
		var lifted := maxf(0,asin(clampf((sole*Vector3.BACK).y,-1,1)))
		roll[i] = lerpf(roll[i],clampf(lifted*1.2,0,1)*(1-smoothstep(.17,.32,height)),w)

func _around(sector: int) -> Dictionary:
	return Motion.clip("shuffle" if sector == 2 and keeper and watch > .5 else Motion.ROUND[sector])

# Eyes follow play. Now and then they check over a shoulder.
func _look_around(delta: float) -> void:
	var goal := 0.0
	own_clock += delta
	if gaze.is_finite():
		var to := global_transform.basis.inverse()*(gaze-global_position)
		goal = clampf(atan2(-to.x,-to.z),-1.15,1.15)
		if absf(atan2(-to.x,-to.z)) > 2.3: goal *= .55
		var beat := fposmod(own_clock*.13,1.0)
		if beat > .90 and dribble < .3: goal = clampf(goal+(.9 if int(own_clock*.13)%2 else -.9),-1.2,1.2)
	else: goal = .16*sin(breath_clock*.5)*(1-smoothstep(.1,1.5,gait_speed))
	head_turn = lerpf(head_turn,goal,1-exp(-6*delta))

# Arms close around a ball that a goalkeeper has caught.
func _carry(delta: float) -> void:
	shield_weight = move_toward(shield_weight,1.0 if shielding else 0.0,delta*4)
	if shield_weight > 0 and event == "":
		# Hands in front, shoulders in, chin down.
		for i in 2: _aim(i,Vector3(.075,-.27,-.11),Vector3(-.155,-.20,-.13),shield_weight)
		torso.rotation.x += -.07*shield_weight
		head.rotation.x += -.05*shield_weight
	if hoist >= 0 and event == "":
		var up := smoothstep(0,1,hoist)
		for i in 2:
			_aim(i,Vector3(.165,-.265,-.035).lerp(Vector3(.135,.27,-.075),up),Vector3(-.065,-.055,-.255).lerp(Vector3(-.055,.275,-.010),up),1.0)
		torso.rotation.x += lerpf(-.02,.10,up)
		head.rotation.x += lerpf(-.12,.20,up)
		return
	if joy > 0 and event == "":
		var beat := own_clock*5.2+uneven*9
		for i in 2:
			var wave := .16*sin(beat+i*.9)
			_aim(i,Vector3(.17+.05*sin(beat*.5+i),.25,-.05+wave*.4),Vector3(.02-.10*wave,.27,-.03+wave*.5),joy)
		torso.rotation.y += .10*sin(beat*.5)*joy
		head.rotation.x += .14*joy
	if applaud > 0 and event == "":
		# Everybody claps at their own speed, some a little higher than others.
		var beat := .065*absf(sin(own_clock*(8.2+uneven*14)+uneven*40))
		for i in 2: _aim(i,Vector3(.085,-.215+uneven*.5,-.140),Vector3(-.150+beat,.085,-.195),applaud)
		fist = lerpf(fist,.05,applaud)
	if greet > 0 and event == "":
		var sway := sin(own_clock*6.4)
		_aim(1,Vector3(.115,.265,-.045),Vector3(.075+.085*sway,.275,-.030),greet)
		torso.rotation.z += -.05*greet
		head.rotation.x += .10*greet
		fist = lerpf(fist,.0,greet)
	if aloft > 0 and event == "":
		var loose := own_clock*7.5
		for i in 2:
			var side := i*2-1
			_aim(i,Vector3(.235,.02+.05*sin(loose+i*2.0),-.06),Vector3(.215,.10+.07*sin(loose*1.1+i),-.10),aloft)
			_toward(thighs[i],Vector3(.36+.16*sin(loose*.9+i*2.4),0,side*.16),aloft)
			_toward(knees[i],Vector3(-.62-.20*sin(loose+i*1.7),0,0),aloft)
		head.rotation.x += -.22*aloft
	cradle_weight = move_toward(cradle_weight,1.0 if cradle or overhead else 0.0,delta*5)
	if cradle_weight <= 0 or event != "": return
	if overhead: Motion.sample(Motion.clip("throw"),0,false,false,blend_b)
	else: Motion.sample(Motion.clip("catch"),Motion.clip("catch").count-1,false,false,blend_b)
	for i in 2:
		shoulders[i].quaternion = shoulders[i].quaternion.slerp(blend_b[6+i*5],cradle_weight)
		elbows[i].quaternion = elbows[i].quaternion.slerp(blend_b[7+i*5],cradle_weight)

# Where the hands meet, in world space.
func hands() -> Vector3:
	var palm := Vector3(0,-.33,-.03)
	return (elbows[0].global_transform*palm+elbows[1].global_transform*palm)*.5

# Stance travels at ground speed and rolls onto the toes. Recovery follows a
# smooth arc from toe off to heel strike. Solve flexion and abduction together.
func _step(i: int, side: int, run: float, stride: float, cadence: float, settle: float) -> void:
	var contact := lerpf(.59,.23,smoothstep(.1,.94,run))
	var cycle := fposmod(phase/TAU+.5*i+contact*.5,1.0)
	var progress := (cycle-contact)/(1-contact)
	var travel := minf(.43,gait_speed*contact/(2*cadence*body.scale.y))
	var planted := cycle/contact
	var reach := travel*(1.0-2*planted)
	var lift := 0.0
	var toe := 0.0
	roll[i] = 0.0
	if progress > 0:
		var recovery := sin(PI*progress)*stride
		reach = lerpf(-travel,travel,smoothstep(.08,.93,progress))
		lift = recovery*(.075+.36*run)*(.98+.34*cos(progress*PI))
		lift += (1-smoothstep(0,.30,progress))*stride*.085*(.4+.6*run)
		# The heel keeps rising after toe off, then the ankle locks for landing.
		var trail := .62*(.45+.55*run)+(.30+.80*run)*sin(PI*minf(1,progress/.62))
		toe = (-trail*(1-smoothstep(.42,.90,progress))+.22*smoothstep(.72,1,progress))*stride
	else:
		# Heel lands first at a jog; the ankle lifts as the foot rolls off.
		roll[i] = smoothstep(.48,1.0,planted)*stride*(.45+.55*run)
		lift = roll[i]*.085
		reach += roll[i]*.045
		toe = -roll[i]*.62+.22*(1-smoothstep(0,.22,planted))*stride
	var forward := -reach*direction.y
	var spread := lerpf(.128,.034,stride)+.075*guard_weight+(.075*(1-stride) if keeper else 0.0)
	var across := side*spread+reach*direction.x-pelvis.position.x
	# Keep the trailing foot on its own side when jockeying.
	across = side*maxf(-.030,side*across)
	# A relaxed player unlocks the unloaded knee.
	forward += maxf(0,-side*settle)*.055*(1-stride)
	if i == kicking_leg:
		forward += dribble*.11*stride*maxf(0,sin(PI*progress))
	# Measure from the hip joint itself so a twisting pelvis cannot sink a foot.
	var target := Vector3(across,ANKLE+lift-pelvis.position.y,-forward)-pelvis.basis*thighs[i].position
	target = pelvis.basis.inverse()*target
	across = target.x
	var down := -target.y
	forward = -target.z
	var vertical := Vector2(across,down).length()
	var length := clampf(Vector2(forward,vertical).length(),.19,REACH)
	var hip := atan2(forward,vertical) + acos(clampf((THIGH*THIGH+length*length-SHIN*SHIN)/(2*THIGH*length),-1,1))
	var bend := acos(clampf((THIGH*THIGH+SHIN*SHIN-length*length)/(2*THIGH*SHIN),-1,1))-PI
	thighs[i].basis = Basis(Vector3.BACK,atan2(across,down))*Basis(Vector3.RIGHT,hip)
	knees[i].rotation = Vector3(bend,0,0)
	var ankle := pelvis.basis*thighs[i].basis*knees[i].basis
	feet[i].basis = ankle.inverse()*Basis.from_euler(Vector3(toe,-side*lerpf(.24,.07,stride)-.11*turn,0))

func _toward(node: Node3D, goal: Vector3, w: float) -> void:
	node.rotation = node.rotation.lerp(goal,w)

# Points the upper arm and forearm along directions given for the right side.
func _aim(i: int, upper: Vector3, lower: Vector3, w: float) -> void:
	var mirror := Vector3(i*2-1,1,1)
	var first := Quaternion(Vector3.DOWN,(upper*mirror).normalized())
	var second := Quaternion(Vector3.DOWN,first.inverse()*(lower*mirror).normalized())
	shoulders[i].quaternion = shoulders[i].quaternion.slerp(first,w)
	elbows[i].quaternion = elbows[i].quaternion.slerp(second,w)

# Plays a recording over the gait. The match has already released the ball when a
# kick starts, so those clips enter at contact and run through the follow-through.
func _perform(t: float) -> void:
	var take: Array = TAKES[event] if event != "celebrate" else [DANCES[celebration][0],.04,.95,0.0]
	var clip := Motion.clip(take[0])
	var kick := event in KICKS
	var run := clampf(gait_speed/8,0,1)
	# A running player's legs fall back into the stride sooner.
	var out: float = take[2]-.16*run if kick or event in ["receive","control"] else take[2]
	var w := smoothstep(0,take[1],t)*(1-smoothstep(out,1,t))
	var flip := lateral > 0 if event in DIVES or event == "spin" else kicking_leg == 0
	if event == "celebrate": flip = false
	if kick or event in ["receive","control","scissor","approach"]: flip = clip.leg != kicking_leg
	if blend_b.is_empty(): blend_b.resize(Motion.JOINTS)
	var hips := Motion.sample(clip,t*(clip.count-1),false,flip,blend_b)
	hips = Vector3(hips.x*take[3]*(1-smoothstep(.62,1,t)),hips.y,0)
	if event in ["dive","stretch"]: hips.y *= lerpf(lerpf(.66,1.12,reach_height),1.0,smoothstep(.16,.32,t))
	pelvis.position = pelvis.position.lerp(hips,w)
	for i in Motion.JOINTS: pivots[i].quaternion = pivots[i].quaternion.slerp(blend_b[i],w)
	if kick:
		pelvis.basis = Basis(Vector3.UP,clampf(aim_yaw,-1.1,1.1)*w)*pelvis.basis
		# Turn the striking leg out for the inside of the foot, in for the outside.
		var open := .62 if event == "inside" else .42 if event == "finesse" else -.45 if event == "outside" else 0.0
		var side := kicking_leg*2-1
		thighs[kicking_leg].basis = thighs[kicking_leg].basis*Basis(Vector3.UP,-side*open*.55*w)
		feet[kicking_leg].basis = Basis(Vector3.UP,-side*open*.6*w)*feet[kicking_leg].basis
	if grab_weight > 0 and (event in DIVES or event in ["catch","claim","scoop"]):
		# Both hands go to the ball itself.
		var reach := torso.global_transform.affine_inverse()*grab
		for i in 2:
			var arm := reach+Vector3((i*2-1)*.09,0,0)-shoulders[i].position
			var far := smoothstep(.95,.35,arm.length())
			var bend := Quaternion(Vector3.RIGHT,.12+1.1*far)
			var line := Quaternion(Vector3.DOWN,arm.normalized())*Quaternion(Vector3.RIGHT,-.06-.55*far)
			shoulders[i].quaternion = shoulders[i].quaternion.slerp(line,w*grab_weight)
			elbows[i].quaternion = elbows[i].quaternion.slerp(bend,w*grab_weight)
	fist = lerpf(fist,-.05 if keeper else .22,w)

func _overlay(t: float) -> void:
	if TAKES.has(event) or event == "celebrate" and DANCES.has(celebration):
		_perform(t)
		return
	var w := smoothstep(0,.22,t)*(1.0-smoothstep(.64,1,t))
	var lift := sin(PI*t)
	match event:
		"call":
			# One arm up to ask for the pass. The legs keep running.
			_toward(shoulders[1],Vector3(2.55+.20*sin(TAU*t*3),0,.22),w)
			_toward(elbows[1],Vector3(.30+.25*sin(TAU*t*3),0,0),w)
			head.rotation.x += .10*w
			fist = lerpf(fist,-.05,w)
		"argue","disappointed","relief":
			var downcast := event == "disappointed"
			head.rotation.x += (-.47 if downcast else .16)*w
			torso.rotation.x += (-.22 if downcast else .07)*w
			for i in 2:
				var side := i*2-1
				if event == "relief":
					# Hands to the head.
					_aim(i,Vector3(.20,.15,-.07),Vector3(-.24,.13,.05),w)
				elif downcast:
					# Hands on hips.
					_aim(i,Vector3(.17,-.20,.07),Vector3(-.20,-.21,-.12),w)
				else:
					_toward(shoulders[i],Vector3(.52+.12*sin(TAU*t*3),0,side*.84),w)
					_toward(elbows[i],Vector3(1.05+.28*sin(TAU*t*3),0,0),w)
			fist = lerpf(fist,.05,w)
		"tackle":
			# Standing challenge: a lunge onto the lead leg.
			pelvis.position.y = lerpf(pelvis.position.y,.655,w)
			pelvis.rotation.z = -.10*w*(kicking_leg*2-1)
			torso.rotation.x = lerpf(torso.rotation.x,-.34,w)
			for i in 2:
				var lead := i == kicking_leg
				var side := i*2-1
				_toward(thighs[i],Vector3(1.10 if lead else -.12,0,side*(.06 if lead else .16)),w)
				_toward(knees[i],Vector3(-.22 if lead else -1.30,0,0),w)
				feet[i].rotation.x = lerpf(feet[i].rotation.x,-.62 if lead else -.55,w)
				_toward(shoulders[i],Vector3(-.35 if lead else .55,0,side*1.02),w)
				_toward(elbows[i],Vector3(.62,0,0),w)
		"header", "jump":
			pelvis.position.y += lift*(.39 if event == "header" else .18)
			torso.rotation.x = lerpf(torso.rotation.x,.28-.73*smoothstep(.28,.59,t),w)
			head.rotation.x = -.22*w
			for i in 2:
				_toward(shoulders[i],Vector3(.30,0,(i*2-1)*1.16),w)
				elbows[i].rotation.x = lerpf(elbows[i].rotation.x,1.05,w)
				thighs[i].rotation.x = lerpf(thighs[i].rotation.x,.42+.37*i,w)
				knees[i].rotation.x = lerpf(knees[i].rotation.x,-1.14,w)
		"celebrate":
			if celebration == KNEES:
				_kneel(t)
				return
			head.rotation.x = .22*w
			torso.rotation.x = .10*w
			for i in 2:
				var side := i*2-1
				var arm := Vector3(-.16,0,side*.37)
				var elbow := .21
				if celebration == 1:
					# Arms wide to the crowd.
					arm = Vector3(.25,0,side*(1.62+.12*sin(t*TAU)))
					elbow = .24
				elif i == 1:
					if celebration == 2:
						arm = Vector3(2.21+.40*sin(t*TAU*3),0,.24)
						elbow = 1.12
					else:
						# Orient the forearm from the elbow towards the right temple.
						_aim(i,Vector3(.205,.085,-.145),Vector3(-.300,.175,-.030),w)
						continue
				_toward(shoulders[i],arm,w)
				elbows[i].rotation.x = lerpf(elbows[i].rotation.x,elbow,w)
			fist = lerpf(fist,1.0 if celebration == 2 else -.05,w)

# Down on both knees, chest out and arms wide, while the match lets them slide.
func _kneel(t: float) -> void:
	var w := smoothstep(0,.09,t)*(1-smoothstep(.84,1,t))
	pelvis.position.y = lerpf(pelvis.position.y,.505,w)
	pelvis.rotation = pelvis.rotation.lerp(Vector3(.20,0,0),w)
	_toward(torso,Vector3(.16+.04*sin(t*30),0,0),w)
	_toward(head,Vector3(.24,.10*sin(t*9),0),w)
	for i in 2:
		var side := i*2-1
		_toward(thighs[i],Vector3(.06,0,side*.20),w)
		_toward(knees[i],Vector3(-1.62,0,0),w)
		_toward(feet[i],Vector3(-1.25,0,0),w)
		_toward(shoulders[i],Vector3(.35+.25*smoothstep(.2,.5,t),0,side*(1.45+.75*smoothstep(.15,.45,t)+.05*sin(t*26))),w)
		_toward(elbows[i],Vector3(.30,0,0),w)
	fist = lerpf(fist,.95,w)

## On a chair. `up` leads from sitting (0) to standing (1), `clap` moves the hands.
## Call it after animate().
func sit(up := 0.0, clap := 0.0) -> void:
	var w := 1.0-smoothstep(0.0,1.0,up)
	var bend := sin(clampf(up,0,1)*PI)
	pelvis.position = pelvis.position.lerp(Vector3(0,.515,0),w)
	pelvis.rotation = pelvis.rotation.lerp(Vector3(.10,0,0),w)
	torso.rotation = torso.rotation.lerp(Vector3(-.06,0,0),w)-Vector3(.62*bend,0,0)
	head.rotation = head.rotation.lerp(Vector3(.02+.10*sin(breath_clock*.23+phase),.16*sin(breath_clock*.17+phase*2.0),0),w*.8)
	for i in 2:
		var side := i*2-1
		_toward(thighs[i],Vector3(1.45,side*-.10,side*.10),w)
		_toward(knees[i],Vector3(-1.40,0,0),w)
		_toward(feet[i],Vector3(-.12,side*-.12,0),w)
		_aim(i,Vector3(.085,-.245,-.085),Vector3(-.075,-.105,-.285),w)
		if clap > 0.0:
			var beat := .060*absf(sin(breath_clock*4.2+phase))
			_aim(i,Vector3(.075,-.205,-.155),Vector3(-.150+beat,.075,-.200),clap)
	fist = lerpf(fist,.12,maxf(w,clap))
	_finish(0.0)

func _finish(run: float) -> void:
	follow()
	var wind := snappedf(clampf(run*1.1+(.5 if event != "" else 0.0),0,1),.1)
	if wind != flutter:
		flutter = wind
		(outfit.material_override as ShaderMaterial).set_shader_parameter("flutter",wind)

# Secondary joints follow from the posed pivots, then everything is skinned.
# Replays restore the pivots themselves and call this to move the body.
func follow() -> void:
	# The neck carries part of every head turn.
	var nod := head.basis.orthonormalized()
	var neck := Basis.IDENTITY.slerp(nod,.45)
	head.position = THROAT+neck*SKULL
	body.set_bone_pose(3,Transform3D(neck,THROAT))
	# The lower back bends half as far as the chest.
	var chest := torso.basis.orthonormalized()
	body.set_bone_pose(1,Transform3D(Basis.IDENTITY.slerp(chest,.42),torso.position))
	for i in 2:
		var side := i*2-1
		var reach := shoulders[i].basis*Vector3.DOWN
		# Shoulders drop when the arms hang and lift as they rise.
		var raise := -.15+.15*smoothstep(-1.0,-.35,reach.y)+smoothstep(-.35,1.0,reach.y)*.46
		var protract := clampf(-reach.z,-.6,1.0)*.17
		var clavicle := Basis.from_euler(Vector3(0,side*protract,side*raise))
		var root := Vector3(CLAVICLE.x*side,CLAVICLE.y,CLAVICLE.z)
		shoulders[i].position = root+clavicle*(Vector3(ARM.x*side,ARM.y,ARM.z)-root)
		var first := 5+i*7
		body.set_bone_pose(first,Transform3D(clavicle,root))
		_pose(first+3,Vector3(-.10+.12*fist,0,0))
		_pose(first+4,Vector3(-1.18*fist,0,0))
		_pose(first+5,Vector3(-1.30*fist,0,0))
		_pose(first+6,Vector3(-.42*fist,0,0))
		# Toes stay flat while the heel rolls off the ground.
		_pose(19+i*4+3,Vector3(roll[i]*.55,0,0))
	for index in pivots.size():
		body.set_bone_pose(drives[index],pivots[index].transform)

func _pose(index: int, angles: Vector3) -> void:
	var rest := rests[index]
	body.set_bone_pose(index,Transform3D(rest.basis*Basis.from_euler(angles),rest.origin))

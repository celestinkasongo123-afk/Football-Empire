extends Node3D
const EyeHair := preload("res://world/eye_hair.gd")

# Joint origins and limb lengths in metres. Local forward is -Z.
# Visual scale and stunt offsets never affect match heading or collision tests.
# Sixteen plain pivots are posed by gait and action code. The remaining bones
# (spine, neck, clavicles, hands and toes) are derived from them every frame.
const Hands := preload("res://world/hand_rig.gd")
const Contours := preload("res://world/body_contours.gd")
const Look := preload("res://world/athlete_look.gd")
const Kits := preload("res://game/kits.gd")
const Motion := preload("res://world/motion.gd")
const Contact := preload("res://world/boot_contact.gd")
const RunningForm := preload("res://world/running_form.gd")
const Stride := preload("res://world/stride.gd")
const Suit := preload("res://world/suit.gd")
const HIP := .978
const THIGH := .4406
const SHIN := .4685
const ANKLE := Contact.STUD
const REACH := .9035
const CLAVICLE := Vector3(.024,.4172,-.0314)
const ARM := Vector3(.1985,.3850,-.0263)
const THROAT := Vector3(0,.4955,-.0194)
const SKULL := Vector3(0,.1017,-.0362)

const Heading := preload("res://world/heading.gd")
const Trickery := preload("res://world/trickery.gd")
const DURATIONS := {
	"lunge": .93, "reach": 1.07, "poke": .56, "hook": .56, "slide": 1.70, "hurdle": 1.0, "hop": .70, "dive": 1.95, "catch": 0.95,
	"celebrate": 1.85, "header": .95, "flickon": .95, "nod": .80, "plunge": 2.10, "volley": .97, "throw": 0.85, "scissor": 1.80,
	"instep": 1.0, "strike": 1.10, "finesse": .90, "inside": .52, "outside": .52, "cross": 1.0, "heel": .52,
	"receive": .56, "control": .54, "cushion": .46, "chest": .66, "flick": .62, "fall": 2.45, "tumble": 2.10, "stumble": 1.10, "stumble2": .97, "hurt": 1.5, "innocent": 1.55, "sorry": 1.4, "argue": 1.45,
	"disappointed": 1.64, "relief": 1.55, "jump": .95, "call": .95,
	"rest": 4.2, "bent": 4.6, "wipe": 1.5, "clap": 2.1, "point": 1.9, "loosen": 2.2, "sleeve": 1.9,
	"stepover": .56, "feint": .44, "drag": .60, "roll": .44, "trick": .60,
	"claim": 1.10, "leap": 1.05, "hurl": 1.05, "direct": 7.4, "place": 2.05, "spin": .92,
	"approach": .7667, "stretch": 1.95, "fly": 2.45, "block": 2.10, "smother": 2.0, "scoop": 1.25, "bowl": 1.25, "punt": .95, "beaten": 2.6
}
# Seconds from the start of a kick, with its backswing, to the moment the ball is met.
const HITS := {"instep":.300,"strike":.325,"cross":.226,"finesse":.233,"inside":.153,"outside":.153,"volley":.133,"heel":.20,"lunge":.367,"reach":.267,"poke":.20,"hook":.20,"header":Heading.HIT,"flickon":Heading.HIT,"jump":Heading.HIT,"nod":.30,"plunge":.34}
# Actions played from a recording: clip, end of the blend in and start of the
# blend out as shares of the action, sideways travel that is kept.
const TAKES := {
	"instep":["instep",.09,.62,0.0], "strike":["strike",.08,.64,0.0], "approach":["approach",.16,.999,0.0], "cross":["cross",.09,.58,0.0], "finesse":["finesse",.10,.60,0.0],
	"inside":["inside",.14,.62,0.0], "outside":["inside",.14,.62,0.0],
	"receive":["receive",.20,.55,0.0], "control":["control",.18,.60,0.0], "cushion":["cushion",.22,.60,0.0], "flick":["flick",.14,.60,0.0],
	"volley":["volley",.10,.60,0.0], "scissor":["scissor",.05,.88,0.0], "throw":["throw",.06,.60,0.0],
	"lunge":["lunge",.12,.54,0.0], "reach":["reach",.10,.42,0.0], "poke":["poke",.20,.58,0.0], "hook":["poke",.20,.58,0.0],
	"hurdle":["hurdle",.12,.84,0.0], "hop":["hop",.16,.76,0.0], "stumble":["stumble",.12,.84,0.0], "stumble2":["stumble2",.12,.84,0.0], "hurt":["hurt",.12,.90,0.0],
	"slide":["slide",.05,.90,0.0], "fall":["fall",.05,.90,0.0], "tumble":["tumble",.05,.88,0.0], "plunge":["tumble",.06,.88,0.0], "nod":["header",.14,.60,0.0], "dive":["dive",.05,.86,.34],
	"stretch":["stretch",.05,.86,.34], "fly":["fly",.05,.88,.36], "block":["block",.06,.88,.42], "smother":["smother",.06,.86,.42], "scoop":["scoop",.10,.76,0.0],
	"bowl":["bowl",.06,.66,0.0], "punt":["punt",.08,.55,0.0], "beaten":["beaten",.12,.86,0.0],
	"catch":["catch",.12,.70,0.0], "claim":["claim",.10,.74,0.0], "leap":["leap",.08,.76,0.0], "hurl":["hurl",.08,.62,0.0],
	"direct":["direct",.06,.93,0.0], "place":["place",.04,.88,0.0], "spin":["spin",.10,.86,0.0]
}
const KICKS := ["instep","strike","finesse","inside","outside","cross","volley","punt","heel"]
const TOUCHES := ["receive","control","cushion","flick"]
# Going for somebody else's ball. The foot is led to it like in a kick.
const CHALLENGES := ["lunge","reach","poke","hook"]
# Saves that end on the ground, and everything else that does.
const DIVES := ["dive","stretch","fly","block","smother"]
const LYING := ["slide","fall","tumble","plunge","hurt","dive","stretch","fly","block","smother","scissor"]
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
var eye_hair: ShaderMaterial
var whiskers := Vector3.ZERO	# the expression the beard follows
const Tailoring := preload("res://world/tailoring.gd")
var tailoring := Vector4i.ZERO
var extensions: MeshInstance3D
var outfit: MeshInstance3D
var limb_surface: MeshInstance3D
var worn_build := -1
var hair: MeshInstance3D
const Groom = preload("res://world/groom.gd")
const Drape = preload("res://world/drape.gd")
# Each match player starts with the lighter head. Only a player framed closely
# ever needs to keep a second sculpt and the hair rooted to it.
var base_head := {}
var close_head := {}
var close_up := false
var close_kit := false
var face_pulls := []
var face_uid := ""
var beard_style := 0
var strands := []	# strips of hair, see groom.gd
var mane := 0.0	# how much of the hair swings
var trail := Vector3.ZERO	# where its ends are, away from rest, in the world
var hair_sway := Vector3.ZERO
var hair_gust := Vector2.ZERO
var overdue := 0.0	# seconds since cloth and hair have moved
var odd := false
var drape := Drape.new()	# the weight of the cloth
var trail_speed := Vector3.ZERO
var crown_at := Vector3.INF	# where the head was, and how fast it moved
var crown_speed := Vector3.ZERO
var look := {}
var strip := {}
var number_text := ""
const Response := preload("res://world/player_response.gd")
var response := Response.new()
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
			clip.blend_shape_track_insert_key(track,time,1.0 if time in [2.68,6.85] else .132)
		eye_library = AnimationLibrary.new()
		eye_library.add_animation("blink",clip)
	var animation := AnimationPlayer.new()
	body.add_child(animation)
	animation.add_animation_library("",eye_library)
	animation.mixer_applied.connect(_eye_detail)
	animation.play("blink")
	# A still photo may use the very first frame. Start between blinks.
	animation.seek(fposmod(own_clock,1.75),true)

func _expression(delta: float, run: float) -> void:
	# x: pleasure, y: effort, plus how far the mouth opens.
	var air := response.inhale(breath_clock)
	var preview := cinematic and not response.sample.is_empty()
	var feeling := response.sample if preview else event
	var beat := .21+.12*sin(own_clock*5.0) if preview else elapsed
	response.react(feeling,beat,talking,own_clock,air,delta)
	if not cinematic and worn_build >= 0:
		if not event.is_empty() and is_inside_tree():
			response.ground(event,elapsed,knees,global_position.y,event == "celebrate" and celebration == KNEES)
		response.apply(face.material_override,limb_surface.material_override,outfit.material_override)

	var target := Vector2(.25 if cinematic else .08*(1-run),.3*run+.24*guard_weight+.16*response.exertion)
	var open := .055*run+.135*air+.075*response.exertion
	match feeling:
		"celebrate":
			# A grin that shows the upper teeth. Wider looks like a mask.
			target = Vector2(.76,-.4)
			open = .11+.2*(1.0-smoothstep(.32,.89,beat))
		"call","direct","innocent":
			target = Vector2(.03,.39)
			open = .09+.22*absf(sin(beat*10.0))
		"relief","catch","claim","leap","scoop":
			target = Vector2(.6,-.3)
			open = .06
		"argue":
			target = Vector2(-.3,1)
			open = .135+.19*absf(sin(beat*12.0))
		"fall","tumble","slide","hurt":
			target = Vector2(-.3,1)
			open = .16+.12*(1.0-smoothstep(.15,.85,beat))
		"bent":
			target = Vector2(-.15,.25)
			open = .14+.05*sin(own_clock*4.6)
		"clap","point":
			target = Vector2(.0,.45)
			open = .07+.17*absf(sin(beat*9.0))
		"disappointed","beaten","sorry":
			target = Vector2(-.6,-.5)
			open = 0.0
		"instep","strike","finesse","volley","scissor","header","dive","stretch","fly","block","smother","cross","punt","throw","stumble","stumble2","lunge","reach","poke","hook","hurdle":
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
		var now := Vector3(maxf(0,mood.x),maxf(0,mood.y),shout)
		if not now.is_equal_approx(whiskers):
			whiskers = now
			(beard.material_override as ShaderMaterial).set_shader_parameter("mood",now)
	if not cinematic:
		# Quick closure and a slower return, independent of sprint cadence.
		var t := fposmod(own_clock,8.6)
		var blink := smoothstep(2.4,2.47,t)*(1.0-smoothstep(2.49,2.62,t))
		blink += smoothstep(6.70,6.77,t)*(1.0-smoothstep(6.79,6.94,t))
		var squint := .115+.12*maxf(0.0,mood.y)+.08*maxf(0.0,mood.x)+.11*maxf(0.0,eye_target.y)
		squint += .08*response.exertion+.1*response.reaction.x+.11*response.reaction.w
		if event in ["fall","hurt","tumble"]:
			blink = maxf(blink,smoothstep(.12,.27,elapsed)*(1.0-smoothstep(.38,.68,elapsed)))
		face.set_blend_shape_value(0,lerpf(squint,1.,blink))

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
	pointing = 0.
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
	head_pitch = 0.0
	eye_target = Vector2.ZERO
	gaze = Vector3.INF
	tired = 0.0
	cradle_weight = 0.0
	aim_yaw = 0.0
	forward_weight = 1.0
	flutter = 0.0
	response = Response.new()
	mood = Vector2.ZERO
	shout = 0.0
	direction = Vector2.UP
	locomotion(false,false)
	gait_speed = 0.0
	wish = Vector3.INF
	wish_yaw = INF
	row = -1
	beat = 0.0
	pace_match = 1.0
	think = 0.0
	asked = Vector2.ZERO
	asked_yaw = 0.0
	yaw_speed = 0.0
	moving = false
	jolt = false
	shown = []
	ease_time = 9.0
	_reset_contact()
	sway_lean = Vector2.ZERO
	last_pace = Vector2.ZERO
	knock = Vector2.ZERO
	knock_speed = Vector2.ZERO
	touch_at = Vector3.INF
	touch_foot = -1
	leg_used = kicking_leg
	tempo = 1.0
	stay_down = false
	duel = 0.0
	duel_weight = 0.0

	var height := clampf(float(profile.get("height_cm",182)),145,220)
	var weight := clampf(float(profile.get("weight_kg",Look.estimated_weight(height) if profile.has("uid") else 76)),40,140)
	var shape := Look.physique(profile)
	var build: Vector4 = Look.BUILDS[shape]
	# Body volume is approximately proportional to mass at equal density.
	var width := clampf(sqrt((weight/76.0)/(height/182.0)),.8,1.24)
	body = Skeleton3D.new()
	body.name = "Body"
	# The scanned build is slightly heavier than the 76 kg reference.
	body.scale = Vector3(width*.955*build.x,height/182.0,width*.955*build.y)
	# Between two steps of the match only the whole figure glides on. Joints and hair keep
	# the same moment as the skin.
	body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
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
	run_style = RunningForm.resolve(profile,seed_id)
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
	worn_build = -1 if strip.has("suit") or profile.get("spectator",false) else shape
	number_text = str(profile.get("shirt",number))
	var feature := clampi(int(profile.get("beard",profile.get("face",Look.whiskers_for(who,int(profile.get("age",26)))))),0,Look.WHISKERS.size()-1)
	var surname := str(profile.get("name","")) if strip.names else ""
	match int(profile.get("print_name",0)):
		1: surname = surname.strip_edges().get_slice(" ",0)
		2: surname = ""
	band = null
	tailoring = Tailoring.settings(profile,keeper) if worn_build >= 0 and not profile.has("civil") else Vector4i.ZERO
	extensions = null
	var wrist := clampi(int(profile.get("wrist",accessory if accessory < 3 else 0)),0,2)
	var fabric := Look.kit_material(strip,boots_index,number_text,surname)
	fabric.set_shader_parameter("waist_ease",build.w)
	fabric.set_shader_parameter("shirt_fit",tailoring.x)
	fabric.set_shader_parameter("tucked",tailoring.z == 1)
	fabric.set_shader_parameter("sleeve_length",tailoring.w)
	fabric.set_shader_parameter("wrist_tape",wrist)
	fabric.set_shader_parameter("ankle_tape",Look.ankle_tape(profile,seed_id))
	fabric.set_shader_parameter("raised_laces",cinematic and worn_build >= 0)
	fabric.set_shader_parameter("boot_style",Look.boot_style(profile,seed_id))
	if profile.has("boot_tone"):
		fabric.set_shader_parameter("boot",Color(Look.BOOT_COLOURS[int(profile.boot_tone)%16]))
		fabric.set_shader_parameter("boot_accent",Color(Look.BOOT_COLOURS[int(profile.get("boot_accent",1))%16]))
	if strip.has("suit"):
		var wool := Suit.material(strip.suit,look)
		for key in Suit.parts(strip.suit):
			var part := _dress(key.capitalize().replace(" ",""),Look.mesh(key),wool)
			if key == "suit": outfit = part
	else:
		if profile.has("civil"):
			# Everyday clothes: a T-shirt, long trousers and shoes.
			fabric.set_shader_parameter("civil",true)
			var wool := Suit.material({"trousers":0,"cloth":0,"shoes":int(profile.civil.get("shoes",0))})
			wool.set_shader_parameter("legs_only",true)
			wool.set_shader_parameter("trousers",Color(profile.civil.legs))
			for key in ["suit","suit_shoes"]: _dress("Civil_"+key,Look.mesh(key),wool)
		outfit = _dress("Kit",Tailoring.outfit(shape,cinematic and worn_build >= 0,tailoring),fabric)
		if tailoring.w > 0:
			extensions = _dress("Sleeves",Tailoring.sleeves(tailoring.w == 2,cinematic),fabric)
	var shine := .26 if cinematic else .55
	var style: Dictionary = Look.STYLES[look.hair]
	face_uid = str(profile.get("uid",""))
	face_pulls = Look.proportions(profile)
	beard_style = feature
	whiskers = Vector3.ZERO
	close_up = false
	close_kit = cinematic and worn_build >= 0
	close_head = {}
	base_head = {}
	base_head = _make_head(cinematic)
	face = _dress("Face",base_head.skull,Look.head_material(look,feature,shine))
	eye_hair = base_head.eyes
	hair = base_head.hair
	beard = base_head.beard
	strands = base_head.strands
	set_process(not cinematic and not profile.get("spectator",false) and DisplayServer.get_name()!="headless")
	var sleeve: Color = strip.get("arms",strip.shirt if strip.pattern not in Look.CONTRAST_SLEEVES else strip.trim)
	var limbs := Look.limb_material(look,3 if tailoring.w > 0 else wrist,sleeve,shine)
	if not cinematic:
		for material: ShaderMaterial in [face.material_override,limbs,fabric]:
			material.set_shader_parameter("field_bounce",.115)
	limbs.set_shader_parameter("hands_only",strip.has("suit"))
	limbs.set_shader_parameter("definition",build.z)
	if not keeper and worn_build >= 0 and Tailoring.mittens(profile): limbs.set_shader_parameter("mittens",true)
	limbs.set_shader_parameter("high_socks",tailoring.y == 2)
	if profile.has("civil"):
		limbs.set_shader_parameter("legs_off",true)
	if profile.get("spectator",false) or profile.get("trousers",false):
		limbs.set_shader_parameter("trousers",true)
		limbs.set_shader_parameter("trouser_color",strip.shorts)
	var skin_mesh := Look.mesh("limbs")
	if not strip.has("suit") and not profile.get("spectator",false):
		skin_mesh = Contours.mesh(skin_mesh,false,shape,cinematic)
	limb_surface = _dress("Limbs",skin_mesh,limbs)
	if keeper:
		_dress("Gloves",Look.mesh("gloves"),fabric)
	mane = style.get("loose",0.0)
	hair_sway = Vector3.ZERO
	trail = Vector3.ZERO
	trail_speed = Vector3.ZERO
	crown_at = Vector3.INF
	drape.still()
	var band := int(profile.get("headband",0))
	if band > 0:
		var elastic := MeshInstance3D.new()
		elastic.name = "Headband"
		elastic.mesh = Look.mesh("headband")
		elastic.material_override = Look.headband_material([Color.WHITE,Color.WHITE,Color("16181f"),strip.shirt,Color("d2202f")][clampi(band,0,4)])
		# Longer hair is worn under the band, not through it.
		if style.has("groom") and style.get("trim",1.0) > .9: elastic.scale = Vector3(1.09,1,1.10)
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
		if not keeper: Hands.fit(body,limb_surface)
		_blink_clip()
	animate(0,0,false)

func _make_head(detailed: bool) -> Dictionary:
	var style: Dictionary = Look.STYLES[look.hair]
	var skull := Look.sculpt("face" if detailed else "head",look.face,face_pulls,style.has("line_up"),face_uid)
	var kind: Dictionary = Look.WHISKERS[beard_style]
	var facial_hair: MeshInstance3D
	if kind.has("length"):
		facial_hair = Groom.beard(skull,detailed,kind.length+kind.get("chin",0.0),func(material): Look.beard_look(material,look,beard_style))
		head.add_child(facial_hair)
		if not detailed: facial_hair.visibility_range_end = 26.0
	var cut := MeshInstance3D.new()
	cut.name = "Hair" if base_head.is_empty() else "CloseHair"
	var strips := []
	if style.has("groom"):
		strips = Groom.dress(cut,style.groom,detailed,func(material,_kind): Look.groom_look(material,look))
	var eyes: ShaderMaterial
	if detailed:
		eyes = EyeHair.fit(cut,skull,Look.mesh("face0"),Look.image("head_masks.png"),Look.brow_tone(look),look.brows)
	head.add_child(cut)
	return {"eyes":eyes,"skull":skull,"beard":facial_hair,"hair":cut,"strands":strips}

func _process(_delta: float) -> void:
	if not head or not is_visible_in_tree(): return
	var camera := get_viewport().get_camera_3d()
	if camera: frame_detail(camera)

# Approximate projected head height as a fraction of the frame. A zoom lens
# can see a face from further away. Use separate entry and exit thresholds.
func frame_detail(camera: Camera3D) -> void:
	if cinematic: return
	var near := false
	var footwear := false
	if Groom.quality>0:
		var extent := camera.size
		var perspective := camera.projection != Camera3D.PROJECTION_ORTHOGONAL
		var cone := 2.0*tan(deg_to_rad(camera.fov)*.5)
		if perspective: extent = camera.global_position.distance_to(head.global_position)*cone
		near = extent < (5.0 if close_up else 3.7) and camera.is_position_in_frustum(head.global_position)
		if not near and worn_build >= 0 and extent < 5.0:
			for foot in feet:
				var at: Vector3 = foot.global_transform*Vector3(0,-.03,-.065)
				var span := camera.global_position.distance_to(at)*cone if perspective else camera.size
				if span < (2.8 if close_kit else 2.1) and camera.is_position_in_frustum(at):
					footwear = true
					break
	if worn_build >= 0 and close_kit != (near or footwear):
		close_kit = near or footwear
		outfit.material_override.set_shader_parameter("raised_laces",close_kit)
		outfit.mesh = Tailoring.outfit(worn_build,close_kit,tailoring)
		if extensions: extensions.mesh = Tailoring.sleeves(tailoring.w == 2,close_kit)
	if near==close_up: return
	face.material_override.set_shader_parameter("glance",eye_target if near else Vector2.ZERO)
	close_up = near
	if not near: limb_surface.material_override.set_shader_parameter("flex",Vector3.ZERO)
	if worn_build>=0:
		limb_surface.mesh = Contours.mesh(Look.mesh("limbs"),false,worn_build,near)
	if not keeper:
		if worn_build<0: limb_surface.mesh = Look.mesh("limbs")
		if near:
			Hands.fit(body,limb_surface)
		else:
			limb_surface.skin = Look.binds()
		# Restore the matching thumb on the frame the camera changes.
	follow()
	if near and close_head.is_empty(): close_head = _make_head(true)
	var chosen := close_head if near else base_head
	hair.hide()
	if beard: beard.hide()
	eye_hair = chosen.eyes
	hair = chosen.hair
	hair.show()
	strands = chosen.strands
	if mane > 0.0: _swing(hair_sway)
	beard = chosen.beard
	if beard:
		beard.show()
		beard.material_override.set_shader_parameter("mood",whiskers)
	# Setting a new mesh resets the blink, smile, focus and mouth weights.
	var expression := PackedFloat32Array()
	for i in Look.EXPRESSIONS.size(): expression.append(face.get_blend_shape_value(i))
	face.mesh = chosen.skull
	for i in expression.size(): face.set_blend_shape_value(i,expression[i])
	_eye_detail()

func _eye_detail() -> void:
	if not eye_hair:
		face.material_override.set_shader_parameter("reaction",Vector4.ZERO)
		face.material_override.set_shader_parameter("expression",Vector4.ZERO)
		return
	var pose := Vector4(face.get_blend_shape_value(0),face.get_blend_shape_value(1),
		face.get_blend_shape_value(2),face.get_blend_shape_value(3))

	face.material_override.set_shader_parameter("skull_frame",pelvis.basis*torso.basis*head.basis)
	face.material_override.set_shader_parameter("reaction",response.reaction)
	eye_hair.set_shader_parameter("reaction",response.reaction)
	if beard: beard.material_override.set_shader_parameter("reaction",response.reaction)
	eye_hair.set_shader_parameter("expression",pose)
	face.material_override.set_shader_parameter("expression",pose)

func kit_neck() -> int:
	return int(strip.get("neck",0))

# Resolved colours for this shirt, including keeper strips and legible inks.
func _strip(team: int, kit: Dictionary) -> Dictionary:
	var out := {"shirt":kit.get("shirt",Color("1751ff" if team == 0 else "ff590c")),
		"shorts":kit.get("shorts",Color("edf3ff" if team == 0 else "182239")),
		"trim":kit.get("trim",Color.WHITE if team == 0 else Color("10172b")),
		"pattern":kit.get("pattern","chevron"),"club":int(kit.get("club",team if kit.is_empty() else -1)),
		"names":bool(kit.get("names",true)),"bare":bool(kit.get("bare",false)),"chest":bool(kit.get("chest",true)),"plain":bool(kit.get("plain",false)),"cut":int(kit.get("cut",-1))}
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
var band: ShaderMaterial

## The captain's armband on the left sleeve.
func armband(tint := Color("ffd23c")) -> void:
	if worn_build < 0: return
	band = outfit.material_override
	band.set_shader_parameter("captain",true)
	band.set_shader_parameter("band_color",tint)

func release_band() -> void:
	if band: band.set_shader_parameter("captain",false)
	band = null

## Seconds an action takes for this player.
func length(kind: String) -> float:
	if kind == "celebrate":
		if DANCES.has(celebration): return DANCES[celebration][1]
		if celebration == KNEES: return 2.6
	if kind == "trick" and not trick.is_empty(): return Trickery.Moves.span(trick.id)+Trickery.OUT
	return DURATIONS[kind]
var trick := {}	# the skill move that is being played, see trickery.gd
var run_style := 0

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
var rest_clip := "sway"	# and how they stand when nothing happens
var stance := ""	# which of the two it is right now
var at_rest := false
var loose := false	# play has stopped
var own_clock := 0.0
# Set by the match: what they look at, and how tired they are.
var gaze := Vector3.INF
var tired := 0.0
var head_turn := 0.0
var head_pitch := 0.0
var eye_target := Vector2.ZERO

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
	taste = Vector4(g.call(.012),g.call(.012),g.call(.012),g.call(.012))
	rest_clip = ["sway","lean","wait"][dice.randi()%3]

func action(kind: String, side := 1.0) -> void:
	if not DURATIONS.has(kind):
		return
	if event != "":
		jolt = not shown.is_empty()
	event = kind
	response.landed = false
	# Without notice a kick starts where the ball is met. prepare() gives it a backswing.
	elapsed = HITS.get(kind,0.0) if kind != "punt" else 0.0
	if elapsed > 0: jolt = not shown.is_empty()
	aim_yaw = 0.0
	lateral = -1.0 if side < 0.0 else 1.0
	leg_used = kicking_leg
	tempo = 1.0

## Ends what somebody does in passing, from where it is now.
func let_go() -> void:
	var span: float = DURATIONS[event]
	var t := elapsed/span
	if tempo > 1.0: return	# on the way already
	# The way out takes longer than the way in. Same height of the arms on both.
	if t < .64: elapsed = span*(.64+.36*(1.0-clampf(t/.22,0.0,1.0)))
	tempo = maxf(1.0,(span-elapsed)/.42)	# and under half a second

## A kick that meets the ball in `lead` seconds. `angle` is the way it goes, seen from
## where the player faces, `leg` 0 for the left and 1 for the right foot.
func prepare(kind: String, lead: float, angle: float, leg := -1) -> void:
	action(kind)
	elapsed = maxf(0.0,HITS.get(kind,0.0)-lead)
	jolt = not shown.is_empty()
	aim_yaw = angle
	if leg >= 0: leg_used = leg
	touch_at = Vector3.INF
	touch_foot = -1

## A push from somebody: `way` in the space of the pitch, in metres per second.
func shove(way: Vector3) -> void:
	var local := basis.inverse()*way
	knock_speed += Vector2(local.x,local.z).limit_length(4)*1.1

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
var pointing := 0.
var flutter := 0.0
var cloth_phase := 0.0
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
# Arms held in a certain way by somebody else, for signals: direction of the upper and the
# lower arm for the right side, and how much they count.
var arm_pose := [[Vector3.DOWN,Vector3.DOWN],[Vector3.DOWN,Vector3.DOWN]]
var arm_weight := [0.0,0.0]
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

# ---- running after real movement ----
# Set by the match: the speed somebody is heading for and the way they turn to, both in
# the space of the pitch. Without them the present movement simply goes on.
var wish := Vector3.INF
var wish_yaw := INF
var row := -1	# moment of the library that plays, see stride.gd
var beat := 0.0	# way to the next one
var pace_match := 1.0
var think := 0.0	# seconds until the next look at the library
var asked := Vector2.ZERO	# what the last look was for
var asked_yaw := 0.0
var moving := false
var ahead_path := PackedVector4Array([Vector4.ZERO,Vector4.ZERO,Vector4.ZERO])
var taste := Vector4.ZERO	# everybody likes other steps
var yaw_speed := 0.0
# Every sudden change of the pose is spread over a moment.
var jolt := false
var ease_time := 9.0
var ease_turns: Array[Quaternion] = []	# how far the last pose was from the new one, and how fast it moved
var ease_rates: Array[Quaternion] = []
var ease_hips := Vector3.ZERO
var ease_hips_rate := Vector3.ZERO
var shown: Array[Quaternion] = []	# the pose of the last picture
var shown_hips := Vector3.ZERO
var older: Array[Quaternion] = []	# and of the one before
var older_hips := Vector3.ZERO
var fresh: Array[Quaternion] = []	# the first picture of a new movement
var fresh_hips := Vector3.ZERO
# Feet stay where they were put down.
var pinned: Array[bool] = [false,false]
var pins: Array[Vector3] = [Vector3.ZERO,Vector3.ZERO]
var slip: Array[Vector3] = [Vector3.ZERO,Vector3.ZERO]
var planted := 0	# 1 left, 2 right: feet that carry weight
const STEP := .26	# seconds of a small step while standing
var shuffle: Array[float] = [-1.0,-1.0]	# what is left of one
var stance_drop := 0.0
var still := 0.0	# seconds without going anywhere
# The body leans against its own acceleration and gives way when it is hit.
var sway_lean := Vector2.ZERO
var last_pace := Vector2.ZERO
var knock := Vector2.ZERO
var knock_speed := Vector2.ZERO
# The ball at the feet: where it will be touched and in how many seconds.
var touch_at := Vector3.INF
var touch_in := -1.0
var touch_foot := -1
var touch_way := Vector3.ZERO	# where the ball goes from there
var leg_used := 1
var flipped := false	# the recording plays as in a mirror
var tempo := 1.0	# plays a movement faster or slower
var stay_down := false	# hurt: does not get up again for now
# Shoulder to shoulder with somebody: on the left below zero, on the right above.
var duel := 0.0
var duel_weight := 0.0
func scroll_floor(yaw: float,distance: float) -> void:
	var change := Basis(Vector3.UP,yaw)
	for i in 2:
		if pinned[i]: pins[i] = change*pins[i]+basis.z*distance
		slip[i] = change*slip[i]
	if touch_at.is_finite():
		touch_at = change*touch_at
		touch_way = change*touch_way

func _reset_contact() -> void:
	pinned = [false,false]
	slip = [Vector3.ZERO,Vector3.ZERO]
	shuffle = [-1.0,-1.0]
	roll = [0.0,0.0]
	stance_drop = 0.0
	still = 0.0

## Nobody sees them, so they are only moved about. See game/ahead.gd.
var asleep := false

func animate(speed: float, delta: float, kicking: bool) -> void:
	if asleep:
		event = ""
		return
	var local := basis.inverse()*(position-last_position)
	if local.length_squared() > 2.0:
		# Put somewhere else, not walked there.
		_reset_contact()
		local = Vector3.ZERO
	if local.length_squared() > .000001 and speed > .1:
		direction = direction.lerp(Vector2(local.x,local.z).normalized(),1-exp(-18*delta))
	var yaw_rate := angle_difference(last_yaw,rotation.y)/maxf(.001,delta)
	if absf(yaw_rate) > 24: yaw_rate = 0.0	# put down facing another way, not turned
	turn = move_toward(turn,clampf(yaw_rate/6,-1,1),delta*6)
	yaw_speed = lerpf(yaw_speed,yaw_rate,1-exp(-14*delta))
	last_position = position
	last_yaw = rotation.y
	lean = lerpf(lean,clampf((speed-gait_speed)/1.5,-1,1),1-exp(-8*delta))
	gait_speed = move_toward(gait_speed,speed,40*delta)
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
	# Portraits and people who only stand around keep their own poses.
	var free := gait_speed > .1 or moving or not cinematic and not at_ease
	if free:
		if row < 0: Stride.load_library()
		natural = 0.0
	elif row >= 0:
		row = -1
		jolt = not shown.is_empty()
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
	response.advance(delta,run,tired,cinematic or worn_build < 0)
	breath_clock += delta*(2.0+response.exertion*3.85)
	if kicking and not striking and event == "":
		action("instep")
	striking = kicking
	if free: _matched(run,delta)
	else:
		planted = 0
		if natural < .998: _solved(run,stride,cadence)
		if natural > .002: _recorded(natural,stride,run,gait,off,delta)
	_carry(delta)
	pointing = 0.
	fist = lerpf(fist,.16 if keeper else clampf(.34+.42*grip+.22*run,0,.92),1-exp(-6*delta))
	if event != "":
		# Someone who has to run again gets up faster.
		var hurry := smoothstep(1.2,3.5,gait_speed) if (event in LYING and event != "slide" or event in ["claim","catch","scoop"]) and elapsed > .45 and tempo == 1.0 and not stay_down else 0.0
		elapsed += delta*(1+1.5*hurry)*tempo
		if stay_down and (event == "fall" and elapsed > 1.22 or event == "tumble" and elapsed > .95 or event == "hurt" and elapsed > 1.2):
			# Still on the ground, holding on to where it hurts.
			if event != "hurt": action("hurt")
			else: elapsed = .25
		var t: float = elapsed/length(event)
		if t >= 1.0:
			event = ""
		else:
			_overlay(t)
	# Interpolating joint angles during the return from a kick can extend
	# a leg below the grass. Resolve the shortfall before skinning.
	if event in KICKS or event in TOUCHES:
		# The standing foot carries everything around the moment of contact.
		var since: float = elapsed-HITS.get(event,length(event)*.35)
		planted = 1 << (1-leg_used) if since > -.12 and (since < .16 or gait_speed < 1.4) else 0
	elif event in CHALLENGES or event in ["stumble","stumble2","hurdle","hop"]:
		planted = _stands(Motion.clip(TAKES[event][0]))
		if event in CHALLENGES and elapsed < HITS[event]+.05: planted &= ~(1 << leg_used)
	elif event in ["claim","leap","throw","hurl","bowl","spin","header","flickon","jump"]: planted = 0
	elif not moving and (TAKES.has(event) or event == "celebrate" and DANCES.has(celebration)):
		planted = _stands(Motion.clip(TAKES[event][0] if event != "celebrate" else DANCES[celebration][0]))
	_settle(delta)
	var upright := event not in LYING and not (event == "celebrate" and celebration == KNEES)
	if free:
		_ground(delta,upright)
	elif upright:
		var lowest := INF
		for i in 2:
			lowest = minf(lowest,(pelvis.transform*thighs[i].transform*knees[i].transform*feet[i].position).y)
		pelvis.position.y += maxf(0,ANKLE-lowest)
	_expression(delta,run)
	# Cloth and hair swing. From the stands every other frame is enough.
	overdue += delta
	odd = not odd
	var settle := close_kit or close_up or cinematic or odd
	if settle and worn_build >= 0 and is_inside_tree():
		drape.step([pelvis.global_position,thighs[0].to_global(Vector3(0,-.20,0)),thighs[1].to_global(Vector3(0,-.20,0)),elbows[0].global_position,elbows[1].global_position],body.global_basis.inverse(),overdue,cinematic)
	_finish(run)
	if settle:
		if mane > 0: _trail_hair(overdue)
		overdue = 0.0

# The feet that carry weight in the recording that plays right now.
func _stands(clip: Dictionary) -> int:
	var at: int = clampi(int(elapsed/length(event)*(clip.count-1)),0,clip.count-1)
	var both: int = clip.stands[at] if clip.stands.size() > at else 0
	return (both >> 1)|((both & 1) << 1) if flipped else both

## The moment of a recording that suits where this player is going.
func _matched(run: float, delta: float) -> void:
	var size := body.scale.y
	var pace := Vector2(direction.x,direction.y)*(gait_speed/size)
	var goal := pace
	if wish.is_finite():
		var there := basis.inverse()*wish
		goal = Vector2(there.x,there.z)/size
	var turning := angle_difference(rotation.y,wish_yaw) if is_finite(wish_yaw) else yaw_speed*.20
	# A wish counts for one step. In scenes around the match nobody has one.
	wish = Vector3.INF
	wish_yaw = INF
	var busy := maxf(maxf(pace.length(),goal.length()),absf(turning)*.55 if absf(turning) > .5 else 0.0)
	if moving != (busy > (.14 if moving else .34)):
		moving = not moving
		think = 0.0
		row = -1
		jolt = not shown.is_empty()
	if blend_a.is_empty():
		blend_a.resize(Motion.JOINTS)
		blend_b.resize(Motion.JOINTS)
	if not moving:
		# A goalkeeper drops into the set position when play comes near.
		planted = 3
		# Nobody stays ready to run while the ball is far away or play has stopped.
		if not TAKES.has(event) and event != "celebrate": at_rest = loose or still > .7 and not carrying and not guarding and (not gaze.is_finite() or gaze.distance_to(position) > (16.0 if at_rest else 20.0))
		var way: String = "guard" if keeper and watch > .5 else rest_clip if at_rest else calm
		if way != stance:
			stance = way
			jolt = not shown.is_empty()
		var rest := Motion.sample(Motion.clip(way),(breath_clock+own_clock)*15,true,kicking_leg == 0,blend_a)
		pelvis.position = rest if way == rest_clip else Vector3(0,rest.y,0)
		for i in Motion.JOINTS: pivots[i].quaternion = blend_a[i]
		if way == rest_clip:
			# The weight shifts, but the eyes stay level.
			var crown := pelvis.basis*torso.basis*head.basis*Vector3.UP
			head.basis = Basis(Vector3.BACK,asin(clampf(crown.x,-1,1))*.85)*head.basis
	else:
		think -= delta
		var news := (goal-asked).length()+absf(turning-asked_yaw)*.8
		if row < 0 or think <= 0 or Stride.follow[row] < 0 or news > 1.6 and think < .10:
			think = .13+.03*sin(own_clock*9.0)
			asked = goal
			asked_yaw = turning
			for k in 3:
				var t := .2*(k+1)
				var late := exp(-t/.24)
				var at := goal*t+(pace-goal)*.24*(1-late)
				var way := turning*(1-exp(-t/.13))
				ahead_path[k] = Vector4(at.x,at.y,-sin(way),-cos(way))
			var next := Stride.find(ahead_path,row if row >= 0 else Stride.standing,taste,.62)
			if next != row:
				# Its neighbours are the same movement a moment earlier or later.
				var near := row >= 0 and Stride.flags[next] == Stride.flags[row] and absi(Stride.frames[next]-Stride.frames[row]) < 4 and Stride.ends[Stride.frames[next]] == Stride.ends[Stride.frames[row]]
				if not near:
					row = next
					beat = 0.0
					if not shown.is_empty():
						jolt = true
		var kind := Stride.flags[row]
		var fast := (kind >> 3)*.2
		var there_pace := Stride.hips[Stride.frames[row]].w*fast
		var fit := clampf(pace.length()/there_pace,.80,1.16) if there_pace > .7 else 1.0
		pace_match = lerpf(pace_match,fit,1-exp(-9*delta))
		beat += delta*Stride.FPS*fast*pace_match
		while beat >= 1.0:
			beat -= 1.0
			var next := Stride.follow[row]
			if next < 0:
				think = 0.0
				beat = .99
				break
			row = next
		_play(kind & 1 == 1)
		_own_style(run)
		RunningForm.pose(self,run)
	_look_around(delta)
	var dip := head_pitch-.08*dribble*run-posture*.35*run+chin-.1*tired*run
	head.basis = Basis.from_euler(Vector3(dip,.22*turn*(1-absf(head_turn))+head_turn*.78,0))*head.basis
	torso.basis = torso.basis*Basis(Vector3.UP,head_turn*.22)

func _play(mirrored: bool) -> void:
	# Four pictures make a curve, so that nothing jerks thirty times a second.
	var first: int = Stride.frames[row]
	var end: int = Stride.ends[first]
	var again: bool = Stride.wraps[first] != end
	var second: int = first+1 if first < end else Stride.wraps[first]
	var third: int = second+1 if second < end else Stride.wraps[second]
	var before: int = first
	if first > 0 and Stride.ends[first-1] == end: before = first-1
	elif again: before = end
	var place := Stride.hips[first].cubic_interpolate(Stride.hips[second],Stride.hips[before],Stride.hips[third],beat)
	pelvis.position = Vector3(-place.x if mirrored else place.x,place.y,place.z)
	first *= Stride.JOINTS
	second *= Stride.JOINTS
	third *= Stride.JOINTS
	before *= Stride.JOINTS
	for i in Stride.JOINTS:
		var from: int = Stride.SWAP[i] if mirrored else i
		var x := Stride.turns[first+from]
		var y := Stride.turns[second+from]
		var w := Stride.turns[before+from]
		var z := Stride.turns[third+from]
		if again:
			# Over the seam of a loop the signs may differ.
			if x.dot(y) < 0:
				y = -y
			if x.dot(w) < 0: w = -w
			if y.dot(z) < 0: z = -z
		var q := x.cubic_interpolate(y,w,z,beat)
		pivots[i].quaternion = (Quaternion(q.x,-q.y,-q.z,q.w) if mirrored else Quaternion(q.x,q.y,q.z,q.w)).normalized()
	planted = Stride.stands[Stride.frames[row]]
	if mirrored: planted = (planted >> 1)|((planted & 1) << 1)

# Arms and shoulders belong to the person, whoever made the recording.
func _own_style(run: float) -> void:
	var share := smoothstep(.15,.75,run)
	var slow: Array[Quaternion] = Motion.clip("jog").mean
	var fast: Array[Quaternion] = Motion.clip("sprint").mean
	var worn := tired*run
	pivots[1].quaternion = slow[1].slerp(fast[1],share).slerp(pivots[1].quaternion,lerpf(1.0,twist,.55*run+.2))
	for i in 2:
		var side := i*2-1
		var n := 3+i*5
		var arm := lerpf(1.0,swing*(1+uneven*side)*(1-.25*worn),.7)
		shoulders[i].quaternion = slow[n+3].slerp(fast[n+3],share).slerp(shoulders[i].quaternion,arm)
		elbows[i].quaternion = slow[n+4].slerp(fast[n+4],share).slerp(elbows[i].quaternion,lerpf(1.0,arm,.6))
		shoulders[i].basis = Basis.from_euler(Vector3(0,side*inward*run,side*flare*(.35+.65*run)))*shoulders[i].basis
		# The faster somebody runs, the more their arms are bent.
		var bent := elbows[i].quaternion.normalized()
		var flex := 2*atan2(bent.x,bent.w)
		var least := lerpf(.28,1.42,smoothstep(.30,.85,run))+elbow*(.25+.5*run)
		elbows[i].quaternion = bent*Quaternion(Vector3.RIGHT,maxf(0,least-flex)*.78)
		feet[i].basis = feet[i].basis*Basis(Vector3.UP,-side*splay)
	torso.basis = torso.basis*Basis.from_euler(Vector3(posture*.55*run-.10*worn-.04*dribble*run,.10*turn,0))

# A new movement takes over the pose and the momentum of the old one, and both fade out
# like a weight on a spring.
const EASE := 13.0
var ease := EASE
func _settle(delta: float) -> void:
	if delta <= 0: return
	if shown.is_empty():
		for list: Array[Quaternion] in [shown,older,ease_turns,ease_rates,fresh]: list.resize(Motion.JOINTS)
		for i in Motion.JOINTS:
			shown[i] = pivots[i].quaternion.normalized()
			older[i] = shown[i]
		shown_hips = pelvis.position
		older_hips = shown_hips
		jolt = false
	if jolt:
		# One picture goes on as before. How fast the new movement is shows in the next one.
		jolt = false
		ease_time = -1.0
		ease = 21.0 if event in KICKS or event in CHALLENGES or event in ["slide","hurdle"] else EASE
		for i in Motion.JOINTS:
			fresh[i] = pivots[i].quaternion.normalized()
			var next := (shown[i]*older[i].inverse()*shown[i]).normalized()
			older[i] = shown[i]
			shown[i] = next
			pivots[i].quaternion = next
		fresh_hips = pelvis.position
		var hips_next := shown_hips*2-older_hips
		older_hips = shown_hips
		shown_hips = hips_next
		pelvis.position = hips_next
		return
	if ease_time < 0:
		for i in Motion.JOINTS:
			ease_turns[i] = _spin_of(shown[i]*fresh[i].inverse())
			var old := _spin_of(shown[i]*older[i].inverse())
			var new := _spin_of(pivots[i].quaternion*fresh[i].inverse())
			ease_rates[i] = (old-new)/delta
		ease_hips = shown_hips-fresh_hips
		ease_hips_rate = ((shown_hips-older_hips)-(pelvis.position-fresh_hips))/delta
		ease_time = 0.0
	ease_time += delta
	if ease_time < .5:
		var fade := exp(-ease*ease_time)
		var a := (1+ease*ease_time)*fade
		var b := ease_time*fade
		pelvis.position += ease_hips*a+ease_hips_rate*b
		for i in Motion.JOINTS: pivots[i].quaternion = ((ease_turns[i]*a+ease_rates[i]*b).exp()*pivots[i].quaternion).normalized()
	for i in Motion.JOINTS:
		older[i] = shown[i]
		shown[i] = pivots[i].quaternion.normalized()
	older_hips = shown_hips
	shown_hips = pelvis.position

func _spin_of(q: Quaternion) -> Quaternion: return (q if q.w >= 0 else -q).log()

const BALL_OF_FOOT := Vector3(0,-ANKLE,-.128)

# Weight and contact with the ground. The pose says where the feet belong. The body then
# leans, and the legs reach for the places where the feet really are.
func _ground(delta: float, upright: bool) -> void:
	var size := body.scale
	var pace := Vector2(direction.x,direction.y)*gait_speed
	var change := (pace-last_pace)/maxf(delta,.001) if delta > 0 else Vector2.ZERO
	last_pace = pace
	# Turning is acceleration to the side.
	change.x += -yaw_speed*pace.y*-1.0
	var target := (change/9.81).limit_length(1.3)*.17
	sway_lean = sway_lean.lerp(target,1-exp(-9*delta))
	knock_speed += (-knock*150-knock_speed*15)*delta
	knock += knock_speed*delta
	if not upright:
		_reset_contact()
		return
	var hips := pelvis.quaternion
	var soles: Array[Quaternion] = []
	var ankles: Array[Vector3] = []
	for i in 2:
		var thigh := hips*thighs[i].quaternion
		var shin := thigh*knees[i].quaternion
		ankles.append(pelvis.position+hips*thighs[i].position+thigh*Vector3(0,-THIGH,0)+shin*Vector3(0,-SHIN,0))
		soles.append(shin*feet[i].quaternion)
	# Shoulder to shoulder: weight against the other one, and an arm to keep them off.
	duel_weight = move_toward(duel_weight,absf(duel),delta*5)
	if duel_weight > .01:
		var arm := 1 if duel > 0 else 0
		_aim(arm,Vector3(.235,-.13,.075),Vector3(.10,-.10,-.215),duel_weight*.85)
		torso.rotation.z += -signf(duel)*.07*duel_weight
	# Lean from the ground up, and sink a little while guarding or shielding.
	var lean_x := sway_lean.x+knock.x+signf(duel)*.10*duel_weight
	var lean_z := sway_lean.y+knock.y
	var tilt := Quaternion.from_euler(Vector3(lean_z,0,-lean_x))
	pelvis.position = tilt*pelvis.position+Vector3(0,-.055*guard_weight-.10*(absf(lean_x)+absf(lean_z)),0)
	pelvis.quaternion = tilt*hips
	hips = pelvis.quaternion
	torso.basis = torso.basis*Basis.from_euler(Vector3(-.10*guard_weight,0,0))
	var play := -1
	var share := 0.0
	var play_at := Vector3.ZERO
	var guiding := carrying and event == "" and gait_speed > .8 and not shielding
	if touch_at.is_finite():
		touch_in -= delta
		if touch_in < -.11: touch_at = Vector3.INF
		else:
			# The nearer foot goes to the ball, and leaves it again.
			var there := basis.inverse()*(touch_at-position)/size
			var way := (basis.inverse()*touch_way).normalized()
			if guiding and (touch_foot < 0 or touch_in > .065):
				var right := ankles[1]-ankles[0]
				var drive := hips*(thighs[1].basis.y-thighs[0].basis.y)
				touch_foot = int(way.dot(right-drive*clampf(touch_in*5.0,0.0,.44)) > 0.0)
			elif touch_foot < 0:
				touch_foot = leg_used if event in KICKS or event in CHALLENGES else 0 if planted == 2 else 1 if planted == 1 else int(there.x > (ankles[0].x+ankles[1].x)*.5)
			play = touch_foot
			# A kick keeps its backswing and only finds the ball at the end.
			share = smoothstep(.055 if event in KICKS else .10 if event in CHALLENGES else .13,.0,touch_in) if touch_in > 0 else smoothstep(.09,0,-touch_in)
			play_at = there-way*(.165 if event != "heel" else -.15)+Vector3(0,.015,0)
			play_at.y = maxf(play_at.y,.085)
			if guiding:

				var through := clampf(touch_in,-.06,.1)*gait_speed if not cinematic else 0.0
				play_at = there-way*((.106+through)/size.z+.15)
				play_at.y = maxf(.105,there.y+.018)
				share = smoothstep(.105,0.0,touch_in) if touch_in > 0.0 else smoothstep(.09,0.0,-touch_in)
	var circle := _feint_foot()
	var targets: Array[Vector3] = []
	var floors := Vector2.ZERO
	var drop := 0.0
	still = still+delta if not moving and not TAKES.has(event) and event != "celebrate" else 0.0
	for i in 2:
		if event == "" and i != play and ankles[i].y < .19:
			var load := 1.0-smoothstep(.085,.19,ankles[i].y)
			var level := Quaternion(soles[i]*Vector3.UP,Vector3.UP)
			soles[i] = (Quaternion.IDENTITY.slerp(level,.68*load)*soles[i]).normalized()
		var ball := ankles[i]+soles[i]*BALL_OF_FOOT
		var here := transform*(ball*size)
		var down := planted&(1<<i) != 0 and ball.y < .092 and ankles[i].y < .24
		if (i == play and share > .01) or (circle.w > 0.0 and i == leg_used): down = false
		var act: Dictionary = Trickery.foot(self,i,(ankles[i]-Vector3(0,ANKLE,0))*size) if event == "trick" and not trick.is_empty() else {}
		if not act.is_empty() and act.weight > .02:
			down = false
			pinned[i] = false
			slip[i] = Vector3.ZERO
		shuffle[i] -= delta
		if shuffle[i] > 0: down = false
		if pinned[i]:
			var gap := pins[i]-here
			gap.y = 0
			# Nobody goes on standing with their legs apart: a small step puts it right.
			if still > .16 and shuffle[1-i] < 0 and gap.length() > .11:
				shuffle[i] = STEP
				down = false
			var support := ankles[i]+(basis.inverse()*gap)/size
			support.y = maxf(ANKLE,ankles[i].y-ball.y)
			var leg := pelvis.position+hips*thighs[i].position-support
			leg.y -= .055
			var overstride := moving and (gap.length() > .27 or leg.length() > REACH+.012)
			if not down or overstride or gap.length() > .34:
				pinned[i] = false
				slip[i] = gap.limit_length(.34)
		elif down and slip[i].length_squared() < .055*.055:
			pinned[i] = true
			pins[i] = here+slip[i]
		var shift := Vector3.ZERO
		if pinned[i]:
			shift = pins[i]-here
			shift.y = 0
		else:
			slip[i] *= exp(-(13.0 if shuffle[i] <= 0 else 9.0)*delta)
			shift = slip[i]
		var to := ankles[i]+(basis.inverse()*shift)/size
		if shuffle[i] > 0: to.y += .055*sin(PI*clampf(shuffle[i]/STEP,0,1))
		if i == play and share > .01:
			if guiding:
				var level := Quaternion(soles[i]*Vector3.UP,Vector3.UP)
				soles[i] = (Quaternion.IDENTITY.slerp(level,share*.94)*soles[i]).normalized()
				to += (play_at-to).limit_length(.84)*share*.975
			else:
				var gap := (play_at-to).limit_length(.52)
				to += gap*share*(.92 if event in KICKS or event in CHALLENGES else .8)
		if circle.w > 0 and i == leg_used: to = to.lerp(Vector3(circle.x,circle.y,circle.z),circle.w)
		if not act.is_empty() and act.weight > 0:
			to = to.lerp(act.place/size+Vector3(0,ANKLE,0),act.weight)
			var level := Quaternion(Vector3.UP,act.turn)*Quaternion(Vector3.RIGHT,act.pitch)
			soles[i] = soles[i].slerp(level,act.weight*act.firm).normalized()
		roll[i] = Contact.roll(soles[i],to.y)
		floors[i] = Contact.clearance(soles[i],roll[i],i)
		if pinned[i]:

			var gap := to.y-floors[i]
			to.y -= maxf(0.0,gap)*(1.0-smoothstep(.075,.145,gap))
		to.y = maxf(to.y,floors[i])
		targets.append(to)
		if pinned[i]:
			var reach := pelvis.position+hips*thighs[i].position-to
			var span := reach.x*reach.x+reach.z*reach.z
			drop = maxf(drop,reach.y-sqrt(maxf(.01,REACH*REACH-span)))
		elif not act.is_empty() and act.weight > .3:
			# The knees bend as far as the feet go apart.
			var reach := pelvis.position+hips*thighs[i].position-to
			drop = maxf(drop,(reach.y-sqrt(maxf(.01,REACH*REACH*.985-reach.x*reach.x-reach.z*reach.z)))*act.weight)
	var bendy := event == "trick"
	stance_drop = move_toward(stance_drop,minf(drop,.17 if bendy else .055),delta*(2.2 if bendy else .88 if drop > stance_drop else .48))
	pelvis.position.y -= stance_drop
	var lift := 0.0
	for i in 2:
		_reach(i,targets[i],soles[i],hips)
		lift = maxf(lift,floors[i]-_ankle(i))
	pelvis.position.y += lift

# The way of the foot in a trick, around, over or on the ball, and how much it counts.
func _feint_foot() -> Vector4:
	if event not in ["stepover","roll","drag"]: return Vector4.ZERO
	var t: float = elapsed/DURATIONS[event]
	var w := smoothstep(0,.16,t)*(1-smoothstep(.74,1,t))
	var side := leg_used*2-1
	match event:
		"stepover":
			# From the inside over the front of the ball to the outside.
			var a := lerpf(-.4,PI*.95,smoothstep(.08,.72,t))
			return Vector4(side*(.10-.20*cos(a)),.13+.13*sin(clampf(a,0,PI)),-.50-.20*sin(clampf(a,0,PI)),w)
		"roll":
			var x := lerpf(-.16,.26,smoothstep(.15,.70,t))*lateral
			return Vector4(x,.27,-.46,w)
	# Sole on the ball, and back it comes.
	return Vector4(side*.09,.275,lerpf(-.56,-.05,smoothstep(.18,.72,t)),w)

# Bends hip and knee so that the ankle gets there, with the sole as it was.
func _reach(i: int, to: Vector3, sole: Quaternion, hips: Quaternion) -> void:
	var root := pelvis.position+hips*thighs[i].position
	var way := to-root
	var length := clampf(way.length(),.25,REACH)
	var knee := knees[i].quaternion
	var bent := 2*atan2(knee.x,knee.w)
	if bent > PI: bent -= TAU
	var bend := acos(clampf((THIGH*THIGH+SHIN*SHIN-length*length)/(2*THIGH*SHIN),-1,1))-PI
	knee = knee*Quaternion(Vector3.RIGHT,bend-bent)
	var thigh := hips*thighs[i].quaternion
	var now := thigh*(Vector3(0,-THIGH,0)+knee*Vector3(0,-SHIN,0))
	thigh = Quaternion(now.normalized(),way.normalized())*thigh
	thighs[i].quaternion = (hips.inverse()*thigh).normalized()
	knees[i].quaternion = knee.normalized()
	feet[i].quaternion = ((thigh*knee).inverse()*sole).normalized()
	# Toes bend while the heel rolls off.

# Joint angles worked out from speed and phase alone.
func _solved(run: float, stride: float, cadence: float) -> void:
	var idle := 1.0-stride
	var breath := sin(breath_clock)
	var sway := cos(phase)*stride
	# Portraits settle their weight onto alternate legs. In a match the hips
	# stay centred so that every completed action returns to the same stance.
	var settle := sin(breath_clock*.21)*idle if cinematic and not keeper else 0.0
	var crouch := idle*.095 if keeper and (watch > .5 or not cinematic) else 0.0
	crouch += guard_weight*.10
	# Compress on contact, extend into the flight phase.
	var rise := (.020+.044*run)*sin(phase)*sin(phase)
	pelvis.position = Vector3(.018*sway+.026*settle,HIP-.018+.012*idle*(1.0 if cinematic and not keeper else 0.0)+.003*breath+stride*(rise-.050*run)-crouch-.006*absf(settle),0)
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
		shoulders[i].rotation = Vector3(-.03-.056*idle-.36*run+(.52+.46*run)*swing*(-direction.y)+crouch*3.2+.012*breath,
			side*(.16*idle+.34*run+crouch*1.5),
			side*(.105+.052*idle+.14*run+crouch*3.0+.36*guard_weight*dribble+.020*breath*idle)+.21*direction.x*swing)
		elbows[i].rotation = Vector3(.26+.025*idle+1.02*run+(.10+.34*run)*forward+crouch*5.4,0,0)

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
	head.basis = Basis.from_euler(Vector3(head_pitch-.2*dribble*stride-posture*(.1+.62*run)+chin-.12*worn,.3*turn*(1-absf(head_turn))+head_turn*.78,0)*w)*head.basis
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
	var elevation := 0.0
	own_clock += delta
	if gaze.is_finite():
		var to := global_transform.basis.inverse()*(gaze-global_position)
		var distance := Vector2(to.x,to.z).length()
		var angle := atan2(-to.x,-to.z)
		elevation = atan2(gaze.y-head.global_position.y,maxf(.45,distance))
		if carrying:

			var touch := 0.0
			if touch_at.is_finite():
				touch = smoothstep(.16,.045,touch_in)*smoothstep(-.085,.01,touch_in)
			var beat := fposmod(own_clock,3.4)
			var scan := smoothstep(0.0,.19,beat)*(1.0-smoothstep(.51,.76,beat))
			goal = clampf(angle,-.65,.65)*touch+.44*scan*(1.0-touch)*(-1 if int(own_clock/3.4)%2 else 1)
			elevation *= .085+.52*touch
		else:

			goal = clampf(angle,-1.15,1.15)*(1.0-smoothstep(2.15,PI,absf(angle)))
			var beat := fposmod(own_clock*.13,1.0)
			var check := smoothstep(.9,.93,beat)*(1.0-smoothstep(.97,1.0,beat))
			check *= smoothstep(4.0,11.0,distance)*(1.0-smoothstep(.12,.42,elevation))
			goal = clampf(goal+check*(.9 if int(own_clock*.13)%2 else -.9),-1.2,1.2)
	else: goal = .16*sin(breath_clock*.5)*(1-smoothstep(.1,1.5,gait_speed))
	# Eyes acquire the target before the head catches up. Only the close
	# lens needs a material update. Far models keep the same animation clock.
	head_pitch = lerpf(head_pitch,clampf(elevation*.58,-.32,.42),1.0-exp(-9.0*delta))

	if cinematic and not gaze.is_finite():
		# Brief eye movements at rest. The player editor can turn the model
		# without moving the pupils to the far edge of the lids.
		var pause := fposmod(own_clock,5.7)
		var aside := smoothstep(.9,1.,pause)*(1.-smoothstep(1.51,1.66,pause))
		var glance := Vector2(.19*aside-.10*sin(own_clock*.81),.045*sin(own_clock*1.55)+.06*aside)
		eye_target = eye_target.lerp(glance,1.-exp(-19.*delta))
		face.material_override.set_shader_parameter("glance",eye_target)
	else:
		var down := clampf(head_pitch-elevation,-.34,.32)
		var aim := Vector2(clampf((goal-head_turn)*1.45+.12*goal,-.46,.46),down)
		eye_target = eye_target.lerp(aim,1.0-exp(-26.0*delta))
		if cinematic or close_up: face.material_override.set_shader_parameter("glance",eye_target)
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
	for i in 2: if arm_weight[i] > .001: _aim(i,arm_pose[i][0],arm_pose[i][1],smoothstep(0,1,arm_weight[i]))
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
	var spread := lerpf(.110 if cinematic and not keeper else .128,.034,stride)+.075*guard_weight+(.075*(1-stride) if keeper else 0.0)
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
	var out: float = take[2]-.14*run if kick or event in TOUCHES else take[2]
	var w := smoothstep(0,take[1],t)*(1-smoothstep(out,1,t))
	var flip := lateral > 0 if event in DIVES or event == "spin" else kicking_leg == 0
	if event in ["fly","smother"]: flip = lateral < 0	# recorded to the other side
	if event == "celebrate": flip = false
	var challenge := event in CHALLENGES
	if kick or challenge or event in TOUCHES or event in ["scissor","approach","slide"]: flip = clip.leg != leg_used
	elif event in ["hurdle","hop","stumble","stumble2","fall","tumble","hurt"]: flip = lateral < 0
	flipped = flip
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
		var side := leg_used*2-1
		thighs[leg_used].basis = thighs[leg_used].basis*Basis(Vector3.UP,-side*open*.55*w)
		feet[leg_used].basis = Basis(Vector3.UP,-side*open*.6*w)*feet[leg_used].basis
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
	if challenge:
		if event == "hook":
			# Across the runner's path, shoulder against shoulder.
			pelvis.position.y -= .07*w
			torso.basis = Basis.from_euler(Vector3(-.10,.26*lateral,-.08*lateral)*w)*torso.basis
		# Low, but with the chest up and the arms out: nobody bows to the ball.
		_straighten(.36 if event in ["lunge","reach"] else .24,w)
		for i in 2:
			var near := i == leg_used
			_aim(i,Vector3(.235,-.10,.10) if near else Vector3(.21,-.14,-.12),Vector3(.13,-.07,.04) if near else Vector3(.08,-.03,-.22),w*.88)
	elif event in ["stumble","stumble2"]:
		# Arms out for balance on the way down, not in the grass.
		_straighten(.62,w)
		var reel := sin(own_clock*9.0)*.05
		for i in 2: _aim(i,Vector3(.235,-.12+reel*(i*2-1),-.03),Vector3(.11,-.08,-.19),w*.62)
	fist = lerpf(fist,-.05 if keeper else .22,w)

# Nobody bends further forward than this many radians.
func _straighten(most: float, w: float) -> void:
	var spine := pelvis.basis*torso.basis*Vector3.UP
	var bow := atan2(-spine.z,spine.y)-most
	if bow <= 0: return
	torso.basis = torso.basis*Basis(Vector3.RIGHT,bow*w)
	head.basis = head.basis*Basis(Vector3.RIGHT,-bow*.45*w)

func _overlay(t: float) -> void:
	if TAKES.has(event) or event == "celebrate" and DANCES.has(celebration):
		_perform(t)
		return
	var w := smoothstep(0,.22,t)*(1.0-smoothstep(.64,1,t))
	var lift := sin(PI*t)
	match event:
		"heel":
			# The leg swings back behind the standing foot. The ball is met half way.
			var back := smoothstep(.05,.38,t)*(1-smoothstep(.50,.95,t))
			var wind := smoothstep(0,.20,t)*(1-smoothstep(.20,.36,t))
			_toward(thighs[leg_used],Vector3(-.42*back+.42*wind,0,0),maxf(back,wind))
			_toward(knees[leg_used],Vector3(-1.05*back-.25*wind,0,0),maxf(back,wind))
			torso.rotation.x += .10*back
			head.rotation.y += -.5*signf(aim_yaw)*back
		"chest":
			# Chest out and arms wide, then the ball drops to the feet.
			torso.rotation.x += .42*w
			pelvis.position.y -= .05*w
			pelvis.position.z += -.05*w
			head.rotation.x += -.30*w
			for i in 2: _aim(i,Vector3(.24,-.12,.05),Vector3(.13,.02,-.20),w)
			fist = lerpf(fist,.1,w)
		"innocent":
			# Shoulders up, palms out, a shake of the head: "Me?"
			for i in 2: _aim(i,Vector3(.085,-.255,-.075-.02*sin(t*14.0)),Vector3(.165,.045+.03*sin(t*14.0),-.175),w)
			torso.rotation.x += .06*w
			head.rotation.y += .26*sin(t*TAU*2.2)*w
			head.rotation.x += .06*w
			fist = lerpf(fist,-.05,w)
		"sorry":
			_aim(1,Vector3(.115,-.02,-.23),Vector3(.03,.25,-.06),w)
			head.rotation.x += -.16*w
			torso.rotation.x += -.10*w
			fist = lerpf(fist,-.05,w)
		"feint","stepover","roll","drag":
			# Shoulders sell one side, the feet go to the other. See also _ground().
			var sell := sin(PI*minf(1,t*1.5))
			var way := lateral if event != "drag" else 0.0
			torso.rotation.z += -.24*sell*way
			torso.rotation.y += -.30*sell*way
			torso.rotation.x += -.16*lift
			pelvis.position.y -= .075*lift
			pelvis.position.x += .045*sell*way
			for i in 2: _aim(i,Vector3(.21,-.17,.02+.05*(i*2-1)*way*sell),Vector3(.10,-.10,-.20),w*.75)
		"call":
			# One arm up to ask for the pass. The legs keep running.
			_toward(shoulders[1],Vector3(2.55+.20*sin(TAU*t*3),0,.22),w)
			_toward(elbows[1],Vector3(.30+.25*sin(TAU*t*3),0,0),w)
			head.rotation.x += .10*w
			pointing = w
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
		"rest":
			# Hands on the hips, the weight on one leg, a look around.
			for i in 2: _aim(i,Vector3(.18,-.20,.065),Vector3(-.20,-.20,-.125),w)
			torso.rotation.x += .05*w
			pelvis.position.x += .020*lateral*w
			pelvis.rotation.z += .035*lateral*w
			torso.rotation.z -= .045*lateral*w
			head.rotation.y += .34*sin(t*TAU*.9+lateral)*w
			fist = lerpf(fist,.25,w)
		"bent":
			# Hands on the knees, breathing hard.
			var breath := sin(own_clock*4.6)
			torso.rotation.x += (-.78+.03*breath)*w
			head.rotation.x += .34*w
			pelvis.position.z += .09*w
			pelvis.position.y -= .05*w
			for i in 2:
				_toward(thighs[i],Vector3(.34,0,(i*2-1)*.10),w)
				_toward(knees[i],Vector3(-.42,0,0),w)
				# Straight down for somebody who bows this far.
				_aim(i,Vector3(.062,-.165,-.205+.006*breath),Vector3(-.020,-.150,-.235),w)
			fist = lerpf(fist,.30,w)
		"wipe":
			# The sleeve across the forehead.
			var wiping := sin(smoothstep(.20,.62,t)*PI*2.0)
			_aim(1,Vector3(.135,.075,-.215),Vector3(-.235+.05*wiping,.135,-.015),w)
			head.rotation.x += -.16*w
			head.rotation.y += .10*wiping*w
			fist = lerpf(fist,.55,w)
		"clap":
			# Come on! Above the chest, four or five times.
			var beat := .5+.5*cos(elapsed*15.5)
			for i in 2: _aim(i,Vector3(.10+.035*beat,-.185,-.185),Vector3(-.105+.085*beat,.165,-.185),w)
			torso.rotation.x += -.05*w
			head.rotation.y += .22*lateral*w
			fist = lerpf(fist,-.05,w)
		"point":
			# There! And again, for those who did not look.
			var jab := .5+.5*sin(elapsed*9.0)
			var i := 1 if lateral > 0 else 0
			_aim(i,Vector3(.17,.01+.03*jab,-.215),Vector3(.085,.045+.06*jab,-.265),w)
			head.rotation.y += -.34*lateral*w
			torso.rotation.y += -.16*lateral*w
			pointing = w if i == 1 else pointing
			fist = lerpf(fist,.10,w)
		"loosen":
			# Shakes out the arms and rolls the neck.
			var shake := sin(elapsed*27.0)
			for i in 2:
				shoulders[i].rotation.z += (i*2-1)*(.20+.05*shake)*w
				elbows[i].rotation.x += (.10+.13*shake)*w
			head.rotation.z += .24*sin(t*TAU)*w
			head.rotation.y += .18*cos(t*TAU)*w
			pelvis.position.y += .008*absf(shake)*w
			fist = lerpf(fist,.02,w)
		"sleeve":
			# One hand pulls the other sleeve straight.
			var pull := sin(smoothstep(.25,.60,t)*PI*2.0)
			var i := 1 if lateral > 0 else 0
			_aim(i,Vector3(.085,-.215,-.165),Vector3(-.245,.085+.03*pull,-.045),w)
			_aim(1-i,Vector3(.10,-.265,-.02),Vector3(.02,-.20,-.17),w*.7)
			head.rotation.x += -.24*w
			head.rotation.y += .28*lateral*w
			fist = lerpf(fist,.5,w)
		"header", "flickon", "jump": Heading.pose(self,event,elapsed)
		"trick": Trickery.pose(self,t)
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

## Long hair lags behind the head and swings back, like a weight on a spring.
func _trail_hair(delta: float) -> void:
	if delta <= 0 or strands.is_empty() or not is_inside_tree(): return
	var at := head.to_global(Vector3(0.0,.075,.063))
	if delta > .18 or not crown_at.is_finite() or at.distance_squared_to(crown_at) > 1.0:
		crown_at = at
		crown_speed = Vector3.ZERO
		trail_speed = Vector3.ZERO
		trail = Vector3.ZERO
		_swing(Vector3.ZERO)
		return
	var speed := (at-crown_at)/delta
	var filtered := crown_speed.lerp(speed,1.0-exp(-20.0*delta))
	var push := ((filtered-crown_speed)/delta).limit_length(60.0)
	crown_at = at
	crown_speed = filtered

	# The longer, the slower it swings.
	var long := clampf(mane,0.0,1.0)
	var stiff := lerpf(300.0,118.0,long)
	var damp := lerpf(18.0,10.5,long)
	var air := (filtered-(Vector3.ZERO if cinematic else Drape.wind)).limit_length(11.0)
	var steps := ceili(delta*58.0)
	var dt := delta/steps
	for step in steps:
		trail_speed += (-push*.45-air*.82-trail*stiff-trail_speed*damp)*dt
		trail = (trail+trail_speed*dt).limit_length(.085)
	var inside := head.global_basis.orthonormalized().inverse()
	# Hair hangs down, wherever the head looks.
	var hang := (inside*Vector3.DOWN-Vector3.DOWN)*.075*long
	var here := (inside*trail+hang)*mane
	hair_gust = Vector2(minf(1.0,trail_speed.length()*1.6+air.length()*.05)*.0085*mane,breath_clock*2.6)
	# Not into the neck.
	if here.z < 0.0: here.z *= .24
	_swing(here)

func _swing(offset: Vector3) -> void:
	hair_sway = offset
	for node: MeshInstance3D in strands:
		node.material_override.set_shader_parameter("sway",offset)
		node.material_override.set_shader_parameter("gust",hair_gust)

func _finish(run: float) -> void:
	flutter = clampf(run*1.1+(.5 if event != "" else 0.0),0,1)
	cloth_phase = breath_clock
	follow()

# Store the visible result. Replaying it never advances gesture, face or breathing timers.
func record_detail(frame: PackedVector4Array) -> void:
	frame.append(Vector4(fist,pointing,roll[0],roll[1]))
	frame.append(Vector4(face.get_blend_shape_value(0),face.get_blend_shape_value(1),
		face.get_blend_shape_value(2),face.get_blend_shape_value(3)))
	frame.append(Vector4(eye_target.x,eye_target.y,flutter,cloth_phase))

	frame.append(Vector4(hair_sway.x,hair_sway.y,hair_sway.z,hair_gust.x))
	frame.append(response.reaction)
	frame.append(response.wear)
	drape.pack(frame)

## Vectors for one person in the memory of a replay.
const FRAME := 10

func show_detail(hands_feet: Vector4,expression: Vector4,gaze_cloth: Vector4,sway: Vector4,
		reaction: Vector4,wear: Vector4,cloth := []) -> void:
	if cloth.size() == 4: drape.unpack(cloth[0],cloth[1],cloth[2],cloth[3])
	hair_gust = Vector2(sway.w,gaze_cloth.w*2.6)
	response.reaction = reaction
	response.wear = wear
	if worn_build >= 0: response.apply(face.material_override,limb_surface.material_override,outfit.material_override)
	if mane > 0.0: _swing(Vector3(sway.x,sway.y,sway.z))
	fist = hands_feet.x
	pointing = hands_feet.y
	roll[0] = hands_feet.z
	roll[1] = hands_feet.w
	for i in 4: face.set_blend_shape_value(i,expression[i])
	whiskers = Vector3(expression.y,expression.z,expression.w)
	if beard: beard.material_override.set_shader_parameter("mood",whiskers)
	eye_target = Vector2(gaze_cloth.x,gaze_cloth.y)
	if cinematic or close_up: face.material_override.set_shader_parameter("glance",eye_target)
	flutter = gaze_cloth.z
	cloth_phase = gaze_cloth.w
	follow()

func _tailor(chest: Basis) -> void:
	# Gather the shorts independently on the rising thigh, pull on the
	# side of the shirt under a raised arm, open the ribs on the inhale.
	var pull := Vector4(thighs[0].basis.y.z,thighs[1].basis.y.z,
		1.-shoulders[0].basis.y.y,1.-shoulders[1].basis.y.y)
	var motion := Vector4(chest.x.z,chest.x.y,cloth_phase,flutter)
	var fabric := outfit.material_override as ShaderMaterial
	fabric.set_shader_parameter("pull",pull)
	fabric.set_shader_parameter("motion",motion)
	fabric.set_shader_parameter("hang_by",drape.shown)
	fabric.set_shader_parameter("live",drape.live)
	if extensions:
		fabric.set_shader_parameter("elbows",Vector2(1.0-elbows[0].basis.y.y,1.0-elbows[1].basis.y.y))

# Secondary joints follow from the posed pivots, then everything is skinned.
# Replays restore the pivots themselves and call this to move the body.
func follow() -> void:
	if eye_hair: _eye_detail()
	# The neck carries part of every head turn.
	var nod := head.basis.orthonormalized()
	var neck := Basis.IDENTITY.slerp(nod,.45)
	head.position = THROAT+neck*SKULL
	body.set_bone_pose(3,Transform3D(neck,THROAT))
	# The lower back bends half as far as the chest.
	var chest := torso.basis.orthonormalized()
	if worn_build>=0: _tailor(chest)
	if cinematic or close_up:

		var flex := Vector3(1.0-elbows[0].basis.y.y,1.0-elbows[1].basis.y.y,fist)
		limb_surface.material_override.set_shader_parameter("flex",flex)
	body.set_bone_pose(1,Transform3D(Basis.IDENTITY.slerp(chest,.42),torso.position))
	for i in 2:
		var side := i*2-1
		var reach := shoulders[i].basis*Vector3.DOWN
		# Shoulders drop when the arms hang and lift as they rise.
		var raise := -.108+.108*smoothstep(-1.0,-.35,reach.y)+smoothstep(-.35,1.0,reach.y)*.46
		var protract := clampf(-reach.z,-.6,1.0)*.22
		var clavicle := Basis.from_euler(Vector3(0,side*protract,side*raise))
		var root := Vector3(CLAVICLE.x*side,CLAVICLE.y,CLAVICLE.z)
		shoulders[i].position = root+clavicle*(Vector3(ARM.x*side,ARM.y,ARM.z)-root)
		var first := 5+i*7
		body.set_bone_pose(first,Transform3D(clavicle,root))
		# Keep a relaxed wrist under gravity when the arms hang. As the
		# arm lifts, return control to the catch, throw or celebration.
		var slack := smoothstep(.66,.98,-reach.y)*(1.-fist) if not keeper else 0.
		_pose(first+3,Vector3(-.10+.12*fist-.08*slack,side*.11*slack,side*.14*slack))
		_pose(first+4,Vector3(-1.18*fist,0,0))
		_pose(first+5,Vector3(-1.30*fist,0,0))
		_pose(first+6,Vector3(-.42*fist,0,0))
		# Toes stay flat while the heel rolls off the ground.
		_pose(19+i*4+3,Vector3(roll[i]*Contact.FLEX,0,0))
	if (cinematic or close_up) and not keeper: Hands.pose(body,fist,pointing)
	for index in pivots.size():
		body.set_bone_pose(drives[index],pivots[index].transform)

func _pose(index: int, angles: Vector3) -> void:
	var rest := rests[index]
	body.set_bone_pose(index,Transform3D(rest.basis*Basis.from_euler(angles),rest.origin))

extends RefCounted
# Shared footballer meshes, materials and shirt printing. Everything heavy is
# loaded once; a player only owns its materials and one small lettering sheet.

const ART := "res://art/athlete/"
const BONES := ["Hips","Spine","Chest","Neck","Head",
	"LeftShoulder","LeftUpperArm","LeftLowerArm","LeftHand","LeftFingers","LeftTips","LeftThumb",
	"RightShoulder","RightUpperArm","RightLowerArm","RightHand","RightFingers","RightTips","RightThumb",
	"LeftUpperLeg","LeftLowerLeg","LeftFoot","LeftToes","RightUpperLeg","RightLowerLeg","RightFoot","RightToes"]
const PARENTS := [-1,0,0,2,2, 2,2,6,7,8,9,8, 2,2,13,14,15,16,15, 0,19,20,21, 0,23,24,25]
const FACES := 12
const EXPRESSIONS := ["Blink","Smile","Focus","Shout"]

# Skin sets, their mix, and a tint that sets the final tone, from fair to deep.
const SHADES := [
	{"base":"light","blend":"mature","mix":.15,"tint":Color(1.04,1.01,1.0)},
	{"base":"light","blend":"mature","mix":.35,"tint":Color(.98,.95,.93)},
	{"base":"light","blend":"olive","mix":.38,"tint":Color(.95,.89,.84)},
	{"base":"olive","blend":"mature","mix":.45,"tint":Color(.86,.76,.66)},
	{"base":"olive","blend":"dark","mix":.20,"tint":Color(.92,.82,.73)},
	{"base":"olive","blend":"dark","mix":.42,"tint":Color(1.0,.88,.79)},
	{"base":"olive","blend":"dark","mix":.62,"tint":Color(1.0,.88,.79)},
	{"base":"dark","blend":"olive","mix":.16,"tint":Color(1.06,.96,.89)},
	{"base":"dark","blend":"deep","mix":.20,"tint":Color(1.02,.94,.89)},
	{"base":"dark","blend":"deep","mix":.60,"tint":Color(.88,.82,.79)}]
const SHADE_NAMES := ["Porcelain","Fair","Beige","Tan","Olive brown","Light brown","Brown","Dark brown","Deep","Ebony"]
# Careers store one of four tones. Each covers a few shades.
const TONE_SHADES := [[1,1,0,2,1,2],[3,3,2,4,3],[6,5,7,6,5],[8,8,7,9,8]]
const SHADE_TONES := [0,0,0,1,1,2,2,2,3,3]
# Faces whose features suit each tone. Any face may still be chosen.
const FACE_POOL := [[0,1,6,8,10,0,6],[4,5,8,10,11,1],[3,5,7,9,11],[2,3,9,7,2]]
const HAIR_COLOURS := ["100e0d","1e1612","33261c","4a3122","94774d","673a24","cbb88f","75726f","5c4630","9c6139","e6e2da","b3223a","2f5fd0","3f9d63","d95fa8"]
const HAIR_NAMES := ["Black","Dark brown","Brown","Chestnut","Blond","Auburn","Platinum","Silver","Light brown","Ginger","White","Red","Blue","Green","Pink"]
const NECK_NAMES := ["None","Rose and swallow","Script and star","Full","Stars"]
const ARM_NAMES := ["None","Left sleeve","Right sleeve","Both sleeves"]
# Visual proportions only. The first two components scale breadth and depth,
# the third controls arm definition and the fourth is waist ease in metres.
const BUILD_NAMES := ["Balanced","Lean","Compact","Athletic","Powerful"]
const BUILDS := [
	Vector4(1.,1.,0.,0.), Vector4(.948,.955,-.60,-.006),
	Vector4(1.030,1.045,.25,.003), Vector4(1.035,1.,.85,-.010),
	Vector4(1.078,1.064,1.35,-.003)]
const EYE_NAMES := ["Dark brown","Blue grey","Green grey","Hazel"]
# Iris rows in the head atlas: dark brown, blue-grey, green-grey, hazel.
const EYES := [[1,3,0,1,2,3],[0,3,0,0,2,3],[0,0,0,3,0],[0]]
const HAIR_POOL := [[1,2,2,3,4,1,2,3,0,1,4,2,5,3],[0,1,1,2],[0,0,1,0],[0,0,0,1]]
# Order matters: careers store these numbers. "groom" names the strands in groom.bin,
# "trim" shortens them, "scalp" is how dark the skin under the hair is painted, and
# "skin_fade" gives the heights between bare and covered sides. Loose hair swings.
const LEGACY_HAIR := [0,1,2,3,1,1,1,2,1,3,0,2,0,0,2,2,1,1,3,3,1,1,0,0,2,2,1,1,1,1,2,2,0]
const STYLES := [
	{"name":"Cropped","groom":"cropped","scalp":.90},
	{"name":"Quiff","loose":0.45,"groom":"swept","scalp":.94},
	{"name":"Curls","loose":0.55,"groom":"curls","scalp":1.0},
	{"name":"Shaved","scalp":.62},
	{"name":"Textured","loose":0.30,"groom":"textured","scalp":.94},
	{"name":"Fringe","loose":0.50,"groom":"fringe","scalp":.96},
	{"name":"Long","loose":1.0,"groom":"long","scalp":1.0},
	{"name":"Afro","loose":0.80,"groom":"afro","scalp":1.0},
	{"name":"Ponytail","loose":1.6,"groom":"ponytail","knot":Vector3(0,.097,.104),"scalp":1.0},
	{"name":"Buzz cut","groom":"cropped","trim":.42,"scalp":.84},
	{"name":"Skin fade","groom":"fade","scalp":.94,"skin_fade":Vector2(.040,.094)},
	{"name":"Curly fade","loose":0.50,"groom":"curlyfade","scalp":.94,"skin_fade":Vector2(.050,.106)},
	{"name":"Waves","groom":"cropped","trim":.34,"waves":1.0,"scalp":.92,"skin_fade":Vector2(.015,.072)},
	{"name":"Cornrows","groom":"cornrows","scalp":.62},
	{"name":"Short twists","loose":0.50,"groom":"twists","scalp":.97,"skin_fade":Vector2(.055,.100)},
	{"name":"Dreadlocks","loose":1.0,"groom":"locs","scalp":1.0},
	{"name":"Mohawk","loose":0.35,"groom":"mohawk","scalp":.86,"skin_fade":Vector2(.030,.130),"ridge":true},
	{"name":"Man bun","groom":"bun","knot":Vector3(0,.160,.086),"scalp":1.0},
	{"name":"Receding","groom":"cropped","trim":.70,"scalp":.78,"recede":1.0},
	{"name":"Bald","scalp":0.0},
	{"name":"Slick back","loose":0.15,"groom":"slick","scalp":1.0},
	{"name":"Side part","loose":0.45,"groom":"sidepart","scalp":.96},
	{"name":"Flat top","loose":0.30,"groom":"flattop","scalp":.97,"skin_fade":Vector2(.045,.100)},
	{"name":"Braided tail","loose":1.4,"groom":"braids","scalp":.62},
	{"name":"Short afro","loose":0.30,"groom":"shortafro","scalp":1.0},
	{"name":"Tied locks","loose":0.5,"groom":"tiedlocs","scalp":1.0},
	{"name":"Wavy","loose":0.7,"groom":"wavy","scalp":1.0},
	{"name":"Swept quiff","loose":0.50,"groom":"quiff","scalp":.98,"skin_fade":Vector2(.028,.104)},
	{"name":"Long waves","loose":1.0,"groom":"flowing","scalp":1.0},
	{"name":"Curtains","loose":0.8,"groom":"curtains","scalp":1.0},
	{"name":"Ringlets","loose":0.75,"groom":"ringlets","scalp":1.0},
	{"name":"Coil taper","groom":"shortafro","trim":.55,"scalp":1.0,"line_up":.108,"skin_fade":Vector2(.046,.083)},
	{"name":"Low fade","groom":"cropped","trim":.49,"scalp":1.0,"line_up":.107,"skin_fade":Vector2(.047,.082)}]
# Facial hair. grown switches regions on: full, moustache, chin, ring, then jawline,
# sideburns, soul patch. Numbers are edge shifts in metres and -1 is off. 0 to 5
# are what older careers store.
const WHISKERS := [
	{"name":"Clean"},
	{"name":"Freckles","freckles":true},
	{"name":"Moustache","grown":[-1,.0004,-1,-1],"length":.0072,"tache":.002,"under":.80,"edge":.0012},
	{"name":"Beard","grown":[0,0,0,0],"more":[-1,0,-1],"length":.0075,"chin":.0045,"under":.80},
	{"name":"Stubble","grown":[.001,.001,0,0],"more":[-1,0,-1],"under":.50},
	{"name":"Goatee","grown":[-1,0,0,0],"length":.0068,"chin":.0040,"under":.80,"edge":.0025},
	{"name":"Heavy stubble","grown":[.002,.001,.001,.001],"more":[-1,0,-1],"length":.0024,"under":.70,"thin":.04,"edge":.008},
	{"name":"Short boxed","grown":[-.004,0,0,0],"more":[-1,0,-1],"cheek":-.006,"neck":-.006,"length":.0048,"chin":.0014,"under":.85,"edge":.0014,"burn":.45},
	{"name":"Full beard","grown":[.002,.001,.002,0],"more":[-1,0,-1],"cheek":.004,"length":.0120,"chin":.0140,"tache":.002,"under":.85},
	{"name":"Long beard","grown":[.002,.001,.002,0],"more":[-1,0,-1],"cheek":.002,"length":.0160,"chin":.0340,"tache":.004,"under":.85,"burn":.4},
	{"name":"Chin strap","grown":[-1,-1,-1,-1],"more":[0,0,-1],"length":.0032,"under":.80,"edge":.0012},
	{"name":"Strap and moustache","grown":[-1,0,-.004,-1],"more":[0,0,-1],"length":.0036,"under":.80,"edge":.0014},
	{"name":"Van Dyke","grown":[-1,0,-.003,-1],"more":[-1,-1,.001],"length":.0065,"chin":.0080,"under":.75},
	{"name":"Chin beard","grown":[-1,-1,.001,-1],"length":.0065,"chin":.0050,"under":.75},
	{"name":"Soul patch","grown":[-1,-1,-1,-1],"more":[-1,-1,.002],"length":.0070,"under":.78,"edge":.0012},
	{"name":"Pencil moustache","grown":[-1,-.0030,-1,-1],"length":.0042,"under":.80,"edge":.0005},
	{"name":"Mutton chops","grown":[-.001,0,-1,-1],"more":[-1,.004,-1],"cheek":.006,"length":.0100,"under":.80,"bare_chin":true},
	{"name":"Faded beard","grown":[-.002,0,0,0],"more":[-1,-1,-1],"length":.0062,"chin":.0030,"under":.85,"edge":.003,"burn":.0},
	{"name":"Trimmed goatee","grown":[-1,.0004,-.0040,-.0010],"length":.0016,"under":.74,"thin":.05,"edge":.004}]
const STYLE_POOL := [[0,27,4,10,0,21,26,9,10,27,1,20,29,5,10,18,26,27],[10,27,4,0,9,21,10,30,29,20,11,27,26],[10,30,11,9,24,12,0,13,11,14,30],[12,11,9,10,24,13,14,9,15,11,12,30]]
# Broad regional variety for generated squads. A player's own choices always
# win. Well-known players come from data/looks.json instead, see likeness().
const REGIONS := {
	"any":{"tones":[0,1,2,3]},
	"north":{"tones":[0,0,0,1,0,0,2,0,0]},
	"west":{"tones":[0,0,1,2,0,3,0,2,1,0]},
	"south":{"tones":[1,0,1,1,0,2,1,0]},
	"maghreb":{"tones":[1,1,2,1,1,0]},
	"africa":{"tones":[3,2,3,3,2,3]},
	"latin":{"tones":[1,2,1,0,3,1,2,1]},
	"asia":{"tones":[0,1,0,1],"faces":[4,10,4,8,10],"hair":[0,0,1,0],"cuts":[4,29,27,10,26,29,21,27]}}
const NATIONS := {
	"north":["Sweden","Norway","Denmark","Finland","Iceland","Poland","Ukraine","Russia","Czech Republic","Slovakia","Hungary","Croatia","Serbia","Slovenia","Austria","Ireland","Scotland","Wales","Northern Ireland","Romania","Bulgaria","Luxembourg","Estonia","Latvia","Lithuania","Belarus","Faroe Islands","Moldova"],
	"west":["England","France","Germany","Netherlands","Belgium","Portugal","Switzerland","USA","United States","Canada","Australia","New Zealand"],
	"south":["Spain","Italy","Greece","Turkey","Georgia","Albania","Kosovo","Bosnia and Herzegovina","Montenegro","North Macedonia","Israel","Cyprus","Malta","Armenia"],
	"maghreb":["Morocco","Algeria","Tunisia","Egypt","Iran","Iraq","Saudi Arabia","Qatar","Jordan","Syria","Libya","Lebanon","Azerbaijan"],
	"africa":["Nigeria","Ghana","Senegal","DR Congo","Congo DR","Cameroon","Guinea","Côte d'Ivoire","Mali","Gambia","South Africa","Jamaica","Haiti","Cape Verde","Curaçao","Suriname","Angola","Guinea-Bissau","Burkina Faso","Togo","Comoros","Zimbabwe","Mozambique","Gabon","Zambia","Congo","Benin","Kenya","Uganda","Tanzania","Burundi","Rwanda","Liberia","Sierra Leone","Equatorial Guinea","Central African Republic","Martinique","Guadeloupe","Trinidad and Tobago"],
	"latin":["Brazil","Colombia","Uruguay","Argentina","Chile","Peru","Ecuador","Paraguay","Mexico","Costa Rica","Honduras","Guatemala","Panama","Venezuela","Dominican Republic","Bolivia","El Salvador"],
	"asia":["Japan","South Korea","Uzbekistan","China","Indonesia","Thailand","Vietnam","Philippines"]}
const BOOTS := ["15161f","f4f1e6","c8f03c","ff4a38","2ad4ff","ff5fb0"]
# Sixteen colours for boots and their details. The first six are the original pairs.
const BOOT_COLOURS := ["15161f","f4f1e6","c8f03c","ff4a38","2ad4ff","ff5fb0","ffd21f","ff8a1f","1d4ed8","0b1a3a","2fbf71","7c3aed","8b1e2d","9aa3b2","d4af37","5eead4"]
const BOOT_NAMES := ["Black","White","Lime","Coral","Sky","Pink","Yellow","Orange","Blue","Navy","Green","Purple","Burgundy","Silver","Gold","Mint"]
const ANKLE_TAPE := ["None","White wrap","Black wrap","Club trim","Grip socks"]
const BOOT_STYLES := ["Velocity","Heritage","Facet","Orbit"]
const BOOT_TONES := [[0,1],[1,0],[2,0],[3,1],[4,9],[5,1]]
const ACCENTS := ["e9edf5","15161f","15161f","f7f4ea","0b1a3a","ffffff"]
# In the order the kit shader numbers them.
const PATTERNS := ["chevron","yoke","sleeves","stripe","band","hoops","plain",
	"rails","sash","halves","check","pinstripe","arrows","racing","fade","quarters","ribs",
	"fadestripes","bolts","shards","waves","centre","brush","diamonds","dots","contours","shoulders","flash","twin","marble","splitfade","trio","hoopfade","clean","hooped","splinters","pixels","beam","panels"]
const STRIPS := ["rails","sash","halves","check","pinstripe","arrows","racing","fade","quarters","ribs"]
const CONTRAST_SLEEVES := ["yoke","sleeves","racing","quarters"]

static var cache := {}
static var glyphs: Dictionary
static var rects: Dictionary
static var sheet: Image

static func mesh(key: String) -> Mesh:
	if not cache.has(key):
		cache[key] = head(key) if key.left(4) in ["face","head"] and key.substr(4).is_valid_int() else load(ART+key+".res")
	return cache[key]

# ---- heads, see tools/pack_faces.gd ----

static var packed := {}
static var unpacked := {}	# name to arrays, filled by a thread at the start
static var door := Mutex.new()

## The heads are worked out while the title screen is up, so that no match waits for them.
static var warming := -1
static var enough := false
static func warm() -> void:
	if warming >= 0 or DisplayServer.get_name() == "headless": return
	warming = WorkerThreadPool.add_task(func():
		for kind in ["head","face"]: for i in FACES: if not enough: _head_arrays("%s%d"%[kind,i]))

## The program must not end while the thread is at work.
static func cool() -> void:
	enough = true
	if warming >= 0: WorkerThreadPool.wait_for_task_completion(warming)
	warming = -1

static func head(key: String) -> ArrayMesh:
	var parts := _head_arrays(key)
	var out := ArrayMesh.new()
	out.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for name in packed[key.left(4)].names: out.add_blend_shape(name)
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,parts[0],parts[1])
	return out

static func _head_arrays(key: String) -> Array:
	door.lock()
	if packed.is_empty():
		var file := FileAccess.open(ART+"faces.bin",FileAccess.READ)
		var size := file.get_32()
		packed = bytes_to_var(file.get_buffer(file.get_length()-4).decompress(size,FileAccess.COMPRESSION_ZSTD))
	if unpacked.has(key):
		var ready: Array = unpacked[key]
		door.unlock()
		return ready
	door.unlock()
	var out := _unpack(packed[key.left(4)],key.substr(4).to_int())
	door.lock()
	unpacked[key] = out
	door.unlock()
	return out

static func _unpack(kind: Dictionary, index: int) -> Array:
	if index == 0: return [kind.arrays,kind.blends]
	var planes: PackedByteArray = kind.others[index*2-2].decompress(kind.others[index*2-1],FileAccess.COMPRESSION_ZSTD)
	var arrays: Array = kind.arrays.duplicate()
	var blends := []
	var count: int = arrays[Mesh.ARRAY_VERTEX].size()
	var at := 0
	var rest := [PackedVector3Array(),PackedVector3Array()]	# how far this head is from the first one
	for shape in 5:
		var base: Array = kind.arrays if shape == 0 else kind.blends[shape-1]
		var made := []
		for field in 2:
			var from: PackedVector3Array = base[field]
			var scale := 250000.0 if field == 0 else 8192.0
			var step := 1.0/scale
			var gap: PackedVector3Array = rest[field]
			var moved := PackedVector3Array()
			moved.resize(count)
			if shape == 0: gap.resize(count)
			var y := at+count*2
			var z := at+count*4
			for v in count:
				var a := planes[at+v]|planes[at+count+v]<<8
				var b := planes[y+v]|planes[y+count+v]<<8
				var c := planes[z+v]|planes[z+count+v]<<8
				var d := Vector3(a>>1 if a&1 == 0 else -(a+1>>1),b>>1 if b&1 == 0 else -(b+1>>1),c>>1 if c&1 == 0 else -(c+1>>1))*step
				if shape == 0: gap[v] = d
				else: d += gap[v]
				moved[v] = from[v]+d
			if shape == 0: rest[field] = gap
			at += count*6
			made.append(moved)
		if shape == 0:
			arrays[Mesh.ARRAY_VERTEX] = made[0]
			arrays[Mesh.ARRAY_NORMAL] = made[1]
		else: blends.append(made)
	var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT].duplicate()
	for axis in 3:
		for v in count:
			var a := planes[at+v]|planes[at+count+v]<<8
			tangents[v*4+axis] += (a>>1 if a&1 == 0 else -(a+1>>1))/1024.0
		at += count*2
	arrays[Mesh.ARRAY_TANGENT] = tangents
	for i in 4:
		var row := []
		row.resize(blends[i].size()+1)
		row[0] = blends[i][0]
		row[1] = blends[i][1]
		row[2] = tangents
		blends[i] = row
	return [arrays,blends]

static func image(key: String) -> Texture2D:
	if not cache.has(key):
		var path := key if key.begins_with("res://") else ART+key
		cache[key] = load(path)
	return cache[key]

static func binds() -> Skin:
	return load(ART+"skin.res")

static func frame(index: int) -> Transform3D:
	return binds().get_bind_pose(index).affine_inverse()

# Parent-relative rest used by the bones that no gameplay pivot drives.
static func local_rest(index: int) -> Transform3D:
	var parent: int = PARENTS[index]
	return frame(index) if parent < 0 else frame(parent).affine_inverse()*frame(index)

static func shader(key: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://world/shaders/%s.gdshader"%key)
	return material

static func pick(pool: Array, seed_id: int):
	return pool[posmod(seed_id,pool.size())]
static func ankle_tape(profile: Dictionary,fallback: int) -> int:

	var slot := posmod(floori(identity(profile,fallback)/4.0),12)
	return clampi(int(profile.get("ankle_tape",maxi(0,slot-7))),0,ANKLE_TAPE.size()-1)

static func boot_style(profile: Dictionary,fallback: int) -> int:
	var preferred := posmod(identity(profile,fallback),BOOT_STYLES.size())
	return clampi(int(profile.get("boot_style",preferred)),0,BOOT_STYLES.size()-1)

static func region(nation: String) -> Dictionary:
	for key in NATIONS:
		if nation in NATIONS[key]:
			return REGIONS[key]
	return REGIONS.any

# People keep their looks when they change shirt number or club.
static func identity(profile: Dictionary, fallback: int) -> int:
	if profile.has("uid"):
		return posmod(hash(str(profile.uid)),100003)
	if profile.has("id"):
		return int(profile.id)*37+11
	return fallback

## Fills in the described look of a real player, unless their look was edited.
static var described := {}
static func likeness(profile: Dictionary) -> Dictionary:
	if not profile.has("uid") or profile.has("skin"): return profile
	if described.is_empty():
		var rows: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/looks.json"))
		for uid in rows:
			var row: Dictionary = rows[uid]
			for key in row:
				if key not in ["brows","lines","recede","pulls"]: row[key] = int(row[key])
			row.skin = SHADE_TONES[row.shade]
			described[uid] = row
	return profile.merged(described[profile.uid]) if described.has(profile.uid) else profile

# A stable face for squad members without saved slider edits. Keep the
# random stream private to appearance so it cannot affect match simulation.
# Feature limits are tenths of the editor range, in its 25-slider order.
const VARIATION := [3,4,2,3,3,2,2,3,3,4,3,3,3,2,4,4,3,3,3,2,4,3,3,2,2]
static func proportions(profile: Dictionary) -> Array:
	if profile.has("pulls"): return profile.pulls.duplicate()
	if not (profile.has("uid") or profile.has("id")) or profile.get("spectator",false): return []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("contours/"+str(profile.uid if profile.has("uid") else int(profile.id)))
	var shape := []
	for limit in VARIATION:
		shape.append(.1*rng.randi_range(-limit,limit))
	return shape

# Use the same estimate before and after taking control of a professional.
static func estimated_weight(height: float) -> int:
	return clampi(roundi(height*.95-96),60,95)

static func physique(profile: Dictionary) -> int:
	if profile.has("physique"): return clampi(int(profile.physique),0,BUILDS.size()-1)
	# Respect existing custom builds. Missing registrations have stable variation
	# across club and national sides, independent of position and shirt number.
	if profile.has("uid") or profile.has("id"):
		return pick([0,1,0,2,3,1,3,0,4],hash(identity(profile,0)*711+19))
	return 0

static func whiskers_for(who: int, age: int) -> int:
	var pool := [0,0,4,0,1] if age < 20 else [0,4,0,3,0,4,5,3,0,2,4]
	return pool[posmod(hash(who*31+5),pool.size())]

static func tone_for(profile: Dictionary, who: int) -> int:
	if profile.has("skin"): return int(profile.skin)
	return pick(region(str(profile.get("nation",""))).tones,hash(who*131+7) if profile.has("nation") else who)

# Everything that varies between people, resolved from the profile first and a
# stable seed second.
static func resolve(who: int, tone: int, hair: int, profile: Dictionary) -> Dictionary:
	profile = likeness(profile)
	if tone < 0: tone = tone_for(profile,who)
	if hair < 0: hair = int(profile.get("cut",-1))
	var hashed: int = hash(who*7919+31)
	var home: Dictionary = region(str(profile.get("nation","")))
	var face: int = int(profile.get("look",-1))
	if face < 0:
		face = pick(home.get("faces",FACE_POOL[tone]),hashed)
	if hair < 0:
		hair = pick(home.get("cuts",STYLE_POOL[tone]),hashed/11)
	var colour: int = int(profile.get("hair_colour",-1))
	if colour < 0:
		colour = pick(home.get("hair",HAIR_POOL[tone]),hashed/131)
	colour = posmod(colour,HAIR_COLOURS.size())
	var shade: int = int(profile.get("shade",-1))
	if shade < 0:
		shade = TONE_SHADES[tone][0] if profile.has("look") else pick(TONE_SHADES[tone],hashed/977)
	var eyes: int = int(profile.get("eyes",-1))
	if eyes < 0:
		eyes = 0 if home.has("faces") else pick(EYES[tone],hashed/1709)
	var out := {"face":posmod(face,FACES),"tone":tone,"shade":clampi(shade,0,SHADES.size()-1),"hair":posmod(hair,STYLES.size()),
		"colour":Color(HAIR_COLOURS[colour]),"colour_id":colour,
		"eyes":posmod(eyes,4),"brows":clampf(float(profile.get("brows",0.0)),-1,1),"age":clampf(float(profile.get("lines",-1.0)),-1,1),
		"freckles":bool(profile.get("freckles",false)),"recede":clampf(float(profile.get("recede",0.0)),0,1),
		"neck_ink":clampi(int(profile.get("neck_ink",0)),0,4),"arm_ink":clampi(int(profile.get("arm_ink",0)),0,3),
		"vary":(posmod(hashed/3571,100)/100.0-.5) if not profile.has("look") else 0.0}
	# Dyed tips, and a beard in another colour than the hair.
	var dye := int(profile.get("tips",-1))
	if dye >= 0: out.tips = Color(HAIR_COLOURS[posmod(dye,HAIR_COLOURS.size())])
	var grey := int(profile.get("beard_colour",-1))
	if grey >= 0: out.beard_colour = Color(HAIR_COLOURS[posmod(grey,HAIR_COLOURS.size())])
	return out

static func skin_values(material: ShaderMaterial, prefix: String, look: Dictionary) -> void:
	var tone: Dictionary = SHADES[look.shade]
	material.set_shader_parameter("skin_map",image(prefix+tone.base+".webp"))
	material.set_shader_parameter("blend_map",image(prefix+tone.blend+".webp"))
	# Lines come from the mature skins, which only some shades are mixed from.
	var mixing: float = tone.mix+look.vary*.5
	if look.age >= 0 and tone.blend in ["mature","deep"]: mixing = lerpf(tone.mix*.4,.95,look.age)
	material.set_shader_parameter("blend",clampf(mixing,0,1))
	var tint: Color = tone.tint
	tint = tint*(1.0+look.vary*.16)
	material.set_shader_parameter("tint",Vector3(tint.r,tint.g,tint.b))

# Repeatable pore relief, shared by face and limbs. The head atlas has
# specific anatomical markings and unused borders, so it cannot be tiled.
static func grain() -> Texture2D:
	if cache.has("grain"): return cache.grain
	const SIZE := 128
	var rng := RandomNumberGenerator.new()
	rng.seed = 78123
	var height := PackedFloat32Array()
	for i in SIZE*SIZE:
		var h := rng.randf()-.46
		if rng.randf()<.09: h -= .55
		height.append(h)
	var pixels := Image.create(SIZE,SIZE,false,Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var l := height[y*SIZE+posmod(x-1,SIZE)]
			var r := height[y*SIZE+(x+1)%SIZE]
			var t := height[posmod(y-1,SIZE)*SIZE+x]
			var b := height[((y+1)%SIZE)*SIZE+x]
			var h := height[y*SIZE+x]
			var pore := (h*3.+l+r+t+b)*.14
			pixels.set_pixel(x,y,Color(.5+.14*(l-r),.5+.14*(t-b),.5+.70*pore,1.))
	pixels.generate_mipmaps()
	cache.grain = ImageTexture.create_from_image(pixels)
	return cache.grain
static func brow_tone(look: Dictionary) -> Color:
	var natural: Color = look.get("beard_colour",look.colour) if look.age < .5 else look.colour
	return natural.lerp(Color("171110"),lerpf(.36,.1,minf(1,natural.get_luminance()*1.5)))

static func head_material(look: Dictionary, feature: int, sweat: float) -> ShaderMaterial:
	var material := shader("head")
	skin_values(material,"head_",look)
	material.set_shader_parameter("masks",image("head_masks.png"))
	if look.neck_ink > 0:
		material.set_shader_parameter("ink",image("head_ink.png"))
		material.set_shader_parameter("ink_pick",[Vector4(1,0,0,0),Vector4(0,1,0,0),Vector4(0,0,1,0),Vector4(0,0,0,1)][look.neck_ink-1])
	material.set_shader_parameter("detail",image("head_detail.png"))
	material.set_shader_parameter("skin_grain",grain())
	material.set_shader_parameter("hair",look.colour.lerp(Color("171110"),lerpf(.36,.10,minf(1,look.colour.get_luminance()*1.5))))
	var style: Dictionary = STYLES[look.hair]
	var kind: Dictionary = WHISKERS[feature]
	material.set_shader_parameter("scalp",style.scalp)
	material.set_shader_parameter("line_up",style.get("line_up",0.0))
	material.set_shader_parameter("recede",maxf(style.get("recede",0.0),look.recede))
	material.set_shader_parameter("brows",look.brows)
	material.set_shader_parameter("brow_tone",brow_tone(look))
	material.set_shader_parameter("dense",1.0 if style.has("groom") and style.scalp > .7 else 0.0)
	material.set_shader_parameter("wrinkles",maxf(0,look.age))
	material.set_shader_parameter("burn_fade",_burns(style,kind))
	material.set_shader_parameter("crown_spot",style.get("crown_spot",0.0))
	material.set_shader_parameter("skin_fade",style.get("skin_fade",Vector2(-1,-.5)))
	material.set_shader_parameter("ridge",1.0 if style.get("ridge",false) else 0.0)
	material.set_shader_parameter("eye_row",float(look.eyes))
	material.set_shader_parameter("sweat",sweat)
	material.set_shader_parameter("freckles",1.0 if kind.get("freckles",false) or look.get("freckles",false) else 0.0)
	_whisker_values(material,kind)
	material.set_shader_parameter("under",kind.get("under",0.0))
	material.set_shader_parameter("whisker_tone",_whisker_tone(look))
	return material

static func limb_material(look: Dictionary, accessory: int, cloth: Color, sweat: float) -> ShaderMaterial:
	var material := shader("limbs")
	skin_values(material,"limbs_",look)
	material.set_shader_parameter("skin_grain",grain())
	material.set_shader_parameter("cloth",image("res://art/cloth.png"))
	if look.arm_ink > 0:
		material.set_shader_parameter("ink",image("arm_ink.png"))
		material.set_shader_parameter("ink_arms",[Vector2(1,0),Vector2(0,1),Vector2(1,1)][look.arm_ink-1])
	material.set_shader_parameter("sweat",sweat)
	material.set_shader_parameter("cover",[0,1,1,2][clampi(accessory,0,3)])
	material.set_shader_parameter("wrap_color",[Color.WHITE,Color("f3f4f6"),Color("141525"),cloth][clampi(accessory,0,3)])
	return material

static func _whisker_values(material: ShaderMaterial, kind: Dictionary) -> void:
	material.set_shader_parameter("fields",image("head_fields.png"))
	var on: Array = kind.get("grown",[-1,-1,-1,-1])
	var more: Array = kind.get("more",[-1,-1,-1])
	material.set_shader_parameter("grown",Vector4(on[0],on[1],on[2],on[3]))
	material.set_shader_parameter("grown_more",Vector4(more[0],more[1],more[2],-1))
	material.set_shader_parameter("cheek_line",kind.get("cheek",0.0))
	material.set_shader_parameter("neck_line",kind.get("neck",0.0))
	material.set_shader_parameter("bare_chin",1.0 if kind.get("bare_chin",false) else 0.0)

static func _whisker_tone(look: Dictionary) -> Color:
	# Beards grow a little darker and warmer than the hair on top.
	var tone: Color = look.get("beard_colour",look.colour)
	return tone.lerp(Color("2a1710"),.22 if tone.get_luminance() > .06 else .08)

# A beard has to meet the hair above the ear, or fade out below bare sides.
static func _burns(style: Dictionary, kind: Dictionary) -> float:
	return 0.0 if style.has("skin_fade") or style.scalp < .3 else kind.get("burn",.62)

static func beard_look(material: ShaderMaterial, look: Dictionary, feature: int) -> void:
	var kind: Dictionary = WHISKERS[feature]
	_whisker_values(material,kind)
	var tone := _whisker_tone(look)
	material.set_shader_parameter("strands",image("groom.png"))
	material.set_shader_parameter("color",tone)
	material.set_shader_parameter("tips",_sheen(tone))
	material.set_shader_parameter("length_all",kind.get("length",.006))
	material.set_shader_parameter("length_chin",kind.get("chin",0.0))
	material.set_shader_parameter("length_tache",kind.get("tache",0.0))
	material.set_shader_parameter("edge",kind.get("edge",.005))
	material.set_shader_parameter("burn_fade",_burns(STYLES[look.hair],kind))
	material.set_shader_parameter("thin",kind.get("thin",.05))

# Black hair stays black at the tips. Fair hair catches more light.
static func _sheen(tone: Color) -> Color:
	return tone.lightened(clampf(tone.get_luminance()*.7,.012,.12))

## Settings of world/groom.gd for one player.
static func groom_look(material: ShaderMaterial, look: Dictionary) -> void:
	var style: Dictionary = STYLES[look.hair]
	material.set_shader_parameter("strands",image("groom.png"))
	material.set_shader_parameter("color",look.colour)
	material.set_shader_parameter("tips",look.get("tips",_sheen(look.colour)))
	if look.has("tips"): material.set_shader_parameter("dye",Vector2(.30,.62))
	for key: String in ["trim","waves","knot","skin_fade","line_up"]: if style.has(key) and not (key == "skin_fade" and style.has("ridge")): material.set_shader_parameter(key,style[key])
	material.set_shader_parameter("recede",maxf(style.get("recede",0.0),look.recede))
	material.set_shader_parameter("crown_spot",look.get("crown",0.0))

static var tables := {}
static var sculptures := {}

const SurfaceDetail := preload("res://world/surface_detail.gd")
const Neck := preload("res://world/neck.gd")
const Planes := preload("res://world/facial_planes.gd")

## Apply the skull field and the saved editor offsets to every expression.
static func sculpt(prefix: String, index: int, pulls: Array, taper := false, uid := "") -> Mesh:
	var plain := mesh("%s%d"%[prefix,index])
	var amounts := Planes.recipe(index,uid)
	var field_key := "%s%d %s"%[prefix,index,amounts]
	var key := "%s %s %s"%[field_key,taper,pulls.map(func(v): return roundi(v*50))]
	if sculptures.has(key): return sculptures[key]
	if not pulls.is_empty() and not tables.has(prefix):
		var sheet_image: Image = load(ART+"sliders_%s.res"%prefix)
		sheet_image = sheet_image.duplicate()
		sheet_image.convert(Image.FORMAT_RGBF)
		var values := sheet_image.get_data().to_float32_array()
		var wide := sheet_image.get_width()
		var rows := []
		for r in sheet_image.get_height():
			# Most sliders leave most of the head alone, so keep what moves.
			var at := PackedInt32Array()
			var by := PackedVector3Array()
			for c in wide:
				var o := (r*wide+c)*3
				var v := Vector3(values[o],values[o+1],values[o+2])
				if v.length_squared() > (1e-10 if r%2 == 0 else 1e-6):
					at.append(c)
					by.append(v)
			rows.append([at,by])
		tables[prefix] = rows
	var from: Array = plain.surface_get_arrays(0)
	if prefix == "head":
		if not Neck.bindings.has(prefix): Neck.bind(mesh("head0").surface_get_arrays(0),prefix)
		Neck.bind(from,prefix)
	var count: int = from[Mesh.ARRAY_VERTEX].size()
	var planes := Planes.field(field_key,plain,frame(4).origin,amounts)
	var shift: PackedVector3Array = planes[0].duplicate()
	var bend: PackedVector3Array = planes[1].duplicate()
	var sliders: Array = tables.get(prefix,[])
	for s in mini(pulls.size(),sliders.size()/4):
		var amount := clampf(absf(pulls[s]),0,1.5)
		if amount < .01: continue
		var row := s*4+(2 if pulls[s] > 0 else 0)
		for part in 2:
			var target := shift if part == 0 else bend
			var at: PackedInt32Array = sliders[row+part][0]
			var by: PackedVector3Array = sliders[row+part][1]
			for i in at.size(): target[at[i]] += by[i]*amount
			if part == 0: shift = target
			else: bend = target
	var result := ArrayMesh.new()
	result.blend_shape_mode = (plain as ArrayMesh).blend_shape_mode
	var moves: Array[Array] = []
	for n in plain.get_blend_shape_count(): result.add_blend_shape((plain as ArrayMesh).get_blend_shape_name(n))
	for arrays: Array in [from]+plain.surface_get_blend_shape_arrays(0):
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for i in count:
			if shift[i] == Vector3.ZERO: continue
			points[i] += shift[i]
			normals[i] = (normals[i]+bend[i]).normalized()
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		if arrays != from: moves.append(arrays)
	if prefix == "face":
		var detail = SurfaceDetail.plan("face",mesh("face0"))
		detail.refine(from)
		for expression in moves: detail.refine(expression,true)
		count = from[Mesh.ARRAY_VERTEX].size()
	# The face atlas clips the top of the forehead at 74 mm. Keep the true
	# rest coordinates for close cuts so the hairline meets the strands.
	if taper or prefix == "face":
		var origin := frame(4).origin
		var colours: PackedColorArray = from[Mesh.ARRAY_COLOR].duplicate()
		var skull := PackedVector2Array()
		skull.resize(count)
		var open: PackedVector3Array = moves[3][Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = from[Mesh.ARRAY_TEX_UV]
		for i in count:
			var local: Vector3 = from[Mesh.ARRAY_VERTEX][i]-origin
			skull[i] = Vector2(local.x,local.y)
			colours[i].g = smoothstep(.065,.092,-local.z)

			if uv[i].x > .7155 and uv[i].y > .906:
				colours[i].b = float(open[i].y < from[Mesh.ARRAY_VERTEX][i].y-.008)
		from[Mesh.ARRAY_COLOR] = colours
		from[Mesh.ARRAY_TEX_UV2] = skull
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,from,moves)
	if sculptures.size() > 60: sculptures.erase(sculptures.keys()[0])
	sculptures[key] = result
	return result

static func contrast(a: Color, b: Color) -> float:
	var x: float = a.srgb_to_linear().get_luminance()+.05
	var y: float = b.srgb_to_linear().get_luminance()+.05
	return maxf(x,y)/minf(x,y)

# Club trim when it reads, otherwise whichever neutral reads best.
static func ink(cloth: Color, wanted: Color, least := 4.5) -> Color:
	if contrast(cloth,wanted) >= least:
		return wanted
	var dark := Color("0b0d18")
	return Color.WHITE if contrast(cloth,Color.WHITE) > contrast(cloth,dark) else dark

static func stamp_rect(key: String) -> Vector4:
	if rects.is_empty():
		rects = JSON.parse_string(FileAccess.get_file_as_string("res://data/prints.json"))
	var r: Array = rects[key]
	return Vector4(r[0],r[1],r[2],r[3])

static func kit_material(kit: Dictionary, boots: int, number: String, surname: String) -> ShaderMaterial:
	var material := shader("kit")
	var shirt: Color = kit.shirt
	var trim: Color = kit.trim
	var shorts: Color = kit.shorts
	var socks: Color = kit.socks
	var club: int = kit.get("club",-1)
	material.set_shader_parameter("bake",image("kit.png"))
	material.set_shader_parameter("cloth",image("res://art/cloth.png"))
	material.set_shader_parameter("prints",image("res://art/prints.png"))
	material.set_shader_parameter("shirt",shirt)
	material.set_shader_parameter("trim",trim)
	material.set_shader_parameter("shorts",shorts)
	material.set_shader_parameter("socks",socks)
	material.set_shader_parameter("leg_trim",trim if contrast(shorts,trim) > 1.5 else shirt)
	material.set_shader_parameter("ring",trim if contrast(socks,trim) > 1.5 else shirt)
	material.set_shader_parameter("pattern",maxi(0,PATTERNS.find(kit.pattern)))
	var full: bool = kit.pattern in CONTRAST_SLEEVES
	material.set_shader_parameter("weave_ink",kit.get("weave_ink",trim))
	material.set_shader_parameter("accent",kit.get("accent",trim))
	material.set_shader_parameter("arms",kit.get("arms",trim if full else shirt))
	material.set_shader_parameter("collar",kit.get("collar",trim))
	material.set_shader_parameter("gauge",kit.get("gauge",.078))
	material.set_shader_parameter("sleeve_end",kit.get("cuff",0))
	material.set_shader_parameter("piping",kit.get("piping",0))
	# Busy shirts keep a plain weave.
	material.set_shader_parameter("weave_style",kit.weave if kit.has("weave") else 0 if kit.pattern in STRIPS and kit.pattern != "racing" else posmod(club,6) if club >= 0 else 4)
	material.set_shader_parameter("cut",kit.get("cut",-1))
	material.set_shader_parameter("plain_print",kit.get("plain_print",false))
	emboss(material,kit.get("mark"))
	material.set_shader_parameter("ink",kit.ink)
	material.set_shader_parameter("chest_ink",kit.chest_ink)
	material.set_shader_parameter("short_ink",ink(shorts,trim,3.0))
	material.set_shader_parameter("boot",Color(BOOTS[boots%BOOTS.size()]))
	material.set_shader_parameter("boot_accent",Color(ACCENTS[boots%BOOTS.size()]))
	var field := trim if contrast(shirt,trim) > 1.6 else Color("f4c542")
	material.set_shader_parameter("crest",shirt.lerp(Color.BLACK,.18))
	material.set_shader_parameter("crest_ink",field)
	material.set_shader_parameter("brands",image("res://art/sponsors_0.png"))
	material.set_shader_parameter("maker",_rect(kit.maker_rect))
	material.set_shader_parameter("badge",stamp_rect("badge%d"%posmod(club,4)))
	material.set_shader_parameter("emblem",stamp_rect("emblem%d"%posmod(club/4+club,4)))
	if club >= 0:
		var r := _rect(kit.sponsor_rect)
		material.set_shader_parameter("sponsor",r)
		material.set_shader_parameter("sponsor_sheet",image("res://art/sponsors_%d.png"%int(kit.get("sponsor_sheet",0))))
		# As wide as the chest allows, but no taller than two lines of print.
		var size := Vector2(.262,.262*r.w/r.z)
		if size.y > .080: size *= .080/size.y
		if kit.has("weave_ink"):
			material.set_shader_parameter("season_kit",true)
			for key in ["loud","raglan","neck","arm_both"]: material.set_shader_parameter(key,kit.get(key,0 if key == "neck" else false))
			material.set_shader_parameter("badge_x",.104 if kit.pattern in ["centre","beam"] else .076)
			if kit.has("keyline"): material.set_shader_parameter("keyline",kit.keyline)
		if kit.has("shoulder_rect"):
			var mini_brand := _rect(kit.shoulder_rect)
			var wide := Vector2(.052,.052*mini_brand.w/mini_brand.z)
			if wide.y > .020: wide *= .020/wide.y
			material.set_shader_parameter("shoulder_brand",mini_brand)
			material.set_shader_parameter("shoulder_size",wide)
		material.set_shader_parameter("sponsor_size",size)
		if kit.has("arm_rect"):
			var small := _rect(kit.arm_rect)
			var arm := Vector2(.058,.058*small.w/small.z)
			if arm.y > .026: arm *= .026/arm.y
			material.set_shader_parameter("arm_brand",small)
			material.set_shader_parameter("arm_brand_size",arm)
	else:
		material.set_shader_parameter("sponsor",Vector4.ZERO)
	material.set_shader_parameter("letters",lettering(number,surname))
	if not kit.get("chest",true): material.set_shader_parameter("chest_number",false)
	if kit.get("bare",false): material.set_shader_parameter("maker",Vector4.ZERO)	# shirts of long ago
	if kit.get("plain",false):
		# Everyday clothes for supporters: no crest, maker, sponsor or number.
		for mark in ["maker","badge","emblem","sponsor","arm_brand"]:
			material.set_shader_parameter(mark,Vector4.ZERO)
		material.set_shader_parameter("letters",lettering("",""))
		material.set_shader_parameter("leg_trim",shorts)
		material.set_shader_parameter("ring",socks)
	return material

static func _rect(r: Array) -> Vector4:
	return Vector4(r[0],r[1],r[2],r[3])

## A full colour badge or flag on the chest and shorts. Badges share one sheet,
## so the shader also needs to know which part of it to read.
static func emboss(material: ShaderMaterial, mark) -> void:
	if mark == null: return
	var sheet_rect := Rect2(0,0,1,1)
	var source: Texture2D = mark
	if mark is AtlasTexture:
		source = mark.atlas
		sheet_rect = Rect2(mark.region.position/source.get_size(),mark.region.size/source.get_size())
	material.set_shader_parameter("mark",source)
	material.set_shader_parameter("mark_rect",Vector4(sheet_rect.position.x,sheet_rect.position.y,sheet_rect.size.x,sheet_rect.size.y))
	var whole: Vector2 = mark.get_size()
	material.set_shader_parameter("mark_size",whole/maxf(whole.x,whole.y))

static func collar_material(base: Color, line: Color, lines: int) -> ShaderMaterial:
	var material := shader("collar")
	material.set_shader_parameter("cloth",image("res://art/cloth.png"))
	material.set_shader_parameter("base",base)
	material.set_shader_parameter("line",line)
	material.set_shader_parameter("lines",lines)
	return material

static func headband_material(tone: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tone.lerp(Color("808080"),.06)
	material.roughness = .95
	material.metallic_specular = .2
	return material

static func _write(target: Image, text: String, box: Rect2i) -> void:
	var measure := 0
	var digits := text.is_valid_int()
	var cap := 288.0 if digits else 96.0
	var gap := 14 if digits else 7
	var chosen: Array = []
	for c in text:
		if c == " ":
			measure += 34
			chosen.append(null)
		elif glyphs.has(c):
			measure += int(glyphs[c][2])+gap
			chosen.append(glyphs[c])
	if measure == 0:
		return
	measure -= gap
	var ratio := box.size.y/cap
	var squeeze := minf(ratio,float(box.size.x)/measure)
	var x := box.position.x+(box.size.x-measure*squeeze)/2.0
	for g in chosen:
		if g == null:
			x += 34*squeeze
			continue
		var piece := sheet.get_region(Rect2i(g[0],g[1],g[2],g[3]))
		piece.resize(maxi(1,roundi(g[2]*squeeze)),maxi(1,roundi(g[3]*ratio)),Image.INTERPOLATE_BILINEAR)
		target.blit_rect(piece,Rect2i(Vector2i.ZERO,piece.get_size()),Vector2i(roundi(x),box.position.y-roundi((g[4]+12)*ratio)))
		x += (g[2]+gap)*squeeze

static func lettering(number: String, surname: String) -> ImageTexture:
	if sheet == null:
		sheet = load(ART+"letters.png")
		glyphs = JSON.parse_string(FileAccess.get_file_as_string("res://data/letters.json"))
	var target := Image.create_empty(512,384,false,sheet.get_format())
	var words := surname.strip_edges().split(" ",false)
	var shown := "" if words.is_empty() else words[-1].to_upper()
	if shown.length() < 4 and words.size() > 2:
		shown = words[-2].to_upper()+" "+shown
	_write(target,shown,Rect2i(26,18,332,46))
	_write(target,number,Rect2i(20,88,344,262))
	_write(target,number,Rect2i(396,10,107,102))
	_write(target,number,Rect2i(396,137,107,102))
	target.generate_mipmaps()
	return ImageTexture.create_from_image(target)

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
	{"base":"dark","blend":"olive","mix":.36,"tint":Color(1.04,.92,.84)},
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
const EYE_NAMES := ["Dark brown","Blue grey","Green grey","Hazel"]
# Iris rows in the head atlas: dark brown, blue-grey, green-grey, hazel.
const EYES := [[1,3,0,1,2,3],[0,3,0,0,2,3],[0,0,0,3,0],[0]]
const HAIR_POOL := [[1,2,2,3,4,1,2,3,0,1,4,2,5,3],[0,1,1,2],[0,0,1,0],[0,0,0,1]]
# Order matters: careers store these numbers. "fur" grows strands from the scalp
# with the settings of fur.gdshader, "mesh" uses strand cards, "extra" adds locks,
# tails or a knot. scalp is how dark the skin under the hair is painted.
const STYLES := [
	{"name":"Cropped","scalp":.92,"fur":{"length_top":.0095,"length_side":.0050,"length_back":.0050,"edge":.0035,"cell":.0010,"comb":Vector3(0,-.1,-.7)}},
	{"name":"Quiff","mesh":"swept","scalp":.88},
	{"name":"Curls","scalp":1.0,"fur":{"length_top":.024,"length_side":.010,"length_back":.013,"fade":Vector2(.045,.110),"clump":6.0,"curl":1.0,"cell":.0012,"ragged":.25,"core":.18,"edge":.006}},
	{"name":"Shaved","scalp":.62},
	{"name":"Textured","mesh":"textured","scalp":.90},
	{"name":"Fringe","mesh":"fringe","scalp":.90,"brow":.052},
	{"name":"Long","mesh":"long","scalp":.92,"brow":.060},
	{"name":"Afro","scalp":1.0,"fur":{"length_top":.064,"length_side":.026,"globe":.140,"core":.66,"clump":5.0,"curl":1.4,"cell":.0016,"ragged":.55,"edge":.012}},
	{"name":"Ponytail","mesh":"ponytail","scalp":.94},
	{"name":"Buzz cut","scalp":.78,"fur":{"length_top":.0035,"length_side":.0025,"length_back":.0025,"edge":.002,"cell":.0009,"ragged":.2}},
	{"name":"Skin fade","scalp":.80,"skin_fade":Vector2(.040,.112),"fur":{"length_top":.0130,"length_side":.0004,"length_back":.0004,"fade":Vector2(.070,.122),"fringe":.003,"edge":.0025,"cell":.0010,"comb":Vector3(0,-.1,-.9)}},
	{"name":"Curly fade","scalp":.88,"skin_fade":Vector2(.050,.106),"fur":{"length_top":.027,"length_side":.0004,"length_back":.0004,"fade":Vector2(.082,.122),"fringe":.006,"clump":6.0,"curl":1.0,"cell":.0012,"ragged":.25,"core":.15,"edge":.004}},
	{"name":"Waves","scalp":.90,"skin_fade":Vector2(.015,.072),"fur":{"length_top":.0042,"length_side":.0012,"length_back":.0012,"fade":Vector2(.048,.095),"edge":.0012,"cell":.0009,"waves":1.0}},
	{"name":"Cornrows","scalp":.55,"fur":{"length_top":.0085,"length_side":.0070,"length_back":.0070,"rows":3.4,"cell":.0009,"edge":.002,"ragged":.1,"core":.12}},
	{"name":"Short twists","scalp":.95,"skin_fade":Vector2(.055,.108),"extra":"hair_twists","fur":{"length_top":.012,"length_side":.0006,"length_back":.0006,"fade":Vector2(.084,.120),"clump":7.0,"curl":.6,"cell":.0012,"core":.3}},
	{"name":"Dreadlocks","scalp":1.0,"extra":"hair_locs","fur":{"length_top":.010,"length_side":.008,"length_back":.008,"clump":8.0,"cell":.0012,"core":.4}},
	{"name":"Mohawk","scalp":.82,"skin_fade":Vector2(.030,.130),"ridge":true,"fur":{"length_top":.034,"length_side":.002,"length_back":.018,"fade":Vector2(.010,.090),"ridge":.93,"core":.12,"cell":.0011,"clump":4.0,"ragged":.3,"comb":Vector3(0,.2,.25)}},
	{"name":"Man bun","scalp":1.0,"extra":"hair_bun","fur":{"length_top":.0070,"length_side":.0050,"length_back":.0050,"cell":.0010,"ragged":.12,"core":.35,"edge":.003,"comb":Vector3(0,.5,1.4)}},
	{"name":"Receding","scalp":.72,"recede":1.0,"fur":{"length_top":.0060,"length_side":.0040,"length_back":.0040,"recede":1.0,"thin":.18,"cell":.0010,"edge":.006}},
	{"name":"Bald","scalp":0.0},
	{"name":"Slick back","scalp":1.0,"fur":{"length_top":.0140,"length_side":.0060,"length_back":.0090,"fade":Vector2(.050,.110),"core":.3,"cell":.0010,"ragged":.10,"clump":3.5,"edge":.004,"comb":Vector3(0,.35,1.9)}},
	{"name":"Side part","scalp":.94,"skin_fade":Vector2(.010,.060),"fur":{"length_top":.0170,"length_side":.0040,"length_back":.0040,"fade":Vector2(.060,.112),"core":.2,"cell":.0010,"ragged":.15,"clump":3.0,"comb":Vector3(1.7,.1,-.3)}},
	{"name":"Flat top","scalp":.95,"skin_fade":Vector2(.045,.104),"fur":{"plane":.176,"length_top":.036,"length_side":.0010,"length_back":.0010,"fade":Vector2(.080,.118),"core":.4,"cell":.0012,"clump":3.5,"curl":.5,"ragged":.08}},
	{"name":"Braided tail","scalp":.55,"extra":"hair_tails","fur":{"length_top":.0085,"length_side":.0070,"length_back":.0070,"rows":3.4,"cell":.0009,"edge":.002,"ragged":.1,"core":.12}},
	{"name":"Short afro","scalp":1.0,"fur":{"length_top":.020,"length_side":.014,"length_back":.014,"clump":4.0,"curl":1.3,"cell":.0012,"ragged":.35,"core":.35,"edge":.005}},
	{"name":"Tied locks","scalp":1.0,"extra":"hair_topknot","fur":{"length_top":.011,"length_side":.008,"length_back":.008,"clump":8.0,"cell":.0012,"core":.4,"comb":Vector3(0,1.0,.2)}},
	{"name":"Wavy","mesh":"wavy","sheet":"cards","scalp":1.0},
	{"name":"Swept quiff","mesh":"quiff","sheet":"cards","scalp":1.0,"skin_fade":Vector2(.028,.104)},
	{"name":"Long waves","mesh":"flowing","sheet":"cards","scalp":1.0},
	{"name":"Curtains","mesh":"curtains","sheet":"cards","scalp":1.0},
	{"name":"Ringlets","mesh":"ringlets","sheet":"cards","scalp":1.0,"skin_fade":Vector2(-.010,.050)}]
# Facial hair. grown switches regions on: full, moustache, chin, ring, then jawline,
# sideburns, soul patch. Numbers are edge shifts in metres and -1 is off. 0 to 5
# are what older careers store.
const WHISKERS := [
	{"name":"Clean"},
	{"name":"Freckles","freckles":true},
	{"name":"Moustache","grown":[-1,0,-1,-1],"length":.0045,"under":.55},
	{"name":"Beard","grown":[0,0,0,0],"more":[-1,0,-1],"length":.0075,"chin":.0045,"under":.80},
	{"name":"Stubble","grown":[.001,.001,0,0],"more":[-1,0,-1],"under":.50},
	{"name":"Goatee","grown":[-1,0,0,0],"length":.0060,"chin":.0040,"under":.75},
	{"name":"Heavy stubble","grown":[.002,.001,.001,.001],"more":[-1,0,-1],"length":.0024,"under":.70,"thin":.04,"edge":.008},
	{"name":"Short boxed","grown":[-.004,0,0,0],"more":[-1,0,-1],"cheek":-.006,"neck":-.006,"length":.0048,"chin":.0014,"under":.85,"edge":.0014,"burn":.45},
	{"name":"Full beard","grown":[.002,.001,.002,0],"more":[-1,0,-1],"cheek":.004,"length":.0120,"chin":.0140,"tache":.002,"under":.85},
	{"name":"Long beard","grown":[.002,.001,.002,0],"more":[-1,0,-1],"cheek":.002,"length":.0160,"chin":.0340,"tache":.004,"under":.85,"burn":.4},
	{"name":"Chin strap","grown":[-1,-1,-1,-1],"more":[0,0,-1],"length":.0032,"under":.80,"edge":.0012},
	{"name":"Strap and moustache","grown":[-1,0,-.004,-1],"more":[0,0,-1],"length":.0036,"under":.80,"edge":.0014},
	{"name":"Van Dyke","grown":[-1,0,-.003,-1],"more":[-1,-1,.001],"length":.0065,"chin":.0080,"under":.75},
	{"name":"Chin beard","grown":[-1,-1,.001,-1],"length":.0065,"chin":.0050,"under":.75},
	{"name":"Soul patch","grown":[-1,-1,-1,-1],"more":[-1,-1,.001],"length":.0040,"under":.70},
	{"name":"Pencil moustache","grown":[-1,-.0042,-1,-1],"length":.0024,"under":.70,"edge":.001},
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
		cache[key] = load(ART+key+".res")
	return cache[key]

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

static func head_material(look: Dictionary, feature: int, sweat: float) -> ShaderMaterial:
	var material := shader("head")
	skin_values(material,"head_",look)
	material.set_shader_parameter("masks",image("head_masks.png"))
	if look.neck_ink > 0:
		material.set_shader_parameter("ink",image("head_ink.png"))
		material.set_shader_parameter("ink_pick",[Vector4(1,0,0,0),Vector4(0,1,0,0),Vector4(0,0,1,0),Vector4(0,0,0,1)][look.neck_ink-1])
	material.set_shader_parameter("detail",image("head_detail.png"))
	material.set_shader_parameter("hair",look.colour.lerp(Color("171110"),lerpf(.36,.10,minf(1,look.colour.get_luminance()*1.5))))
	var style: Dictionary = STYLES[look.hair]
	var kind: Dictionary = WHISKERS[feature]
	material.set_shader_parameter("scalp",style.scalp)
	material.set_shader_parameter("recede",maxf(style.get("recede",0.0),look.recede))
	material.set_shader_parameter("brows",look.brows)
	var natural: Color = look.get("beard_colour",look.colour) if look.age < .5 else look.colour
	material.set_shader_parameter("brow_tone",natural.lerp(Color("171110"),lerpf(.36,.10,minf(1,natural.get_luminance()*1.5))))
	material.set_shader_parameter("dense",1.0 if style.has("sheet") else 0.0)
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

## Copies needed so that no gap shows between them.
static func beard_layers(feature: int, fine: bool) -> int:
	var kind: Dictionary = WHISKERS[feature]
	var longest: float = kind.get("length",0.0)+kind.get("chin",0.0)
	return clampi(ceili(longest/.0011),7,26) if fine else clampi(ceili(longest/.0040),3,6)

static func beard_material(look: Dictionary, feature: int) -> ShaderMaterial:
	var kind: Dictionary = WHISKERS[feature]
	var material := shader("fur")
	_whisker_values(material,kind)
	var tone := _whisker_tone(look)
	material.set_shader_parameter("facial",true)
	material.set_shader_parameter("grain",image("strands.png"))
	material.set_shader_parameter("color",tone)
	material.set_shader_parameter("tips",_sheen(tone))
	material.set_shader_parameter("length_all",kind.get("length",.006))
	material.set_shader_parameter("length_chin",kind.get("chin",0.0))
	material.set_shader_parameter("length_tache",kind.get("tache",0.0))
	material.set_shader_parameter("edge",kind.get("edge",.005))
	material.set_shader_parameter("burn_fade",_burns(STYLES[look.hair],kind))
	material.set_shader_parameter("thin",kind.get("thin",.05))
	material.set_shader_parameter("cell",.0010)
	material.set_shader_parameter("curl",.55 if look.tone >= 2 else .22)
	material.set_shader_parameter("ragged",.42)
	return material

# Black hair stays black at the tips. Fair hair catches more light.
static func _sheen(tone: Color) -> Color:
	return tone.lightened(clampf(tone.get_luminance()*.7,.012,.12))

static func hair_material(look: Dictionary) -> ShaderMaterial:
	var style: Dictionary = STYLES[look.hair]
	if style.has("fur"):
		var fur := shader("fur")
		fur.set_shader_parameter("grain",image("strands.png"))
		fur.set_shader_parameter("color",look.colour)
		fur.set_shader_parameter("tips",look.get("tips",_sheen(look.colour)))
		for key: String in style.fur: fur.set_shader_parameter(key,style.fur[key])
		if look.recede > 0: fur.set_shader_parameter("recede",maxf(style.fur.get("recede",0.0),look.recede))
		return fur
	var material := shader("hair")
	material.set_shader_parameter("strands",image("hair_%s.webp"%style.get("sheet",style.mesh)))
	if style.has("sheet"):
		material.set_shader_parameter("layered",true)
		material.set_shader_parameter("round_off",.60)
		material.set_shader_parameter("dyed",look.has("tips"))
	material.set_shader_parameter("brow",style.get("brow",-1.0))
	material.set_shader_parameter("color",look.colour)
	material.set_shader_parameter("band",look.get("tips",_sheen(look.colour)))
	return material

## Locks, tails and knots are solid shapes with a strand texture.
static func lock_material(look: Dictionary) -> ShaderMaterial:
	var material := shader("hair")
	material.set_shader_parameter("strands",image("strands.png"))
	material.set_shader_parameter("cap",true)
	material.set_shader_parameter("curl",.0 if look.tone < 2 else .7)
	material.set_shader_parameter("shine",.25)
	# Solid shapes lack the light that gathers between strands, so they start warmer.
	var tone: Color = look.colour.lerp(Color("4a382c"),.26)
	material.set_shader_parameter("color",tone)
	material.set_shader_parameter("band",look.get("tips",_sheen(tone)))
	return material

## Stacks copies of a skin mesh for fur.gdshader. `facial` keeps only the part of a
## head where whiskers can grow, with its bones and expressions.
static func shells(source: Mesh, layers: int, facial: bool) -> ArrayMesh:
	var from: Array = source.surface_get_arrays(0)
	var index: PackedInt32Array = from[Mesh.ARRAY_INDEX]
	var uv: PackedVector2Array = from[Mesh.ARRAY_TEX_UV]
	var keep := PackedByteArray()
	keep.resize(uv.size())
	keep.fill(1)
	if facial:
		if chart == null:
			chart = image("head_fields.png").get_image()
			if chart.is_compressed(): chart.decompress()
		var size := Vector2(chart.get_width()/3.0,chart.get_height())
		for i in uv.size():
			keep[i] = 0
			if uv[i].x > .715 or uv[i].y > .9: continue
			var at := Vector2i(uv[i]*size)
			var a := chart.get_pixelv(at)
			var b := chart.get_pixel(at.x+int(size.x),at.y)
			if (a.r > .30 and a.g > .30 and a.b > .30) or a.a > .34 or b.a > .34 or b.b > .34: keep[i] = 1
	var used := PackedInt32Array()
	var place := PackedInt32Array()
	place.resize(uv.size())
	place.fill(-1)
	var faces := PackedInt32Array()
	for t in range(0,index.size(),3):
		if keep[index[t]]+keep[index[t+1]]+keep[index[t+2]] == 0: continue
		for k in 3:
			var v := index[t+k]
			if place[v] < 0:
				place[v] = used.size()
				used.append(v)
			faces.append(place[v])
	var out: Array = _stacked(from,used,layers)
	var count := used.size()
	var heights := PackedVector2Array()
	heights.resize(count*layers)
	var every := PackedInt32Array()
	every.resize(faces.size()*layers)
	for layer in layers:
		var high := (layer+1.0)/layers if layers > 1 else .6
		# The lowest copy is marked, so thick hair can close it completely.
		for i in count: heights[layer*count+i] = Vector2(high,1.0 if layer == 0 else 0.0)
		for i in faces.size(): every[layer*faces.size()+i] = faces[i]+layer*count
	out[Mesh.ARRAY_TEX_UV2] = heights
	out[Mesh.ARRAY_INDEX] = every
	var result := ArrayMesh.new()
	var moves: Array[Array] = []
	if facial:
		result.blend_shape_mode = (source as ArrayMesh).blend_shape_mode
		for name in source.get_blend_shape_count(): result.add_blend_shape((source as ArrayMesh).get_blend_shape_name(name))
		for move: Array in source.surface_get_blend_shape_arrays(0): moves.append(_stacked(move,used,layers))
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,out,moves)
	return result

static func _stacked(from: Array, used: PackedInt32Array, layers: int) -> Array:
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	for slot in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS]:
		if slot >= from.size() or from[slot] == null: continue
		var wide := 4 if slot in [Mesh.ARRAY_TANGENT,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS] else 1
		var part = from[slot].slice(0,0)
		for v in used: part.append_array(from[slot].slice(v*wide,v*wide+wide))
		var whole = part.duplicate()
		for layer in layers-1: whole.append_array(part)
		out[slot] = whole
	return out

static var chart: Image
static var tables := {}
static var sculptures := {}

## Moves the features of a face. `pulls` holds one value from -1 to 1 per slider.
static func sculpt(prefix: String, index: int, pulls: Array) -> Mesh:
	var plain := mesh("%s%d"%[prefix,index])
	if pulls.is_empty() or pulls.all(func(v): return absf(v) < .01): return plain
	var key := "%s%d %s"%[prefix,index,pulls.map(func(v): return roundi(v*50))]
	if sculptures.has(key): return sculptures[key]
	if not tables.has(prefix):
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
	var count: int = from[Mesh.ARRAY_VERTEX].size()
	var shift := PackedVector3Array()
	var bend := PackedVector3Array()
	shift.resize(count)
	bend.resize(count)
	for s in mini(pulls.size(),tables[prefix].size()/4):
		var amount := clampf(absf(pulls[s]),0,1.5)
		if amount < .01: continue
		var row := s*4+(2 if pulls[s] > 0 else 0)
		for part in 2:
			var target := shift if part == 0 else bend
			var at: PackedInt32Array = tables[prefix][row+part][0]
			var by: PackedVector3Array = tables[prefix][row+part][1]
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
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,from,moves)
	if sculptures.size() > 60: sculptures.erase(sculptures.keys()[0])
	sculptures[key] = result
	return result

## Whisker layers for a face, kept with the face they belong to.
static func beard_mesh(face_mesh: Mesh, layers: int) -> Mesh:
	var key := "shells%d"%layers
	if not face_mesh.has_meta(key): face_mesh.set_meta(key,shells(face_mesh,layers,true))
	return face_mesh.get_meta(key)

static func scalp_mesh(fine: bool, layers: int) -> Mesh:
	var key := "scalp%s%d"%[fine,layers]
	if not cache.has(key): cache[key] = shells(mesh("scalp" if fine else "scalp_low"),layers,false)
	return cache[key]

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
	if kit.has("formal"):
		material.set_shader_parameter("formal",true)
		material.set_shader_parameter("satin",kit.formal)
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

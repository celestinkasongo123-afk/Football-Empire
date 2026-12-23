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

# Skin sets, their mix, and a tint that sets the final tone.
const TONES := [
	{"base":"light","blend":"mature","mix":.35,"tint":Color(.98,.95,.93)},
	{"base":"olive","blend":"mature","mix":.45,"tint":Color(.86,.76,.66)},
	{"base":"dark","blend":"olive","mix":.36,"tint":Color(1.02,.90,.82)},
	{"base":"dark","blend":"deep","mix":.45,"tint":Color(.98,.93,.90)}]
# Faces whose features suit each tone. Any face may still be chosen.
const FACE_POOL := [[0,1,6,8,10,0,6],[4,5,8,10,11,1],[3,5,7,9,11],[2,3,9,7,2]]
const HAIR_COLOURS := ["100e0d","1e1612","33261c","4a3122","94774d","673a24","cbb88f","75726f"]
const HAIR_NAMES := ["Black","Dark brown","Brown","Chestnut","Blond","Auburn","Platinum","Silver"]
# Iris rows in the head atlas: dark brown, blue-grey, green-grey, hazel.
const EYES := [[1,3,0,1,2,3],[0,3,0,0,2,3],[0,0,0,3,0],[0]]
const HAIR_POOL := [[1,2,2,3,4,1,2,3,0,1,4,2,5,3],[0,1,1,2],[0,0,1,0],[0,0,0,1]]
# 0-3 keep the meaning stored in existing saves.
const STYLES := [
	{"name":"Cropped","mesh":"crop","scalp":.96,"cap":true,"curl":.0},
	{"name":"Quiff","mesh":"swept","scalp":.88},
	{"name":"Curls","mesh":"curls","scalp":1.0,"cap":true,"curl":1.0},
	{"name":"Shaved","mesh":"","scalp":.70},
	{"name":"Textured","mesh":"textured","scalp":.90},
	{"name":"Fringe","mesh":"fringe","scalp":.90,"brow":.052},
	{"name":"Long","mesh":"long","scalp":.92,"brow":.060},
	{"name":"Afro","mesh":"afro","scalp":1.0,"cap":true,"curl":1.0},
	{"name":"Ponytail","mesh":"ponytail","scalp":.94}]
const STYLE_POOL := [[0,1,4,0,0,4,3,6,1,8,0],[0,1,4,0,3,1,4,2,5],[0,2,0,3,7,0,2],[0,0,2,3,7,0,3]]
# Broad regional variety for generated squads. A player's own choices always
# win, and nobody here is modelled on a real person.
const REGIONS := {
	"any":{"tones":[0,1,2,3]},
	"north":{"tones":[0,0,0,1,0,0,2,0,0]},
	"west":{"tones":[0,0,1,2,0,3,0,2,1,0]},
	"south":{"tones":[1,0,1,1,0,2,1,0]},
	"maghreb":{"tones":[1,1,2,1,1,0]},
	"africa":{"tones":[3,2,3,3,2,3]},
	"latin":{"tones":[1,2,1,0,3,1,2,1]},
	"asia":{"tones":[0,1,0,1],"faces":[4,10,4,8,10],"hair":[0,0,1,0],"cuts":[4,5,1,0,4,5,8,1]}}
const NATIONS := {
	"north":["Sweden","Norway","Denmark","Finland","Iceland","Poland","Ukraine","Russia","Czech Republic","Slovakia","Hungary","Croatia","Serbia","Slovenia","Austria","Ireland","Scotland","Wales","Northern Ireland","Romania"],
	"west":["England","France","Germany","Netherlands","Belgium","Portugal","Switzerland","USA","United States","Canada","Australia"],
	"south":["Spain","Italy","Greece","Turkey","Georgia","Albania","Kosovo","Bosnia and Herzegovina"],
	"maghreb":["Morocco","Algeria","Tunisia","Egypt","Iran","Iraq","Saudi Arabia","Qatar"],
	"africa":["Nigeria","Ghana","Senegal","DR Congo","Congo DR","Cameroon","Guinea","Côte d'Ivoire","Mali","Gambia","South Africa","Jamaica"],
	"latin":["Brazil","Colombia","Uruguay","Argentina","Chile","Peru","Ecuador","Paraguay","Mexico","Costa Rica","Honduras","Guatemala","Panama"],
	"asia":["Japan","South Korea","Uzbekistan"]}
const BOOTS := ["15161f","f4f1e6","c8f03c","ff4a38","2ad4ff","ff5fb0"]
const ACCENTS := ["e9edf5","15161f","15161f","f7f4ea","0b1a3a","ffffff"]
# In the order the kit shader numbers them.
const PATTERNS := ["chevron","yoke","sleeves","stripe","band","hoops","plain",
	"rails","sash","halves","check","pinstripe","arrows","racing","fade","quarters","ribs"]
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

static func tone_for(profile: Dictionary, who: int) -> int:
	return pick(region(str(profile.get("nation",""))).tones,hash(who*131+7) if profile.has("nation") else who)

# Everything that varies between people, resolved from the profile first and a
# stable seed second.
static func resolve(who: int, tone: int, hair: int, profile: Dictionary) -> Dictionary:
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
	return {"face":posmod(face,FACES),"tone":tone,"hair":posmod(hair,STYLES.size()),
		"colour":Color(HAIR_COLOURS[colour]),"colour_id":colour,
		"eyes":0 if home.has("faces") else pick(EYES[tone],hashed/1709),
		"vary":(posmod(hashed/3571,100)/100.0-.5) if not profile.has("look") else 0.0}

static func skin_values(material: ShaderMaterial, prefix: String, look: Dictionary) -> void:
	var tone: Dictionary = TONES[look.tone]
	material.set_shader_parameter("skin_map",image(prefix+tone.base+".webp"))
	material.set_shader_parameter("blend_map",image(prefix+tone.blend+".webp"))
	material.set_shader_parameter("blend",clampf(tone.mix+look.vary*.5,0,1))
	var tint: Color = tone.tint
	tint = tint*(1.0+look.vary*.16)
	material.set_shader_parameter("tint",Vector3(tint.r,tint.g,tint.b))

static func head_material(look: Dictionary, feature: int, sweat: float) -> ShaderMaterial:
	var material := shader("head")
	skin_values(material,"head_",look)
	material.set_shader_parameter("masks",image("head_masks.png"))
	material.set_shader_parameter("detail",image("head_detail.png"))
	material.set_shader_parameter("hair",look.colour.lerp(Color("171110"),lerpf(.36,.10,minf(1,look.colour.get_luminance()*1.5))))
	material.set_shader_parameter("scalp",STYLES[look.hair].scalp)
	material.set_shader_parameter("eye_row",float(look.eyes))
	material.set_shader_parameter("sweat",sweat)
	# 0 clean, 1 freckles, 2 moustache, 3 full beard, 4 stubble, 5 goatee
	material.set_shader_parameter("freckles",1.0 if feature == 1 else 0.0)
	material.set_shader_parameter("tache",[0.0,0.0,.92,.92,.45,.90][feature])
	material.set_shader_parameter("beard",[0.0,0.0,0.0,.92,.42,0.0][feature])
	return material

static func limb_material(look: Dictionary, accessory: int, cloth: Color, sweat: float) -> ShaderMaterial:
	var material := shader("limbs")
	skin_values(material,"limbs_",look)
	material.set_shader_parameter("cloth",image("res://art/cloth.png"))
	material.set_shader_parameter("sweat",sweat)
	material.set_shader_parameter("cover",[0,1,1,2][clampi(accessory,0,3)])
	material.set_shader_parameter("wrap_color",[Color.WHITE,Color("f3f4f6"),Color("141525"),cloth][clampi(accessory,0,3)])
	return material

static func hair_material(look: Dictionary) -> ShaderMaterial:
	var style: Dictionary = STYLES[look.hair]
	var material := shader("hair")
	var cap: bool = style.get("cap",false)
	material.set_shader_parameter("strands",image("strands.png" if cap else "hair_%s.webp"%style.mesh))
	material.set_shader_parameter("cap",cap)
	material.set_shader_parameter("curl",style.get("curl",0.0))
	material.set_shader_parameter("brow",style.get("brow",-1.0))
	material.set_shader_parameter("color",look.colour)
	material.set_shader_parameter("band",look.colour.lightened(.10))
	return material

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
	# Busy shirts keep a plain weave.
	material.set_shader_parameter("weave_style",0 if kit.pattern in STRIPS and kit.pattern != "racing" else posmod(club,6) if club >= 0 else 4)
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
	material.set_shader_parameter("maker",stamp_rect("maker"))
	material.set_shader_parameter("badge",stamp_rect("badge%d"%posmod(club,4)))
	material.set_shader_parameter("emblem",stamp_rect("emblem%d"%posmod(club/4+club,4)))
	if club >= 0:
		var r := stamp_rect("sponsor%d"%posmod(club*5+2,8))
		material.set_shader_parameter("sponsor",r)
		# The atlas is twice as wide as it is tall.
		material.set_shader_parameter("sponsor_size",Vector2(.235,.235*r.w/(r.z*2)))
	else:
		material.set_shader_parameter("sponsor",Vector4.ZERO)
	material.set_shader_parameter("letters",lettering(number,surname))
	if kit.get("plain",false):
		# Everyday clothes for supporters: no crest, maker, sponsor or number.
		for mark in ["maker","badge","emblem","sponsor"]:
			material.set_shader_parameter(mark,Vector4.ZERO)
		material.set_shader_parameter("letters",lettering("",""))
		material.set_shader_parameter("leg_trim",shorts)
		material.set_shader_parameter("ring",socks)
	return material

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

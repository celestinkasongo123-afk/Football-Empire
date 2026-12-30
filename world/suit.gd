extends RefCounted
## Suits: the cuts, cloths and colours there are, what somebody wears when nobody
## has chosen, and how an athlete is dressed in one. A suit is a small dictionary of
## numbers, so it fits into a save.

const Look := preload("res://world/athlete_look.gd")
const CUTS := ["Notch lapel","Peak lapel","Shawl lapel","Double-breasted"]
const MESHES := ["notch","peak","shawl","double"]
const NECKS := ["Bow tie","Tie","Open collar","T-shirt","Tie and waistcoat"]
const CLOTHS := [["Black","16171b"],["Midnight","141a30"],["Navy","18213c"],["Royal blue","21377e"],["Charcoal","34363c"],["Steel","6b727e"],["Pearl grey","a3a7ad"],["Burgundy","451320"],["Bottle green","123226"],["Brown","4a3325"],["Sand","b8a27e"],["Ivory","e6dfcf"],["White","e9eaed"],["Plum","3f1f45"],["Petrol","12414c"],["Crimson","931a26"]]
const WEAVES := ["Plain","Pinstripe","Check","Velvet"]
const LAPELS := ["Same cloth","Black satin","Midnight satin","Grey satin"]
const TROUSERS := ["Same cloth","Black","Charcoal"]
const SHIRTS := [["White","eef0f4"],["Black","15161a"],["Sky blue","bcd3ee"],["Pink","ecc9cf"],["Grey","8d929b"]]
const TIES := [["Black","121318"],["Navy","1a2650"],["Red","9d1622"],["Silver","b9bec7"],["Gold","b98a2c"],["Green","17553a"],["Purple","4d2a6b"],["Sky blue","6fa3dc"],["White","eceef2"]]
const PRINTS := ["Plain","Stripes","Dots","Knitted"]
const SQUARES := ["None","White","Red","Navy","Gold"]
const SQUARE_TONES := ["","f1f2f5","a51c28","1b2a5c","c4963a"]
const SHOES := [["Black","15151a"],["Dark brown","3b2417"],["Tan","8a5a33"],["White","e6e6e8"]]
## What the wardrobe offers: field, title and options.
const FIELDS := [["cut","Jacket",CUTS],["neck","Worn with",NECKS],["cloth","Cloth",CLOTHS],["weave","Weave",WEAVES],["lapel","Lapels",LAPELS],["trousers","Trousers",TROUSERS],["shirt","Shirt",SHIRTS],["tie","Tie colour",TIES],["print","Tie pattern",PRINTS],["square","Handkerchief",SQUARES],["shoes","Shoes",SHOES]]
const BASIC := {"cut":1,"neck":0,"cloth":0,"weave":0,"lapel":1,"trousers":0,"shirt":0,"tie":0,"print":0,"square":0,"shoes":0}
## Ready-made outfits, a quick start for the wardrobe.
const SETS := [["Black tie",{}],["Midnight shawl",{"cut":2,"cloth":1,"lapel":1,"trousers":1}],["White jacket",{"cut":2,"cloth":11,"lapel":0,"trousers":1,"square":2}],
	["Royal blue",{"cut":0,"neck":1,"cloth":3,"lapel":0,"tie":8,"print":1,"square":1,"shoes":1}],["Open collar",{"cut":0,"neck":2,"cloth":0,"lapel":0}],["All black",{"cut":0,"neck":3,"cloth":0,"lapel":0,"shirt":1}],
	["Six buttons",{"cut":3,"neck":1,"cloth":2,"lapel":0,"weave":1,"tie":2,"square":1,"shoes":1}],["Burgundy velvet",{"cut":2,"cloth":7,"weave":3,"lapel":1,"trousers":1}],
	["Grey three-piece",{"cut":0,"neck":4,"cloth":5,"weave":2,"lapel":0,"tie":1,"square":1,"shoes":1}],["Emerald",{"cut":1,"neck":0,"cloth":8,"weave":3,"lapel":1,"trousers":1}]]
# Mean colour of the arms in each skin set, for an open collar.
const FLESH := {"light":Color(.894,.686,.557),"olive":Color(.816,.655,.553),"mature":Color(.843,.678,.561),"dark":Color(.357,.227,.157),"deep":Color(.404,.255,.169)}

static func option(list: Array, index: int) -> String:
	var item = list[clampi(index,0,list.size()-1)]
	return item[0] if item is Array else item

static func whole(suit: Dictionary) -> Dictionary: return BASIC.merged(suit,true)

## What the created player wears: their own choice, or black tie.
static func own(p: Dictionary) -> Dictionary: return whole(p.get("suit",{}))

static func valid(suit) -> bool:
	if not suit is Dictionary: return false
	for field in FIELDS: if suit.has(field[0]) and (not suit[field[0]] is int or suit[field[0]] < 0 or suit[field[0]] >= field[2].size()): return false
	return true

## Everybody else has a taste as well, always the same one. Evenings are dark.
static func taste(id: int, evening := true) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["suit",id])
	var pick := func(list: Array): return list[rng.randi()%list.size()]
	if evening and rng.randf() < .62:
		return whole({"cut":pick.call([0,1,1,2,2,3]),"cloth":pick.call([0,0,0,1,1,2]),"lapel":1,"neck":pick.call([0,0,0,0,2]),"square":pick.call([0,0,1])})
	var cloth: int = pick.call([0,0,1,2,2,3,4,4,5])
	return whole({"cut":pick.call([0,0,0,1,3]),"cloth":cloth,"weave":pick.call([0,0,0,0,1,2]),"lapel":0,"neck":pick.call([1,1,1,2,2,3,4]),"shirt":pick.call([0,0,0,0,2,1]) ,"tie":pick.call([0,0,1,1,2,3,6]),"print":pick.call([0,0,1,2]),"square":pick.call([0,1,1]),"shoes":pick.call([0,0,1])})

static func colours(raw: Dictionary) -> Dictionary:
	var s := whole(raw)
	var cloth := Color(CLOTHS[s.cloth][1])
	var out := {"jacket":cloth,"trousers":[cloth,Color("131418"),Color("2c2e34")][s.trousers],"lapel":[cloth,Color("0d0d11"),Color("12172c"),Color("555a64")][s.lapel],"satin":0.0 if s.lapel == 0 else 1.0,
		"linen":Color(SHIRTS[s.shirt][1]),"tie":Color(TIES[s.tie][1]),"handkerchief":Color(SQUARE_TONES[s.square]) if s.square > 0 else Color.WHITE,"shoe":Color(SHOES[s.shoes][1]),"waistcoat":cloth}
	out.tie_ink = Color("e9ebf0") if out.tie.get_luminance() < .35 else Color("1a2650")
	out.button = Color("0d0d11") if s.lapel > 0 or cloth.get_luminance() < .12 else cloth.darkened(.55)
	return out

static func material(raw: Dictionary, look := {}) -> ShaderMaterial:
	var s := whole(raw)
	var m := Look.shader("suit")
	m.set_shader_parameter("cloth",Look.image("res://art/cloth.png"))
	var tones := colours(s)
	for key in tones: m.set_shader_parameter(key,tones[key])
	for key in raw.get("tones",{}): m.set_shader_parameter(key,Color(raw.tones[key]))
	m.set_shader_parameter("everyday",s.cut == 4)
	m.set_shader_parameter("weave",s.weave)
	m.set_shader_parameter("tie_print",s.print)
	m.set_shader_parameter("pleats",s.neck == 0)
	m.set_shader_parameter("vested",s.neck == 4)
	m.set_shader_parameter("crossed",s.cut == 3)
	m.set_shader_parameter("single",s.neck == 0 or s.cut == 2)
	if not look.is_empty():
		var shade: Dictionary = Look.SHADES[look.shade]
		var skin: Color = FLESH[shade.base].srgb_to_linear().lerp(FLESH[shade.blend].srgb_to_linear(),shade.mix)*shade.tint
		m.set_shader_parameter("skin",Vector3(skin.r*1.18,skin.g*1.30,skin.b*1.38)*(1.0+look.vary*.16))
	return m

## Which meshes make up a suit.
static func parts(raw: Dictionary) -> Array:
	var s := whole(raw)
	# The fifth cut is no suit at all: a plain open jacket of everyday life.
	if s.cut == 4: return ["suit","suit_shoes","suit_open","suit_throat"] if s.neck == 2 else ["suit","suit_shoes","suit_tee"]
	var out := ["suit","suit_"+MESHES[s.cut],"suit_shoes",["suit_shirt","suit_shirt","suit_open","suit_tee","suit_shirt"][s.neck]]
	if s.neck in [1,4]: out.append("suit_tie")
	if s.neck == 2: out.append("suit_throat")
	if s.square > 0: out.append("suit_square")
	return out

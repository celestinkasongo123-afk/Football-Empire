extends RefCounted
## Finds the picture for a story or a post: a photograph from the album, or a
## scene for the photo desk with the right people, strips, place and colours.

const Newsroom = preload("res://career/newsroom.gd")
const Album = preload("res://career/album.gd")
const Look = preload("res://world/athlete_look.gd")
const SKY := ["day","night","dusk","rain","night","day"]
const CROWDS := ["fans_joy","fans_scarves","fans_sing","fans_worry","fans_sad","fans_flags","fans_back","fans_smoke","fans_seat"]

## Colours, badge and strip of a club, or of a country.
static func colours(a, club: String) -> Dictionary:
	var c = a.career
	var at := Newsroom.locate(c,club)
	var kit: Dictionary
	if at < 0: kit = a.Kits.national(club) if club != "" else a.club_kit()
	else: kit = a.Kits.pair(at,at+1)[0]
	var out := {"one":kit.shirt,"two":kit.trim if a.Kits.distance(kit.shirt,kit.trim) > .25 else (Color.WHITE if kit.shirt.get_luminance() < .6 else Color("20242e")),"kit":kit}
	if at >= 0: out.crest = at
	return out

## A spec for ui/photo_desk.gd from words such as ["*","half","fists"].
static func scene(a, words: String, facts: Dictionary, seed_id: int) -> Dictionary:
	var c = a.career
	var part := words.split(" ",false)
	var club: String = facts.get("c",c.club)
	var tones := colours(a,club)
	var spec := {"one":tones.one,"two":tones.two,"seed":seed_id}
	if tones.has("crest"): spec.crest = tones.crest
	var place := part[0]
	if place == "*": place = SKY[absi(seed_id)%SKY.size()]
	if place == "ground": place = ground_plate(c,facts.get("home",club))
	if place in ["dressing","train","tunnel","wall"] and part.size() == 1: place = "half_"+place
	spec.plate = place
	if part.size() < 3: return spec
	spec.view = part[1]
	var poses := part[2].split("+",false)
	var duel := part[2].split("/",false)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id
	var star := star_of(c,facts)
	var squad := Newsroom.squad_of(c,club) if not facts.get("young",false) else preload("res://career/youth.gd").crew(c,club,int(facts.get("n",18)))
	if star.is_empty() and squad.size() > 10: star = squad[1+rng.randi()%10]
	if star.is_empty():
		spec.erase("view")
		spec.plate = "fans_flags"
		return spec
	spec.cast = []
	var full: bool = part[1] == "full"
	var turn := rng.randf_range(-.35,.35)
	if poses[0] in ["strike","volley","scissor","header","dribble","run"]: turn = (.75 if rng.randf() < .5 else -.75)+rng.randf_range(-.2,.2)
	var forward := 1.3 if full else 0.0
	if part[2] == "duel" or duel.size() == 2:
		var other := Newsroom.squad_of(c,facts.get("o","")) if not facts.get("young",false) else preload("res://career/youth.gd").crew(c,facts.get("o",""),int(facts.get("n",18)))
		var rival: Dictionary = other[2+rng.randi()%9] if other.size() > 10 else {}
		if not rival.is_empty():
			var theirs := colours(a,facts.o)
			var strips: Array = a.Kits.pair(tones.crest,theirs.crest) if tones.has("crest") and theirs.has("crest") else [tones.kit,theirs.kit]
			if duel.size() == 2: spec.cast = [{"who":star,"kit":strips[0],"pose":duel[0],"yaw":.62,"at":Vector3(-.36,0,.85)},{"who":rival,"kit":strips[1],"pose":duel[1],"yaw":-.62,"at":Vector3(.36,0,.85)}]
			else: spec.cast = [{"who":star,"kit":strips[0],"pose":"dribble","yaw":.30,"at":Vector3(-.42,0,forward)},{"who":rival,"kit":strips[1],"pose":["tackle","run"][rng.randi()%2],"ball":false,"yaw":-.25,"at":Vector3(.72,0,forward-.35)}]
			return spec
		poses = PackedStringArray(["dribble"])
	var kit: Dictionary = tones.kit
	if facts.has("fan"): kit = {"shirt":kit.shirt,"trim":kit.trim,"shorts":Color("22283a"),"socks":Color("22283a"),"pattern":"plain","plain":true}
	var man := {"who":star,"kit":kit,"pose":poses[0],"yaw":turn,"at":Vector3(0,0,forward),"tones":[tones.one,tones.two]}
	if facts.get("kind","") in ["gala_ball","prize","honours","gala_named"] or poses[0] == "sign":
		# Prizes and contracts call for a suit.
		man.kit = preload("res://world/gala.gd").suit(star)
		if poses[0] == "sign" and not star.has("suit"): man.kit.suit = preload("res://world/suit.gd").taste(absi(int(star.get("id",0))),false)
		tones.kit = man.kit
	if part.size() > 3:
		if part[3] == "captain": man.captain = true
		else: man.prize = facts.get("k","ball") if part[3] == "prize" or facts.has("k") else part[3]
	elif facts.get("t","") != "" and poses[0] in ["hoist","hug"]: man.prize = facts.t
	if poses[0] == "selfie":
		man.scarf = facts.has("fan")
		man.yaw = rng.randf_range(-.16,.16)
	if poses[0] == "scarf": man.at = Vector3(0,-.20,-.35)
	if poses[0] == "hoist" and not full: man.at = Vector3(0,-.62,-1.9)
	if poses[0] in ["up","point"] and not full: man.at = Vector3(0,-.26,-.8)
	if poses[0] in ["fists","clap","relief"] and not full: man.at = Vector3(0,-.12,-.4)
	if poses[0] == "header": man.at = Vector3(0,0,-1.2)
	if poses[0] == "sign": man.yaw = rng.randf_range(-.12,.12)
	spec.cast = [man]
	# Team mates join in, or run along.
	var crew := poses.slice(1)
	if "+" in part[2] and crew.is_empty(): crew = PackedStringArray(["run"])
	var used := [star.get("id",-1)]
	for i in crew.size():
		if squad.size() < 11: break
		var mate: Dictionary = squad[1+rng.randi()%10]
		var guard := 0
		while mate.id in used and guard < 20:
			mate = squad[1+rng.randi()%10]
			guard += 1
		used.append(mate.id)
		var side := -1.0 if i%2 == 0 else 1.0
		spec.cast.append({"who":mate,"kit":kit,"pose":crew[i],"ball":false,"yaw":turn+side*.35 if crew[i] != "run" else turn,"at":man.at+Vector3(side*(.78 if crew[i] != "run" else 1.35),0,-.35-.3*i),"tones":man.tones})
	return spec

static func star_of(c, facts: Dictionary) -> Dictionary:
	if facts.has("fan"): return preload("res://career/feed.gd").person(facts.fan)
	if facts.has("who") and int(facts.who) >= 0:
		var p := Newsroom.person(c,int(facts.who))
		if not p.is_empty() and (not facts.has("p") or p.name == facts.p): return p
	if facts.get("p","") != "": return Newsroom.named(c,facts.p,facts.get("c",""))
	return {}

static func ground_plate(c, club: String) -> String:
	var at := Newsroom.locate(c,club)
	if at < 0: return "ground_grand"
	var profile: Dictionary = preload("res://world/grounds.gd").profile(c.Universe.keys[at],club,false)
	var kind: String = preload("res://world/bowl.gd").ground(profile).name
	return "ground_"+kind.to_lower()

static func from_file(c, file: String) -> Dictionary: return {"key":"file:%s"%Album.path(c,file),"file":Album.path(c,file)}

## All pictures of a story, the leading one first.
static func of(a, item: Dictionary, count := 1) -> Array:
	var c = a.career
	var out := []
	var files := []
	if item.get("photo","") != "": files.append(item.photo)
	for file in item.get("gallery",[]): if file not in files: files.append(file)
	for file in files:
		if out.size() >= count: return out
		if FileAccess.file_exists(Album.path(c,file)) or a.desk.cache.has("file:%s"%Album.path(c,file)): out.append(from_file(c,file))
	if out.size() >= count: return out
	var facts := Newsroom.read(c,item)
	var seed_id := hash([item.get("text",""),item.get("season",1),item.get("week",1)])
	for words in Newsroom.scenes(c,item,count-out.size()): out.append(scene(a,words,facts,seed_id))
	return out

## Draws a picture so that it fills `area`, or a quiet plate until it is ready.
static func paint(a, s: CanvasItem, spec: Dictionary, area: Rect2, focus := Vector2(-1,0), cut := 0.0) -> bool:
	# Wide cards cut a strip out of a picture. Faces have to be on it.
	if focus.x < 0: focus = Vector2(.5,{"half":.16,"close":.10,"self":.12,"full":.46}.get(spec.get("view",""),.42))
	var Style = a.Style
	var image: Texture2D = a.desk.picture(spec)
	if image == null:
		Style.slab(s,area,Color(spec.get("one",Style.PLATE),1).darkened(.62),Color(spec.get("one",Style.PLATE),1).darkened(.80),cut)
		return false
	var whole := image.get_size()
	var k := maxf(area.size.x/whole.x,area.size.y/whole.y)
	var part := area.size/k
	var at := (whole-part)*focus
	if cut <= 0:
		s.draw_texture_rect_region(image,area,Rect2(at,part))
		return true
	var points: PackedVector2Array = Style.shape(area,cut)
	var uv := PackedVector2Array()
	for p in points: uv.append((at+(p-area.position)/k)/whole)
	s.draw_polygon(points,PackedColorArray([Color.WHITE]),uv,image)
	return true

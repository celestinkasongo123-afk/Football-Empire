extends RefCounted

# In club ID order. Shirt, trim, shorts, socks and tailoring.
const CLUBS := [
	["1751ff","ffffff","edf3ff","1751ff","chevron"],
	["ff590c","10172b","182239","ff590c","yoke"],
	["78dcff","61213a","ffffff","ffffff","sleeves"],
	["de1032","ffffff","ffffff","de1032","stripe"],
	["641ab0","ffc548","361654","641ab0","band"],
	["fff1cc","123258","123258","fff1cc","hoops"],
	["007158","ffffff","007158","ffffff","sleeves"],
	["181d2f","f7c246","181d2f","181d2f","stripe"],
	["9f143f","a9ebff","ffffff","9f143f","yoke"],
	["ffdb16","141931","141931","ffdb16","band"],
	["0ce0de","093078","093078","0ce0de","chevron"],
	["f9fcff","dc1c44","f9fcff","f9fcff","hoops"],

	["cf1244","132752","132752","cf1244","hoops"],
	["243986","ffae1e","243986","ffffff","sleeves"],
	["faf7eb","2841b4","2841b4","faf7eb","band"],
	["ffd038","2343ce","2343ce","ffffff","chevron"],
	["137545","ffdb44","ffffff","137545","stripe"],
	["ec6330","ffffff","ec6330","ffffff","sleeves"],
	["61263f","ffd386","61263f","61263f","yoke"],
	["81ffbf","142037","142037","81ffbf","band"],
	["201b28","ff3865","201b28","ff3865","chevron"],
	["56baff","ffffff","ffffff","56baff","stripe"],
	["ecbbff","492367","492367","ecbbff","yoke"],
	["04489d","ffffff","04489d","ffffff","hoops"],

	["fcfaff","272730","272730","fcfaff","stripe"],
	["991120","f7ca52","ffffff","991120","chevron"],
	["1340ee","111529","111529","1340ee","hoops"],
	["ffc440","5e1734","5e1734","ffc440","sleeves"],
	["098a85","ffffff","ffffff","098a85","band"],
	["292341","c7fd40","292341","292341","yoke"],
	["ba60ed","301846","301846","ba60ed","stripe"],
	["ff475f","ffffff","ff475f","ffffff","band"],
	["3fcfff","101f5b","ffffff","3fcfff","yoke"],
	["205528","fff6d9","ffffff","205528","hoops"],
	["ff9466","26303f","26303f","ff9466","chevron"],
	["233751","ffffff","ffffff","233751","sleeves"]
]

const Universe = preload("res://career/universe.gd")
static var marks = {}
static var sources = {}
static var atlas_keys = []

static func crest(id:int):
	if id<36 or id>=Universe.keys.size(): return null
	var key = Universe.keys[id]
	if marks.has(key): return marks[key]
	var path = "res://art/"+key+".svg"
	if ResourceLoader.exists(path):
		marks[key] = load(path)
	else:
		if atlas_keys.is_empty():
			atlas_keys = JSON.parse_string(FileAccess.get_file_as_string("res://data/club_marks.json"))
		var slot = atlas_keys.find(key)
		if slot<0: return null
		var badge = AtlasTexture.new()
		badge.atlas = load("res://art/club_marks.png")
		badge.region = Rect2(slot%22*160,slot/22*160,160,160)
		badge.filter_clip = true
		marks[key] = badge
	return marks[key]

const CUTS = ["rails","sash","halves","check","pinstripe","arrows","racing","fade","quarters","ribs"]
# ---- season kits ----
#
# Every club has three kits a season, worked out from the club, the season and
# data/club_kits.json. Nothing is stored, so older careers get them as well.
# The home kit keeps the club's colours and layout. The change kits use a colour
# the club has worn before or, now and then, one it has never worn.

## Season shown by the menus and matches. Set by main.gd from the open career.
static var season := 1
## Sponsors a manager signed: club key to rows of [season, brand, seasons].
static var signings := {}
static var palettes := {}
static var sets := {}
static var trade := {}

const FRESH = ["5c2a94","c3aae6","a6ecce","0d7c80","ff6257","fb8b7a","b9ee2e","f9731c","7a1530","0b3d2e","dcc49a","7cc4ee","d6ae4e","343a46","ee2f86","18b7b4","a1683a","f3ead2","1b49c4","c4cad4"]
const SHADES = {"White":"f7f8fc","Cream":"f3ead2","Silver":"c4cad4","Grey":"8b95a5","Charcoal":"343a46","Black":"0d0e14","Navy":"142250","Royal blue":"1b49c4","Blue":"2167d8","Azure":"2ba6e8","Sky blue":"7cc4ee",
	"Turquoise":"18b7b4","Teal":"0d7c80","Mint":"a6ecce","Green":"0c8a48","Forest green":"0b3d2e","Olive":"6d7440","Lime":"b9ee2e","Yellow":"ffdc1f","Gold":"d6ae4e","Amber":"f8a51b","Orange":"f9731c",
	"Salmon":"fb8b7a","Coral":"ff6257","Pink":"f59cc0","Hot pink":"ee2f86","Red":"d8152c","Crimson":"b3102f","Burgundy":"7a1530","Purple":"5c2a94","Lilac":"c3aae6","Brown":"5d3a26","Bronze":"a1683a","Sand":"dcc49a"}
const DESIGNS = {"rails":"Stripes","sash":"Sash","halves":"Halves","check":"Checks","pinstripe":"Pinstripes","arrows":"Arrows","racing":"Racing bands","fade":"Fade","quarters":"Quarters","ribs":"Hoops",
	"chevron":"Chevron","fadestripes":"Fading stripes","bolts":"Lightning","shards":"Facets","waves":"Waves","centre":"Centre stripe","brush":"Brush strokes","diamonds":"Diamonds","dots":"Halftone",
	"contours":"Contour lines","shoulders":"Shoulder blocks","flash":"Side flashes","twin":"Chest band","marble":"Marble","splitfade":"Diagonal fade","trio":"Three lines","hoopfade":"Fading hoops","clean":"Classic","hooped":"Hoops"}
const TONAL = ["shards","waves","contours","dots","marble","diamonds","pinstripe","brush","bolts","arrows","fade","check","rails","ribs","clean"]
const BOLD = ["sash","halves","fadestripes","bolts","shards","waves","brush","diamonds","dots","shoulders","flash","trio","hoopfade","splitfade","marble","arrows","fade","centre","twin","quarters"]

static func shade(tone: Color) -> String:
	var best := ""
	var gap := INF
	for name in SHADES:
		var d := distance(tone,Color(SHADES[name]))
		if d<gap:
			gap = d
			best = name
	return best

static func _dice(text: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(text)
	return rng

static func _palette(id: int) -> Dictionary:
	if palettes.is_empty():
		palettes = JSON.parse_string(FileAccess.get_file_as_string("res://data/club_kits.json"))
		sources = JSON.parse_string(FileAccess.get_file_as_string("res://data/club_art.json"))
	if id<36:
		var row: Array = CLUBS[posmod(id,CLUBS.size())]
		return {"home":row.slice(0,4),"layout":{"stripe":"stripes","hoops":"hoops","sleeves":"sleeves","band":"band","yoke":"sleeves"}.get(row[4],"plain"),"past":[]}
	return palettes[Universe.keys[id]]

static func key_of(id: int) -> String:
	return Universe.keys[id] if id>=0 and id<Universe.keys.size() else "fiction.%d"%id

static func _shopfront() -> void:
	if trade.is_empty(): trade = JSON.parse_string(FileAccess.get_file_as_string("res://data/sponsors.json"))

static func brand(index: int) -> Dictionary:
	_shopfront()
	return trade.brands[posmod(index,trade.brands.size())]

static func makers() -> Array:
	_shopfront()
	return trade.makers

## A brand for this club. Some brands only advertise at home, so they are more
## likely to be found there.
static func _brand_for(id: int, rng: RandomNumberGenerator, not_these: Array) -> int:
	_shopfront()
	var land := key_of(id).get_slice(".",0)
	var pool := []
	for i in trade.brands.size():
		if i in not_these: continue
		var home: Array = trade.brands[i].home
		if home.is_empty(): pool.append(i)
		elif land in home: pool.append_array([i,i,i])
	return pool[rng.randi()%pool.size()]

## The shirt deal in force: brand, first and last season, and the brand before.
static func deal(id: int, year := season) -> Dictionary:
	var rng := _dice(key_of(id)+" sponsor")
	var now := {"brand":_brand_for(id,rng,[]),"since":1-rng.randi_range(0,3),"until":rng.randi_range(1,4),"before":-1,"signed":1}
	var rows: Array = signings.get(key_of(id),[])
	for row in rows:
		if row[0]>year: break
		if row[0]>1 or rows.size()>0:
			var last: int = deal_before(id,row[0],rows).brand
			now = {"brand":int(row[1]),"since":int(row[0]),"until":int(row[0]+row[2]-1),"before":last if last!=int(row[1]) else -1,"signed":int(row[0])}
			rng = _dice("%s %d"%[key_of(id),row[0]])
	while now.until<year:
		var start: int = now.until+1
		var length := rng.randi_range(2,5)
		# About a third of all deals are extended.
		if rng.randf()<.32:
			now.until += length
			now.signed = start
		else: now = {"brand":_brand_for(id,rng,[now.brand]),"since":start,"until":start+length-1,"before":now.brand,"signed":start}
	return now

## Offers a manager can choose from in the season a shirt deal runs out: the
## present sponsor and two others, as brand, seasons and payment.
static func proposals(id: int, year: int, strength: float) -> Array:
	var rows: Array = signings.get(key_of(id),[])
	if year<2 or rows.any(func(row): return int(row[0])==year) or deal(id,year).signed!=year: return []
	var rng := _dice("%s offers %d"%[key_of(id),year])
	var present: int = deal(id,year-1).brand
	var picks := [present]
	while picks.size()<3: picks.append(_brand_for(id,rng,picks))
	var out := []
	var worth := pow(maxf(strength-45,6.0)/40.0,2.0)*9000000
	for i in 3:
		var length: int = [2,1,4][(i+rng.randi()%3)%3]
		out.append({"brand":picks[i],"seasons":length,"payment":50000*roundi(worth*(.55+.18*length)*rng.randf_range(.82,1.22)/50000)})
	return out

## The printed logo, white on black. Draw it with an additive material.
static func logo(index: int) -> AtlasTexture:
	return _print(brand(index).rect)

static func maker_logo(index: int) -> AtlasTexture:
	return _print(makers()[posmod(index,6)].rect)

static func _print(rect: Array) -> AtlasTexture:
	var out := AtlasTexture.new()
	out.atlas = load("res://art/sponsors.png")
	var size := out.atlas.get_size()
	out.region = Rect2(rect[0]*size.x,rect[1]*size.y,rect[2]*size.x,rect[3]*size.y)
	return out

static func deal_before(id: int, year: int, rows: Array) -> Dictionary:
	var kept := signings
	signings = signings.duplicate()
	signings[key_of(id)] = rows.filter(func(row): return row[0]<year)
	var out := deal(id,year-1)
	signings = kept
	return out

## Seasons, first to last, in which this club wears its kit maker.
static func maker_of(id: int, year: int) -> int:
	var rng := _dice(key_of(id)+" maker")
	var mark := rng.randi()%6
	var until := rng.randi_range(2,7)
	while until<year:
		if rng.randf()<.5: mark = (mark+rng.randi_range(1,5))%6
		until += rng.randi_range(4,8)
	return mark

static func _tone_on(shirt: Color, amount := 1.0) -> Color:
	return shirt.lerp(Color("0a0c18") if shirt.get_luminance()>.30 else Color.WHITE,(.15 if shirt.get_luminance()>.30 else .13)*amount)

static func _finish(kit: Dictionary, rng: RandomNumberGenerator, second: Color, third: Color) -> void:
	kit.cuff = [0,1,2,3][rng.randi()%4]
	kit.piping = [0,0,1,2][rng.randi()%4]
	kit.weave = rng.randi()%6 if kit.pattern in ["clean","flash","shoulders","trio","centre","twin"] else 0
	kit.accent = third
	kit.collar = [second,second,kit.shirt,third][rng.randi()%4]
	kit.gauge = [.052,.064,.078,.094,.118][rng.randi()%5]
	kit.cut = rng.randi()%5
	kit.trim = second

static func _home(id: int, year: int) -> Dictionary:
	var data := _palette(id)
	var rng := _dice("%s home %d"%[key_of(id),year])
	var shirt := Color(data.home[0])
	var second := Color(data.home[1])
	if distance(shirt,second)<.35: second = Color("f7f8fc") if shirt.get_luminance()<.55 else Color("142250")
	var layout: String = data.layout
	if layout=="": layout = ["plain","plain","stripes","sleeves","centre","halves","hoops","sash"][_dice(key_of(id)).randi()%8]
	var kit := {"shirt":shirt,"weave_ink":second,"arms":shirt}
	var third := second
	if data.past.size()>0 and rng.randf()<.40: third = Color(data.past[rng.randi()%data.past.size()])
	match layout:
		"stripes": kit.pattern = ["rails","rails","rails","fadestripes"][rng.randi()%4]
		"hoops": kit.pattern = ["hooped","hooped","hooped","hoopfade"][rng.randi()%4]
		"centre": kit.pattern = ["centre","centre","trio"][rng.randi()%3]
		"halves","sash","check","quarters","pinstripe": kit.pattern = layout
		"band","chevron": kit.pattern = "twin"
		_:
			kit.pattern = TONAL[rng.randi()%TONAL.size()]
			kit.weave_ink = _tone_on(shirt)
			if layout=="sleeves": kit.arms = second
			elif rng.randf()<.28:
				kit.pattern = ["flash","shoulders","pinstripe","trio"][rng.randi()%4]
				kit.weave_ink = second
	_finish(kit,rng,second,third)
	if kit.pattern in ["rails","fadestripes","hooped","hoopfade"] and layout!="plain": kit.piping = 0
	if layout=="hoops":
		kit.gauge = [.070,.078,.088][rng.randi()%3]
		kit.cuff = 1
	kit.shorts = Color(data.home[2]) if data.home[2]!="" else second if _dice(key_of(id)+"s").randi()%2 else shirt
	kit.socks = Color(data.home[3]) if data.home[3]!="" else shirt
	kit.origin = "home"
	return kit

## Colour of a change kit and where it comes from.
static func _change_colour(id: int, year: int, index: int, taken: Array) -> Array:
	var data := _palette(id)
	var key := key_of(id)
	var now: Array = data.get("now",[])
	if year==1 and now.size()>=index:
		var real := Color(now[index-1][0])
		if taken.all(func(t): return distance(t,real)>=.42): return [real,"now"]
	var worn: Array = data.past.duplicate()
	for row in now: worn.append(row[0])
	var rng := _dice("%s change %d %d"%[key,year,index])
	var new := rng.randf()<(.20 if index==1 else .38) or worn.is_empty() and rng.randf()<.25
	var pool: Array = FRESH.filter(func(tone): return worn.all(func(old): return distance(Color(old),Color(tone))>.30)) if new else worn if not worn.is_empty() else [data.home[1],"f7f8fc","0d0e14","142250","ffdc1f"]
	# One fixed order per club, stepped through so that a colour rests a while.
	var order := pool.duplicate()
	var mix := _dice(key+(" fresh" if new else " worn"))
	for i in range(order.size()-1,0,-1):
		var j := mix.randi()%(i+1)
		var hold = order[i]
		order[i] = order[j]
		order[j] = hold
	for step in order.size():
		var tone := Color(order[(year*2+index+step)%order.size()])
		if taken.all(func(t): return distance(t,tone)>=.42): return [tone,"new" if new else "past" if not worn.is_empty() else "club"]
	for tone in ["f7f8fc","0d0e14","ffdc1f","0c8a48","f9731c"]:
		if taken.all(func(t): return distance(t,Color(tone))>=.42): return [Color(tone),"club"]
	return [Color("8b95a5"),"club"]

static func _change(id: int, year: int, index: int, taken: Array) -> Dictionary:
	var data := _palette(id)
	var pick := _change_colour(id,year,index,taken)
	var rng := _dice("%s design %d %d"%[key_of(id),year,index])
	var shirt: Color = pick[0]
	# Trims come from the club, whichever read best on the new colour.
	var inks := [Color(data.home[0]),Color(data.home[1]),Color("f7f8fc"),Color("0d0e14"),Color("d6ae4e")]
	if shirt.get_luminance()>.22: inks.pop_back()	# gold print needs a dark shirt
	inks = inks.filter(func(tone): return distance(tone,shirt)>.55)
	if inks.is_empty(): inks = [Color("f7f8fc") if shirt.get_luminance()<.5 else Color("0d0e14")]
	var second: Color = inks[0 if rng.randf()<.6 else rng.randi()%inks.size()]
	var third: Color = inks[rng.randi()%inks.size()]
	var kit := {"shirt":shirt,"weave_ink":_tone_on(shirt,1.25),"arms":shirt,"origin":pick[1]}
	var roll := rng.randf()
	if roll<.45: kit.pattern = TONAL[rng.randi()%TONAL.size()]
	else:
		kit.pattern = BOLD[rng.randi()%BOLD.size()]
		# Strong prints use the trim colour, or a deep second tone.
		kit.weave_ink = second if roll>.70 or kit.pattern in ["sash","halves","quarters","trio","centre","twin","flash","shoulders"] else _tone_on(shirt,2.6)
		if kit.pattern in ["halves","quarters"] and rng.randf()<.7: kit.weave_ink = _tone_on(shirt,3.0)
	_finish(kit,rng,second,third)
	if kit.pattern in ["halves","quarters"]: kit.trim = kit.weave_ink
	if rng.randf()<.16 and kit.pattern in TONAL: kit.arms = second
	if year==1 and pick[1]=="now":
		var real: Array = data.now[index-1]
		kit.shorts = Color(real[2]) if real[2]!="" else shirt
		kit.socks = Color(real[3]) if real[3]!="" else shirt
	else:
		kit.shorts = shirt if rng.randf()<.62 else second
		kit.socks = shirt if rng.randf()<.60 else second
	return kit

## Home, away and third kit of a club for one season.
static func season_set(id: int, year := season) -> Array:
	var name := "%d %d %s"%[id,year,str(signings.get(key_of(id),""))]
	if sets.has(name): return sets[name]
	var home := _home(id,year)
	var away := _change(id,year,1,[home.shirt])
	var third := _change(id,year,2,[home.shirt,away.shirt])
	var out := [home,away,third]
	var terms := deal(id,year)
	var arm := _dice("%s arm %d"%[key_of(id),(year+hash(key_of(id))%3)/3])
	var small := _brand_for(id,arm,[terms.brand]) if arm.randf()<.6 else -1
	for i in 3:
		out[i].merge({"club":id,"sponsor":terms.brand,"arm_sponsor":small,"maker":maker_of(id,year),"season":year})
		if id>=36: out[i].badge_id = id
	if sets.size()>1600: sets.clear()
	sets[name] = out
	return out

static func _club(id: int) -> Dictionary:
	if id>=0 and id<Universe.keys.size() and (id>=36 or season>1): return season_set(id)[0].duplicate()
	var row: Array = CLUBS[posmod(id,CLUBS.size())]
	return {"shirt":Color(row[0]), "trim":Color(row[1]), "shorts":Color(row[2]),
		"socks":Color(row[3]), "pattern":row[4], "club":posmod(id,CLUBS.size())}

static func distance(a: Color, b: Color) -> float:
	return Vector3(a.r-b.r,a.g-b.g,a.b-b.b).length()

## Both sides for a match. Visitors wear the first of their kits that stands out.
static func pair(home_id: int, away_id: int) -> Array:
	var home := _club(home_id)
	if away_id<36 or home_id<36 or away_id>=Universe.keys.size(): return separate(home,_club(away_id))
	for i in 3:
		var kit: Dictionary = strip(away_id,i)
		if distance(home.shirt,kit.shirt)>=.65: return keepers(home,kit)
	return separate(home,_club(away_id))

# Original national palettes use broad traditional colours, without federation marks.
const NATIONAL = {
	"DR Congo":"COD 149eea ffce20","Nigeria":"NGA 009961 ffffff","Morocco":"MAR ce1632 057350","Senegal":"SEN ffffff 00804f",
	"Ghana":"GHA ffffff 181818","Egypt":"EGY d91030 171717","Algeria":"ALG ffffff 00774d","Cameroon":"CMR 008054 efce18",
	"England":"ENG ffffff 17254c","France":"FRA 12317f ffffff","Germany":"GER ffffff 111111","Italy":"ITA 1866df ffffff",
	"Portugal":"POR b40e32 127251","Spain":"ESP e21124 ffd339","Netherlands":"NED ff7416 142446","Belgium":"BEL 9f1331 ffcd49",
	"Brazil":"BRA ffdd19 168254","Argentina":"ARG 80c9fa ffffff","Colombia":"COL ffdb22 163991","Uruguay":"URU 71bcfb 152138",
	"Peru":"PER ffffff d51323","Chile":"CHI de1735 ffffff","Ecuador":"ECU ffdf33 193185","Paraguay":"PAR e21629 ffffff",
	"Japan":"JPN 1539be ffffff","South Korea":"KOR ed2545 182542","Australia":"AUS ffd335 006b52","Iran":"IRN ffffff dc1632",
	"Qatar":"QAT 901034 ffffff","Saudi Arabia":"KSA 006645 ffffff","Iraq":"IRQ 128953 ffffff","Uzbekistan":"UZB ffffff 3586ff",
	"USA":"USA ffffff 142853","Canada":"CAN e3122d ffffff","Mexico":"MEX 10754c ffffff","Jamaica":"JAM ffdf17 128046",
	"Panama":"PAN e11028 ffffff","Costa Rica":"CRC d81730 283979","Honduras":"HON ffffff 154dd8","Guatemala":"GUA ffffff 67bbee"
}

const FLAGS = {
	"DR Congo":"cd",
	"Nigeria":"ng",
	"Morocco":"ma",
	"Senegal":"sn",
	"Ghana":"gh",
	"Egypt":"eg",
	"Algeria":"dz",
	"Cameroon":"cm",
	"England":"gb-eng",
	"France":"fr",
	"Germany":"de",
	"Italy":"it",
	"Portugal":"pt",
	"Spain":"es",
	"Netherlands":"nl",
	"Belgium":"be",
	"Brazil":"br",
	"Argentina":"ar",
	"Colombia":"co",
	"Uruguay":"uy",
	"Peru":"pe",
	"Chile":"cl",
	"Ecuador":"ec",
	"Paraguay":"py",
	"Japan":"jp",
	"South Korea":"kr",
	"Australia":"au",
	"Iran":"ir",
	"Qatar":"qa",
	"Saudi Arabia":"sa",
	"Iraq":"iq",
	"Uzbekistan":"uz",
	"USA":"us",
	"Canada":"ca",
	"Mexico":"mx",
	"Jamaica":"jm",
	"Panama":"pa",
	"Costa Rica":"cr",
	"Honduras":"hn",
	"Guatemala":"gt",
}

static func flag(country):
	return load("res://art/flags/"+FLAGS[country]+".png")

static func national(country,index=0):
	var data = NATIONAL[country].split(" ")
	var seed = country.hash()
	var pattern = {"DR Congo":"sash","Argentina":"rails","Paraguay":"rails","Peru":"sash",
		"Japan":"arrows","France":"pinstripe","Brazil":"racing"}.get(country,CUTS[seed%CUTS.size()])
	var kit = {"shirt":Color(data[1]),"trim":Color(data[2]),"shorts":Color(data[2]) if seed%2 else Color(data[1]),
		"socks":Color(data[1]),"pattern":pattern,"cut":seed%5,"country":country}
	return variant(kit,seed,index)

static func separate(home:Dictionary,away:Dictionary) -> Array:
	if distance(home.shirt,away.shirt) < .65:
		# Keep club colours as trim on the change strip.
		away.trim = away.shirt
		away.shirt = Color("111328") if distance(home.shirt,Color("111328")) > distance(home.shirt,Color.WHITE) else Color.WHITE
		if away.has("cut"):
			away.cut = (away.cut+2)%5
			away.pattern = "clean" if away.has("weave_ink") else CUTS[(CUTS.find(away.pattern)+3)%CUTS.size()]
			away.merge({"weave_ink":away.trim,"arms":away.shirt,"collar":away.trim},true)
		away.shorts = away.shirt
		away.socks = away.shirt
	return keepers(home,away)

static func keepers(home,away):
	# Maximise separation from both outfield sides and the other keeper.
	var used := [home.shirt,away.shirt]
	for kit in [home,away]:
		var best := -1.0
		for hex in ["ffde39","45edb2","ff269e","963fff","ff5614","20dbff","101321","fafafa","112dff","c0ff04"]:
			var option := Color(hex)
			var nearest := INF
			for worn in used:
				nearest = minf(nearest,distance(option,worn))
			if nearest > best:
				best = nearest
				kit.keeper = option
		used.append(kit.keeper)
	return [home,away]

# A club's three strips independent of the opponent. Automatic clash handling
# remains available as the matchday default.
static func strip(id:int,index:int):
	if id>=36 and id<Universe.keys.size(): return season_set(id)[index].duplicate()
	return variant(_club(id),id,index)

static func variant(kit,id,index):
	if index==0: return kit
	var primary = kit.shirt
	var dark = Color("101831")
	var pale = Color("f6f7ef")
	var change = dark if distance(primary,dark)>distance(primary,pale) else pale
	var accent = primary
	if index==2:
		var best = -1.0
		for j in 12:
			var ink = Color.from_hsv(((id*37+j*30)%360)/360.0,.8,.98)
			var gap = minf(distance(ink,primary),distance(ink,change))
			if gap>best:
				best = gap
				kit.shirt = ink
		accent = dark if kit.shirt.get_luminance()>.45 else pale
	else:
		kit.shirt = change
	kit.trim = accent
	kit.pattern = CUTS[(CUTS.find(kit.pattern)+3*index)%CUTS.size()]
	kit.cut = (kit.cut+2*index)%5
	kit.shorts = accent if index==2 or id%2 else change
	kit.socks = kit.shirt if index==1 else accent
	return kit

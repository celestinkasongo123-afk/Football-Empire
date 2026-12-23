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
const COLOURS = {
	"es.real-madrid-cf":"f8f9ff",
	"de.borussia-dortmund":"ffe11b","de.fc-bayern-munchen":"d7163b","de.borussia-monchengladbach":"f7faf5",
	"de.fc-schalke-04":"1344c8","de.hamburger-sv":"f5f6fc","de.sv-werder-bremen":"138853",
	"fr.olympique-de-marseille":"eafaff","it.ac-milan":"c81b36","it.fc-internazionale-milano":"153eba",
	"it.juventus-fc":"f5f4ef","it.ssc-napoli":"31b5ee","nl.feyenoord-rotterdam":"d42736"
}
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
const SIGNATURE = {
	"es.real-madrid-cf":"pinstripe",
	"de.borussia-dortmund":"arrows","de.fc-bayern-munchen":"pinstripe",
	"en.arsenal-fc":"racing","en.afc-bournemouth":"rails","it.ac-milan":"rails",
	"it.juventus-fc":"rails","it.fc-internazionale-milano":"rails","nl.feyenoord-rotterdam":"halves"
}

static func _club(id: int) -> Dictionary:
	if id>=36 and id<Universe.keys.size():
		var seed = Universe.keys[id].hash()
		var shirt = Color.from_hsv((seed%360)/360.0,0.68+(seed%28)*0.01,0.48+(seed/97%50)*0.01)
		if sources.is_empty():
			sources = JSON.parse_string(FileAccess.get_file_as_string("res://data/club_art.json"))
		var key = Universe.keys[id]
		if sources.has(key): shirt = Color(sources[key].color)
		if COLOURS.has(key): shirt = Color(COLOURS[key])
		var trim = Color("101d34") if shirt.get_luminance()>0.65 else Color("fff6db")
		if key in ["en.afc-bournemouth","it.ac-milan","it.fc-internazionale-milano"]: trim = Color("131826")
		var pattern = SIGNATURE.get(key,CUTS[seed/73%CUTS.size()])
		var cut = seed/11%5
		var shorts = trim if seed%2 or pattern=="rails" else shirt
		if key=="es.real-madrid-cf": shorts = shirt
		if key in ["de.borussia-dortmund","de.fc-bayern-munchen","en.arsenal-fc"]: shorts = trim
		return {"shirt":shirt,"trim":trim,"shorts":shorts,"cut":cut,
			"socks":shirt,"pattern":pattern,"badge_id":id,"club":id}
	var row: Array = CLUBS[posmod(id,CLUBS.size())]
	return {"shirt":Color(row[0]), "trim":Color(row[1]), "shorts":Color(row[2]),
		"socks":Color(row[3]), "pattern":row[4], "club":posmod(id,CLUBS.size())}

static func distance(a: Color, b: Color) -> float:
	return Vector3(a.r-b.r,a.g-b.g,a.b-b.b).length()

static func pair(home_id: int, away_id: int) -> Array:
	return separate(_club(home_id),_club(away_id))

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
			away.pattern = CUTS[(CUTS.find(away.pattern)+3)%CUTS.size()]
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

# Fixed club strips independent of the opponent. Automatic clash handling
# remains available as the matchday default.
static func strip(id:int,index:int):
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

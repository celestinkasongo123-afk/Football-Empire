extends RefCounted
## Nationality and name of invented players. Most come from the country of their
## league, the rest from football countries near and far. Names are mixed from the
## first names and family names of real players of the country.

const NEAR := {"Qatar":"Egypt","Kuwait":"Egypt","Oman":"Egypt","Bahrain":"Egypt","United Arab Emirates":"Egypt","Jordan":"Egypt","Syria":"Egypt","Libya":"Tunisia","Tunisia":"Morocco","Mauritania":"Mali","Iraq":"Egypt","Saudi Arabia":"Egypt",
	"Honduras":"Mexico","El Salvador":"Mexico","Guatemala":"Mexico","Costa Rica":"Mexico","Panama":"Colombia","Dominican Republic":"Mexico","Bolivia":"Peru","Peru":"Colombia","Trinidad and Tobago":"Jamaica","Sierra Leone":"Ghana","Uganda":"Kenya","Kenya":"Nigeria","Zambia":"Zimbabwe","Zimbabwe":"Ghana",
	"Benin":"Togo","Togo":"Côte d'Ivoire","Congo":"DR Congo","Gabon":"Cameroon","Comoros":"Mali","Malta":"Italy","Cyprus":"Greece","Luxembourg":"Belgium","Belarus":"Ukraine","Azerbaijan":"Turkey","Kosovo":"Albania","Estonia":"Finland","Latvia":"Lithuania","Lithuania":"Poland","Armenia":"Georgia",
	"Haiti":"France","Mozambique":"Angola","Guinea-Bissau":"Cape Verde","Israel":"England","Moldova":"Romania"}
## Where players from abroad come from, by country of the league.
const GUESTS := {"en":["Ireland","Scotland","Wales","Nigeria","France","Jamaica","Ghana","Netherlands"],"es":["Argentina","Uruguay","Portugal","Morocco","Colombia","France","Venezuela","Brazil"],"de":["Austria","Turkey","Poland","Croatia","Switzerland","Bosnia and Herzegovina","France","Ghana"],
	"it":["Argentina","Albania","Senegal","Serbia","Romania","France","Croatia","Brazil"],"fr":["Senegal","Mali","Côte d'Ivoire","Cameroon","Algeria","Morocco","DR Congo","Guinea"],"nl":["Belgium","Morocco","Germany","Turkey","Suriname","Ghana","Curaçao","Denmark"],"pt":["Brazil","Angola","Cape Verde","Mozambique","Guinea-Bissau","Colombia","Spain","Ghana"],
	"br":["Argentina","Uruguay","Paraguay","Colombia","Ecuador","Venezuela","Chile"],"be":["France","Netherlands","DR Congo","Morocco","Senegal","Ghana","Japan"],"sco":["England","Ireland","Northern Ireland","Wales","Australia","Nigeria"],"at":["Germany","Croatia","Bosnia and Herzegovina","Serbia","Hungary","Slovenia","Ghana"],"gr":["Albania","Serbia","Cyprus","Argentina","Portugal","Nigeria"],
	"tr":["Germany","Bosnia and Herzegovina","Azerbaijan","Nigeria","Senegal","Brazil","Albania"],"ar":["Uruguay","Paraguay","Colombia","Chile","Bolivia","Peru"],"jp":["Brazil","South Korea","Brazil","Australia","Nigeria"],"co":["Venezuela","Argentina","Uruguay","Paraguay","Panama","Ecuador"],"cn":["Brazil","Colombia","Nigeria","South Korea","Ghana","Serbia"],
	"mx":["Colombia","Argentina","Uruguay","USA","Ecuador","Paraguay"],"ma":["Senegal","Mali","Côte d'Ivoire","Guinea","Burkina Faso","DR Congo"],"dz":["Mali","Senegal","Côte d'Ivoire","Cameroon","Tunisia","Burkina Faso"],"eg":["Tunisia","Morocco","Ghana","Nigeria","Mali","Libya"]}

static var people := {}	# country -> [first names, family names, family names the commentators know]
static var real := {}	# full names that belong to somebody

static func _learn() -> void:
	if not people.is_empty(): return
	var Registry = preload("res://career/registrations.gd")
	var Voice = preload("res://game/commentary.gd")
	Registry._load()
	var spoken := {}
	for name in Voice.names(): spoken[name] = true
	for card in Registry.cards.values():
		var words: PackedStringArray = str(card.name).split(" ",false)
		real[card.name] = true
		if words.size() < 2: continue
		var row: Array = people.get_or_add(card.nation,[[],[],[]])
		if words[0] not in row[0] and words[0].length() > 2 and "." not in words[0]: row[0].append(words[0])
		if words[-1] not in row[1] and words[-1].length() > 2 and "." not in words[-1] and words[-1] not in ["Júnior","Junior","Filho","Neto","Jr"]:
			row[1].append(words[-1])
			if spoken.has(Voice.key(card.name)): row[2].append(words[-1])
	people["?"] = [[],[],[]]

## A name that sounds like the country, or "" when too few players are known.
## It is never the name of a real player.
static func of(nation: String, rng: RandomNumberGenerator) -> String:
	_learn()
	var row: Array = people.get(nation,[[],[],[]])
	if row[0].size() < 9 or row[1].size() < 9: return ""
	for attempt in 6:
		var last: Array = row[2] if row[2].size() >= 12 and rng.randf() < .6 else row[1]
		var name: String = row[0][rng.randi()%row[0].size()]+" "+last[rng.randi()%last.size()]
		if not real.has(name): return name
	return ""

## Gives an invented player of a real league a passport and a name to match.
static func settle(p: Dictionary, league: String) -> void:
	var Youth = preload("res://career/youth.gd")
	var land := league.get_slice(".",0)
	if not Youth.COUNTRY.has(land): return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([p.id,league,p.get("position",""),"passport"])
	p.nation = Youth.COUNTRY[land]
	if rng.randf() > .7: p.nation = GUESTS[land][rng.randi()%GUESTS[land].size()]
	p.name = Youth.name_of(null,p.nation,rng)

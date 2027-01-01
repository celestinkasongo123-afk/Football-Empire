extends RefCounted
## How a team plays. match.gd reads the numbers, the menus read the words.
##
## line     metres the block moves up or down the pitch
## width    spread in possession, narrow without the ball
## press    players sent to the ball, zone is how far up the pitch they go
## counter  seconds of all-out pressing after losing it
## forward  liking for passes upfield, reach the favourite pass length
## patience seconds on the ball before looking for a pass without pressure
## recycle  passes sideways and backwards to keep the ball
## wide, target, lob, cross, shoot   extra liking for each
## wingers  1 stays on the line, -1 cuts inside. delivery is the ball into the box they like
## behind   everyone returns behind the ball, runs forwards break early

const ORDER = ["balanced","tiki","gegen","bus","counter","wing","route","total"]
const ALL = {
	"balanced":{"name":"Balanced","words":"No extremes. Keeps its shape and picks its moments.",
		"line":0.0,"width":1.0,"narrow":1.0,"press":1,"zone":60.0,"counter":0.0,"forward":0.0,"reach":14.0,"patience":3.4,"recycle":false,"wide":0.0,"target":0.0,"lob":0.0,"cross":26.0,"shoot":0.0,"behind":false,"runs":0.0,"wingers":0.0,"delivery":"mixed","overlap":true},
	"tiki":{"name":"Tiki-taka","words":"Short, quick passes and patience. Keeps the ball until a gap opens.",
		"line":5.0,"width":.94,"narrow":.95,"press":2,"zone":60.0,"counter":2.5,"forward":-.24,"reach":10.0,"patience":.85,"recycle":true,"wide":0.0,"target":-1.0,"lob":-6.0,"cross":34.0,"shoot":-3.0,"behind":false,"runs":-2.0,"wingers":-0.35,"delivery":"low","overlap":true},
	"gegen":{"name":"Gegenpressing","words":"Hunts the ball in packs the moment it is lost, then goes straight for goal.",
		"line":7.0,"width":.96,"narrow":.90,"press":2,"zone":60.0,"counter":5.0,"forward":.08,"reach":14.0,"patience":2.2,"recycle":false,"wide":0.0,"target":0.0,"lob":0.0,"cross":28.0,"shoot":1.0,"behind":false,"runs":4.0,"wingers":-0.25,"delivery":"low","overlap":true},
	"bus":{"name":"Park the bus","words":"Two deep lines in front of the box. Waits, clears and hopes for one chance.",
		"line":-10.0,"width":.86,"narrow":.72,"press":1,"zone":-6.0,"counter":0.0,"forward":.24,"reach":24.0,"patience":1.6,"recycle":false,"wide":0.0,"target":3.0,"lob":5.0,"cross":28.0,"shoot":2.0,"behind":true,"runs":-6.0,"wingers":0.2,"delivery":"high","overlap":false},
	"counter":{"name":"Counter-attack","words":"Sits off, wins the ball and breaks at speed before you can recover.",
		"line":-5.0,"width":1.02,"narrow":.86,"press":1,"zone":10.0,"counter":0.0,"forward":.34,"reach":20.0,"patience":1.5,"recycle":false,"wide":1.0,"target":1.0,"lob":1.0,"cross":27.0,"shoot":1.0,"behind":false,"runs":8.0,"wingers":0.0,"delivery":"early","overlap":false},
	"wing":{"name":"Wing play","words":"Stretches the pitch, overlaps with full-backs and crosses early.",
		"line":1.0,"width":1.18,"narrow":1.0,"press":1,"zone":40.0,"counter":0.0,"forward":.04,"reach":17.0,"patience":2.2,"recycle":false,"wide":7.0,"target":0.0,"lob":0.0,"cross":19.0,"shoot":-1.0,"behind":false,"runs":1.0,"wingers":0.45,"delivery":"mixed","overlap":true},
	"route":{"name":"Route one","words":"Early long balls to the striker and a fight for what drops.",
		"line":-2.0,"width":1.0,"narrow":.92,"press":1,"zone":22.0,"counter":0.0,"forward":.36,"reach":30.0,"patience":1.0,"recycle":false,"wide":0.0,"target":11.0,"lob":9.0,"cross":24.0,"shoot":2.0,"behind":false,"runs":3.0,"wingers":0.3,"delivery":"high","overlap":false},
	"total":{"name":"Total football","words":"High line, wide pitch and players who swap places. Attacks with everyone.",
		"line":8.0,"width":1.10,"narrow":.94,"press":2,"zone":60.0,"counter":3.0,"forward":.06,"reach":14.0,"patience":1.3,"recycle":true,"wide":2.0,"target":0.0,"lob":-2.0,"cross":27.0,"shoot":0.0,"behind":false,"runs":5.0,"wingers":-0.15,"delivery":"low","overlap":true}}

# Reputations of well-known clubs. Everyone else gets a style that suits how
# strong they are, and styles change now and then with a new manager.
const KNOWN = {
	"tiki":"es.fc-barcelona en.manchester-city-fc fr.paris-saint-germain-fc es.real-betis-balompie sco.celtic-fc it.como-1907 br.cr-flamengo br.fluminense-fc pt.sporting-clube-de-braga es.villarreal-cf en.swansea-city-afc jp.kawasaki-frontale en.southampton-fc es.rc-celta-de-vigo",
	"gegen":"en.liverpool-fc de.rb-leipzig de.borussia-dortmund de.fc-bayern-munchen it.atalanta-bc it.bologna-fc-1909 en.tottenham-hotspur-fc en.newcastle-united-fc at.rb-salzburg fr.racing-club-de-lens fr.olympique-de-marseille pt.sport-lisboa-e-benfica nl.feyenoord-rotterdam ar.river-plate en.leeds-united-fc de.eintracht-frankfurt es.rayo-vallecano-de-madrid tr.besiktas en.arsenal-fc",
	"bus":"es.getafe-cf it.us-lecce de.1-fc-union-berlin es.ca-osasuna it.cagliari-calcio gr.panetolikos ar.boca-juniors fr.angers-sco",
	"counter":"es.real-madrid-cf es.club-atletico-de-madrid en.nottingham-forest-fc en.crystal-palace-fc en.manchester-united-fc it.fc-internazionale-milano br.se-palmeiras pt.fc-porto fr.lille-osc en.west-ham-united-fc it.ac-milan fr.as-monaco-fc de.bayer-04-leverkusen en.aston-villa-fc en.wolverhampton-wanderers-fc sco.aberdeen-fc",
	"wing":"es.athletic-club it.us-sassuolo-calcio nl.psv tr.galatasaray tr.fenerbahce sco.rangers-fc es.sevilla-fc de.sv-werder-bremen en.fulham-fc en.everton-fc it.acf-fiorentina br.sao-paulo-fc fr.stade-rennais-fc-1901",
	"route":"en.brentford-fc en.burnley-fc de.fc-augsburg en.millwall-fc en.stoke-city-fc sco.motherwell-fc en.preston-north-end-fc sco.livingston-fc en.sunderland-afc",
	"total":"nl.afc-ajax en.brighton-hove-albion-fc en.chelsea-fc de.vfb-stuttgart pt.sporting-clube-de-portugal it.ssc-napoli it.juventus-fc de.sc-freiburg it.as-roma en.afc-bournemouth es.real-sociedad-de-futbol"}
const NATIONS = {"Spain":"tiki","Argentina":"tiki","Portugal":"tiki","Germany":"gegen","Austria":"gegen","Uruguay":"gegen","United States":"gegen","South Korea":"gegen",
	"Netherlands":"total","Brazil":"total","Japan":"total","Belgium":"total","Italy":"balanced","England":"balanced","France":"counter","Morocco":"counter","Senegal":"counter","Croatia":"tiki",
	"Mexico":"wing","Colombia":"wing","Nigeria":"wing","Ivory Coast":"wing","Wales":"route","Scotland":"route","Republic of Ireland":"route","Norway":"route","Sweden":"route","Greece":"bus","Iran":"bus","Paraguay":"bus","Costa Rica":"bus","Saudi Arabia":"counter","Switzerland":"balanced"}
static var reputations := {}

static func nation(name: String) -> String:
	return NATIONS.get(name,["balanced","counter","wing","bus"][absi(hash(name))%4])

static func plan(key: String) -> Dictionary:
	return ALL.get(key,ALL.balanced)

static func title(key: String) -> String:
	return plan(key).name

## Style of a club in one season. `fame` runs from 0 to 100.
static func of(club: String, season: int, fame: int) -> String:
	if reputations.is_empty():
		for key in KNOWN:
			for name in KNOWN[key].split(" "): reputations[name] = key
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(club+" style")
	var strong := ["tiki","total","gegen","wing","balanced","counter"]
	var middle := ["balanced","wing","counter","gegen","route","total","tiki"]
	var small := ["bus","counter","route","bus","balanced","wing"]
	var pool: Array = strong if fame>=62 else middle if fame>=35 else small
	var style: String = reputations.get(club,pool[rng.randi()%pool.size()])
	for year in range(2,season+1):
		# A new manager brings his own ideas about once in nine seasons.
		if rng.randf()<.11: style = pool[rng.randi()%pool.size()]
	return style

extends RefCounted
## The weather of a place on a day. How often it rains, blows or snows somewhere in a month
## comes from ten years of daily values (data/climate.json, see DATA_SOURCES.md). Which day
## gets what is drawn, always the same for the same place and day, and one day resembles the
## one before. None of it is saved.

const MONTHS := ["January","February","March","April","May","June","July","August","September","October","November","December"]
## What can be chosen for a single match. The first five are as old as the game.
const CHOICES := ["Sunny","Overcast","Rain","Evening","Night","Heavy rain","Snow","Snowstorm","Fog","Strong wind"]
## Columns of stadium.LOOK.
enum {SUN,CLOUD,RAIN,DUSK,NIGHT}

static var real := true	# off when the settings give every match the chosen weather
static var places := {}
static var town_of := {}

static func _load() -> void:
	if not places.is_empty(): return
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/climate.json"))
	places = data.places
	for town in places: for club in places[town].get("clubs",[]): town_of[club] = town

## The town of a club, or the national ground of a country. London for everything unknown.
static func town(key: String) -> String:
	_load()
	if town_of.has(key): return town_of[key]
	var country := "*"+{"United States":"USA","Congo DR":"DR Congo","Türkiye":"Turkey","Korea Republic":"South Korea","Republic of Ireland":"Ireland"}.get(key,key) as String
	return country if places.has(country) else "London"

static func numbers(place: String, month: int) -> Array:
	_load()
	return places[place].m[clampi(month,1,12)-1]

# ---- luck ----

static func _dice(place: String, unix_day: int, what: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([place,unix_day,what])
	return rng

## Spread like the days of a month, and tied to the two days before.
static func _swing(place: String, unix_day: int, what: String) -> float:
	var sum := 0.0
	for n in 3: sum += [.78,.50,.37][n]*_dice(place,unix_day-n,what).randfn()
	return sum

## The same as a share between 0 and 1.
static func _share(place: String, unix_day: int, what: String) -> float:
	var z := _swing(place,unix_day,what)
	return 1.0/(1.0+exp(-1.702*z))

# ---- the sun ----

## Height of the sun in degrees. Clocks run an hour or so ahead of it.
static func sun(latitude: float, day_of_year: int, hour: float) -> float:
	var tilt := deg_to_rad(-23.44)*cos(TAU*(day_of_year+10)/365.0)
	var turn := deg_to_rad(15.0*(hour-12.9))
	var at := deg_to_rad(latitude)
	return rad_to_deg(asin(sin(at)*sin(tilt)+cos(at)*cos(tilt)*cos(turn)))

## When a match starts. Weekends are spread over the day, in the week it is evening.
static func kick_off(place: String, unix_day: int, about := "") -> float:
	var dice := _dice(place,unix_day,"hour"+about)
	var weekday := posmod(unix_day+4,7)
	if about == "youth": return [11.0,12.0,13.0,14.0][dice.randi()%4]
	var hot: bool = numbers(place,_month(unix_day))[0] > 240
	if weekday in [0,6]: return [19.0,20.0,21.0][dice.randi()%3] if hot else [12.5,14.0,15.0,15.0,16.5,17.5,18.5,20.0][dice.randi()%8]
	return [19.0,19.75,20.0,20.5][dice.randi()%4]

static func _month(unix_day: int) -> int: return Time.get_date_dict_from_unix_time(unix_day*86400).month

# ---- the weather ----

## Everything about one day at one place.
static func on(place: String, unix_day: int, hour := 15.0) -> Dictionary:
	var date := Time.get_date_dict_from_unix_time(unix_day*86400)
	var now: Array = numbers(place,date.month)
	var heat: float = now[0]*.1+_swing(place,unix_day,"heat")*now[1]*.1
	var wet: float = now[2]*.01
	var out := {"rain":0.0,"snow":0.0,"cover":0.0,"wet":0.0,"fog":0.0}
	var luck := _share(place,unix_day,"rain")
	# The first part of the wet days is the wettest.
	if luck < wet:
		var much := 1.0-luck/maxf(.01,wet)
		var heavy: float = now[3]*.01
		# It does not come down all day long.
		var falls: bool = _dice(place,unix_day,"falls").randf() < lerpf(.45,.85,much)
		if luck < now[8]*.01 or heat < .3:
			heat = minf(heat,.6)
			out.snow = lerpf(.28,1.0,much*much) if falls else 0.0
			out.cover = lerpf(.35,1.0,much) if falls else lerpf(.18,.55,much)
		else:
			heat = maxf(heat,1.2)
			var pours: bool = much >= 1.0-heavy
			out.rain = 0.0 if not falls else lerpf(.7,1.0,_dice(place,unix_day,"much").randf()) if pours else lerpf(.25,.55,much)
			out.wet = clampf(out.rain*1.5,.5,1.0) if falls else .55 if pours else .35
	# Dry, but not for long: the grass is still damp, or the snow has stayed.
	elif _share(place,unix_day-1,"rain") < wet:
		if heat < .8 and _dice(place,unix_day,"lies").randf()*100.0 < now[9]*.55: out.cover = _dice(place,unix_day,"deep").randf_range(.18,.5)
		elif heat > .8: out.wet = .30
	var gust: float = maxf(.4,now[4]*.1*(1.0+.42*_swing(place,unix_day,"wind")))
	if _share(place,unix_day,"storm") < now[5]*.01: gust = maxf(gust,_dice(place,unix_day,"gust").randf_range(7.5,12.5))
	elif gust > 7.0: gust = 6.6
	out.wind = snappedf(gust,.1)
	out.way = _dice(place,unix_day,"way").randf()*TAU
	if out.rain+out.snow == 0.0 and gust < 3.4 and _share(place,unix_day,"fog") < now[6]*.005: out.fog = _dice(place,unix_day,"thick").randf_range(.45,1.0)
	# By day it is warmer than the mean, at night a little colder.
	var height := sun(places[place].at[0],_year_day(date),hour)
	if out.snow == 0.0 and out.rain == 0.0: heat += clampf(height,-12.0,40.0)*.09
	if out.cover > 0.0: heat = minf(heat,1.0)
	out.temp = roundi(heat)
	out.sun = height
	var cloud: float = now[7]*.01
	out.clear = out.rain+out.snow+out.fog == 0.0 and _share(place,unix_day,"cloud") > cloud*.85
	_light(out)
	return finish(out)

static func _year_day(date: Dictionary) -> int: return [0,31,59,90,120,151,181,212,243,273,304,334][date.month-1]+date.day

static func _light(w: Dictionary) -> void:
	if w.sun < -3.0: w.look = NIGHT
	elif w.sun < 11.0 and w.clear: w.look = DUSK
	elif w.sun < 2.5: w.look = NIGHT	# under clouds it gets dark sooner
	elif w.rain > 0.0: w.look = RAIN
	else: w.look = SUN if w.clear else CLOUD

## Adds the words.
static func finish(w: Dictionary) -> Dictionary:
	w.name = name_of(w)
	w.icon = icon_of(w)
	return w

static func name_of(w: Dictionary) -> String:
	if w.snow > .62: return "Snowstorm" if w.wind > 6.5 else "Heavy snow"
	if w.snow > 0.0: return "Snow"
	if w.rain > .62: return "Storm" if w.wind > 7.4 else "Heavy rain"
	if w.rain > 0.0: return "Rain" if w.rain > .36 else "Light rain"
	if w.fog > 0.0: return "Fog"
	if w.cover > 0.0: return "Snow on the ground"
	if w.wind >= 7.5: return "Strong wind"
	if w.temp >= 30: return "Very hot"
	if w.temp <= -3: return "Freezing cold"
	return ["Sunny","Overcast","Rain","Clear evening","Clear night" if w.get("clear",true) else "Cloudy night"][w.look]

static func icon_of(w: Dictionary) -> String:
	if w.snow > 0.0 or w.cover > 0.0: return "snow"
	if w.rain > 0.0: return "storm" if w.rain > .62 else "rain"
	if w.fog > 0.0: return "fog"
	if w.wind >= 7.5: return "wind"
	if w.look == NIGHT: return "moon"
	return "sun" if w.get("clear",true) else "cloud"

## One of CHOICES. The first five look and play as they always did.
static func choice(index: int) -> Dictionary:
	var w := {"rain":0.0,"snow":0.0,"cover":0.0,"wet":0.0,"fog":0.0,"wind":0.0,"way":.6,"temp":16,"sun":30.0,"clear":true,"look":clampi(index,0,4)}
	match index:
		CLOUD: w.merge({"clear":false,"temp":12},true)
		RAIN: w.merge({"rain":.5,"wet":.75,"clear":false,"temp":10,"wind":3.0},true)
		DUSK: w.merge({"sun":6.0},true)
		NIGHT: w.merge({"sun":-20.0,"temp":11},true)
		5: w.merge({"look":NIGHT,"rain":.95,"wet":1.0,"clear":false,"temp":8,"wind":5.5,"sun":-20.0},true)
		6: w.merge({"look":CLOUD,"snow":.5,"cover":.8,"clear":false,"temp":-1,"wind":2.0},true)
		7: w.merge({"look":NIGHT,"snow":1.0,"cover":1.0,"clear":false,"temp":-4,"wind":8.5,"sun":-20.0},true)
		8: w.merge({"look":CLOUD,"fog":.85,"clear":false,"temp":4,"wind":.6},true)
		9: w.merge({"look":CLOUD,"clear":false,"temp":11,"wind":10.5},true)
	return finish(w)

# ---- for a career ----

## Number of a day in the calendar of a career, days before the match that ends the week.
static func unix(c, before := 0) -> int: return 20454+c.Universe.day(c.league_id,clampi(c.week,1,c.rounds()),c.club_id)-before

## The club or the country at whose ground a match is played.
static func host_of(c, fixture: Dictionary) -> String:
	if fixture.has("country"): return fixture.opponent if fixture.get("away",false) else fixture.country
	if fixture.get("ground","") != "": return fixture.ground
	if fixture.get("farewell",false): return c.Universe.keys[fixture.home_id]
	if fixture.has("free"): return c.Universe.keys[c.kit_id(fixture.free)]
	if fixture.is_empty(): return c.Universe.keys[c.kit_id(c.fixtures()[0][0])]
	return c.Universe.keys[fixture.id if fixture.get("away",false) else c.kit_id(c.club_id)]

## The weather for a match of a career, the same in the menus as on the pitch.
static func of_match(c, fixture: Dictionary) -> Dictionary:
	var place := town(host_of(c,fixture))
	var day := unix(c,load("res://career/agenda.gd").day_of(c,fixture))
	if fixture.get("country","") != "" and fixture.get("key","") != "":
		# A tournament is played where it is held, and in the summer four days apart.
		var t: Dictionary = load("res://career/youth.gd").find(c,fixture.key,fixture.get("season",-1))
		if t.get("host","") != "": place = town(t.host)
		if fixture.get("summer",false):
			var first := int(Time.get_unix_time_from_datetime_dict({"year":2026+c.season,"month":6,"day":12}))/86400
			day = first+(maxi(1,int(load("res://career/nations.gd").summer(c).get("day",1)))-1)*4
	var young: bool = fixture.get("academy",false) or fixture.has("young") and not fixture.get("senior",false)
	var hour := kick_off(place,day,"youth" if young else "")
	return on(place,day,hour).merged({"hour":hour,"place":place})

## What the sky does at home on one of the days of this week.
static func at_home(c, before: int, hour := 11.0) -> Dictionary: return on(town(c.Universe.keys[c.kit_id(c.club_id)]),unix(c,before),hour)

## The same for training: nobody practises in deep snow or a gale, that would only spoil the exercise.
static func training(c, before: int, hour: float) -> Dictionary:
	var w := at_home(c,before,hour)
	w.cover = minf(w.cover,.22)
	w.wind = minf(w.wind,4.0)
	w.rain = minf(w.rain,.55)
	w.wet = minf(w.wet,.7)
	w.fog = minf(w.fog,.4)
	return finish(w)

## Weather that people talk about before a match.
static func notable(w: Dictionary) -> bool: return w.cover > 0.0 or w.snow > 0.0 or w.rain > .62 or w.fog > .4 or w.wind >= 7.5 or w.temp >= 29 or w.temp <= -2

## One sentence for a newspaper, or nothing when the settings decide.
static func forecast(c, fixture := {}) -> String:
	if not real: return ""
	var w := of_match(c,fixture)
	var words: String = {"Sunny":"sunshine","Overcast":"clouds","Clear evening":"a clear evening","Clear night":"a clear night","Cloudy night":"a cloudy night","Snow on the ground":"a white pitch","Very hot":"heat"}.get(w.name,w.name.to_lower())
	return "The forecast for the kick-off at %s: %s and %d degrees."%[clock(w.hour),words,w.temp]

## What people write about afterwards, or nothing.
static func talk(w: Dictionary) -> String:
	if w.cover > 0.0 or w.snow > 0.0: return "snow"
	if w.rain > .4: return "rain"
	if w.fog > .4: return "fog"
	if w.wind >= 7.5: return "wind"
	return "heat" if w.temp >= 29 else "cold" if w.temp <= -2 else ""

static func clock(hour: float) -> String: return "%02d:%02d"%[int(hour),roundi(fposmod(hour,1.0)*60)]

static func feels(w: Dictionary) -> String:
	return "%d°  •  wind %d km/h"%[w.temp,roundi(w.wind*3.6)]

## What it means for the match, one line for the menus.
static func advice(w: Dictionary) -> String:
	if w.cover > .6: return "Deep snow. The ball stops early, an orange one is used"
	if w.cover > 0.0: return "A white pitch. Short passes stop early, turning is slippery"
	if w.rain > .62: return "Water on the grass. The ball stops in puddles, tackles slide a long way"
	if w.wet > .4: return "A wet pitch. The ball is quicker and goalkeepers do not hold everything"
	if w.fog > .4: return "The far goal is hard to make out"
	if w.wind >= 7.5: return "High balls drift with the wind. Watch the flags"
	if w.temp >= 28: return "Legs get heavy sooner in this heat"
	if w.temp <= 0: return "Hard ground and cold muscles. The ball bounces higher"
	return "Good conditions"

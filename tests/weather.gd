extends SceneTree
# The weather: towns and months from the data, the same day always the same, light and time,
# what it does to the ball, the grass and the legs, snow and tracks to see, and careers in
# which the menus promise what the match then has.
const Climate = preload("res://career/climate.gd")
var a
var g
func _initialize(): call_deferred("run")

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	preload("res://game/controls.gd").install()
	await process_frame
	_data()
	_days()
	_light()
	_choices()
	_ball()
	_legs()
	_water()
	_wind()
	_keeper()
	await _seen()
	await _career()
	await _settings()
	print("Weather: towns, months, days, light, ball, legs, puddles, wind, gloves, snow with tracks, careers, training and settings passed")
	quit()

func _data():
	Climate._load()
	var U = preload("res://career/universe.gd")
	var keys: Array = preload("res://career/career.gd").new().Universe.keys
	assert(U and keys.size() > 400)
	# Every club has a town of its own, and every number is possible.
	for key in keys: assert(Climate.town_of.has(key),key)
	for place in Climate.places:
		var row: Dictionary = Climate.places[place]
		assert(absf(row.at[0]) <= 70 and absf(row.at[1]) <= 180 and row.m.size() == 12)
		for month in row.m:
			assert(month.size() == 10 and month[0] > -300 and month[0] < 420 and month[1] >= 0)
			for n in [2,3,5,6,7,8,9]: assert(month[n] >= 0 and month[n] <= 100)
	assert(Climate.town("en.manchester-city-fc") == "Manchester" and Climate.town("nobody at all") == "London" and Climate.town("Norway") == "*Norway")
	# Known differences between places.
	assert(Climate.numbers("*Qatar",7)[0] > Climate.numbers("*Norway",7)[0]+120)
	assert(Climate.numbers("*Norway",1)[8] > 10 and Climate.numbers("*Egypt",1)[8] == 0 and Climate.numbers("*Egypt",7)[2] < 5)

func _days():
	var first: int = 20454	# 1 January 2026
	assert(Time.get_date_string_from_unix_time(first*86400) == "2026-01-01")
	var seen := {}
	for place in ["*Norway","Manchester","*Egypt"]:
		var count := {"snow":0,"rain":0,"white":0,"heat":0.0,"n":0}
		for year in 4: for day in range(0,60):
			var w: Dictionary = Climate.on(place,first+year*365+day,15.0)
			assert(w == Climate.on(place,first+year*365+day,15.0))	# nothing is thrown twice
			for key in ["rain","snow","cover","wet","fog"]: assert(w[key] >= 0.0 and w[key] <= 1.0)
			assert(not (w.rain > 0.0 and w.snow > 0.0) and (w.snow == 0.0 or w.temp <= 1) and w.wind < 15.0)
			assert(w.name != "" and w.icon in ["sun","cloud","rain","storm","snow","fog","wind","moon"])
			count.snow += int(w.snow > 0.0)
			count.white += int(w.cover > 0.0)
			count.rain += int(w.rain > 0.0)
			count.heat += w.temp
			count.n += 1
		seen[place] = count
	assert(seen["*Norway"].white > 25 and seen["*Egypt"].white == 0 and seen["*Egypt"].snow == 0)
	assert(seen.Manchester.rain > seen["*Egypt"].rain*2 and seen.Manchester.white < seen["*Norway"].white/2)
	assert(seen["*Egypt"].heat/seen["*Egypt"].n > seen["*Norway"].heat/seen["*Norway"].n+12)

func _light():
	# Noon in June is high, a winter evening is dark, and the south has its summer in January.
	assert(Climate.sun(51.5,172,13.0) > 58 and Climate.sun(51.5,355,20.0) < -20)
	assert(Climate.sun(-34.6,10,13.0) > 70)
	var dark := 0
	for n in 20: dark += int(Climate.on("London",20454+n,20.0).look == Climate.NIGHT)
	assert(dark == 20)
	for n in 40:
		var hour: float = Climate.kick_off("London",20454+n)
		assert(hour >= 12.0 and hour <= 21.0 and hour == Climate.kick_off("London",20454+n))
		assert(Climate.kick_off("London",20454+n,"youth") <= 14.0)
	assert(Climate.clock(19.75) == "19:45" and Climate.clock(20.0) == "20:00")

func _choices():
	for i in Climate.CHOICES.size():
		var w: Dictionary = Climate.choice(i)
		assert(w.name != "" and w.icon != "" and Climate.advice(w) != "" and w.look in range(5))
	assert(Climate.choice(7).cover == 1.0 and Climate.choice(5).rain > .9 and Climate.choice(9).wind > 9)
	assert(Climate.talk(Climate.choice(6)) == "snow" and Climate.talk(Climate.choice(0)) == "")

func fresh(sky: int) -> void:
	if g: g.free()
	g = preload("res://game/match.gd").new()
	g.duration_seconds = 100000.0
	g.configure("ai",74,0)
	g.set_meta("weather",Climate.choice(sky))
	root.add_child(g)
	g.set_physics_process(false)
	g.open_play()
	g.delay = 0
	g.controlled = -1
	seed(5)
	g.flair.seed = 5

## Where a ball kicked like this comes to rest, with nobody near it.
func rolls(kick: Vector3) -> Vector3:
	for i in 22:
		g.players[i].position = Vector3(-50+i*.2,0,-30)
		g.cooldown[i] = 99.0
	g.possession = -1
	g.spin = 0.0
	g.lofted = kick.y > 4.0
	g.flight = kick
	g.ball.position = Vector3(-42,.11,10)
	for n in 60*14:
		g.move_ball(1/60.0)
		if Vector2(g.flight.x,g.flight.z).length() < .15 and g.ball.position.y < .2: break
	return g.ball.position-Vector3(-42,.11,10)

func _ball():
	var far := []
	for sky in [0,2,6,7]:
		fresh(sky)
		assert(g.elements.sky.name == Climate.choice(sky).name)
		far.append(rolls(Vector3(12,0,0)).x)
	# Quicker on wet grass, slower in snow, and slowest where it lies deep.
	assert(far[1] > far[0]*1.06 and far[2] < far[0]*.8 and far[3] < far[2])
	fresh(0)
	assert(g.elements.wind == Vector3.ZERO and g.ROLL_DECEL == g.ROLLING and g.elements.spring == 1.0 and g.elements.grip == 1.0 and g.elements.puddle(Vector3(9,0,9)) == 0.0)
	# A dead ball in snow does not jump as high.
	var high := []
	for sky in [0,7]:
		fresh(sky)
		for i in 22: g.cooldown[i] = 99.0
		g.possession = -1
		g.lofted = true
		g.flight = Vector3.ZERO
		g.ball.position = Vector3(20,6,20)
		var top := 0.0
		var down := false
		for n in 160:
			g.move_ball(1/60.0)
			if g.ball.position.y < .2: down = true
			if down: top = maxf(top,g.ball.position.y)
		high.append(top)
	assert(high[1] < high[0]*.75 and high[0] > .5)

func _legs():
	fresh(0)
	var dry: float = g.running_speed(4,true,false)
	fresh(7)
	assert(g.running_speed(4,true,false) < dry and g.elements.drain > 1.0 and g.elements.grip < .9)
	# Turning at full speed on snow ends on the ground now and then, on dry grass never.
	var count := []
	for sky in [0,7]:
		fresh(sky)
		for n in 900:
			for i in range(1,22): g.elements.before.resize(22)
			var was := []
			var now := []
			for i in 22:
				was.append(Vector3(7,0,0))
				now.append(Vector3(0,0,5))
				g.cooldown[i] = 0.0
			g.elements.before = was
			g.velocity.assign(now)
			if g.elements.grip < .96: g.elements._slips()
		count.append(g.elements.slips)
	assert(count[0] == 0 and count[1] > 60,str(count))

func _water():
	fresh(5)
	assert(g.elements.map != null and g.raining)
	# There is water somewhere, not everywhere, and it stops the ball.
	var wet := 0
	var all := 0
	var pond := Vector3.INF
	for x in range(-50,51,2): for z in range(-32,33,2):
		all += 1
		if g.elements.puddle(Vector3(x,0,z)) > .5:
			wet += 1
			pond = Vector3(x,0,z)
	assert(wet > all*.02 and wet < all*.4,"%d of %d"%[wet,all])
	assert(g.elements.rolling(pond) > g.ROLL_DECEL*1.5)
	assert(g.elements.puddle(Vector3(500,0,0)) == 0.0)

func _wind():
	fresh(9)
	var side: float = rolls(Vector3(17,13,0)).z
	fresh(0)
	var calm: float = rolls(Vector3(17,13,0)).z
	assert(absf(side) > absf(calm)+.8)
	# Somebody who passes well allows for more of it than somebody who does not.
	fresh(9)
	g.attributes[7].passing = 90
	g.attributes[8].passing = 55
	assert(g.elements.allows(7) > g.elements.allows(8))
	assert(g.elements.trouble(35,true) > 0.0 and g.elements.trouble(35,false) == 0.0)
	fresh(6)
	assert(g.elements.trouble(28,false) > g.elements.trouble(12,false) and g.elements.trouble(8,false) == 0.0)

func _keeper():
	fresh(5)
	assert(g.elements.slick > .8)
	fresh(0)
	assert(g.elements.slick == 0.0)

func _seen():
	fresh(6)
	var arena = g.get_child(0)
	assert(arena.air.falling.visible and arena.air.banks.visible and arena.pitch.surface.get_shader_parameter("snow") > .5)
	assert(arena.air.breath != null and g.ball.visual.mesh == g.ball.bright)
	# Boots leave prints.
	var before: int = _trodden()
	for n in 240:
		g.controlled = -1
		g._physics_process(1/60.0)
	assert(_trodden() > before+80)
	# At half-time fresh snow covers them again.
	var marked := _trodden()
	g.elements.interval()
	assert(_trodden() < marked*.7 and g.elements.fresh)
	await process_frame
	arena.air.advance(.2,g.view)
	# Some of them wear gloves and long sleeves, not all.
	var Tailoring = preload("res://world/tailoring.gd")
	var share := []
	for cold in [18,6,-2]:
		var long := 0
		var gloves := 0
		for n in 300:
			var who := {"id":900+n,"chill":cold}
			long += int(Tailoring.settings(who,false).w > 0)
			gloves += int(Tailoring.mittens(who))
		share.append([long,gloves])
	assert(share[0][1] == 0 and share[0][0] < 120 and share[1][0] > share[0][0] and share[2][0] > 180 and share[2][0] < 290 and share[2][1] > 80 and share[2][1] < 230,str(share))
	# Whoever has chosen short sleeves keeps them.
	assert(Tailoring.settings({"id":3,"chill":-8,"sleeves":0},false).w == 0)
	# The same match without snow has none of it.
	fresh(0)
	arena = g.get_child(0)
	assert(arena.air.falling == null and arena.air.banks == null and g.ball.visual.mesh == g.ball.panels)
	assert(arena.pitch.surface.get_shader_parameter("snow") == 0.0)
	fresh(5)
	arena = g.get_child(0)
	assert(arena.air.falling.visible and arena.air.crowns != null and arena.pitch.surface.get_shader_parameter("soaked") > .5)
	g.free()
	g = null

func _trodden() -> int:
	var data: PackedByteArray = g.elements.map.get_data()
	var count := 0
	for i in range(0,data.size(),2): count += data[i]
	return count/100

func _career():
	a = load("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	var c = a.career
	c.use_new_slot("player")
	c.begin("player",a.selection.U.ids.find("no.1") if a.selection.U.ids.has("no.1") else a.selection.U.ids.find("en.1"),3)
	c.set_origin(2,"Right","Norway","LW",22,75)
	c.trust = 95
	c.Legacy.ready(c).launch = 99
	a.options.climate = 0
	var kinds := {}
	for w in range(1,c.rounds()+1):
		c.week = w
		var sky: Dictionary = Climate.of_match(c,{})
		assert(sky == Climate.of_match(c,{}) and sky.has("hour") and sky.place != "")
		assert(Climate.host_of(c,{}) == c.Universe.keys[c.kit_id(c.fixtures()[0][0])])
		assert(Climate.forecast(c).begins_with("The forecast"))
		kinds[sky.name] = 1
		if w%3: continue
		a.hub()
		a.week_ui.open(a)
		a.agenda_ui.open(a,"hub")
	assert(kinds.size() >= 4,str(kinds.keys()))
	# What the hub promises is what the match has.
	for w in [4,17]:
		c.week = w
		c.trust = 95
		var next: Dictionary = a.home.next_match(a,c)
		var promised: Dictionary = Climate.of_match(c,next)
		c.Week.finish(c,next if not next.get("academy",false) else {})
		a.start_game("player",true,next)
		if a.game == null: continue
		assert(a.game.get_meta("weather") == promised and a.game.elements.sky == promised)
		assert(a.game.get_child(0).weather == promised.look)
		a.matchday.preview(a)
		await process_frame
		a.hub()
		if is_instance_valid(a.game): a.game.queue_free()
		await process_frame
	# Abroad and at home: a country plays in its own weather.
	assert(Climate.host_of(c,{"country":"Norway","opponent":"Spain","away":true}) == "Spain")
	assert(Climate.host_of(c,{"country":"Norway","opponent":"Spain","away":false}) == "Norway")
	# Nobody practises in a storm.
	for w in range(1,c.rounds()+1):
		c.week = w
		var out: Dictionary = Climate.training(c,2,10.5)
		assert(out.cover <= .22 and out.wind <= 4.0 and out.rain <= .55)

func _settings():
	# The settings can switch it off, and then no page promises anything.
	var c = a.career
	c.week = 9
	a.options.climate = 1
	a.options.weather = 6
	a.options.apply(a)
	assert(not Climate.real and Climate.forecast(c) == "")
	assert(a.sky_for("player",{}).name == "Snow")
	a.week_ui.open(a)
	a.hub()
	a.options.climate = 0
	a.options.apply(a)
	assert(Climate.real and a.sky_for("quick",{}).name == "Snow" and a.sky_for("player",{}).has("place"))
	# An exhibition changes at once with the setting.
	a.start_game("quick")
	assert(a.game.elements.sky.name == "Snow")
	a.options.weather = 0
	a.options.apply(a)
	assert(a.game.elements.sky.name == "Sunny" and a.game.elements.puddle(Vector3(9,0,9)) == 0.0 and a.game.ROLL_DECEL == a.game.ROLLING)
	assert(not a.game.get_child(0).air.falling.visible)
	for n in 30: await physics_frame
	a.queue_free()
	await process_frame
	await process_frame

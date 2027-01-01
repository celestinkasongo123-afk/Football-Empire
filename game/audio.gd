extends Node
## Sound of a match. The crowd is a mix of recorded loops that follow the game,
## with reactions on top. Kicks and bounces come from recordings as well, a few
## short sounds are still synthesised here. Sources are listed in DATA_SOURCES.md.

const RATE := 22050
const DIR := "res://art/sound/"
const SYNTH := {"post":.68, "save":.21, "step":.13, "menu":.12, "slide":.62, "thud":.24}
const BEDS := ["hum","sing","chant","roar"]
const REACTIONS := ["goal","swell","ooh1","ooh2","clap"]
const BUSES := ["Crowd","Pitch","Voice"]
static var samples := {}

var beds := {}
var energy := 0.0
var response := 0.0
var song := 0.0
var singing := 0.0	# seconds this song has left, negative while the stands rest
var tune := "sing"
var stadium: Node
var stride := 0.0
var falling := 0.0
var noise := RandomNumberGenerator.new()
## Set by the match screen: supporters of side 0 or 1, 0–1 for the size of the
## ground, and whether an old rival is in town.
var host := 0
var size := 1.0
var derby := false
var quiet_time := 0.0
var muted := false	# while the match runs ahead unseen
var outside := {}	# rain and wind, made here and only when needed

## The weather is heard from the stands: a hiss of rain, and wind that comes and goes.
func weather(sky: Dictionary) -> void:
	if silent(): return
	for row in [["rain",sky.rain,-30.0,-13.0],["wind",smoothstep(5.0,12.0,float(sky.wind)),-34.0,-15.0]]:
		if row[1] <= 0.0:
			if outside.has(row[0]): outside[row[0]].stop()
			continue
		if not outside.has(row[0]):
			var player := AudioStreamPlayer.new()
			player.stream = _loop(row[0])
			player.bus = &"Crowd"
			add_child(player)
			outside[row[0]] = player
		outside[row[0]].volume_db = lerpf(row[2],row[3],sqrt(row[1]))
		if not outside[row[0]].playing: outside[row[0]].play()

## Four seconds that join up with themselves.
static func _loop(id: String) -> AudioStream:
	if samples.has(id): return samples[id]
	var rate := 16000 if id == "rain" else 8000
	var frames := rate*(4 if id == "rain" else 7)
	var fade := rate/2
	var source := RandomNumberGenerator.new()
	source.seed = 77
	var raw := PackedFloat32Array()
	raw.resize(frames+fade)
	var low := 0.0
	var lower := 0.0
	var drop := 0.0
	for i in raw.size():
		var v := source.randf()*2.0-1.0
		if id == "rain":
			low += (v-low)*.42
			drop *= .90
			if source.randf() < .0035: drop = source.randf_range(.25,.8)
			raw[i] = (v-low)*.26+low*.10+drop*v*.38
		else:
			var t := float(i)/rate
			low += (v-low)*(.055+.035*sin(TAU*t*2.0/7.0))
			lower += (low-lower)*.012
			raw[i] = (low-lower)*2.7*(.62+.38*sin(TAU*t/7.0+1.0))
	var data := PackedByteArray()
	data.resize(frames*2)
	for i in frames:
		var v := raw[i] if i >= fade else raw[i]*sqrt(float(i)/fade)+raw[frames+i]*sqrt(1.0-float(i)/fade)
		data.encode_s16(i*2,int(clampf(v,-1,1)*30000))
	var sample := AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = rate
	sample.data = data
	sample.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sample.loop_end = frames
	samples[id] = sample
	return sample

func _ready() -> void:
	noise.randomize()
	buses()
	process_mode = Node.PROCESS_MODE_ALWAYS
	for sibling in get_parent().get_children():
		if sibling.has_method("set_atmosphere"):
			stadium = sibling
			break
	singing = noise.randf_range(8,16)
	if get_parent().has_signal("moment"): get_parent().moment.connect(_on_moment)
	if silent(): return
	for id in BEDS:
		var player := AudioStreamPlayer.new()
		var stream: AudioStreamOggVorbis = load(DIR+id+".ogg")
		stream.loop = true
		player.stream = stream
		player.bus = &"Crowd"
		player.volume_db = -60.0
		add_child(player)
		player.play(noise.randf()*stream.get_length())
		beds[id] = player

## Three buses: the crowd steps back a little while the commentator talks.
static func buses() -> void:
	for id in BUSES:
		if AudioServer.get_bus_index(id) >= 0: continue
		AudioServer.add_bus()
		var at := AudioServer.bus_count-1
		AudioServer.set_bus_name(at,id)
		AudioServer.set_bus_send(at,&"Master")
		if AudioServer.get_bus_effect_count(0) == 0:
			var ceiling := AudioEffectHardLimiter.new()
			ceiling.ceiling_db = -.8
			AudioServer.add_bus_effect(0,ceiling)
		if id == "Crowd":
			var duck := AudioEffectCompressor.new()
			duck.threshold = -33.0
			duck.ratio = 2.2
			duck.attack_us = 9000.0
			duck.release_ms = 650.0
			duck.sidechain = &"Voice"
			AudioServer.add_bus_effect(at,duck)

## True without a sound device. Recording a film mixes sound without one.
static func silent() -> bool:
	return AudioServer.get_driver_name() == "Dummy" and not OS.has_feature("movie")

static func level(id: String, share: float) -> void:
	buses()
	var at := AudioServer.get_bus_index(id)
	AudioServer.set_bus_mute(at,share <= 0)
	AudioServer.set_bus_volume_db(at,linear_to_db(maxf(share,.001)))

static func _sample(id: String) -> AudioStream:
	if samples.has(id):
		return samples[id]
	if not SYNTH.has(id):
		samples[id] = load(DIR+id+".ogg")
		return samples[id]
	var sample := AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = RATE
	var duration: float = SYNTH[id]
	var frames := roundi(duration*RATE)
	var data := PackedByteArray()
	data.resize(2*frames)
	var source := RandomNumberGenerator.new()
	source.seed = 901 + frames
	var low := 0.
	for i in frames:
		var t := float(i)/RATE
		var v := source.randf_range(-1,1)
		low = lerpf(low,v,.19)
		var envelope := minf(1,t*700)*minf(1,(duration-t)*80)
		match id:
			"menu":
				v = (.14*sin(TAU*580*t)+.11*sin(TAU*870*t))*exp(-32*t)
			"post":
				v = (.18*sin(TAU*430*t)+.14*sin(TAU*1123*t)+.06*sin(TAU*1661*t))*exp(-7*t)+.36*v*exp(-85*t)
			"save":
				v = (.5*low+.36*sin(TAU*91*t))*exp(-26*t)
			"step":
				v = (.3*low+.2*sin(TAU*82*t))*exp(-40*t)
			"slide":
				# Studs and cloth through wet grass.
				v = ((v-low)*.07+low*.85)*(.75+.25*sin(TAU*31*t))*minf(1,t*22)*exp(-3.6*t)
			"thud":
				v = (.62*sin(TAU*(74-90*t)*t)+.35*low)*exp(-19*t)
		data.encode_s16(i*2,roundi(clampf(v*envelope,-1.,1.)*31000))
	sample.data = data
	samples[id] = sample
	return sample

static func _play(host_node: Node, id: String, pitch := 1., volume := 0., bus := &"Pitch") -> void:
	if not host_node.is_inside_tree() or silent():
		return
	var player := AudioStreamPlayer.new()
	player.stream = _sample(id)
	player.pitch_scale = pitch
	player.volume_db = volume
	player.bus = bus if AudioServer.get_bus_index(bus) >= 0 else &"Master"
	player.finished.connect(player.queue_free)
	host_node.add_child(player)
	player.play()

static func menu(host_node: Node) -> void:
	_play(host_node,"menu",1.,0.,&"Master")

func cue(id: String, volume := 0.0) -> void:
	if muted: return
	match id:
		"kick":
			var game = get_parent()
			var force := 14.0
			if "flight" in game: force = game.flight.length() if game.flight.length() > 1 else 20.0
			_play(self,"kick%d"%noise.randi_range(1,4),noise.randf_range(.93,1.07)*lerpf(1.08,.92,clampf(force/32,0,1)),lerpf(-15,-1,clampf((force-6)/24,0,1))+volume)
		"crowd": cheer(true)
		"post","save":
			response = maxf(response,.84)
			_play(self,id,noise.randf_range(.93,1.07),1. if id=="post" else -3.)
		"step": _play(self,id,noise.randf_range(.9,1.1),-9.)
		"slide","thud": _play(self,id,noise.randf_range(.92,1.08),-5.0+volume)
		"whistle","whistle2","whistle3": _play(self,id,noise.randf_range(.98,1.02),-7.)
		_:
			if FileAccess.file_exists(DIR+id+".ogg.import"): _play(self,id)

func cheer(home: bool) -> void:
	response = 1.35 if home else .35
	if home:
		_play(self,"goal",noise.randf_range(.97,1.04),lerpf(-9,1,size),&"Crowd")
	else:
		# A pocket of travelling fans in a ground that has gone quiet.
		_play(self,"goal",noise.randf_range(1.03,1.09),lerpf(-17,-10,size),&"Crowd")
		quiet_time = 5.0
	sing(6.0 if home else 9.0,home)

## The stands start a song after a pause. After a goal it is the scorers' turn.
func sing(wait := 0.0, ours := true) -> void:
	tune = "chant" if tune == "sing" else "sing"
	singing = -wait if ours else -maxf(wait,14.0)

func react(id: String, volume := 0.0) -> void:
	if id == "ooh": id = "ooh%d"%noise.randi_range(1,2)
	_play(self,id,noise.randf_range(.95,1.05),volume+lerpf(-8,0,size),&"Crowd")

func _on_moment(kind: String, i: int) -> void:
	var home: bool = i >= 0 and i/11 == host
	match kind:
		"goal": cheer(home)
		"own_goal": cheer(not home)
		"net": _play(self,"net",noise.randf_range(.92,1.05),-2.)
		"post": react("ooh",1.0 if home else -3.0)
		"miss": react("ooh",0.0 if home else -6.0)
		"save": react("ooh" if not home else "clap",-1.0 if not home else -3.0)
		"shot": response = maxf(response,.75 if home else .5)
		"corner","beat": if home: react("clap",-6.0)
		"nutmeg","ankles","flick":
			react("ooh",-1.0 if home else -5.0)
			if home: react("clap",-3.0)
		"tackle": if home and noise.randf()<.3: react("clap",-9.0)
		"yellow","foul": if not home: react("ooh",-7.0)
		"freekick","delivery": response = maxf(response,.62 if home else .42)
		"wall": react("ooh",-2.0 if home else -7.0)
		"penalty": react("swell",1.0 if home else -5.0)
		"red": react("swell" if not home else "ooh",0.0)
		"sub": react("clap",-5.0)
		"half": react("clap",-4.0)
		"full":
			var game = get_parent()
			var lead: int = (game.home-game.away)*(1 if host==0 else -1)
			if lead > 0: _play(self,"goal",.98,-4.,&"Crowd")
			else: react("clap",-5.0)

func _process(dt: float) -> void:
	var game = get_parent()
	if not game.has_method("ground") or not game.ball:
		return
	var live: bool = game.can_process()
	# Tension grows in either penalty area, especially late in tight games.
	var position: Vector3 = game.ground()
	var threat := smoothstep(26.,51.,absf(position.x))*(1.-smoothstep(10.,33.,absf(position.z)))
	# Supporters wake up when their own side attacks and hold their breath otherwise.
	if position.x*(1.0 if host==0 else -1.0) < 0: threat *= .7
	var tight: bool = absi(game.home-game.away)<=1
	var close_finish := smoothstep(68.,90.,game.minute) if tight else 0.
	var target := maxf(response,.34*threat+.22*close_finish+(.12 if derby else 0.0))
	if game.shot_age >= 0:
		target = maxf(target,.68)
	response = maxf(0.,response-dt*.37)
	energy = move_toward(energy,minf(target,1.),dt*(3.8 if target>energy else .47))
	quiet_time -= dt
	singing -= dt
	var due := singing > 0
	if due != (song > .5) and singing < -noise.randf_range(12,26)/(2.2 if derby else 1.0):
		tune = "chant" if tune == "sing" else "sing"
		singing = noise.randf_range(18,40)
	song = move_toward(song,1.0 if singing > 0 and size > .3 else 0.0,dt*.22)
	var lift := (2.0 if derby else 0.0)+lerpf(-9,0,size)-(7.0 if quiet_time > 0 else 0.0)
	if not beds.is_empty():
		beds.hum.volume_db = -3.0+4.0*energy+lift
		beds.roar.volume_db = lerpf(-44,-1,pow(energy,.6))+lift
		for id in ["sing","chant"]:
			var share := song if id == tune else 0.0
			beds[id].volume_db = move_toward(beds[id].volume_db,lerpf(-52,-6+4*energy,sqrt(share))+lift,dt*30)
	if stadium and live:
		stadium.set_atmosphere(energy)
	if not live: return
	# The ball hitting the turf.
	if game.possession < 0:
		if falling < -2.4 and game.flight.y >= 0 and game.ball.position.y < .4:
			_play(self,"bounce%d"%noise.randi_range(1,2),noise.randf_range(.92,1.06),lerpf(-20,-7,clampf(-falling/9,0,1)))
		falling = game.flight.y
	else: falling = 0.0
	if game.idle() or game.over or game.controlled < 0 or game.controlled >= game.velocity.size():
		return
	var speed: float = game.velocity[game.controlled].length()
	if speed > 1.:
		stride += dt*speed
		if stride > 1.2+speed*.1:
			stride = 0.
			cue("step")

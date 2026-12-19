extends Node

# Original mono PCM. One cached copy of each waveform across repeat fixtures.
const RATE := 22050
const SECONDS := {
	"kick":.17, "whistle":.47, "post":.68, "save":.21, "step":.13,
	"crowd":2.2, "stands":4., "menu":.12,
}
static var samples := {}
var ambience := AudioStreamPlayer.new()
var energy := 0.
var response := 0.
var stadium: Node
var stride := 0.
var noise := RandomNumberGenerator.new()

func _ready() -> void:
	noise.seed = 1351
	for sibling in get_parent().get_children():
		if sibling.has_method("set_atmosphere"):
			stadium = sibling
			break
	for id in SECONDS:
		_sample(id)
	ambience.stream = samples.stands
	ambience.volume_db = -24.
	add_child(ambience)
	if AudioServer.get_driver_name() != "Dummy":
		ambience.play()

static func _sample(id: String) -> AudioStreamWAV:
	if samples.has(id):
		return samples[id]
	var sample := AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = RATE
	var duration: float = SECONDS[id]
	var frames := roundi(duration*RATE)
	var data := PackedByteArray()
	data.resize(2*frames)
	var source := RandomNumberGenerator.new()
	source.seed = 901 + frames
	var low := 0.
	var bass := 0.
	for i in frames:
		var t := float(i)/RATE
		var v := source.randf_range(-1,1)
		low = lerpf(low,v,.19)
		bass = lerpf(bass,low,.044)
		var envelope := minf(1,t*700)*minf(1,(duration-t)*80)
		match id:
			"menu":
				v = (.14*sin(TAU*580*t)+.11*sin(TAU*870*t))*exp(-32*t)
			"kick":
				v = (.58*sin(TAU*(141-290*t)*t)+v*.20)*exp(-32*t)
			"post":
				v = (.18*sin(TAU*430*t)+.14*sin(TAU*1123*t)+.06*sin(TAU*1661*t))*exp(-7*t)+.36*v*exp(-85*t)
			"save":
				v = (.5*low+.36*sin(TAU*91*t))*exp(-26*t)
			"step":
				v = (.3*low+.2*sin(TAU*82*t))*exp(-40*t)
			"whistle":
				v = (sin(TAU*2510*t+sin(t*74))+sin(TAU*2547*t))*.058
			"crowd":
				v = (low*.47+bass*.41)*minf(1.,t*5.)*pow(1.-t/duration,.55)
			"stands":
				# Two filtered noise bands with gently offset volume swells.
				v = (.33*low+.74*bass)*(.79+.11*sin(t*PI)+.10*sin(t*PI*2.5))
				envelope = minf(1.,minf(t,duration-t)*125.)
		data.encode_s16(i*2,roundi(clampf(v*envelope,-1.,1.)*31000))
	sample.data = data
	if id == "stands":
		sample.loop_begin = 0
		sample.loop_end = frames
		sample.loop_mode = AudioStreamWAV.LOOP_FORWARD
	samples[id] = sample
	return sample

static func _play(host: Node, id: String, pitch := 1., volume := 0.) -> void:
	if not host.is_inside_tree() or AudioServer.get_driver_name() == "Dummy":
		return
	var player := AudioStreamPlayer.new()
	player.stream = _sample(id)
	player.pitch_scale = pitch
	player.volume_db = volume
	player.finished.connect(player.queue_free)
	host.add_child(player)
	player.play()

static func menu(host: Node) -> void:
	_play(host,"menu")

func cue(id: String) -> void:
	if not SECONDS.has(id) or id == "stands":
		return
	if id == "crowd":
		response = 1.35
	elif id in ["post","save"]:
		response = maxf(response,.84)
	var pitch := noise.randf_range(.9,1.1) if id in ["kick","step","save"] else 1.
	_play(self,id,pitch,-7. if id == "step" else 0.)

func _process(dt: float) -> void:
	var game = get_parent()
	if not game.has_method("ground") or not game.ball:
		return
	# Tension grows in either penalty area, especially late in tight games.
	var position: Vector3 = game.ground()
	var threat := smoothstep(26.,51.,absf(position.x))*(1.-smoothstep(10.,33.,absf(position.z)))
	var close_finish := smoothstep(68.,90.,game.minute) if absi(game.home-game.away)<=1 else 0.
	var target := maxf(response,.34*threat+.22*close_finish)
	if game.shot_age >= 0:
		target = maxf(target,.68)
	response = maxf(0.,response-dt*.37)
	energy = move_toward(energy,minf(target,1.),dt*(3.8 if target>energy else .47))
	ambience.volume_db = -21.+15.*energy
	if stadium:
		stadium.set_atmosphere(energy)
	if game.delay > 0 or game.over or game.controlled < 0 or game.controlled >= game.velocity.size():
		return
	var speed: float = game.velocity[game.controlled].length()
	if speed > 1.:
		stride += dt*speed
		if stride > 1.2+speed*.1:
			stride = 0.
			cue("step")

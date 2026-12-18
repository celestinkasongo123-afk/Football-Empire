extends Node

# Deterministic PCM synthesis keeps match cues independent of external assets.
var samples = {}
func _ready():
	for cue in ["kick","whistle","crowd"]:
		var sample = AudioStreamWAV.new()
		sample.format = AudioStreamWAV.FORMAT_16_BITS
		sample.mix_rate = 22050
		var length = {"kick":0.16,"whistle":0.49,"crowd":2.0}[cue]
		var data = PackedByteArray()
		data.resize(2*int(length*sample.mix_rate))
		var noise = RandomNumberGenerator.new()
		noise.seed = 901
		var low = 0.0
		for i in data.size()/2:
			var t = float(i)/sample.mix_rate
			var v = noise.randf_range(-1,1)
			low = lerpf(low,v,0.19)
			match cue:
				"kick": v = (0.6*sin(TAU*(130-270*t)*t)+v*0.24)*exp(-32*t)
				"whistle": v = (sin(TAU*2510*t+sin(t*74))+sin(TAU*2547*t))*0.058
				"crowd": v = low*0.62*sin(PI*t/length)
			data.encode_s16(i*2,int(v*32000*minf(1,t*700)*minf(1,(length-t)*80)))
		sample.data = data
		samples[cue] = sample

func cue(id):
	if AudioServer.get_driver_name() == "Dummy":
		return
	var player = AudioStreamPlayer.new()
	add_child(player)
	player.stream = samples[id]
	player.finished.connect(player.queue_free)
	player.play()

extends RefCounted
## What players do while the ball is dead: hands on the hips, hands on the knees, wiping the
## sweat, clapping the others on, pointing at a place, shaking out the arms. Nobody does it on
## the run, and it ends as soon as play goes on. Only looks, nothing of the match depends on it.

const KINDS := ["rest","bent","wipe","clap","point","loosen","sleeve"]
const STILL := .55	# metres per second, above that it stops

var g	# the match
var rng := RandomNumberGenerator.new()	# of its own, so that matches with a seed stay the same
var wait := PackedFloat32Array()	# seconds until somebody does something
var dead := 0.0	# seconds since the ball has been out of play
var shown := {}	# how often each was seen, for the tests
var last := {}	# what somebody did last

func _init(game) -> void:
	g = game
	rng.randomize()
	wait.resize(22)
	for i in 22: wait[i] = rng.randf_range(.5,3.0)

## Ball out, foul, set piece, goal. Not while somebody aims at goal with the others lined up.
func quiet() -> bool:
	if g.message == "GOAL!": return false
	return g.delay > 0.0 or g.breaks.waiting() or g.sets.kind != "" and g.sets.live <= 0

func tick(dt: float) -> void:
	var calm := quiet()
	if calm and dead == 0.0:
		for i in 22: wait[i] = minf(wait[i],rng.randf_range(.4,4.5))
	dead = dead+dt if calm else 0.0
	for i in 22:
		var p = g.players[i]
		if not "event" in p: continue
		if p.event in KINDS:
			if not calm or g.velocity[i].length() > STILL: p.let_go()
			continue
		if not calm or dead < .35 or g.stats[i].reds: continue
		wait[i] -= dt
		if wait[i] > 0.0 or p.event != "" or g.velocity[i].length() > .2: continue
		if i == g.possession or i == g.target or g.tackles.floored.has(i) or p.cinematic: continue
		wait[i] = rng.randf_range(2.6,8.0)
		var kind := choose(i)
		if kind == "": continue
		last[i] = kind
		shown[kind] = shown.get(kind,0)+1
		g.gesture(i,kind,-1.0 if rng.randf() < .5 else 1.0)

## What suits somebody now: how tired they are, the score, and whether they lead the others.
func choose(i: int) -> String:
	var tired: float = 1.0-g.energy[i]
	var ahead: int = (g.home-g.away)*(1 if i < 11 else -1)
	var late: bool = g.minute > 70.0
	var weight := {"rest":1.0+1.2*tired,"bent":maxf(0.0,tired-.38)*6.0,"wipe":.25+1.6*tired,"clap":.35,"point":.30,"loosen":.45,"sleeve":.35}
	if i%11 == leader(i/11):
		weight.clap += .9
		weight.point += .9
	if late and ahead < 0:
		weight.clap += .7
		weight.rest += .4
	if late and ahead > 0: weight.clap += .4
	if i%11 == 0:
		# Goalkeepers place their defence.
		weight.point += 1.4
		weight.bent = 0.0
	weight[last.get(i,"rest")] *= .25
	var sum := .9	# now and then nothing at all
	for kind in weight: sum += weight[kind]
	var pick := rng.randf()*sum
	for kind in weight:
		pick -= weight[kind]
		if pick <= 0.0: return kind
	return ""

## The best of a side speaks for it.
func leader(t: int) -> int:
	var best := 5
	for j in range(1,11):
		var a: Dictionary = g.attributes[t*11+j] if g.attributes[t*11+j] is Dictionary else {}
		var b: Dictionary = g.attributes[t*11+best] if g.attributes[t*11+best] is Dictionary else {}
		if a.get("passing",0)+a.get("defending",0) > b.get("passing",0)+b.get("defending",0): best = j
	return best

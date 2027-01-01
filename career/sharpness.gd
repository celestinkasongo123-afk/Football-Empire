extends RefCounted
## The day's shape of the created player. Good form lifts the overall and every ability for the
## next match, as long as the legs are fresh. It never takes anything away, and it is not kept:
## play badly or get tired and it is gone. Training brings more while it lasts.

const FIRST := 7.0	# form from which it starts
const STEP := .5
const MOST := 5
const FRESH := 85	# fitness for all of it
const TIRED := 75	# and below this there is none

static func of(form: float, fitness: int) -> int:
	if form < FIRST or fitness < TIRED: return 0
	var lift := mini(MOST,1+floori((form-FIRST)/STEP+.0001))
	return lift if fitness >= FRESH else maxi(1,lift/2)

static func boost(c) -> int: return of(c.form,c.fitness) if c.mode == "player" else 0

## The share by which training and matches teach more.
static func lesson(c) -> float: return 1.0+.08*boost(c)

## The same player as they turn up today.
static func lifted(profile: Dictionary, much: int) -> Dictionary:
	var out := profile.duplicate()
	if much <= 0: return out
	for key in ["rating","pace","passing","finishing","defending","control","stamina"]:
		if out.has(key): out[key] = minf(99.0,float(out[key])+much) if out[key] is float else mini(99,int(out[key])+much)
	return out

## What it is now, or what is missing.
static func words(c) -> String:
	var now := boost(c)
	if now > 0:
		if c.fitness < FRESH: return "+%d overall today. Fitness %d would give +%d"%[now,FRESH,of(c.form,100)]
		return "+%d overall today"%now+("" if now == MOST else ". Form %.1f gives +%d"%[FIRST+STEP*now,now+1])
	if c.form >= FIRST: return "Too tired for a boost. It takes fitness %d"%TIRED
	return "Form %.1f and fitness %d give a boost"%[FIRST,TIRED]

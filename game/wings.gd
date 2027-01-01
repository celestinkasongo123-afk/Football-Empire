extends RefCounted
## Out on the wing. A high ball to the middle is only one way to go on from there, and mostly
## not the best one. Every delivery is worked out by the same measure as running and passing in
## mind.gd: how good the chance would be that comes of it, and how likely it is to arrive.
## The rest is the duel: past the full-back on the outside or inside on to the strong foot, a
## team mate who goes where the winger does not, and how the others defend all that.

const WIDE := 15.0	# metres from the middle from which it counts as the wing
const HEADED := .42	# a header in a crowd is worth that much of a shot from the same place
const SECOND := .30	# how often a ball that drops in the box is ours again
const HURRY := 1.25	# seconds a full-back waits for help before they go in themselves

var g	# the match
var last := {}	# the last delivery that was worked out
var duel := {}	# who is out there with the ball: by, way, until
var stood := [0.0,0.0]	# seconds for which somebody of each side has held up the winger
var tally := [{},{}]	# what came of it, for the report

func _init(game) -> void: g = game

func clear() -> void:
	last = {}
	duel = {}
	stood = [0.0,0.0]

func reset() -> void:
	clear()
	tally = [{},{}]

func note(t: int, what: String) -> void: tally[t][what] = tally[t].get(what,0)+1

## A shot after a ball from out wide, which the report counts.
func chance(i: int) -> void:
	var from: Dictionary = g.shipped
	if g.previous < 0 or from.get("by",-1) != g.previous or g.previous/11 != i/11 or from.get("thrown",false): return
	if absf(from.at.z) > 13.5 and from.at.dot(g.forward(i)) > 17.5: note(i/11,"chance")

func count(t: int, what: String) -> int: return tally[t].get(what,0)

func out_there(i: int) -> bool: return absf(g.spot(i).z) > WIDE and g.spot(i).dot(g.forward(i)) > 4.0

## 1 when the strong foot is the one beside the touchline, -1 when it is the inside one.
func natural(i: int) -> float: return 1.0 if (g.spot(i).z*g.forward(i).x > 0.0) != bool(g.attributes[i].left) else -1.0

func tick(dt: float) -> void:
	var i: int = g.possession
	if i < 0 or i != duel.get("by",-1): duel = {}
	for t in 2:
		var k: int = g.chase[t]
		var held: bool = i >= 0 and i/11 != t and k >= 0 and out_there(i) and g.spot(k).distance_to(g.spot(i)) < 3.6
		stood[t] = stood[t]+dt if held else 0.0

# ---- the duel ----

## "outside" towards the corner or "inside" towards the box. Made up once and then meant.
func way(i: int) -> String:
	# With you on the ball the others go by where you run.
	if i == g.controlled: return "inside" if g.velocity[i].z*signf(g.spot(i).z) < -1.0 or g.velocity[i].length() < 1.5 else "outside"
	if duel.get("by",-1) != i or g.hold > duel.until: _size_up(i)
	return duel.way

func _size_up(i: int) -> void:
	var at: Vector3 = g.spot(i)
	var ahead: Vector3 = g.forward(i)
	var plan: Dictionary = g.plans[i/11]
	var out: float = .5+.27*natural(i)+plan.get("wingers",0.0)*.34
	# On the side the full-back leaves open.
	var rival: int = g.nearest(1-i/11,at+ahead*1.5)
	if rival >= 0 and g.spot(rival).distance_to(at) < 7.0:
		var inside: float = absf(at.z)-absf(g.spot(rival).z)
		out += clampf(inside*.16,-.34,.30)+(g.attributes[i].pace-g.attributes[rival].pace)*.010
	if absf(at.z) > 29.5: out -= .16	# not much grass left there
	if at.dot(ahead) > 41.0: out -= .55	# and nothing at all beyond the line
	# Somebody comes round the back: inside with it, they follow or they do not.
	if g.assault.names.values().has("line past") and g.assault.past_outside: out -= .18
	duel = {"by":i,"way":"outside" if g.flair.randf() < out else "inside","until":g.hold+g.flair.randf_range(1.3,2.6)}

## Where the one out there runs.
func aim(i: int) -> Vector3:
	var at: Vector3 = g.spot(i)
	var ahead: Vector3 = g.forward(i)
	var depth := at.dot(ahead)
	if way(i) == "outside": return ahead*minf(depth+14.0,48.5)+Vector3.BACK*signf(at.z)*minf(absf(at.z)+1.0,lerpf(31.0,20.0,smoothstep(38.0,47.0,depth)))
	# Inside does not mean across. In midfield it still goes forward first.
	var in_to: float = lerpf(absf(at.z)*.85,lerpf(9.0,5.0,smoothstep(28.0,42.0,depth)),smoothstep(10.0,24.0,depth))
	return ahead*clampf(depth+lerpf(18.0,9.0,smoothstep(10.0,24.0,depth)),22.0,46.5)+Vector3.BACK*signf(at.z)*in_to

## Metres of free grass where somebody out there is going, 16 at most. Down the line there is
## often nobody while the way to the goal is full of legs.
func road(i: int) -> float:
	var at: Vector3 = g.spot(i)
	var line: Vector3 = (aim(i)-at).normalized()
	var free := minf(16.0,(aim(i)-at).length()+3.0)
	for k in range((1-i/11)*11+1,(1-i/11)*11+11):
		if g.stats[k].reds or g.tackles.down(k): continue
		var gap: Vector3 = g.spot(k)+g.velocity[k]*.25-at
		var along := gap.dot(line)
		if along > -.3 and along < free and (gap-line*along).length() < 1.5+along*.34: free = maxf(0.0,along)
	return free

## The ball into the middle does not run away. With grass ahead and nobody at their heels
## somebody goes on, in to the goal along the line, and the others get into the box meanwhile.
func goes_on(i: int, ball: Dictionary) -> bool:
	var at: Vector3 = g.spot(i)
	if absf(at.z) < 12.5 or g.hold > 3.2 or ball.sure*ball.chance > .16: return false
	return road(i) > 4.5 and g.mind.room(i,at) > 2.7

# ---- the ball into the middle ----

## 1 when a leg is right in the way of a ball to that place, as soon as it leaves the foot.
func shut(i: int, to: Vector3) -> float:
	var line: Vector3 = (to-g.spot(i)).normalized()
	var most := 0.0
	for k in range((1-i/11)*11+1,(1-i/11)*11+11):
		if g.stats[k].reds or g.tackles.down(k): continue
		var gap: Vector3 = g.spot(k)-g.spot(i)
		var along := gap.dot(line)
		if along > .3 and along < 3.4: most = maxf(most,smoothstep(1.5,.6,(gap-line*along).length()))
	return most

## The best ball from here with what it is worth, by mind.gd's measure. `to` is -1 when
## there is none.
func delivery(i: int) -> Dictionary:
	var best := {"ev":-INF,"to":-1,"kind":"","sure":0.0,"chance":0.0}
	last = best
	var ahead: Vector3 = g.forward(i)
	var at: Vector3 = g.spot(i)
	var depth := at.dot(ahead)
	if absf(at.z) < 8.0 or depth < 18.0 or absf(at.z) < WIDE and depth < 40.0: return best
	var t := i/11
	var plan: Dictionary = g.plans[t]
	var goal := ahead*52.5
	var skill: float = (g.attributes[i].passing-74)*.006
	for j in range(t*11+1,t*11+11):
		if j == i or g.stats[j].reds or g.tackles.down(j) or not g.exempt and g.ahead_of_line(i,j): continue
		var from: Vector3 = g.spot(j)
		var far := from.distance_to(at)
		if far < 5.0 or from.dot(ahead) < 26.0 or absf(from.z) > 17.0: continue
		for high: bool in [true,false]:
			if high and (far < 12.0 or absf(at.z) < WIDE) or not high and far > 31.0: continue
			var time: float = g.loft_time(far) if high else far/15.0
			var to: Vector3 = from+g.velocity[j]*minf(time,1.25)
			if high: to += (ahead*41.5-to).limit_length(2.0)
			if to.dot(ahead) < 31.0 or to.dot(ahead) > 50.0 or absf(to.z) > 13.0: continue
			var gap := goal-to
			var sure := 0.0
			var chance := 0.0
			var kind := ""
			if high:
				var over: float = g.mind.spare(i,to,true)
				sure = clampf(lerpf(.17,.66,smoothstep(-4.5,2.5,over))+skill,.08,.80)*(1.0-.55*shut(i,to))
				chance = .96*exp(-gap.length()/11.5)*maxf(.1,gap.normalized().dot(ahead))*HEADED*clampf(1.0+(g.sets.ability(j,"header")-72.0)*.014,.6,1.5)
				kind = "early" if depth < 33.0 else "high"
			else:
				var over: float = g.mind.spare(i,to,false,g.mind.FIRM)
				if over < -.6: continue
				sure = g.mind.arrives(i,to,false,over)*.80
				chance = g.instinct.worth(j,to)*.90
				kind = "back" if to.dot(ahead) < depth-2.5 else "low"
			var ev: float = sure*(chance+SECOND*g.mind.keeping(i,to))+(1.0-sure)*(SECOND*g.mind.keeping(i,to)-g.mind.loss(i,to))
			ev *= _liking(plan,kind)
			if ev > best.ev: best = {"ev":ev,"to":j,"kind":kind,"sure":sure,"chance":chance}
	last = best
	return best

## Some sides put it in early and high, others want to get to the line first.
func _liking(plan: Dictionary, kind: String) -> float:
	# A ball along the grass leads to a shot more often than one in the air.
	var like: float = (1.32 if kind in ["low","back"] else 1.06)+plan.wide*.012
	match plan.get("delivery","mixed"):
		"early": like *= 1.30 if kind in ["early","high"] else .95
		"high": like *= 1.25 if kind == "high" else .90
		"low": like *= 1.22 if kind in ["low","back"] else .70
	return like

## Plays it. The kick is the same one you have on the buttons.
func deliver(i: int, ball: Dictionary) -> void:
	note(i/11,ball.kind)
	match ball.kind:
		"high","early": g.footwork.pass_on(i,ball.to,true,false,false,true)
		"low": g.footwork.pass_on(i,ball.to,false,false,true,true)
		_:
			g.moment.emit("cutback",i)
			g.footwork.pass_on(i,ball.to,false,false,true)

# ---- without the ball ----

## A full-back on their own does not dive in. They stay between the winger and the goal, show
## them on to the weaker foot, and wait for somebody to help.
func jockeys(k: int) -> bool:
	var i: int = g.possession
	if i < 0 or i/11 == k/11 or g.chase[k/11] != k or not out_there(i) or g.tackles.going.has(k): return false
	if g.since_loss[k/11] < g.plans[k/11].counter or g.spot(k).distance_to(g.spot(i)) > 7.0: return false
	if (g.spot(k)-g.spot(i)).dot(g.forward(i)) < -.3: return false	# already past
	return stood[k/11] < HURRY+(g.attributes[k].defending-70)*.02 and g.ground().distance_to(g.spot(i)) < 1.25

func hold_up(k: int) -> Vector3:
	var i: int = g.possession
	var at: Vector3 = g.spot(i)+g.velocity[i]*.28
	var ahead: Vector3 = g.forward(i)
	var home: Vector3 = (ahead*50.0-at).normalized()
	# Half a step to the side of the strong foot.
	var side := Vector3.BACK*signf(at.z)*natural(i)*.55
	return at+home*1.75+side

## Whether a second man comes to help on the wing.
func helps(t: int) -> bool:
	var i: int = g.possession
	return i >= 0 and i/11 != t and out_there(i) and stood[t] > .95 and g.spot(i).dot(g.forward(i)) > 18.0 and not (t == 0 and g.gloves.active())

extends RefCounted
## What is worth saying about a match, and when. commentary.gd owns the voices, this
## follows the ball and asks for lines.
##
## The rules of a broadcast: names when somebody gets the ball, more of them and faster
## near a goal. One call for a chance and one for what came of it. The second voice only
## speaks when something has happened or nothing is happening, never into an attack. A
## remark has to be true when it is spoken, so most lines carry a condition (`when`) that is
## checked again at that moment. And often nobody says anything.

var box	# game/commentary.gd
var g	# the match

var heat := 1	# 0 play is stopped, 1 calm, 2 an attack is building, 3 danger
var calm_for := 0.0	# seconds of 0 or 1
var cooling := 0.0
var since_name := 9.0
var since_tail := 9.0
var since_info := 6.0
var since_view := 6.0	# the last remark of the second voice about the play
var carrier := -1
var held := 0.0
var started := Vector3.ZERO	# where the one on the ball got it
var faced := 1.0
var incoming := 0.0	# how fast the last pass was
var flying := 0.0
var last_named := -1
var spell := 0.0	# seconds one side has had the ball
var spell_side := -1
var camp := [0.0,0.0]	# time spent near the other goal, fading
var coming := {}	# a pass that is worth a word once it arrives: {to, what, left}
var shooting := -1
var saving := {}	# a save, judged once it is clear where the ball goes
var pass_to := -1
var pass_from := Vector3.ZERO
var corners := [-99.0,-99.0]
var behind_at := -99.0
var crosses := [0,0]
var told_alone := -1
var to_restart := false	# a goal was scored, the score follows at the restart
var fouls_by := {}

func _init(owner_box, game) -> void:
	box = owner_box
	g = game

func _chance(p: float) -> bool: return box.rng.randf() < p

func _side() -> int:
	var i: int = g.possession if g.possession >= 0 else g.last_touch
	return i/11 if i >= 0 else 0

func _measure() -> int:
	if g.over or g.idle() or g.sets.kind != "" or g.tackles.stopped(): return 0
	if g.shot_age >= 0 or g.sets.live > 0: return 3
	var i: int = g.possession if g.possession >= 0 else g.target if g.target >= 0 else g.last_touch
	if i < 0: return 1
	var p: Vector3 = g.ground()
	var depth: float = p.dot(g.forward(i))
	if g.keeper_holds(): return 1
	if depth > 34 and absf(p.z) < 24 or g.possession >= 0 and depth > 12 and i%11 != 0 and g.craft.alone(i): return 3
	if depth > 16 or depth > -6 and g.since_loss[1-i/11] < 3.0 and g.possession >= 0 and g.velocity[i].dot(g.forward(i)) > 4.5: return 2
	return 1

## Whether a line still fits. `when` is one of these words.
func fits(when: String, data: Dictionary) -> bool:
	match when:
		"ball": return g.possession == data.get("i",-2)
		"side": return _side() == data.get("side",0)
		"air": return g.possession < 0 and g.lofted
		"dead": return heat == 0
		"rest": return heat <= 1
		"lull": return heat == 0 or heat == 1 and calm_for > 1.0
		"set": return g.sets.kind != ""
		"away": return heat < 3	# the danger is over
	return true

## Every frame while the match runs.
func tick(dt: float) -> void:
	if g.gloves.skipping or g.ahead.on: return	# time flies, there is nothing to keep up with
	since_name += dt
	since_tail += dt
	since_info += dt
	since_view += dt
	# The time between two remarks starts when the first is over.
	if box.busy():
		if box.speaker == box.PEOPLE.C: since_view = 0.0
		elif box.rank == 2 or box.chat.size(): since_info = minf(since_info,8.0)
	if not saving.is_empty():
		var it := saving
		saving = {}
		_saved(it)
	var now := _measure()
	# Danger is there at once and takes a moment to go away.
	if now >= heat or now == 0:
		heat = now
		cooling = .7
	else:
		cooling -= dt
		if cooling <= 0: heat = now
	calm_for = calm_for+dt if heat <= 1 else 0.0
	if heat >= 2: box.settle(dt)
	if heat == 0:
		_pause(dt)
		return
	_follow(dt)
	_marks()
	if heat <= 1 and box.idle(): _lull()

# ---- the ball ----

func _follow(dt: float) -> void:
	if g.possession < 0: flying = maxf(g.flight.length(),flying*.96)
	if shooting >= 0: _shot(shooting)
	if pass_to >= 0: _passed()
	if not coming.is_empty():
		coming.left -= dt
		if coming.left <= 0 or g.possession >= 0 and g.possession != coming.to: coming = {}
	var i: int = g.possession
	var side := _side()
	for t in 2: camp[t] = maxf(0,camp[t]-dt*.25)
	if g.ground().dot(g.forward(side*11)) > 22: camp[side] += dt*1.25
	if side != spell_side:
		spell_side = side
		spell = 0.0
	spell += dt
	# The name comes with the touch, not after it.
	var soon := -1
	if i < 0 and g.target >= 0 and g.target%11 != 0 and g.flight.length() > 2 and g.ground().distance_to(g.spot(g.target)) < g.flight.length()*.16+.8 and (not g.lofted or g.ball.position.y < 1.6): soon = g.target
	if i >= 0 and i != carrier:
		carrier = i
		held = 0.0
		started = g.ground()
		faced = g.facing[i].dot(g.forward(i))
		incoming = flying
		flying = 0.0
		told_alone = -1
		if not coming.is_empty() and coming.to == i:
			var what: String = coming.what
			coming = {}
			if what == "through" and g.craft.alone(i): _alone(i)
			elif heat >= 2 or what != "through": box.speak(what,{"i":i,"side":i/11,"limit":1.3 if heat == 3 else 9.0},2,0.0,.5,"ball")
			return
		_name(i)
	elif soon >= 0 and soon != carrier: _name(soon)
	elif i >= 0:
		held += dt
		_carrying(i,dt)
	elif heat == 3 and g.target < 0 and g.shot_age < 0 and g.flight.length() < 7 and absf(g.ground().z) < 18 and box.quiet > .4 and box.seldom("loose",25.0) and _chance(dt*1.6): box.speak("loose",{},2,0.0,.3)

func _name(i: int) -> void:
	if i%11 == 0 or box.busy() or i == last_named and since_name < 9.0: return
	var gap: float = [9.0,3.4,1.5,.5][heat]
	var room: float = [9.0,.9,.4,.15][heat]
	if since_name < gap or box.quiet < room: return
	if not _chance([0.0,.62,.80,.95][heat]+(.15 if i == box.star() else 0.0)): return
	last_named = i
	since_name = 0.0
	var data := {"i":i,"side":i/11,"energy":[0.0,0.0,.45,1.0][heat]}
	if heat == 1 and g.previous >= 0 and g.previous%11 != 0 and g.previous != last_named and _chance(.12): box.speak("pass2",data.merged({"i":g.previous,"j":i},true),1,0.0,.2)
	else: box.speak("touch",data,1,0.0,.2)

# Things that can be seen about the one who has it. Said after the name, and only if true.
func _carrying(i: int, dt: float) -> void:
	var depth: float = g.spot(i).dot(g.forward(i))
	var who := {"i":i,"side":i/11}
	if told_alone != i and i%11 != 0 and depth > 12 and depth < 40 and g.craft.alone(i): _alone(i)
	if box.busy() or i%11 == 0: return
	var rival: int = g.nearest(1-i/11,g.spot(i))
	var room: float = g.spot(rival).distance_to(g.spot(i)) if rival >= 0 else 20.0
	var pace: float = g.velocity[i].length()
	if heat >= 2:
		if depth > 28 and depth < 40 and absf(g.spot(i).z) < 15 and held > .45 and box.quiet > .3 and box.seldom("edge",14.0) and _chance(dt*2.2): box.speak("edge",who,2,0.0,.25,"ball")
		elif camp[i/11] > 13 and held > .3 and box.quiet > 1.6 and box.seldom("pressure",40.0): box.speak("pressure",who,2,0.0,.4,"side")
		elif g.since_loss[1-i/11] < 4.5 and (g.ground()-started).dot(g.forward(i)) > 7 and pace > 5 and depth < 30 and box.quiet > .5 and box.seldom("counter",22.0): box.speak("counter",who,2,0.0,.3,"ball")
		return
	if since_tail < 8.0 or since_name > 3.2 or last_named != i or box.quiet < .30: return
	var tail := ""
	if held < .7 and incoming > 14.0: tail = "tail.touch"
	elif held > .4 and held < 1.6 and faced < -.35 and g.facing[i].dot(g.forward(i)) > .45: tail = "tail.turn"
	elif held > .7 and room > 7.0: tail = "tail.room"
	elif held > .5 and room < 1.9: tail = "tail.pressed"
	elif held > 1.5 and pace < 2.6 and room > 2.6: tail = "tail.look"
	elif held > 1.8 and pace > 5.0 and (g.ground()-started).dot(g.forward(i)) > 12: tail = "run"
	if tail == "": return
	since_tail = 0.0
	if _chance(.6): box.speak(tail,who,1,0.0,.25,"ball")

func _alone(i: int) -> void:
	told_alone = i
	if box.seldom("alone",9.0): box.speak("alone",{"i":i,"side":i/11},2,0.0,.9,"ball")

func _passed() -> void:
	var to := pass_to
	pass_to = -1
	if not g.lofted or to < 0: return
	var way: Vector3 = g.spot(to)-pass_from
	var data := {"i":to,"side":to/11}
	if absf(way.z) > 26 and absf(way.z) > absf(way.x): if box.seldom("switch",18.0) and _chance(.7): box.speak("switch",data,1,.35,.7,"side")
	elif way.length() > 28 and heat < 3 and box.seldom("long",18.0) and _chance(.5): box.speak("long",data,1,.2,.5,"air")

# The shout has to be over when the ball gets there.
func _shot(i: int) -> void:
	shooting = -1
	if g.shot_kind in ["penalty","free kick"]: return
	# The goalkeeper may be nearer than the goal.
	var way: float = minf(g.shot_from,g.spot((1-i/11)*11).distance_to(g.ground()))
	var eta := way/maxf(8.0,g.flight.length())
	# In the middle of a name or a call there is no time for it. What comes of it follows.
	if box.busy() and box.left > .35: return
	var who := {"i":i,"side":i/11,"limit":eta+.30}
	var event := "shot"
	if g.players[i].get("event") == "plunge": event = "header.dive"
	elif g.shot_kind == "header": event = "header"
	elif g.shot_from > 23 and box.clock-box.heard.get("alone",-99.0) > 6.0: event = "shot.long"
	elif g.shot_from < 13 and _chance(.35): event = "shot.close"
	if eta > .28: box.speak(event,who,3,0.0,.12)
	if g.shot_from < 20 and _chance(.12): box.chip_in("yell.shot",.05)

# ---- while play is stopped ----

func _pause(_dt: float) -> void:
	carrier = -1
	coming = {}
	shooting = -1
	if box.busy() or not box.idle() or g.message == "GOAL!" or g.over: return
	if g.breaks.waiting() and g.breaks.age > .5 and not g.officials.showing(): _lull()

# Marks of time. A short match has no room for all of them.
func _marks() -> void:
	if not g.second_half and g.minute < 29 or heat > 1: return
	var long: float = g.duration_seconds
	var rows := [["ten",80.0,85.0]]
	if long > 240: rows += [["time.hour",60.0,64.0]]
	if long > 420: rows += [["time.half",30.0,34.0],["quarter",75.0,78.0],["five",85.0,88.0]]
	for row in rows:
		if g.minute >= row[1] and g.minute < row[2] and (row[1] < 45) == (not g.second_half) and box.once("time "+row[0]):
			since_info = 0.0
			box.speak(row[0],{},2,.1,7,"rest")
			if row[0] == "ten" and g.home != g.away and long > 240: box.speak("score",{"side":box.story.get("host",0)},1,.6,6,"lull")
	if g.minute > 77 and g.minute < 79.5 and g.second_half and box.story.get("leg",0) == 2 and not g.level() and box.once("through"): box.speak("agg.through",{},2,.2,6,"rest")

## Nothing much is happening. Mostly that is fine. Now and then a fact, a view, or a story.
func _lull() -> void:
	if box.quiet < 1.1 or heat == 1 and calm_for < 1.6: return
	# Nobody starts something new just before the whistle.
	var end: float = g.whistle.due() if g.whistle.up else g.whistle.limit()
	if g.minute > end-3.0*180.0/g.duration_seconds: return
	var pace: float = clampf(g.duration_seconds/360.0,.6,1.6)	# longer matches leave more time
	if since_info > 13.0*pace and _chance(.03) and _fact(): return
	if since_view > 15.0*pace and _chance(.03) and _view(): return
	if box.since_chat > box.rest and box.quiet > 1.6 and (heat == 0 or calm_for > 2.4 and absf(g.ground().x) < 24) and _chance(.03): _story()

func _shots_on(side: int) -> int:
	var out := 0
	for k in range(side*11,side*11+11): out += int(g.stats[k].on_target)
	return out

func _fact() -> bool:
	var minute: float = g.minute
	var total: int = g.shots[0]+g.shots[1]
	var lead: int = g.home-g.away
	var ahead := 0 if lead > 0 else 1
	var star: int = box.star()
	var rows := []
	if g.home+g.away == 0 and minute > 28: rows.append(["goalless",{},"goalless%d"%int(minute/32)])
	if lead != 0 and minute > 15: rows.append(["score",{"side":box.story.get("host",0)},"score%d"%int(minute/24)])
	if absi(lead) == 1 and minute > 50: rows.append(["hold",{"side":ahead},"hold"])
	if absi(lead) in [1,2] and minute > 82: rows.append(["chasing",{"side":1-ahead},"chasing"])
	if total <= 3 and minute > 16 and minute < 40: rows.append(["even",{},"even"])
	if total >= 9 and mini(g.shots[0],g.shots[1]) >= 4: rows.append(["open",{},"open"])
	for t in 2: if g.shots[t] >= g.shots[1-t]+4 and minute > 18: rows.append(["better",{"side":t},"better%d"%t])
	if spell > 11 and g.possession >= 0: rows.append(["spell",{"side":spell_side},"spell%d"%int(minute/20)])
	if star >= 0 and g.stats[star].minutes >= 40:
		if star == 0:
			if minute > 78 and (g.away if star < 11 else g.home) == 0: rows.append(["star.clean",{"i":star},"star.clean"])
		elif minute > 24 and minute < 60 and g.stats[star].passes+g.stats[star].shots < 4: rows.append(["star.quiet",{"i":star},"star.word"])
		elif minute > 40 and (g.stats[star].goals >= 1 and g.stats[star].rating >= 7.6 or g.stats[star].rating >= 8.2): rows.append(["star.bright",{"i":star},"star.word"])
		if minute > 62 and g.energy[star] < .42: rows.append(["tired",{"i":star},"tired"])
	rows = rows.filter(func(r): return not box.told.has(r[2]))
	if rows.is_empty(): return false
	var row: Array = rows[box.rng.randi()%rows.size()]
	box.told[row[2]] = true
	since_info = 0.0
	box.speak(row[0],row[1],1,0.0,.5,"lull")
	return true

func _view() -> bool:
	var minute: float = g.minute
	var side := _side()
	var plan: String = g.plan_keys[side]
	var other: String = g.plan_keys[1-side]
	var lead: int = g.home-g.away
	var rows := []
	if spell > 9: rows.append(["spell.co","spell.co"])
	if other == "gegen" and minute > 6: rows.append(["press.co","press"])
	if other == "bus" and minute > 12: rows.append(["parked.co","parked"])
	if other == "counter" and minute > 10: rows.append(["tactic.sit.co","sit"])
	if plan == "tiki" and spell > 5: rows.append(["tactic.short.co","short"])
	if plan == "route" and minute > 12: rows.append(["tactic.long.co","long ball"])
	if other in ["total","gegen"] and minute > 20: rows.append(["tactic.line.co","line"])
	if crosses[side] >= 4: rows.append(["tactic.wide.co","wide"])
	if g.saves[1-side] >= 4: rows.append(["tactic.keeper.co","keeper"])
	if g.shots[side] >= 5 and [g.home,g.away][side] == 0: rows.append(["tactic.waste.co","waste"])
	if minute > 35 and _shots_on(side) == 0: rows.append(["tactic.shy.co","shy%d"%side])
	if minute > 55 and g.home == g.away: rows.append(["close.co","close"])
	if minute > 80 and lead != 0: rows.append(["late.lead.co" if (lead > 0) == (side == 0) else "late.behind.co","late lead"])
	if minute > 76: rows.append(["late.co","late"])
	if minute > 8 and box.story.get("sky","") != "": rows.append([box.story.sky+".co","sky"])
	if g.audio.energy > .5: rows.append(["crowd.co","crowd"])
	if box.star() >= 0 and minute > 62 and g.energy[box.star()] < .42: rows.append(["tired.co","tired.co"])
	rows = rows.filter(func(r): return not box.told.has(r[1]))
	if rows.is_empty(): return false
	var row: Array = rows[box.rng.randi()%rows.size()]
	box.told[row[1]] = true
	since_view = 0.0
	box.speak(row[0],{"side":side},1,0.0,.5,"lull")
	return true

func _story() -> void:
	var minute: float = g.minute
	var star: int = box.star()
	# Nobody tells jokes at the end of a close match.
	if g.second_half and minute > 78 and absi(g.home-g.away) <= 1 and heat == 1: return
	var story: Dictionary = box.story
	var topics := ["quiet","quiet","quiet"]
	if star > 0 and minute > 12: topics.append("star")	# they talk about a ten there, not about gloves
	if star >= 0 and minute > 35 and g.stats[star].minutes >= 40:
		if g.stats[star].rating >= 8.0 and star > 0: topics += ["star.good","star.good"]
		elif g.stats[star].rating < 5.8: topics.append("star.bad")
	if story.get("sky","") != "": topics.append({"storm":"rain"}.get(story.sky,story.sky))
	if story.get("derby","") != "": topics.append("derby")
	if story.get("night","") != "": topics.append(story.night)
	if minute > 25 and g.home+g.away == 0: topics += ["goalless","goalless"]
	if g.home+g.away >= 5: topics.append("thriller")
	if minute > 74: topics += ["late","late"]
	if g.saves[0]+g.saves[1] >= 4: topics.append("keeper")
	if g.audio.energy > .5: topics.append("crowd")
	var topic: String = topics[box.rng.randi()%topics.size()]
	if topic != "quiet" and not box.once("topic "+topic): return
	# In open play only short ones, there is not much time.
	box.talk(topic,{"i":star if star >= 0 else maxi(0,g.possession)},0,0.0,12.0 if heat == 0 else 8.5)

# ---- what has happened ----

## A remark of the second voice about something that has just happened. Dropped when the
## game does not leave time for it.
func _remark(events: Array, data: Dictionary, wait: float, keep := 5.0, when := "rest") -> void:
	var known := events.filter(func(e): return e.begins_with("chat:") or box.index.lines.has(e))
	if known.is_empty(): return
	since_view = 0.0
	box.speak(known[box.rng.randi()%known.size()],data,1,wait,keep,when)

func moment(kind: String, i: int) -> void:
	if g.ahead.on: return
	if g.gloves.skipping and kind not in ["goal","own_goal","penalty","red","half","full","kickoff"]: return
	var side := i/11 if i >= 0 else 0
	var who := {"i":i,"side":side}
	match kind:
		"kickoff":
			if box.once("first_whistle"):
				box.flush(4)
				box.hurry()
				if g.second_half: box.told.second = true
				# A substitute joins a match that is already going on.
				if g.minute > 1: box.speak("sub.star",{"i":box.star()},3,.35,3)
				else: box.speak("kickoff",{},2,.3,5)
			elif g.second_half and box.once("second"):
				box.flush(4)
				box.hurry()
				box.speak("secondhalf",{},2,.2,4)
			elif to_restart: box.speak("score",{"side":box.story.get("host",0)},2,.5,5,"away")
			to_restart = false
		"goal": _goal(i)
		"own_goal":
			box.flush(6)
			to_restart = true
			box.speak("goal.own",{},5,.05,2)
			_after_goal(1-side)
			_remark(["goal.own.co"] if _chance(.6) else ["chat:own"],{},2.6,7,"dead")
		"pass":
			pass_to = i
			pass_from = g.ground()
		"through": if coming.get("to",-1) != i: coming = {"to":i,"what":"through","left":2.6}
		"onetwo": coming = {"to":i,"what":"onetwo","left":2.0}
		"cutback": box.speak("cutback",who,2,0.0,.3)
		"flick": if _chance(.7): box.speak("flick",who,1,.1,.5,"side")
		"cross":
			crosses[side] += 1
			if _chance(.8): box.speak("cross",who,2,.05,.35,"air")
		"shot":
			box.flush(4)
			shooting = i
		"save":
			box.flush(4)
			saving = who
		"block": box.speak("block",who,4,.03,.6)
		"deflect": if heat == 3 and box.seldom("loose",12.0) and _chance(.5): box.speak("loose",{},2,.12,.4)
		"gather": if _chance(.7): box.speak("save.easy",who,2,.25,1.0,"away")
		"miss": _missed(who)
		"post":
			box.flush(4)
			box.speak("post",who,5,.03,1)
			_remark(["post.co","post.co","chat:post"],{},1.0,5)
		"tackle":
			var hot: bool = heat >= 2 or g.spot(i).dot(g.forward(i)) < -26
			if g.slide_player == i and g.sliding > 0: box.speak("tackle.slide",who,2,.15,.9,"side")
			elif g.spot(i).dot(g.forward(i)) > 20 and _chance(.6): box.speak("high",who.merged({"limit":1.3}),2,.1,.6,"side")
			elif _chance(.55 if hot else .16): box.speak("tackle",who,1,.35,.9,"side")
			if hot and _chance(.10): _remark(["tackle.co","chat:tackle"],{},1.5,3,"lull")
		"intercept":
			if g.spot(i).dot(g.forward(i)) > 20 and _chance(.6): box.speak("high",who,2,.1,.6,"side")
			elif _chance(.45 if heat >= 2 else .16): box.speak("intercept",who,1,.25,.8,"side")
		"aerial":
			if heat < 3 and box.seldom("aerial",16.0) and _chance(.6): box.speak("header.won",who,1,.15,.6)
		# A move on its own is nothing to shout about, only what comes of it.
		"beat":
			if box.seldom("beat",7.0) and _chance(.55): box.speak("skill",who,2,.35,.8,"ball")
		"nutmeg":
			box.speak("skill.meg",who,3,.30,1.0)
			if _chance(.45): _remark(["skill.co","chat:skill"],{},1.6,3,"lull")
		"ankles":
			box.speak("skill.floor",who,3,.40,1.0)
			if _chance(.40): _remark(["skill.co","chat:skill"],{},1.6,3,"lull")
		"flick":
			box.speak("skill.over",who,3,.50,1.1)
			if _chance(.45): _remark(["skill.co","chat:skill"],{},1.6,3,"lull")
		"skate":
			if box.seldom("skate",40.0) and _chance(.7): box.speak("skate",{},1,.3,.9,"ball")
			elif box.once("skate.co") and _chance(.5): box.speak("skate.co",{},1,.5,1.2,"lull")
		"slip":
			if heat >= 1 and _chance(.35): box.speak("skill.lost",who,1,.5,.9)
		"foul","yellow","red": _foul(kind,who)
		"card": _card(who)
		"advantage": box.speak("advantage",who,2,.2,1.2)
		"advantage.back": box.speak("advantage.back",who,2,.25,1.5)
		"penalty":
			box.speak("penalty",who,5,.3,2)
			if _chance(.75): _remark(["penalty.co","penalty.co","chat:penalty"],{},1.6,6,"set")
			box.speak("penalty.wait",who,2,3.2,8,"set")
		"offside":
			box.speak("offside",who,2,.35,1.6)
			if _chance(.16): _remark(["chat:offside"],{},1.2,2.5,"dead")
		"corner":
			var again: bool = box.clock-corners[side] < 45
			corners[side] = box.clock
			# "Round the post" has said it already.
			if box.clock-behind_at > 3.5: box.speak("corner.again" if again else "corner",who,2,.25,1.4)
			if _chance(.5): box.speak("taker",{"i":g.sets.taker if g.sets.kind != "" else i,"side":side},1,1.6,4,"set")
			elif g.sets.human() and _chance(.5): _remark(["chat:corner"],{},1.5,3,"set")
		"freekick","freekick.wide":
			if kind == "freekick" or _chance(.8): box.speak(kind,who,2,.5,2.5,"set")
			if _chance(.5): _remark(["freekick.co","freekick.co","chat:freekick"] if kind == "freekick" else ["chat:corner"],{},1.6,4,"set")
		"delivery":
			box.flush(3)
			if _chance(.7): box.speak("delivery",who,2,.05,.4)
		"wall":
			box.flush(4)
			box.speak("wall",who,4,.05,1)
			_remark(["wall.co"],{},1.2,3)
		"claim": box.speak("claim",who,2,.2,1)
		"smother": box.speak("smother",who,4,.05,.8)
		"fumble": box.speak("fumble",who,4,.03,.5)
		"punch": box.speak("punch",who,3,.05,.6)
		"clear": if _chance(.7): box.speak("clear",who,2,.12,.7)
		"injury":
			box.speak("injury",who,3,.9,3)
			_remark(["injury.co","chat:injury"],{},1.8,5)
		"sub":
			box.speak("sub",who,2,.2,4,"rest")
			box.speak("sub.on",who,2,.6,7,"rest")
			if _chance(.5): _remark(["sub.co","sub.co","chat:sub"],{},1.2,6,"lull")
		"added":
			var many: int = g.added_time
			box.speak("added.none" if many == 0 or many == 1 and g.second_half and g.whistle.lead() >= 3 else "added.%d"%clampi(many,1,8),{},3,.4,6,"rest")
			if g.second_half and g.whistle.lead() <= 1 and _chance(.6): box.speak("added.close",{},2,2.2,7,"rest")
		"last":
			box.speak("last",who,3,.25,1.6)
			if _chance(.4): _remark(["last.co"],{},1.8,2.5,"rest")
		"half":
			box.flush(5)
			_last_word()
			box.speak("halftime",{},4,.4,4)
			box.speak("score",{"side":box.story.get("host",0)},3,.8,2.5)
		"extra": box.flush(5)
		"full": _full()

func _foul(kind: String, who: Dictionary) -> void:
	box.flush(4)
	var i: int = who.i
	fouls_by[i] = fouls_by.get(i,0)+1
	var shown: bool = g.officials.on() and g.officials.people[0].visible
	if kind == "foul" or shown:
		if _chance(.85): box.speak("foul",who,2,.35,1.5,"dead")
	if kind != "foul":
		# The card is called when it goes up, see _card().
		if not shown: box.speak(kind,who,5 if kind == "red" else 3,.4,3)
	elif g.stats[i].yellows > 0 and _chance(.8): _remark(["foul.booked.co"],who,1.2,3,"dead")
	elif _chance(.3): _remark(["foul.co"],who,1.2,3,"dead")

func _card(who: Dictionary) -> void:
	var it: Dictionary = g.officials.show
	if it.is_empty(): return
	var last: bool = it.step == it.colours.size()-1
	if it.colours[it.step] == "yellow":
		if not last: return
		box.speak("yellow",who,3,.1,1.5)
		if _chance(.5): _remark(["yellow.co","yellow.co","chat:yellow"],{},1.2,3.5,"dead")
	else:
		box.speak("yellow.second" if it.colours.size() > 1 else "red",who,5,.05,2)
		_remark(["red.co"],{},1.4,6,"rest")

func _saved(who: Dictionary) -> void:
	var held: bool = g.possession == who.i
	if g.shot_kind == "penalty":
		box.speak("penalty.saved",who,5,.05,1)
		return
	var away: Vector3 = g.flight
	var behind: bool = not held and away.dot(-g.forward(who.i)) > 3
	var big: bool = g.shot_from < 17 and not held or g.ball.position.y > 1.7
	var event := "save.big" if big and _chance(.62) else "save.held" if held and _chance(.6) else "save.behind" if behind else "save.away" if not held and _chance(.6) else "save"
	if event == "save.behind": behind_at = box.clock
	box.speak(event,who,4,0.0,.9)
	if who.i == 0 and box.star() == 0 and int(g.stats[0].saves) in [3,5,8] and not box.told.has("wall%d"%int(g.stats[0].saves)):
		# The one everybody is watching has done it again.
		box.told["wall%d"%int(g.stats[0].saves)] = true
		box.speak("star.wall",who,3,.25,2.4)
		_remark(["star.wall.co"],{},1.1,5)
		return
	if not _chance(.62): return
	var rows := ["save.co"]
	if g.ball.position.y < .7: rows += ["save.low.co","save.low.co"]
	elif g.ball.position.y > 1.6: rows += ["save.high.co","save.high.co"]
	if g.shot_from < 11: rows += ["save.close.co"]
	if big: rows += ["chat:save"]
	_remark(rows,{},.9,4)

func _missed(who: Dictionary) -> void:
	box.flush(4)
	if g.shot_kind == "penalty":
		box.speak("penalty.missed",who,5,.03,1)
		return
	var over: bool = g.ball.position.y > 2.3
	box.speak("miss.close" if g.shot_from < 11 else "miss.over" if over else "miss.wide",who,4,.05,1)
	if not _chance(.62): return
	var rows := ["miss.co"]
	if g.shot_kind == "header": rows = ["miss.header.co"]
	elif g.shot_from > 23: rows = ["miss.long.co"]
	else: rows += ["miss.over.co","miss.over.co"] if over else ["miss.wide.co","miss.wide.co"]
	if g.shot_from < 16: rows.append("chat:miss")
	_remark(rows,{},.9,5)

# ---- goals ----

func _state(side: int) -> String:
	var ours: int = [g.home,g.away][side]
	var theirs: int = [g.home,g.away][1-side]
	var late: bool = g.second_half and g.minute >= 84
	if ours+theirs == 1: return "lead.late" if late else "lead.open"
	if ours == theirs: return "lead.lateequal" if late else "lead.level"
	if ours-theirs == 1: return "lead.late" if late else "lead.turn" if box.behind[side] else ""
	if ours-theirs >= 4: return "lead.rout"
	if ours-theirs == 2: return "lead.two"
	if theirs-ours == 1: return "lead.back"
	return ""

## A header from the corner that has just been taken.
func _cornered() -> bool:
	return g.shot_kind == "header" and g.sets.origin == "corner" and g.sets.since < 4.0

# The shout, the crowd, who and what it means, and then the second voice.
func _goal(i: int) -> void:
	var side := i/11
	box.flush(6)
	shooting = -1
	to_restart = true
	var story: Dictionary = box.story
	var tally: int = g.stats[i].goals
	var star: bool = i == box.star()
	var kind := "goal"
	if tally == 3: kind = "goal.hattrick"
	elif tally >= 4: kind = "goal.haul"
	elif star and story.get("first_ever",false) and box.once("first"): kind = "goal.career"
	elif star and story.get("first_goal",false) and box.once("first"): kind = "goal.first"
	elif g.shot_kind == "penalty": kind = "goal.penalty"
	elif g.shot_kind == "free kick": kind = "goal.freekick"
	elif _cornered() and _chance(.75): kind = "goal.corner"
	elif tally == 2 and _chance(.5): kind = "goal.brace"
	elif g.shot_kind in ["header","volley","rebound","chip"]: kind = "goal."+g.shot_kind
	elif g.shot_from > 23: kind = "goal.long"
	elif story.get("derby","") != "" and _chance(.35): kind = "goal.derby"
	elif g.solo > 24: kind = "goal.solo"
	elif g.shot_kind == "finesse" and _chance(.6): kind = "goal.finesse"
	elif g.shot_from < 7.5 and _chance(.6): kind = "goal.tap"
	elif side != story.get("host",0) and not star and _chance(.25): kind = "goal.away"
	var who := {"i":i,"side":side}
	box.speak(kind,who,5,.03,2)
	if (side == story.get("host",0) or star) and _chance(.3): box.chip_in("yell.goal",box.rng.randf_range(.7,1.3))
	if not kind in ["goal.career","goal.first","goal.hattrick","goal.haul"]: box.speak("goal.who",who.merged({"room":1.1}),4,2.2,4,"unnamed")
	_after_goal(side)
	# One remark that belongs to this goal.
	var rows := ["goal.co","goal.co"]
	if tally == 3: rows = ["goal.hattrick.co"]
	elif g.shot_kind == "free kick": rows = ["goal.freekick.co"]
	elif g.shot_kind == "penalty": rows = []
	elif _cornered(): rows = ["goal.corner.co"]
	elif g.shot_kind == "header": rows = ["goal.header.co","goal.header.co","goal.cross.co"]
	elif g.shot_kind == "volley": rows = ["goal.volley.co"]
	elif g.shot_from > 23: rows = ["goal.long.co"]
	elif g.solo > 24: rows = ["goal.solo.co"]
	elif g.shot_from < 7.5: rows = ["goal.tap.co","goal.tap.co","goal.co"]
	elif g.since_loss[1-side] < 7: rows += ["goal.counter.co","goal.counter.co"]
	elif g.previous >= 0: rows.append("goal.pass.co")
	if tally == 2: rows.append("goal.second.co")
	if star: rows.append("goal.star.co")
	if star and story.get("milestone",-1) == tally: box.speak("milestone",{},4,3.0,8,"dead")
	if box.guess == "tight" and g.home+g.away == 2 and box.once("broken"): rows = ["chat:predict.broken"]
	_remark(rows,{"room":.55},3.6,8,"dead")
	if story.get("leg",0) == 2:
		# What it means over both legs.
		var gap: int = (g.home+story.carry[0]-g.away-story.carry[1])*(1 if side == 0 else -1)
		if gap in [0,1]: box.speak("agg.level" if gap == 0 else "agg.ahead",{},4,3.0,6)

func _after_goal(side: int) -> void:
	var next := _state(side)
	if next != "": box.speak(next,{"side":side,"room":.9},4,2.6,6)
	if side == 1 and box.star() == 0 and g.away >= 3 and not box.told.has("leaky"):
		box.told["leaky"] = true
		_remark(["star.leaky.co"],{},3.4,7,"dead")
	box.behind[1-side] = box.behind[1-side] or [g.home,g.away][1-side] < [g.home,g.away][side]

## How the last attack ended, when the referee waited for it.
func _last_word() -> void:
	if g.whistle.late and g.whistle.why in ["cleared","saved","goal"]: box.speak("end."+g.whistle.why,{},5,.15,2)

func _full() -> void:
	box.flush(6)
	_last_word()
	var story: Dictionary = box.story
	var lead: int = g.home-g.away
	var side := 0 if lead > 0 else 1
	box.speak("fulltime",{},5,.4,3)
	if lead == 0: box.speak("fulltime.draw",{},4,.9,6)
	else:
		var word := "fulltime.win"
		if story.get("stakes","") == "final": word = "fulltime.final"
		elif story.get("champions",-1) == side: word = "title.won"
		elif story.get("derby","") != "": word = "fulltime.derby"
		elif story.get("outsider",-1) == side: word = "fulltime.upset"
		elif absi(lead) >= 3: word = "fulltime.rout"
		box.speak(word,{"side":side},4,.9,7)
	box.speak("score",{"side":story.get("host",0)},3,1.2,10)
	box.speak("motm",{"i":g.best()},3,1.6,15)
	box.speak("chat:motm" if _chance(.35) else "chat:fulltime.draw" if lead == 0 else "chat:fulltime.win" if _chance(.6) else "fulltime.co",{},2,1.8,26)
	var truth: int = box.verdict()
	if truth: box.speak("chat:predict.right" if truth > 0 else "chat:predict.wrong",{},2,2.0,40)
	box.speak("chat:fulltime",{},1,2.2,60)
	box.remember()

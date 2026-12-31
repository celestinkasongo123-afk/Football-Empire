extends RefCounted
## Matches without a career behind them: Tournament Mode, Great Matches and matches of
## one's own making. `f` is kept as main.cup_fixture while it is played:
##   open, comp, label    which mode, the competition and the round for the titles
##   names, ids, badges   both teams, own side first. ids are -1 for countries.
##   codes, sides, kits   three letters for the scoreboard, eleven players each, shirts
##   benches              players who can come on
##   host, ground         0, 1 or -1 on neutral ground, and a profile of world/grounds.gd
##   star                 slot of the only player you control, or -1 for the whole team
##   minute, score, carry, decider, pace      seconds per minute of the match, 0 for the setting
##   over, back           called with (a, score, penalties) at the end, and to leave with (a)

const Style := preload("res://ui/style.gd")
const Flag := preload("res://ui/flag.gd")
const Grounds := preload("res://world/grounds.gd")
const Contest := preload("res://career/contest.gd")
const Nations := preload("res://career/nations.gd")
const Trouble := preload("res://career/registrations.gd")

static func on(a) -> bool: return a.cup_fixture.has("open")

## Shirts for two teams of today. The own side is first, the hosts keep their colours.
static func shirts(a, keys: Array, host: int) -> Array:
	var order := [keys[1],keys[0]] if host == 1 else keys
	var both := []
	if not Contest.country(order[0]) and not Contest.country(order[1]): both = a.Kits.pair(Contest.index(order[0]),Contest.index(order[1]))
	else:
		var kit := func(key: String) -> Dictionary: return a.Kits.national(Contest.title(key)) if Contest.country(key) else a.Kits.strip(Contest.index(key),0)
		both = a.Kits.separate(kit.call(order[0]),kit.call(order[1]))
	if host == 1: both.reverse()
	return both

static func badge(key: String) -> Dictionary: return {"nation":Contest.title(key)} if Contest.country(key) else {"id":Contest.index(key)}

static func codes(a, keys: Array) -> Array:
	var out: Array = a.score_codes(Contest.title(keys[0]),Contest.title(keys[1]))
	for i in 2: if Contest.country(keys[i]): out[i] = Nations.code(Contest.title(keys[i]))
	return out

## Flag, badge or, for countries that no longer exist, their letters on their shirt.
static func emblem(a, s, b: Dictionary, area: Rect2) -> void:
	if b.has("nation"):
		var high := minf(area.size.y*.66,area.size.x/1.5)
		Flag.paint(s,Rect2(area.position.x+(area.size.x-high*1.5)*.5,area.position.y+(area.size.y-high)*.5,high*1.5,high),b.nation)
	elif b.has("id"): a.home.paint_crest(s,b.id,area)
	else:
		var high := minf(area.size.y,area.size.x)*.8
		var plate := Rect2(area.get_center()-Vector2(high,high)*.5,Vector2(high,high))
		Style.slab(s,plate,b.tone,Color(b.tone).darkened(.25),high*.16)
		Style.text(s,b.text,plate,int(high*.40),b.ink,true,Style.CENTRE)

func play(a, f: Dictionary, show_intro := true) -> void:
	a.wardrobe.reset()
	a.shootout = null
	a.cup_fixture = f
	a.drill = false
	a.growth = 0.0
	a.home_name = f.names[0]
	a.rival = f.names[1]
	a.match_ids = f.ids.duplicate()
	if is_instance_valid(a.game): a.game.queue_free()
	var g = preload("res://game/match.gd").new()
	a.game = g
	var minute: float = f.get("minute",0)
	var lone: bool = f.get("star",-1) >= 0
	var pace: float = f.get("pace",0.0)
	g.duration_seconds = pace*90.0 if pace > 0 else a.options.LENGTHS[a.options.length]*60.0
	g.ease = f.get("ease",0.0)
	g.configure("player" if lone else "quick",70,0)
	var own: Array = f.sides[0].duplicate(true)
	if lone and f.star != 9:
		# The match knows its one player by the tenth place. The position says where they stand.
		var p = own[f.star]
		own[f.star] = own[9]
		own[9] = p
	g.lineup = own.slice(0,11)+f.sides[1].slice(0,11).duplicate(true)
	if not f.get("numbered",false): Trouble.shirts(g.lineup,false)
	g.kits = f.kits.duplicate(true)
	var host: int = f.get("host",0)
	g.set_meta("host",f.names[maxi(0,host)])
	g.set_meta("host_side",maxi(0,host))
	g.set_meta("stage",f.get("label","").to_upper())
	g.set_meta("ground_profile",f.ground)
	g.set_meta("home_colour",g.kits[maxi(0,host)].shirt)
	g.knockout = f.get("decider",false)
	g.carry = f.get("carry",[0,0]).duplicate()
	g.finished.connect(a.result)
	g.cutting.connect(func(seconds,side): a.matchday.sweep(a,seconds,side))
	g.scene_ready.connect(a.keep_chance)
	a.reel = {}
	a.since_replay = 99.0
	a.breather = 0.0
	for side in 2: g.set_style(side,f.get("styles",["balanced","balanced"])[side])
	var benches: Array = f.get("benches",[[],[]])
	for side in 2: if not benches[side].is_empty(): g.changes.bench(side,benches[side],true)
	f.log = []
	g.moment.connect(_note.bind(a,f))
	a.add_child(g)
	a.options.apply(a)
	a.interval_seen = minute >= 45
	if minute > 0 or f.has("score"): _begin_at(g,f,minute)
	a.desk.hurry()
	if not f.get("old",false) and g.get_child(0).quality > 0:
		var bosses = preload("res://world/managers.gd").new()
		g.add_child(bosses)
		bosses.setup(g,f.names,{})
	g.lead_out(false)
	a.walkout.places = []
	a.story = a.matchday.story(a)
	g.box.story = a.story
	g.audio.host = maxi(0,host)
	g.audio.derby = a.story.get("heat",0) >= 2 or a.story.get("stakes","") in ["final","title"]
	g.audio.size = clampf(g.get_child(0).attendance/14000.0,.12,1.0)
	if show_intro: a.matchday.arrive(a)
	else: a.hud()

## The clock, the score and who is missing when a match begins in the middle.
static func _begin_at(g, f: Dictionary, minute: float) -> void:
	g.minute = minute
	g.second_half = minute >= 45
	g.extra_period = 2 if minute >= 105 else 1 if minute >= 90 else 0
	g.turn_ends(g.second_half and g.extra_period != 1)
	var score: Array = f.get("score",[0,0])
	g.home = score[0]
	g.away = score[1]
	for i in 22:
		g.energy[i] = maxf(.62,g.energy[i]-minf(minute,100)*.0030)
		if g.extra_period > 0: g.stats[i].minutes = 90+15*g.extra_period
	for goal in f.get("before",[]): g.incidents.append({"kind":"goal","player":goal[1]*11+8,"minute":goal[0],"second_half":goal[0] > 45,"name":goal[2]})
	for side in 2:
		for i in f.get("off",[[],[]])[side]:
			var k: int = side*11+i
			g.stats[k].reds = 1
			g.players[k].visible = false
			g.players[k].position = Vector3(0,0,-60)
	g.whistle.fresh()
	if minute >= 88 and minute < 90 or minute >= 118: g.whistle.agree(4)	# there is always a little more
	g.kickoff(0)

static func _note(kind: String, i: int, a, f: Dictionary) -> void:
	if not is_instance_valid(a.game): return
	var g = a.game
	if kind == "extra" and f.get("pace",0.0) > 0: g.duration_seconds = minf(g.duration_seconds,90*6.0)	# half an hour of it in three minutes
	if kind not in ["goal","own_goal"]: return
	var side: int = i/11 if kind == "goal" else 1-i/11
	f.log.append({"minute":g.minute,"side":side,"i":i if kind == "goal" else -1,"name":g.lineup[i].name,"kind":g.shot_kind if g.shot_age >= 0 and g.last_shot == i else "","from":g.shot_from if g.shot_age >= 0 and g.last_shot == i else 0.0,"score":[g.home,g.away]})

## Books a finished match. False while penalties still have to decide it.
func settle(a, home: int, away: int) -> bool:
	var f: Dictionary = a.cup_fixture
	if f.get("booked",false): return false
	if a.game.knockout and a.game.level() and a.shootout == null:
		a._penalties()
		return false
	f.booked = true
	var kicks: Array = a.shootout.scores.duplicate() if a.shootout else []
	var gap: int = home+a.game.carry[0]-away-a.game.carry[1]
	f.won = gap > 0 or not kicks.is_empty() and kicks[0] > kicks[1]
	f.winner = f.names[0] if f.won else "" if gap == 0 and kicks.is_empty() else f.names[1]
	f.over.call(a,[home,away],kicks)
	return true

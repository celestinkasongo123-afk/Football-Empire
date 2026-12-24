extends Node
## The commentary box: a lead voice and a second one for opinions. It listens to
## the match, decides what is worth saying and strings recorded pieces together,
## so names and clubs fit into the lines. The script is tools/voice/lines.txt,
## recorded by tools/voice/bake_voice.py. Nothing here changes the match.

const Sound := preload("res://game/audio.gd")
const INDEX := "res://data/voice.json"
const BANK := "res://art/voice/voice.bank"
const PART := ["de","da","do","dos","das","di","del","della","dal","dalla","degli","delle","dello","van","der","den","von","zu","zum","vom","ter","ten","te","la","le","lo","el","al","bin","ben","mac","mc","st.","saint","san","santa","abu","abou","ould","vander","ait","aït","op","of","af"]
const TAIL := ["júnior","junior","jr","jr.","neto","filho","sobrinho","ii","iii","segundo"]
static var index := {}
static var groups := {}	# decoded parts of the bank, a few at a time
static var recent: Array[String] = []
static var bank: FileAccess

signal spoken(words: String)

var game
var story := {}	# what the career knows about this match, see main.gd
var caption := ""
var log: Array[String] = []
var hushed := false:
	set(value):
		hushed = value
		if is_instance_valid(voice): voice.stream_paused = value
var voice := AudioStreamPlayer.new()
var spare := AudioStreamPlayer.new()	# takes over when a line is cut short
var rng := RandomNumberGenerator.new()
var pieces: Array = []
var left := 0.0
var rank := -1
var quiet := 0.0
var pause := 0.6
var waiting: Array[Dictionary] = []
var clock := 0.0
var heard := {}	# when each kind of event was last heard
var told := {}	# remarks made once per match
var carrier := -1
var last_named := -1
var behind := [false,false]
var spell := 0.0
var spell_side := -1
var run_from := 0.0

func _ready() -> void:
	rng.randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	Sound.buses()
	for mouth in [voice,spare]:
		mouth.bus = &"Voice"
		add_child(mouth)
	_load()
	game = get_parent()
	if game.has_signal("session_complete"): set_process(false)	# nobody comments on training
	elif game.has_signal("moment"): game.moment.connect(_on_moment)

static func _load() -> void:
	if not index.is_empty(): return
	var data = JSON.parse_string(FileAccess.get_file_as_string(INDEX)) if FileAccess.file_exists(INDEX) else null
	index = data if data is Dictionary else {"lines":{},"names":{},"loud":{},"clubs":{},"nations":{},"grounds":{},"fixtures":{},"numbers":[[],[]],"groups":[]}

## The part of a name that is said out loud. tools/voice/people.py has the same rule.
static func key(full: String) -> String:
	var words := full.replace("’","'").split(" ",false)
	if words.is_empty(): return ""
	while words.size() > 1 and words[-1].to_lower() in TAIL: words.remove_at(words.size()-1)
	var last := words[-1]
	if words.size() == 2 and "-" in last and words[0].length() <= 5:
		var end := last.get_slice("-",last.get_slice_count("-")-1).left(1)
		if end != "" and end == end.to_lower() and end != end.to_upper(): return words[0].to_lower()
	var i := words.size()-1
	while i > 1 and words[i-1].to_lower() in PART: i -= 1
	return " ".join(words.slice(i)).to_lower()

## Every name that has been recorded, for the pop-up in the player creator.
static func names() -> Array:
	_load()
	var out: Array = index.get("names",{}).keys()
	out.sort()
	return out

static func knows(word: String) -> bool:
	_load()
	return index.get("names",{}).has(word)

## Plays one name on its own, for trying it out in a menu.
static func sample(host: Node, word: String) -> void:
	_load()
	if not index.get("names",{}).has(word) or Sound.silent(): return
	var at: Array = index.names[word]
	var player := AudioStreamPlayer.new()
	player.stream = _group(at[0])
	host.add_child(player)
	player.play(at[1]*.001)
	host.get_tree().create_timer(at[2]*.001).timeout.connect(player.queue_free)

static func _group(id: int) -> AudioStream:
	if groups.has(id): return groups[id]
	if bank == null: bank = FileAccess.open(BANK,FileAccess.READ)
	if bank == null: return null
	bank.seek(index.groups[id][0])
	if groups.size() > 24: groups.erase(groups.keys()[0])
	groups[id] = AudioStreamOggVorbis.load_from_buffer(bank.get_buffer(index.groups[id][1]))
	return groups[id]

# ---- choosing the words ----

func called(i: int) -> String:
	if i < 0 or game.lineup.size() != 22: return ""
	var own := str(game.lineup[i].get("called",""))
	return own if own != "" else key(str(game.lineup[i].get("name","")))

func _slot(slot: String, data: Dictionary) -> Array:
	var side: int = data.get("side",0)
	match slot:
		"p","p!","q":
			var i: int = data.get("j" if slot == "q" else "i",-1)
			var word := called(i)
			if word == "": return []
			var shown := word.capitalize() if str(game.lineup[i].get("called","")) != "" else _surname(i)
			if slot == "p!" and index.loud.has(word): return [index.loud[word],1.0,shown+"!"]
			if index.names.has(word): return [index.names[word],1.07 if slot == "p!" else 1.0,shown+("!" if slot == "p!" else "")]
		"c","o":
			var at := side if slot == "c" else 1-side
			var id := str(story.get("clubs",["",""])[at])
			var shown := _short(str(story.get("titles",["",""])[at]))
			for part in ["clubs","nations"]:
				if index[part].has(id): return [index[part][id],1.0,shown]
		"r":
			var id := str(story.get("derby",""))
			if index.fixtures.has(id): return [index.fixtures[id],1.0,str(story.get("derby_name",""))]
		"g":
			var ground := str(story.get("ground",""))
			if index.grounds.has(ground): return [index.grounds[ground],1.0,ground]
		"a","b":
			var goals: int = [game.home,game.away][side if slot == "a" else 1-side]
			if goals <= 10: return [index.numbers[0 if slot == "a" else 1][goals],1.0,"nil" if goals == 0 else str(goals)]
	return []

## Club names in captions without the letters around them.
static func _short(club: String) -> String:
	var words := Array(club.split(" ",false)).filter(func(w): return w not in ["FC","AFC","CF","SC","AC","AS","SV","CA","CR","EC","SE","UD","SSC","SS","BC","CFC","1.","FBPA","FBC","FR","AF"])
	return " ".join(words) if words.size() else club

func _surname(i: int) -> String:
	var full := str(game.lineup[i].name)
	return full.right(called(i).length()) if full.to_lower().ends_with(called(i)) else full.get_slice(" ",0)

## Puts a line together, or returns nothing when a name has not been recorded.
func compose(event: String, data := {}) -> Dictionary:
	var fit := []
	for row in index.lines.get(event,[]):
		var parts := []
		var text: String = row.text
		for part in row.parts:
			if part is String:
				var found := _slot(part,data)
				if found.is_empty():
					parts.clear()
					break
				parts.append([found[0],found[1]])
				text = text.replace("{%s}"%part.trim_suffix("!") if text.contains("{%s}"%part.trim_suffix("!")) else "{%s}"%part,found[2])
			else: parts.append([part,1.0])
		if not parts.is_empty(): fit.append({"parts":parts,"text":text.replace("..",".").replace("!!","!").replace("!.","!"),"row":row.text})
	if fit.is_empty(): return {}
	var fresh := fit.filter(func(f): return not recent.has(event+f.row))
	var pick: Dictionary = (fresh if fresh.size() else fit)[rng.randi()%(fresh.size() if fresh.size() else fit.size())]
	recent.append(event+pick.row)
	if recent.size() > 90: recent.pop_front()
	return pick

## Asks for a line. weight: 0 small talk, 5 a goal. It waits for its turn and is
## dropped when it comes more than `keep` seconds late.
func speak(event: String, data := {}, weight := 1, wait := 0.0, keep := 1.2) -> void:
	if not index.lines.has(event): return
	waiting.append({"event":event,"data":data,"rank":weight,"wait":wait,"keep":keep})

func flush(below := 9) -> void:
	waiting = waiting.filter(func(w): return w.rank >= below)

func busy() -> bool:
	return left > 0 or not pieces.is_empty()

func _begin(line: Dictionary, weight: int) -> void:
	var cut := busy()
	rank = weight
	quiet = 0.0
	pieces = line.parts.duplicate()
	caption = line.text
	log.append(line.text)
	if log.size() > 200: log.pop_front()
	spoken.emit(caption)
	_next(cut)

func _next(cut := false) -> void:
	var piece: Array = pieces.pop_front()
	var at: Array = piece[0]
	left = at[2]*.001/piece[1]+(.03 if pieces.size() else 0.0)
	if Sound.silent() or hushed: return
	if cut:
		# Whoever was talking trails off instead of stopping dead.
		var old := voice
		voice = spare
		spare = old
		var fade := create_tween()
		fade.tween_property(old,"volume_db",-45.0,.09)
		fade.tween_callback(old.stop)
	voice.volume_db = 0.0
	voice.stream = _group(at[0])
	voice.pitch_scale = piece[1]
	voice.play(at[1]*.001)

func _process(dt: float) -> void:
	if hushed or index.lines.is_empty(): return
	clock += dt
	if left > 0:
		left -= dt
		if left <= 0:
			if pieces.size(): _next()
			else:
				voice.stop()
				rank = -1
				caption = ""
				pause = .12
				spoken.emit("")
	else:
		quiet += dt
		pause -= dt
	var best := -1
	for k in waiting.size():
		waiting[k].wait -= dt
		if waiting[k].wait <= 0 and (best < 0 or waiting[k].rank > waiting[best].rank): best = k
	if best >= 0:
		var next: Dictionary = waiting[best]
		var urgent: bool = next.rank >= 4 and next.rank > rank or next.rank == 3 and rank <= 1
		if not busy() and (pause <= 0 or next.rank >= 3) or busy() and urgent:
			waiting.remove_at(best)
			var line := compose(next.event,next.data)
			if not line.is_empty(): _begin(line,next.rank)
	waiting = waiting.filter(func(w): return w.wait > -w.keep)
	if game.has_method("ground") and game.ball and game.can_process() and not game.over: _watch(dt)

# ---- following the match ----

func _star() -> int:
	return game.STAR if game.mode == "player" and not game.stats[game.STAR].reds else -1

func _chance(p: float) -> bool:
	return rng.randf() < p

func once(id: String) -> bool:
	if told.has(id): return false
	told[id] = true
	return true

## Before kick-off, while the titles are on screen.
func intro() -> void:
	if not once("intro"): return
	var host: int = story.get("host",0)
	var place := "welcome" if index.grounds.has(str(story.get("ground",""))) else "welcome.plain"
	if place == "welcome" and _chance(.6): place = {"night":"welcome.night","rain":"welcome.rain"}.get(story.get("sky",""),"welcome")
	speak(place,{},2,.8,9)
	speak("teams",{"side":host},2,1.0,12)
	var stakes := str(story.get("stakes",""))
	if story.get("derby","") != "":
		speak("derby."+story.derby if index.lines.has("derby."+story.derby) else "derby",{},2,1.2,16)
		speak("derby.co",{},1,1.3,20)
	elif stakes != "": speak(stakes,{},2,1.2,16)
	else: speak("teams.co",{},1,1.3,20)
	var star := _star()
	if star >= 0:
		speak("star."+story.star if story.get("star","") != "" else "star",{"i":star},1,1.4,24)
		speak("debut.co" if story.get("star","") == "debut" else "star.co",{},1,1.5,28)

func _state(side: int) -> String:
	var ours: int = [game.home,game.away][side]
	var theirs: int = [game.home,game.away][1-side]
	var late: bool = game.second_half and game.minute >= 84
	if ours+theirs == 1: return "lead.late" if late else "lead.open"
	if ours == theirs: return "lead.lateequal" if late else "lead.level"
	if ours-theirs == 1: return "lead.late" if late else "lead.turn" if behind[side] else ""
	if ours-theirs >= 4: return "lead.rout"
	if ours-theirs == 2: return "lead.two"
	if theirs-ours == 1: return "lead.back"
	return ""

func _goal(i: int) -> void:
	var side := i/11
	flush(6)
	var tally: int = game.stats[i].goals
	var star := i == _star()
	var kind := "goal"
	if tally == 3: kind = "goal.hattrick"
	elif tally >= 4: kind = "goal.haul"
	elif star and story.get("first_ever",false) and once("first"): kind = "goal.career"
	elif star and story.get("first_goal",false) and once("first"): kind = "goal.first"
	elif game.shot_kind == "penalty": kind = "goal.penalty"
	elif tally == 2 and _chance(.6): kind = "goal.brace"
	elif game.shot_kind in ["header","volley","rebound","chip"]: kind = "goal."+game.shot_kind
	elif game.shot_from > 23: kind = "goal.long"
	elif story.get("derby","") != "" and _chance(.35): kind = "goal.derby"
	elif game.solo > 24: kind = "goal.solo"
	elif game.shot_kind == "finesse" and _chance(.6): kind = "goal.finesse"
	elif game.shot_from < 7.5 and _chance(.6): kind = "goal.tap"
	elif side != story.get("host",0) and not star and _chance(.3): kind = "goal.away"
	speak(kind,{"i":i,"side":side},5,.12,2)
	var next := _state(side)
	if next != "": speak(next,{"side":side},4,.8,5)
	behind[1-side] = behind[1-side] or [game.home,game.away][1-side] < [game.home,game.away][side]
	var view := "goal.co"
	if tally == 3: view = "goal.hattrick.co"
	elif game.shot_kind == "header" and _chance(.6): view = "goal.header.co"
	elif game.shot_from > 23 and _chance(.7): view = "goal.long.co"
	elif star and _chance(.4): view = "goal.star.co"
	elif game.previous >= 0 and _chance(.4): view = "goal.pass.co"
	if star and story.get("milestone",-1) == tally: speak("milestone",{},4,1.0,8)
	speak(view,{},3,1.4,8)
	speak("score",{"side":story.get("host",0)},2,4.6,9)

func _on_moment(kind: String, i: int) -> void:
	# A ball that rattles between post and bar is one event.
	if heard.get(kind,-9.0) > clock-2.5 and kind in ["post","save","foul","shot","miss"]: return
	heard[kind] = clock
	var side := i/11 if i >= 0 else 0
	var who := {"i":i,"side":side}
	match kind:
		"kickoff":
			if once("first_whistle"):
				flush(4)
				if game.second_half: told.second = true
				# A substitute joins a match that is already going on.
				if game.minute > 1: speak("sub.star",{"i":_star()},3,.35,3)
				else: speak("kickoff",{},3,.35,3)
			elif game.second_half and once("second"): speak("secondhalf",{},3,.1,2)
		"goal": _goal(i)
		"own_goal":
			flush(6)
			speak("goal.own",{},5,.12,2)
			speak(_state(1-side),{"side":1-side},4,.8,5)
			speak("goal.own.co",{},3,1.4,8)
			speak("score",{"side":story.get("host",0)},2,4.6,9)
			behind[side] = behind[side] or [game.home,game.away][side] < [game.home,game.away][1-side]
		"shot":
			flush(3)
			if game.shot_kind == "penalty": return
			if game.shot_kind == "header": speak("header",who,3,0.0,.25)
			elif _chance(.8): speak("shot.long" if game.shot_from > 23 else "shot.close" if game.shot_from < 13 and _chance(.6) else "shot",who,3,0.0,.25)
		"save":
			flush(4)
			if game.shot_kind == "penalty": speak("penalty.saved",who,5,.1,1)
			else:
				speak("save.big" if game.shot_from < 17 and game.flight.length() > 15 or _chance(.3) else "save",who,4,.1,.9)
				if _chance(.5): speak("save.co",{},2,1.0,2.5)
		"gather": speak("save.easy",who,3,.15,1.0)
		"miss":
			flush(4)
			if game.shot_kind == "penalty": speak("penalty.missed",who,5,.05,1)
			else:
				speak("miss.close" if game.shot_from < 11 else "miss.over" if game.ball.position.y > 2.3 else "miss.wide",who,4,.1,1)
				if _chance(.5): speak("miss.co",{},2,1.1,2.5)
		"post":
			flush(4)
			speak("post",who,5,.05,1)
			if _chance(.6): speak("post.co",{},2,1.4,3)
		"tackle":
			carrier = -1
			if game.slide_player == i and game.sliding > 0: speak("tackle.slide",who,2,.1,.8)
			elif _chance(.32): speak("tackle",who,1,.2,.8)
			if _chance(.10): speak("tackle.co",{},1,1.4,1.5)
		"intercept": if _chance(.22): speak("intercept",who,1,.15,.7)
		"skill": speak("skill",who,2,.25,.8)
		"through": if _chance(.55): speak("through",who,2,.2,.6)
		"cross": if _chance(.7): speak("cross",who,2,.05,.5)
		"foul","yellow","red":
			flush(4)
			speak(kind,who,{"foul":2,"yellow":3,"red":5}[kind],.35,2)
			if kind != "foul" or _chance(.3): speak(kind+".co",{},2,1.6,3)
			if kind == "foul" and game.ground().dot(game.forward(game.possession) if game.possession >= 0 else Vector3.RIGHT) > 22: speak("freekick",{},1,1.7,2)
		"penalty":
			speak("penalty",who,5,.3,2)
			speak("penalty.co",{},3,1.0,4)
			speak("penalty.wait",who,3,1.6,5)
		"offside": speak("offside",who,3,.3,1.5)
		"corner": if _chance(.8): speak("corner",who,2,.3,1.2)
		"injury":
			speak("injury",who,3,.9,3)
			speak("injury.co",{},2,1.6,4)
		"sub":
			speak("sub",who,2,.2,3)
			speak("sub.on",who,2,.5,5)
			if _chance(.5): speak("sub.co",{},1,.9,6)
		"added":
			speak("added.close" if game.second_half and absi(game.home-game.away) <= 1 else "added",{},2,.4,3)
		"half":
			flush(5)
			speak("halftime",{},4,.5,3)
			speak("score",{"side":story.get("host",0)},3,1.0,6)
			speak("halftime.co",{},2,1.4,9)
		"extra": flush(5)
		"full": _full()

func _full() -> void:
	flush(6)
	var lead: int = game.home-game.away
	var side := 0 if lead > 0 else 1
	var winner := {"side":side}
	speak("fulltime",{},5,.5,3)
	if lead == 0:
		speak("fulltime.draw",{},4,.8,6)
	else:
		var word := "fulltime.win"
		if story.get("stakes","") == "final": word = "fulltime.final"
		elif story.get("champions",-1) == side: word = "title.won"
		elif story.get("derby","") != "": word = "fulltime.derby"
		elif story.get("outsider",-1) == side: word = "fulltime.upset"
		elif absi(lead) >= 3: word = "fulltime.rout"
		speak(word,winner,4,.8,7)
	speak("score",{"side":story.get("host",0)},3,1.0,10)
	speak("motm",{"i":game.best()},3,1.4,15)
	speak("motm.co" if _chance(.5) else "fulltime.co",{},2,1.6,20)

# Names as the ball moves, and small talk when little happens.
func _watch(dt: float) -> void:
	var i: int = game.possession
	if game.delay > 0: return
	var minute: float = game.minute
	if game.second_half:
		for row in [["quarter",75.0],["ten",80.0],["five",85.0]]:
			if minute >= row[1] and minute < row[1]+3 and once(row[0]): speak(row[0],{},2,.2,4)
	if i >= 0:
		if i/11 != spell_side:
			spell_side = i/11
			spell = 0.0
		spell += dt
		if i != carrier:
			carrier = i
			run_from = game.ground().dot(game.forward(i))
			var upfield: float = game.ground().dot(game.forward(i))
			# More names near the goal, and always a little room between them.
			var due: float = .25+quiet*.22+(.2 if upfield > 15 else 0.0)+(.15 if i == _star() else 0.0)
			if not busy() and quiet > .5 and i != last_named and game.hold < .3 and _chance(due):
				last_named = i
				if game.previous >= 0 and _chance(.16): speak("pass2",{"i":game.previous,"j":i},1,0.0,.3)
				else: speak("touch",{"i":i,"side":i/11},1,0.0,.3)
		elif not busy() and quiet > 1.0:
			var gained: float = game.ground().dot(game.forward(i))-run_from
			if gained > 17 and game.velocity[i].length() > 5:
				run_from += 60
				speak("run",{"i":i},1,0.0,.3)
			elif game.since_loss[1-i/11] < 3.5 and run_from < 5 and gained > 9 and _chance(.02): speak("break",{},2,0.0,.3)
			elif game.ground().dot(game.forward(i)) > 37 and absf(game.ground().z) < 19 and _chance(.03): speak("box",{},2,0.0,.3)
	if quiet > 3.6 and waiting.is_empty() and not busy(): _chatter(i)

func _chatter(i: int) -> void:
	quiet = 2.0
	if not _chance(.45): return
	var minute: float = game.minute
	var star := _star()
	var options := []
	if spell > 11 and i >= 0: options += [["spell",{"side":spell_side}],["spell.co",{}]]
	if i >= 0 and game.plan_keys[1-i/11] == "gegenpress" and once("press"): options.append(["press.co",{}])
	if i >= 0 and game.plan_keys[1-i/11] == "bus" and minute > 15 and once("parked"): options.append(["parked.co",{}])
	if minute > 28 and game.home+game.away == 0 and once("goalless%d"%int(minute/30)): options.append(["goalless",{}])
	if minute > 55 and game.home == game.away and once("close"): options.append(["close.co",{}])
	if minute > 78 and once("late"): options.append(["late.co",{}])
	if minute > 62 and star >= 0 and game.energy[star] < .45 and once("tired"): options += [["tired",{"i":star}],["tired.co",{}]]
	if star >= 0 and minute > 35 and game.stats[star].minutes >= 40:
		if game.stats[star].rating >= 8.0 and once("good%d"%int(game.second_half)): options.append(["star.good.co",{}])
		elif game.stats[star].rating < 5.8 and once("bad"): options.append(["star.bad.co",{}])
	if minute > 8 and once("sky") and story.has("sky"): options.append([{"night":"night.co","rain":"rain.co","sun":"sun.co"}.get(story.sky,"crowd.co"),{}])
	if game.audio.energy > .55 and once("crowd"): options.append(["crowd.co",{}])
	if options.is_empty():
		if i >= 0: speak("touch",{"i":i,"side":i/11},0,0.0,.3)
		return
	var row: Array = options[rng.randi()%options.size()]
	speak(row[0],row[1],0,0.0,.5)

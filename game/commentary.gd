extends Node
## The commentary box: Rupert, who calls the match, and Cormac, who played it. It
## listens to the match, decides what is worth saying and strings recorded pieces
## together, so names and clubs fit into the lines. In quiet spells the two talk to
## each other. The match can interrupt them, and they pick the thread up again.
## The scripts are tools/voice/lines.txt and chat.txt. Nothing here changes the match.

const Sound := preload("res://game/audio.gd")
const INDEX := "res://data/voice.json"
const BANK := "res://art/voice/voice.bank"
const PART := ["de","da","do","dos","das","di","del","della","dal","dalla","degli","delle","dello","van","der","den","von","zu","zum","vom","ter","ten","te","la","le","lo","el","al","bin","ben","mac","mc","st.","saint","san","santa","abu","abou","ould","vander","ait","aït","op","of","af"]
const TAIL := ["júnior","junior","jr","jr.","neto","filho","sobrinho","ii","iii","segundo"]
static var index := {}
static var groups := {}	# decoded parts of the bank, a few at a time
static var recent: Array[String] = []
static var heard_before: Array[String] = []	# conversations of earlier evenings
const MEMORY := "user://commentary.cfg"
static var bank: FileAccess

signal spoken(words: String)

var game
var story := {}	# what the career knows about this match, see main.gd
var caption := ""
var speaker := ""
const PEOPLE := {"R":"Rupert","C":"Cormac"}
var log: Array[String] = []
var hushed := false:
	set(value):
		hushed = value
		for mouth in [voice,spare,aside]:
			if is_instance_valid(mouth): mouth.stream_paused = value
## One of three mouths: two for the conversation, so that an answer can come in a
## little early, and one for shouts from the second seat while the first talks.
class Mouth extends AudioStreamPlayer:
	var left := 0.0
	func _init() -> void: bus = &"Voice"
	func run(dt: float) -> void:
		if left <= 0: return
		left -= dt
		if left <= 0: stop()

var voice := Mouth.new()
var spare := Mouth.new()
var aside := Mouth.new()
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
## How often the two of them chat: 1 as written, below for less, 0 for never.
static var chattiness := 1.0
var chat: Array = []	# turns of the conversation that are still to come
var spoken_turns := 0
var gap := 0.0
var since_chat := 6.0
var lost_thread := 0.0	# seconds in which a broken off story can still be mentioned
var guess := ""	# what Cormac predicted before kick-off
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
	for mouth in [voice,spare,aside]: add_child(mouth)
	_load()
	game = get_parent()
	if game.has_signal("session_complete"): set_process(false)	# nobody comments on training
	elif game.has_signal("moment"): game.moment.connect(_on_moment)

static func _load() -> void:
	if not index.is_empty(): return
	var data = JSON.parse_string(FileAccess.get_file_as_string(INDEX)) if FileAccess.file_exists(INDEX) else null
	index = data if data is Dictionary else {"lines":{},"names":{},"loud":{},"clubs":{},"nations":{},"grounds":{},"fixtures":{},"numbers":[[],[]],"groups":[],"chat":{}}
	var memory := ConfigFile.new()
	if memory.load(MEMORY) == OK:
		for id in memory.get_value("chat","told",[]):
			if id is String: heard_before.append(id)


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

## The reporter asks a question of data/interviews.json. Returns how long it takes.
static func ask(host: Node, words: String) -> float:
	_load()
	hush(host)
	for row in index.get("lines",{}).get("ask",[]):
		if row.text != words: continue
		var at: Array = row.parts[0]
		if Sound.silent(): return at[2]*.001
		Sound.buses()
		var player := AudioStreamPlayer.new()
		player.name = "Reporter"
		player.bus = &"Voice"
		player.stream = _group(at[0])
		host.add_child(player)
		player.play(at[1]*.001)
		host.get_tree().create_timer(at[2]*.001+.03).timeout.connect(func(): if is_instance_valid(player): player.queue_free())
		return at[2]*.001
	return 0.0

## A line outside of a match, with a name in it if there is one. Returns how long
## it takes, or 0 when the name has never been recorded.
static func recite(host: Node, event: String, who := "") -> float:
	_load()
	var word := key(who)
	var fit := []
	for row in index.get("lines",{}).get(event,[]):
		var clips := []
		for part in row.parts:
			if not part is String: clips.append(part)
			elif part == "p!" and index.loud.has(word): clips.append(index.loud[word])
			elif part in ["p","p!"] and index.names.has(word): clips.append(index.names[word])
			else:
				clips.clear()
				break
		if not clips.is_empty(): fit.append(clips)
	if fit.is_empty(): return 0.0
	var clips: Array = fit[randi()%fit.size()]
	var at := 0.0
	var quiet := Sound.silent()
	if not quiet: Sound.buses()
	for clip in clips:
		if not quiet:
			var player := AudioStreamPlayer.new()
			player.name = "Reporter"
			player.bus = &"Voice"
			player.stream = _group(clip[0])
			host.add_child(player)
			var from: float = clip[1]*.001
			var long: float = clip[2]*.001
			host.get_tree().create_timer(at).timeout.connect(func(): if is_instance_valid(player): player.play(from))
			host.get_tree().create_timer(at+long+.03).timeout.connect(func(): if is_instance_valid(player): player.queue_free())
		at += clip[2]*.001+.10
	return at

static func hush(host: Node) -> void:
	for node in host.get_children():
		if node is AudioStreamPlayer and str(node.name).begins_with("Reporter"): node.queue_free()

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
	# A name picked in an older version may no longer be recorded.
	return own if own != "" and index.names.has(own) else key(str(game.lineup[i].get("name","")))

func _slot(slot: String, data: Dictionary) -> Array:
	var side: int = data.get("side",0)
	match slot:
		"ha":
			# The words begin while the laugh is still fading.
			var rows: Array = index.lines.get("laugh.r" if data.get("who","R") == "R" else "laugh.co",[])
			if rows.is_empty(): return []
			var at: Array = rows[rng.randi()%rows.size()].parts[0]
			return [at,1.0,"",maxf(0.0,minf(at[2]*.001-1.0,.9))]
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
	var line := _pick(event,index.lines.get(event,[]),data)
	if not line.is_empty(): line.who = "C" if event.ends_with(".co") or event.begins_with("yell") else "R"
	return line

func _pick(event: String, rows: Array, data: Dictionary) -> Dictionary:
	var fit := []
	for row in rows:
		var parts := []
		var text: String = row.text
		for part in row.parts:
			if part is String:
				var found := _slot(part,data)
				if found.is_empty():
					parts.clear()
					break
				parts.append([found[0],found[1],found[3] if found.size() > 3 else 0.0])
				text = text.replace("{%s}"%part.trim_suffix("!") if text.contains("{%s}"%part.trim_suffix("!")) else "{%s}"%part,found[2])
			else: parts.append([part,1.0,0.0])
		if not parts.is_empty(): fit.append({"parts":parts,"text":text.replace("!!","!").replace("!.","!"),"row":row.text})
	# Better nothing than a sentence everybody still has in their ear. A goal is different.
	var said := log.slice(-8)
	var other := fit.filter(func(f): return f.text not in said or f.text.split(" ").size() <= 4)
	if not other.is_empty() or not event.begins_with("goal"): fit = other
	if fit.is_empty(): return {}
	# Something not said lately, or else whatever was said longest ago.
	var fresh := fit.filter(func(f): return not recent.has(event+f.row))
	if fresh.is_empty():
		fit.sort_custom(func(x,y): return recent.rfind(event+x.row) < recent.rfind(event+y.row))
		fresh = fit.slice(0,maxi(1,fit.size()/3))
	var pick: Dictionary = fresh[rng.randi()%fresh.size()]
	if event != "":
		recent.append(event+pick.row)
		if recent.size() > 140: recent.pop_front()
	return pick

## Asks for a line. weight: 0 small talk, 5 a goal. It waits for its turn and is
## dropped when it comes more than `keep` seconds late.
func speak(event: String, data := {}, weight := 1, wait := 0.0, keep := 1.2) -> void:
	if event.begins_with("chat:"):
		if chattiness <= 0: return
	elif not index.lines.has(event): return
	waiting.append({"event":event,"data":data,"rank":weight,"wait":wait,"keep":keep})

func flush(below := 9) -> void:
	waiting = waiting.filter(func(w): return w.rank >= below)

func busy() -> bool:
	return left > 0 or not pieces.is_empty()

## A conversation about a topic that the two have not had lately. Every turn has to
## be recorded in full, names included. False when there is nothing to say.
func talk(topic: String, data := {}, weight := 1, wait := 0.0) -> bool:
	if chattiness <= 0 or not chat.is_empty(): return false
	var rows: Array = index.chat.get(topic,[])
	var best := []
	var age := -1
	var order := range(rows.size())
	for k in order.size():
		var other := rng.randi_range(k,order.size()-1)
		var swap = order[k]
		order[k] = order[other]
		order[other] = swap
	for k in order:
		var turns := []
		for row in rows[k]:
			var turn := _pick("",[row],data.merged({"who":row.who}))
			if turn.is_empty(): break
			turn.who = row.who
			turn.tone = int(row.tone)
			turn.funny = row.get("funny",false)
			turns.append(turn)
		if turns.size() < rows[k].size(): continue
		# Never told first, then the one that was told longest ago.
		var at := heard_before.rfind("%s %d"%[topic,k])
		var since := 9999 if at < 0 else heard_before.size()-at
		if since > age:
			age = since
			best = [turns,"%s %d"%[topic,k]]
	if best.is_empty(): return false
	heard_before.append(best[1])
	if heard_before.size() > 160: heard_before.pop_front()
	chat = best[0]
	spoken_turns = 0
	chat_rank = weight
	gap = wait
	since_chat = 0.0
	rest = rng.randf_range(13,25)/clampf(chattiness,.4,1.0)
	return true

var chat_rank := 1
var rest := 9.0	# seconds of play before the next story

## The match goes first. Whoever was telling a story has to stop.
func break_off() -> void:
	if chat.is_empty(): return
	if spoken_turns > 0 and chat_rank <= 1: lost_thread = 16.0
	chat = []

## A shout from the second seat, over whatever is being said.
func chip_in(event: String, wait: float) -> void:
	shouts.append([wait,event])
var shouts := []

func _begin(line: Dictionary, weight: int) -> void:
	var cut := busy()
	# Nobody laughs at a joke that was never finished.
	if cut: shouts = shouts.filter(func(s): return not s[1].begins_with("laugh"))
	if line.get("funny",false) and rng.randf() < .8:
		var span := 0.0
		for piece in line.parts: span += piece[0][2]*.001/piece[1]-piece[2]
		chip_in("laugh.co" if line.who == "R" else "laugh.r",span-rng.randf_range(.15,.45))
	rank = weight
	quiet = 0.0
	pieces = line.parts.duplicate()
	caption = line.text
	speaker = PEOPLE[line.who]
	log.append(line.text)
	if log.size() > 200: log.pop_front()
	spoken.emit(caption)
	_next(cut)

func _next(cut := false) -> void:
	var piece: Array = pieces.pop_front()
	var at: Array = piece[0]
	left = at[2]*.001/piece[1]-piece[2]+(rng.randf_range(.0,.09) if pieces.size() else 0.0)
	if Sound.silent() or hushed: return
	# The other mouth speaks, so the last word before it can ring out.
	var old := voice
	voice = spare
	spare = old
	if cut and old.playing:
		# Whoever was talking trails off instead of stopping dead.
		var fade := create_tween()
		fade.tween_property(old,"volume_db",-45.0,.09)
		fade.tween_callback(old.stop)
	_utter(voice,at,piece[1],0.0)

func _utter(mouth: Mouth, at: Array, pitch: float, volume: float) -> void:
	mouth.volume_db = volume
	mouth.stream = _group(at[0])
	mouth.pitch_scale = pitch
	mouth.play(at[1]*.001)
	mouth.left = at[2]*.001/pitch

func _process(dt: float) -> void:
	if hushed or index.lines.is_empty(): return
	clock += dt
	since_chat += dt
	lost_thread -= dt
	for mouth in [voice,spare,aside]: mouth.run(dt)
	for k in range(shouts.size()-1,-1,-1):
		shouts[k][0] -= dt
		if shouts[k][0] > 0: continue
		var shout := compose(shouts[k][1])
		if not shout.is_empty():
			log.append("("+shout.text+")")
			if not Sound.silent(): _utter(aside,shout.parts[0][0],1.0,-5.0 if shouts[k][1].begins_with("laugh") else -3.0)
		shouts.remove_at(k)
	if left > 0:
		left -= dt
		# Quick answers overlap the last syllable.
		var early := .10 if chat.size() and gap < .06 else 0.0
		if left <= early:
			left = 0.0
			if pieces.size(): _next()
			else:
				rank = -1
				caption = ""
				pause = rng.randf_range(.05,.32)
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
		if not busy() and (pause <= 0 or next.rank >= 3) and (chat.is_empty() or next.rank >= 3) or busy() and urgent and not str(next.event).begins_with("chat:"):
			waiting.remove_at(best)
			var line := {}
			if str(next.event).begins_with("chat:"): talk(str(next.event).trim_prefix("chat:"),next.data,next.rank)
			else: line = compose(next.event,next.data)
			if not line.is_empty():
				break_off()
				_begin(line,next.rank)
	waiting = waiting.filter(func(w): return w.wait > -w.keep)
	if chat.size() and not busy():
		gap -= dt
		if gap <= 0:
			var turn: Dictionary = chat.pop_front()
			_begin(turn,chat_rank)
			spoken_turns += 1
			# People do not wait for each other. A shocked answer comes at once, a dry one a beat later.
			gap = rng.randf_range(0.0,.05) if rng.randf() < .4 else rng.randf_range(.10,.38)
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
	speak("chat:intro",{},2,1.0,14)
	speak("teams",{"side":host},2,1.2,24)
	var stakes := str(story.get("stakes",""))
	if story.get("derby","") != "":
		speak("derby."+story.derby if index.lines.has("derby."+story.derby) else "derby",{},2,1.4,30)
		speak("chat:derby",{},1,1.5,40)
	elif stakes == "final" or story.get("night","") == "" and stakes != "":
		speak(stakes,{},2,1.4,30)
		if stakes == "final": speak("chat:final",{},1,1.5,40)
	elif story.get("night","") != "":
		speak("night."+story.night,{},2,1.4,30)
		if story.get("leg",0) == 1: speak("leg.first",{},2,1.5,34)
		elif story.get("leg",0) == 2:
			var ahead: int = story.carry[0]-story.carry[1]
			speak("leg.level" if ahead == 0 else "leg.lead" if ahead > 0 else "leg.behind",{"side":0},2,1.5,34)
		speak("night."+story.night+".co" if _chance(.5) else "chat:legs" if story.get("leg",0) == 1 and _chance(.6) else "chat:"+story.night,{},1,1.5,40)
	var star := _star()
	if star >= 0 and story.get("fame","") != "" and story.get("star","") in ["","form"]:
		speak("star."+story.fame,{"i":star},1,1.6,44)
		speak("chat:"+{"captain":"captain","loved":"banner","doubted":"doubted"}[story.fame],{"i":star},1,1.7,48)
	elif star >= 0:
		speak("star."+story.star if story.get("star","") != "" else "star",{"i":star},1,1.6,44)
		speak("debut.co" if story.get("star","") == "debut" else "star.co",{},1,1.7,48)
	# Cormac sticks his neck out, and hears about it afterwards.
	guess = ["home","away","draw","goals","tight"][rng.randi()%5]
	speak("chat:predict."+guess,{},1,1.8,60)

## Whether the prediction came true: 1 yes, -1 no, 0 when nobody will bring it up.
func verdict() -> int:
	var lead: int = (game.home-game.away)*(1 if story.get("host",0) == 0 else -1)
	var total: int = game.home+game.away
	match guess:
		"home": return 1 if lead > 0 else -1
		"away": return 1 if lead < 0 else -1
		"draw": return 1 if lead == 0 else -1
		"goals": return 1 if total >= 4 else -1 if total <= 1 else 0
		"tight": return 1 if total <= 1 else -1 if total >= 3 else 0
	return 0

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

## A header from the corner that has just been taken.
func _cornered() -> bool:
	return game.shot_kind == "header" and game.sets.origin == "corner" and game.sets.since < 4.0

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
	elif game.shot_kind == "free kick": kind = "goal.freekick"
	elif _cornered() and _chance(.75): kind = "goal.corner"
	elif tally == 2 and _chance(.6): kind = "goal.brace"
	elif game.shot_kind in ["header","volley","rebound","chip"]: kind = "goal."+game.shot_kind
	elif game.shot_from > 23: kind = "goal.long"
	elif story.get("derby","") != "" and _chance(.35): kind = "goal.derby"
	elif game.solo > 24: kind = "goal.solo"
	elif game.shot_kind == "finesse" and _chance(.6): kind = "goal.finesse"
	elif game.shot_from < 7.5 and _chance(.6): kind = "goal.tap"
	elif side != story.get("host",0) and not star and _chance(.3): kind = "goal.away"
	speak(kind,{"i":i,"side":side},5,.12,2)
	if side == story.get("host",0) or star or _chance(.4): chip_in("yell.goal",rng.randf_range(.5,1.3))
	var next := _state(side)
	if next != "": speak(next,{"side":side},4,.8,5)
	behind[1-side] = behind[1-side] or [game.home,game.away][1-side] < [game.home,game.away][side]
	var view := "goal.co"
	if tally == 3: view = "goal.hattrick.co"
	elif game.shot_kind == "free kick": view = "goal.freekick.co"
	elif _cornered() and _chance(.6): view = "goal.corner.co"
	elif game.shot_kind == "header" and _chance(.6): view = "goal.header.co"
	elif game.shot_from > 23 and _chance(.7): view = "goal.long.co"
	elif star and _chance(.4): view = "goal.star.co"
	elif game.previous >= 0 and _chance(.4): view = "goal.pass.co"
	if star and story.get("milestone",-1) == tally: speak("milestone",{},4,1.0,8)
	if guess == "tight" and game.home+game.away == 2 and once("broken"): speak("chat:predict.broken",{},3,1.4,8)
	else: speak(view,{},3,1.4,8)
	if story.get("leg",0) == 2:
		# What it means over both legs.
		var gap: int = (game.home+story.carry[0]-game.away-story.carry[1])*(1 if side == 0 else -1)
		if gap in [0,1]: speak("agg.level" if gap == 0 else "agg.ahead",{},4,2.0,6)
	speak("score",{"side":story.get("host",0)},2,4.6,12)
	if game.home+game.away >= 5 and once("thriller"): speak("chat:thriller",{},1,6.0,10)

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
			chip_in("yell.close",.5)
			speak("chat:own" if _chance(.5) else "goal.own.co",{},3,1.4,8)
			speak("score",{"side":story.get("host",0)},2,4.6,9)
			behind[side] = behind[side] or [game.home,game.away][side] < [game.home,game.away][1-side]
		"shot":
			flush(3)
			if game.shot_kind in ["penalty","free kick"]: return
			if game.shot_from < 20 and _chance(.35): chip_in("yell.shot",0.0)
			if game.shot_kind == "header": speak("header",who,3,0.0,.25)
			elif _chance(.8): speak("shot.long" if game.shot_from > 23 else "shot.close" if game.shot_from < 13 and _chance(.6) else "shot",who,3,0.0,.25)
		"save":
			flush(4)
			if game.shot_kind == "penalty": speak("penalty.saved",who,5,.1,1)
			else:
				speak("save.big" if game.shot_from < 17 and game.flight.length() > 15 or _chance(.3) else "save",who,4,.1,.9)
				if _chance(.4): chip_in("yell.close",.25)
				if _chance(.3): speak("chat:save",{},2,.7,2.5)
				elif _chance(.5): speak("save.co",{},2,1.0,2.5)
		"gather": speak("save.easy",who,3,.15,1.0)
		"miss":
			flush(4)
			if game.shot_kind == "penalty": speak("penalty.missed",who,5,.05,1)
			else:
				speak("miss.close" if game.shot_from < 11 else "miss.over" if game.ball.position.y > 2.3 else "miss.wide",who,4,.1,1)
				if game.shot_from < 16 and _chance(.5): chip_in("yell.close",.2)
				if _chance(.38 if game.shot_from < 18 else .15): speak("chat:miss",{},2,.8,2.5)
				elif _chance(.45): speak("miss.co",{},2,1.1,2.5)
		"post":
			flush(4)
			speak("post",who,5,.05,1)
			chip_in("yell.close",.35)
			speak("chat:post" if _chance(.5) else "post.co",{},2,1.2,3)
		"tackle":
			carrier = -1
			if game.slide_player == i and game.sliding > 0:
				if _chance(.4): chip_in("yell.tackle",.1)
				speak("tackle.slide",who,2,.1,.8)
				if _chance(.3): speak("chat:tackle",{},1,1.0,2)
			elif _chance(.32): speak("tackle",who,1,.2,.8)
			if _chance(.10): speak("tackle.co",{},1,1.4,1.5)
		"intercept": if _chance(.22): speak("intercept",who,1,.15,.7)
		"skill":
			speak("skill",who,2,.25,.8)
			if _chance(.3): speak("chat:skill",{},1,1.0,1.6)
		"through": if _chance(.55): speak("through",who,2,.2,.6)
		"cross": if _chance(.7): speak("cross",who,2,.05,.5)
		"foul","yellow","red":
			flush(4)
			speak(kind,who,{"foul":2,"yellow":3,"red":5}[kind],.35,2)
			if kind == "yellow" and _chance(.5): speak("chat:yellow",{},2,1.0,3)
			elif kind != "foul" or _chance(.35): speak(kind+".co",{},2,1.2,3)
		"penalty":
			speak("penalty",who,5,.3,2)
			speak("chat:penalty" if _chance(.4) else "penalty.co",{},3,.8,4)
			speak("penalty.wait",who,3,1.6,5)
		"offside":
			speak("offside",who,3,.3,1.5)
			if _chance(.35): speak("chat:offside",{},1,1.0,2.5)
		"corner":
			if _chance(.8): speak("corner",who,2,.3,1.2)
			if _chance(.35): speak("chat:corner",{},1,.9,2.5)
		"freekick":
			speak("freekick",who,2,.5,2)
			speak("chat:freekick" if _chance(.4) else "freekick.co",{},1,1.0,2.5)
		"freekick.wide": if _chance(.8): speak("freekick.wide",who,2,.5,2)
		"delivery":
			flush(3)
			if _chance(.5): speak("delivery",who,2,.1,.6)
		"wall":
			flush(4)
			speak("wall",who,3,.1,1)
			if _chance(.6): speak("wall.co",{},2,.9,2.5)
		"claim": speak("claim",who,2,.2,1)
		"punch": speak("punch",who,3,.05,.8)
		"clear": if _chance(.6): speak("clear",who,2,.1,.8)
		"injury":
			speak("injury",who,3,.9,3)
			speak("chat:injury" if _chance(.5) else "injury.co",{},2,1.4,4)
		"sub":
			speak("sub",who,2,.2,3)
			speak("sub.on",who,2,.5,5)
			if _chance(.6): speak("chat:sub" if _chance(.3) else "sub.co",{},1,.9,6)
		"added":
			speak("added.close" if game.second_half and absi(game.home-game.away) <= 1 else "added",{},2,.4,3)
		"half":
			flush(5)
			speak("halftime",{},4,.5,3)
			speak("score",{"side":story.get("host",0)},3,1.0,6)
			speak("chat:halftime",{},2,1.4,14)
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
	speak("chat:motm" if _chance(.35) else "chat:fulltime.draw" if lead == 0 else "chat:fulltime.win" if _chance(.6) else "fulltime.co",{},2,1.6,26)
	var truth := verdict()
	if truth: speak("chat:predict.right" if truth > 0 else "chat:predict.wrong",{},2,1.8,40)
	speak("chat:fulltime",{},1,2.0,60)
	var memory := ConfigFile.new()
	memory.set_value("chat","told",heard_before.slice(-160))
	memory.save(MEMORY)

# Names as the ball moves, and small talk when little happens.
func _watch(dt: float) -> void:
	var i: int = game.possession
	if game.delay > 0: return
	var minute: float = game.minute
	if game.second_half:
		for row in [["quarter",75.0],["ten",80.0],["five",85.0]]:
			if minute >= row[1] and minute < row[1]+3 and once(row[0]): speak(row[0],{},2,.2,4)
		if minute > 77 and minute < 79 and story.get("leg",0) == 2 and not game.level() and once("through"): speak("agg.through",{},2,.2,4)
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
	if waiting.is_empty() and not busy() and chat.is_empty() and quiet > (1.3 if since_chat > rest else 3.4): _chatter(i)

## Nothing much is happening. A story, a remark, or just the name of whoever has the ball.
func _chatter(i: int) -> void:
	var minute: float = game.minute
	var star := _star()
	# Stories belong to midfield, not to the edge of the box.
	var calm: bool = i >= 0 and absf(game.ground().x) < 27
	if calm and since_chat > rest and _chance(.7):
		if lost_thread > 0 and _chance(.6):
			lost_thread = 0.0
			if talk("interrupted"): return
		var topics := ["quiet","quiet","quiet"]
		if star >= 0 and minute > 12: topics.append("star")
		if star >= 0 and minute > 35 and game.stats[star].minutes >= 40:
			if game.stats[star].rating >= 8.0: topics += ["star.good","star.good"]
			elif game.stats[star].rating < 5.8: topics.append("star.bad")
		if story.has("sky") and story.sky != "": topics.append(story.sky)
		if story.get("derby","") != "": topics.append("derby")
		if story.get("night","") != "": topics.append(story.night)
		if minute > 25 and game.home+game.away == 0: topics += ["goalless","goalless"]
		if game.home+game.away >= 5: topics.append("thriller")
		if minute > 74: topics += ["late","late"]
		if game.saves[0]+game.saves[1] >= 4: topics.append("keeper")
		if game.audio.energy > .5: topics.append("crowd")
		var topic: String = topics[rng.randi()%topics.size()]
		if (topic == "quiet" or once("topic "+topic)) and talk(topic,{"i":star if star >= 0 else i}): return
	quiet = 1.2
	if not _chance(.5): return
	var options := []
	if spell > 9 and i >= 0: options += [["spell",{"side":spell_side}],["spell.co",{}]]
	if i >= 0 and game.plan_keys[1-i/11] == "gegenpress" and once("press"): options.append(["press.co",{}])
	if i >= 0 and game.plan_keys[1-i/11] == "bus" and minute > 15 and once("parked"): options.append(["parked.co",{}])
	if minute > 28 and game.home+game.away == 0 and once("goalless%d"%int(minute/30)): options.append(["goalless",{}])
	if minute > 55 and game.home == game.away and once("close"): options.append(["close.co",{}])
	if minute > 78 and once("late"): options.append(["late.co",{}])
	if minute > 62 and star >= 0 and game.energy[star] < .45 and once("tired"): options += [["tired",{"i":star}],["tired.co",{}]]
	if minute > 8 and story.get("sky","") != "" and once("sky"): options.append([story.sky+".co",{}])
	if options.is_empty():
		if i >= 0 and i != last_named:
			last_named = i
			speak("touch",{"i":i,"side":i/11},0,0.0,.3)
		return
	var row: Array = options[rng.randi()%options.size()]
	speak(row[0],row[1],0,0.0,.5)

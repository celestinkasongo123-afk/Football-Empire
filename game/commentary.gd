extends Node
## The commentary box: Rupert, who calls the match, and Cormac, who played it. It strings
## recorded pieces together, so names and clubs fit into the lines, and makes sure that one
## speaks at a time and nobody is cut off in the middle of a word. What is said and when is
## decided in desk.gd. The scripts are tools/voice/lines.txt and chat.txt. Nothing here
## changes the match.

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
var desk
var hushed := false:
	set(value):
		if value == hushed: return
		# After a longer break nobody finishes a sentence from before.
		if not value and hush_age > 1.0: forget()
		hush_age = 0.0
		hushed = value
		for mouth in [voice,spare,aside]:
			if is_instance_valid(mouth): mouth.stream_paused = value
## One of three mouths: two for the conversation, so that an answer can come in a
## little early, and one for shouts from the second seat while the first talks.
class Mouth extends AudioStreamPlayer:
	const TAIL := .07	# the bank is silent after every clip, so the last sound may ring out
	var left := 0.0
	var tail := TAIL
	var fresh := false
	func _init() -> void: bus = &"Voice"
	func run(dt: float) -> void:
		if left <= -tail: return
		# The step in which it starts can be a long one, the sound has not been on for all of it.
		left -= minf(dt,.034) if fresh else dt
		fresh = false
		if left <= -tail: stop()

var voice := Mouth.new()
var spare := Mouth.new()
var aside := Mouth.new()
var rng := RandomNumberGenerator.new()
var pieces: Array = []
var left := 0.0
var rank := -1
var quiet := 0.0
var waiting: Array[Dictionary] = []
var clock := 0.0
var heard := {}	# when each kind of event was last heard
var told := {}	# remarks made once per match
## How often the two of them chat: 1 as written, below for less, 0 for never.
static var chattiness := 1.0
var chat: Array = []	# turns of the conversation that are still to come
var spoken_turns := 0
var gap := 0.0
var since_chat := 0.0
var guess := ""	# what Cormac predicted before kick-off
var behind := [false,false]
var hush_age := 0.0
var closing := false	# somebody is coming to an end because something else has to be said
var leaving := false	# the same, but there is time for the next good place
var named := false	# whether the last call had the name of the player in it
var fresh := false

func _ready() -> void:
	rng.randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	Sound.buses()
	for mouth in [voice,spare,aside]: add_child(mouth)
	_load()
	game = get_parent()
	if game.has_signal("session_complete"): set_process(false)	# nobody comments on training
	elif game.has_signal("moment"):
		desk = preload("res://game/desk.gd").new(self,game)
		game.moment.connect(desk.moment)

static var tales := {}	# where the lines of the storylines are
static var tale: AudioStream	# the recordings of the scene that is playing
static var tale_id := -1
static func _load() -> void:
	if not index.is_empty(): return
	var data = JSON.parse_string(FileAccess.get_file_as_string(INDEX)) if FileAccess.file_exists(INDEX) else null
	index = data if data is Dictionary else {"lines":{},"names":{},"loud":{},"clubs":{},"nations":{},"grounds":{},"fixtures":{},"numbers":[[],[]],"groups":[],"chat":{}}
	var memory := ConfigFile.new()
	if memory.load(MEMORY) == OK:
		for id in memory.get_value("chat","told",[]):
			if id is String: heard_before.append(id)
		for id in memory.get_value("chat","said",[]):
			if id is String: recent.append(id)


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
static func recite(host: Node, event: String, who := "", told := []) -> float:
	_load()
	var word := key(who)
	var fit := []
	var words := []
	for row in index.get("lines",{}).get(event,[]):
		var clips := []
		for part in row.parts:
			if not part is String: clips.append(part)
			elif part == "p!" and index.loud.has(word): clips.append(index.loud[word])
			elif part in ["p","p!"] and index.names.has(word): clips.append(index.names[word])
			else:
				clips.clear()
				break
		if clips.is_empty(): continue
		fit.append(clips)
		words.append(row.text)
	if fit.is_empty(): return 0.0
	var pick := randi()%fit.size()
	var clips: Array = fit[pick]
	told.append(words[pick].replace("{p!}",who).replace("{p}",who))	# for subtitles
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

## A line of the storylines, spoken by one of the invented people. clip comes from
## world/cast.gd, height is how high the voice is played. Returns how long it takes, 0 without a recording.
static func say(host: Node, clip_id: String, height := 1.0) -> float:
	if tales.is_empty():
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/story_voice.json")) if FileAccess.file_exists("res://data/story_voice.json") else null
		tales = data if data is Dictionary else {"clips":{},"groups":[]}
	var clip: Array = tales.clips.get(clip_id,[])
	if clip.is_empty(): return 0.0
	var long: float = clip[2]*.001/height
	if not Sound.silent():
		if tale == null or tale_id != int(clip[0]):
			var file := FileAccess.open("res://art/voice/story.bank",FileAccess.READ)
			if file == null: return 0.0
			file.seek(tales.groups[clip[0]][0])
			tale = AudioStreamOggVorbis.load_from_buffer(file.get_buffer(tales.groups[clip[0]][1]))
			tale_id = int(clip[0])
		Sound.buses()
		var player := AudioStreamPlayer.new()
		player.name = "Reporter"
		player.bus = &"Voice"
		player.pitch_scale = height
		player.stream = tale
		host.add_child(player)
		player.play(clip[1]*.001)
		host.get_tree().create_timer(long+.03).timeout.connect(func(): if is_instance_valid(player): player.queue_free())
	return long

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
			var lift: float = data.get("energy",0.0)
			if index.names.has(word): return [index.names[word],1.07 if slot == "p!" else 1.0+.055*lift,shown+("!" if slot == "p!" else ""),0.0,2.0*lift]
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
	var full := str(game.lineup[i].get("name",""))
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
				parts.append([found[0],found[1],found[3] if found.size() > 3 else 0.0,found[4] if found.size() > 4 else 0.0])
				text = text.replace("{%s}"%part.trim_suffix("!") if text.contains("{%s}"%part.trim_suffix("!")) else "{%s}"%part,found[2])
			else: parts.append([part,1.0,0.0,0.0])
		if parts.is_empty() or data.has("limit") and _span(parts) > data.limit: continue
		fit.append({"parts":parts,"text":text.replace("!!","!").replace("!.","!"),"row":row.text})
	# Better nothing than a sentence everybody has heard in this match. A goal is different.
	var other := fit.filter(func(f): return f.text not in (log if f.text.split(" ").size() > 4 else log.slice(-5)) or f.row.begins_with("{p}") and f.row.length() < 9)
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
		if recent.size() > 260: recent.pop_front()
	return pick

static func _span(parts: Array) -> float:
	var out := 0.0
	for piece in parts: out += piece[0][2]*.001/piece[1]-piece[2]
	return out

## Asks for a line. weight: 0 small talk, 1 names and remarks, 2 calls, 3 a chance, 4 what
## came of it, 5 a goal. It waits for its turn and is dropped when it comes more than `keep`
## seconds late, or when `when` is no longer true, see desk.gd::fits().
func speak(event: String, data := {}, weight := 1, wait := 0.0, keep := 1.2, when := "") -> void:
	if event.begins_with("chat:"):
		if chattiness <= 0: return
	elif not index.lines.has(event): return
	waiting.append({"event":event,"data":data,"rank":weight,"wait":wait,"keep":keep,"when":when})

func flush(below := 9) -> void:
	waiting = waiting.filter(func(w): return w.rank >= below)

func busy() -> bool:
	return left > 0 or not pieces.is_empty()

## Nobody speaks and nobody is about to.
func idle() -> bool:
	return not busy() and waiting.is_empty() and chat.is_empty()

func star() -> int:
	return game.STAR if game.mode == "player" and not game.stats[game.STAR].reds else -1

func once(id: String) -> bool:
	if told.has(id): return false
	told[id] = true
	return true

## True at most every so many seconds.
func seldom(id: String, seconds: float) -> bool:
	if heard.get(id,-999.0) > clock-seconds: return false
	heard[id] = clock
	return true

func _chance(p: float) -> bool:
	return rng.randf() < p

## Everything that was going to be said is off.
func forget() -> void:
	for mouth in [voice,spare,aside]:
		mouth.stop()
		mouth.left = -1.0
	pieces = []
	chat = []
	shouts = []
	flush(4)
	left = 0.0
	rank = -1
	closing = false
	caption = ""
	spoken.emit("")

func remember() -> void:
	var memory := ConfigFile.new()
	memory.set_value("chat","told",heard_before.slice(-160))
	memory.set_value("chat","said",recent.slice(-200))
	memory.save(MEMORY)

## A conversation about a topic that the two have not had lately. Every turn has to
## be recorded in full, names included. False when there is nothing to say.
func talk(topic: String, data := {}, weight := 1, wait := 0.0, limit := 30.0) -> bool:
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
		if told.has("talk %s %d"%[topic,k]): continue	# never twice in one match
		var turns := []
		for row in rows[k]:
			var turn := _pick("",[row],data.merged({"who":row.who}))
			if turn.is_empty(): break
			turn.who = row.who
			turn.tone = int(row.tone)
			turn.funny = row.get("funny",false)
			turns.append(turn)
		if turns.size() < rows[k].size(): continue
		var span := 0.0
		for turn in turns: span += _span(turn.parts)+.2
		if span > limit: continue
		# Never told first, then the one that was told longest ago.
		var at := heard_before.rfind("%s %d"%[topic,k])
		var since := 9999 if at < 0 else heard_before.size()-at
		if since > age:
			age = since
			best = [turns,"%s %d"%[topic,k]]
	if best.is_empty(): return false
	told["talk "+best[1]] = true
	heard_before.append(best[1])
	if heard_before.size() > 160: heard_before.pop_front()
	chat = best[0]
	held_for = 0.0
	spoken_turns = 0
	chat_rank = weight
	gap = wait
	since_chat = 0.0
	rest = rng.randf_range(34,52)/clampf(chattiness,.4,1.0)
	return true

var chat_rank := 1
var rest := 26.0	# seconds before the next story

## The match goes first, called while an attack is on. A conversation waits with the answer
## until the ball is away, but not for long. A remark comes to an end.
func settle(dt := 0.0) -> void:
	holding = .4
	if chat.size() or telling:
		held_for += dt
		if held_for > 7.0: chat = []
		if busy() and telling and left > 2.6 and not closing: _wind_up(1.4)
	elif busy() and rank <= 1 and speaker == PEOPLE.C and not closing: _wind_up(1.4)

var holding := 0.0
var held_for := 0.0
var telling := false	# what is being said belongs to a conversation

## Brings the one who is speaking to an end: with the piece if it is over within `limit`
## seconds, or at the next pause for breath. Returns how long that takes, or 0 when there is
## no good place, and then it is a quick fade.
func _wind_up(limit: float) -> float:
	pieces = []
	chat = []
	if left <= limit:
		closing = true
		return left
	var at: Array = current[0] if current.size() else []
	if at.size() > 3:
		var done: float = at[2]*.001/current[1]-left
		for p in at[3]:
			var there: float = p*.001/current[1]-done
			if there < .05 or there > limit: continue
			left = there
			voice.left = there
			voice.tail = .03
			closing = true
			return there
	return 0.0
var current: Array = []

## A shout from the second seat, over whatever is being said.
func chip_in(event: String, wait: float) -> void:
	shouts.append([wait,event])
var shouts := []

func _begin(line: Dictionary, weight: int) -> void:
	var cut := busy()
	# Nobody laughs at a joke that was never finished.
	if cut or closing: shouts = shouts.filter(func(s): return not s[1].begins_with("laugh"))
	if line.get("funny",false) and rng.randf() < .65: chip_in("laugh.co" if line.who == "R" else "laugh.r",_span(line.parts)-rng.randf_range(.10,.30))
	rank = weight
	quiet = 0.0
	closing = false
	leaving = false
	telling = false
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
	current = piece
	left = at[2]*.001/piece[1]-piece[2]+(rng.randf_range(.02,.08) if pieces.size() else 0.0)
	fresh = true
	if Sound.silent() or hushed: return
	# The other mouth speaks, so the last word before it can ring out.
	var old := voice
	voice = spare
	spare = old
	if cut and old.playing:
		# Whoever was talking trails off instead of stopping dead.
		var fade := create_tween()
		fade.tween_property(old,"volume_db",-45.0,.16)
		fade.tween_callback(old.stop)
	_utter(voice,at,piece[1],piece[3] if piece.size() > 3 else 0.0)

func _utter(mouth: Mouth, at: Array, pitch: float, volume: float) -> void:
	mouth.volume_db = volume
	mouth.stream = _group(at[0])
	mouth.pitch_scale = pitch
	mouth.play(at[1]*.001)
	mouth.left = at[2]*.001/pitch
	mouth.tail = Mouth.TAIL
	mouth.fresh = true

# How much silence a line wants before it, by weight.
const ROOM := [.9,.35,.12,0.0,0.0,0.0]
# How long a line of this weight lets somebody finish.
const PATIENCE := [0.0,0.0,0.0,.75,.80,.22]

func _process(dt: float) -> void:
	if index.lines.is_empty(): return
	if hushed:
		hush_age += dt
		return
	clock += dt
	since_chat += dt
	for mouth in [voice,spare,aside]: mouth.run(dt)
	for k in range(shouts.size()-1,-1,-1):
		shouts[k][0] -= dt
		if shouts[k][0] > 0: continue
		var shout := compose(shouts[k][1])
		if not shout.is_empty():
			log.append("("+shout.text+")")
			if not Sound.silent(): _utter(aside,shout.parts[0][0],1.0,-6.0)
		shouts.remove_at(k)
	if left > 0:
		left -= minf(dt,.034) if fresh else dt
		fresh = false
		# Quick answers overlap the last syllable.
		var early := .10 if chat.size() and gap < .06 else 0.0
		if left <= early:
			left = 0.0
			if pieces.size(): _next()
			else:
				rank = -1
				closing = false
				caption = ""
				spoken.emit("")
	else: quiet += dt
	if leaving and not closing and busy(): _wind_up(1.2)
	_take_turn(dt)
	holding -= dt
	if chat.size() and not busy() and holding <= 0:
		gap -= dt
		if gap <= 0:
			var turn: Dictionary = chat.pop_front()
			_begin(turn,chat_rank)
			telling = true
			spoken_turns += 1
			# People do not wait for each other. A shocked answer comes at once, a dry one a beat later.
			gap = rng.randf_range(0.0,.05) if rng.randf() < .3 else rng.randf_range(.12,.40)
	if desk and game.has_method("ground") and game.ball and game.can_process() and not game.over: desk.tick(dt)

# Whose turn it is. The weightiest line that is due and still true speaks next.
func _take_turn(dt: float) -> void:
	for w in waiting: w.wait -= dt
	waiting = waiting.filter(func(w): return w.wait > -w.keep)
	var next := {}
	for w in waiting.duplicate():
		if w.wait > 0 or not next.is_empty() and w.rank <= next.rank: continue
		if w.when != "" and not _fits(w):
			# These will not become true again. The others wait for a better moment.
			if w.when in ["ball","side","air","unnamed"]: waiting.erase(w)
			continue
		next = w
	if next.is_empty(): return
	var story: bool = str(next.event).begins_with("chat:")
	if busy():
		if closing or story or not _goes_first(next.rank): return
		var rest_of_it := _wind_up(PATIENCE[mini(5,next.rank)])
		if rest_of_it > 0:
			next.keep = maxf(next.keep,rest_of_it-next.wait+.15)
			return
	elif chat.size() and next.rank <= 1 and holding <= 0: return
	elif quiet < next.data.get("room",ROOM[mini(5,next.rank)]) and log.size(): return
	waiting.erase(next)
	if story:
		talk(str(next.event).trim_prefix("chat:"),next.data,next.rank)
		return
	var line := compose(next.event,next.data)
	if line.is_empty(): return
	# Names and calls fit into the pause of a conversation, bigger things end it.
	if next.rank >= 3 or holding <= 0: chat = []
	if next.rank == 5:
		var i: int = next.data.get("i",-1)
		named = i < 0 or called(i) == "" or _surname(i).to_lower() in line.text.to_lower()
	_begin(line,next.rank)

# Only a chance and what follows from it may stop somebody. The call of an attack is not
# stopped by the shout for the shot, what comes of it is said next anyway.
func _goes_first(weight: int) -> bool:
	return weight == 3 and rank <= 1 or weight >= 4 and weight > rank

func _fits(next: Dictionary) -> bool:
	if next.when == "unnamed": return not named
	return desk == null or desk.fits(next.when,next.data)

## A chance is shown again. The two of them look at it, if the remark about it is not
## still to come, and stop when the picture is gone.
func replay(goal: bool) -> void:
	if waiting.any(func(w): return w.rank >= 4) or waiting.any(func(w): return w.rank == 1 and w.when in ["dead","rest"]):
		for w in waiting: if w.rank <= 1: w.keep = maxf(w.keep,6.0)
		return
	if busy() and rank <= 1: return
	if _chance(.55): speak("chat:replay" if goal else "chat:replay.chance",{},1,.3,2.5)
	else: speak("replay.goal" if goal else "replay",{},1,.2,2.0)

func replay_over() -> void:
	waiting = waiting.filter(func(w): return w.rank >= 2)
	leaving = busy() and rank <= 1

## Small talk comes to an end at the next good place. A score or a call is finished.
func hurry() -> void:
	chat = []
	leaving = busy() and (rank <= 1 or telling)

## The page between the halves is open, so there is time.
func interval() -> void:
	if once("interval"): speak("chat:halftime",{},1,.4,12)

## Before kick-off, while the titles are on screen.
func intro() -> void:
	if not once("intro"): return
	var host: int = story.get("host",0)
	var place := "welcome" if index.grounds.has(str(story.get("ground",""))) else "welcome.plain"
	if place == "welcome" and _chance(.6): place = {"night":"welcome.night","rain":"welcome.rain","snow":"welcome.snow","fog":"welcome.fog","storm":"welcome.storm"}.get(story.get("sky",""),"welcome")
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
	var ace := star()
	if ace >= 0 and story.get("fame","") != "" and story.get("star","") in ["","form"]:
		speak("star."+story.fame,{"i":ace},1,1.6,44)
		speak("chat:"+{"captain":"captain","loved":"banner","doubted":"doubted"}[story.fame],{"i":ace},1,1.7,48)
	elif ace >= 0:
		var hands: bool = ace == 0 and story.get("star","") not in ["debut","return"]
		speak("star.keeper" if hands else "star."+story.star if story.get("star","") != "" else "star",{"i":ace},1,1.6,44)
		speak("star.keeper.co" if hands else "debut.co" if story.get("star","") == "debut" else "star.co",{},1,1.7,48)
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

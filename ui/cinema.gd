extends RefCounted
## Plays the scenes of a storyline: shot after shot on the stage of world/stage.gd or in the
## special places of world/scenery.gd, with subtitles, voices, music and now and then a question.
## The picture goes through a lens with a shallow depth of field, like the photographs of the game.
##
## A moves on to the next shot, B leaves the scene. The last picture is always the
## chapter itself: its title, what it means and a way on.

const Style = preload("res://ui/style.gd")
const Saga = preload("res://career/saga.gd")
const Scenery = preload("res://world/scenery.gd")
const Stage = preload("res://world/stage.gd")
const Cast = preload("res://world/cast.gd")
const FilmSet = preload("res://world/film_set.gd")
const Album = preload("res://career/album.gd")
const Box = preload("res://game/commentary.gd")
const Sound = preload("res://game/audio.gd")
const Newsroom = preload("res://career/newsroom.gd")
const Pictures = preload("res://ui/pictures.gd")
const Feed = preload("res://career/feed.gd")
const WHITE = Style.WHITE
const SOFT = Style.SOFT
const NAVY = Style.NAVY
const GOLD = Style.GOLD
static var LIME: Color:
	get: return Style.LIME
const BAR := 118.0	# black above and below
const BEDS := {"square":["sing",-9.0],"parade":["chant",-9.0],"tunnel":["roar",-20.0],"press":["hum",-24.0],"arena":["hum",-30.0],"restaurant":["hum",-27.0],"airport":["hum",-25.0],"lounge":["hum",-31.0],"street":["hum",-34.0],"studio":["hum",-38.0]}
# What the shots of the first storylines are called now: place, cast, how the camera sees them.
const MODERN := {"studio":{"at":"studio","cast":"anchor@a pundit@b","who":"anchor","do":"wide","extras":false},"screen":{"at":"studio","cast":"anchor@a pundit@b","who":"anchor","do":"screen","extras":false},"expert":{"at":"studio","cast":"anchor@a pundit@b","who":"pundit","do":"close","extras":false},
	"press":{"at":"press","cast":"you media@a","on":"you","do":""},"home":{"at":"living","cast":"family@b gran@a milo@c","do":"wide"},"tunnel":{"at":"tunnel","cast":"you","walk":1.35},"dressing":{"at":"dressing","cast":"you","do":"","on":"you"},"kids":{"at":"pitch","kids":true,"extras":false},"dawn":{"at":"coast","cast":"you","walk":4.4,"extras":false}}
# What stands behind the windows of a set: panorama, where it begins, how bright.
const VIEWS := {"office":["pitch",.42,.44,1.1],"kitchen":["street",.20,.40,.55],"living":["street",.60,.38,.5],"flat":["night",.55,.42,1.0],"gym":["pitch",.55,.44,1.15],"physio":["pitch",.30,.44,1.1],"barber":["square",.45,.44,.9],"hotel":["night",.52,.42,.9],"board":["plaza",.48,.36,1.25],"hospital":["garden",.62,.44,1.15],"restaurant":["square",.50,.46,.7],"classroom":["garden",.40,.44,1.2],"lounge":["pitch",.48,.44,1.15],"airport":["plaza",.40,.38,1.3]}
const MUSIC := {"calm":-11.0,"hope":-11.5,"tension":-10.0,"triumph":-10.0}
# Invented papers of six countries. What stands on them depends on the kind of story.
const WORLD := [["El Domingo Deportivo","es","c8202c"],["Calcio Mattina","it","d9628a"],["Le Ballon du Matin","fr","1d4fa8"],["Der Anstoß","de","1b1c20"],["Gol da Manhã","pt","1f8a4c"],["De Middenstip","nl","e2701c"]]
const CRY := {"age":["¡{a} AÑOS!","{a} ANNI!","{a} ANS !","MIT {a}!","{a} ANOS!","{a} JAAR!"],"history":["¡HISTÓRICO!","STORICO!","HISTORIQUE !","HISTORISCH!","HISTÓRICO!","HISTORISCH!"],"champion":["¡CAMPEONES!","CAMPIONI!","CHAMPIONS !","MEISTER!","CAMPEÕES!","KAMPIOENEN!"]}
const TEXTS := ["{S}!!!","I knew it. I always knew it.","Call your mother.","Is it true?","We are all standing on the table here.","Do you remember me? Third row, maths.","Grandmother asks whether you have eaten.","You still owe me five euros.","Training is at ten tomorrow. Well done.","My daughter wants to have your hair.","The whole street is outside.","I was at your first match. There were eleven of us.","Can you sign my arm?","No words. {S}."]

var app
var scene := {}
var entry := {}
var way_on: Callable
var again := false	# from the book: nothing is decided any more
var shots := []
var shot := -1
var t := 0.0
var long := 4.0
var words := ""
var speaker := ""	# "presenter", "expert", "star" or "" for the story itself
var room: TextureRect		# the developed picture
var stage: SubViewport		# the film
var gauge: SubViewport		# how far away everything is
var probe: Camera3D
var ring: ShaderMaterial
var bath: ShaderMaterial
var place: Node3D
var standing := ""		# which place is up, to keep it for the next line
var music: AudioStreamPlayer
var score := ""
var opened := 0.0		# seconds since the scene began
var effect := {}		# of the last answer
var strip := {}			# the shirt of the match that this scene belongs to
var seen_place := ""	# where the last shot was
var fresh := true		# this shot begins somewhere else
var leaving := true		# the next one does
var pages := {}		# name to viewport
var refresh := 0.0
var overlay: Control
var bed: AudioStreamPlayer
var asked := false
var reply := {}
var item := {}
var art := {}

class Sheet extends Control:
	var job: Callable
	func _draw() -> void: job.call(self)

## Plays what waits, one after the other, and then goes on. True when there is something.
func due(a, then: Callable) -> bool:
	var c = a.career
	Saga.opening(c)
	Saga.trophies(c)
	Saga.prizes(c)
	var next: Dictionary = Saga.due(c)
	if next.is_empty(): return false
	run(a,next,func():
		Saga.seen(c,next.key)
		then.call())
	return true

## Scenes on the way to a match. `then` goes on to it. False when there is nothing to tell.
func before(a, then: Callable) -> bool:
	var more := _match(a)
	if more.is_empty(): return false
	var list := []
	for on in ["arrival","talk"]:
		var entry: Dictionary = Saga.Scenes.moment(a.career,on,more,more.big)
		if not entry.is_empty(): list.append(entry)
	if list.is_empty(): return false
	_during(a,list,then)
	return true

## At half-time, in front of the page with the figures.
func half(a, then: Callable) -> bool:
	var more := _match(a)
	if more.is_empty(): return false
	var g = a.game
	var row: Dictionary = g.stats[g.STAR]
	var gap: int = g.home-g.away
	more.merge({"leading":gap > 0,"trailing":gap < 0,"level_now":gap == 0,"big_lead":gap >= 3,"big_trail":gap <= -3,"goals_now":int(row.goals),"poor":float(row.rating) < 6.1 and row.goals == 0,"red_team":range(11).any(func(i): return g.stats[i].get("reds",0) > 0),"tired":g.energy[g.STAR] < .62},true)
	var entry: Dictionary = Saga.Scenes.moment(a.career,"half",more,more.big or absi(gap) >= 3 or row.goals >= 2)
	if entry.is_empty(): return false
	_during(a,[entry],then)
	return true

## What a match knows about itself, or {} for one without scenes.
func _match(a) -> Dictionary:
	var f: Dictionary = a.cup_fixture
	if OS.has_environment("FE_TEST") and not OS.has_environment("FE_SAGA") or a.game == null or a.game.mode != "player" or a.drill: return {}
	for word in ["trial","farewell","country","free"]: if f.has(word) and f[word]: return {}
	if not a.game.get("STAR") is int: return {}
	var away: bool = a.game.get_meta("host_side",0) == 1
	var last: bool = f.get("final",false)
	var far: bool = Saga.Tour.PLANS.has(f.get("tour",""))
	var now: Dictionary = Saga.signs(a.career)
	var derby: bool = a.story.get("heat",0) >= 2
	return {"opponent":a.rival,"home":not away,"away":away,"final_next":last,"derby_next":derby,"euro_next":far,"cup_next":not f.is_empty() and not far,"top_next":now.top_next and f.is_empty(),"weak_next":now.weak_next and f.is_empty(),"former_next":now.former_next and f.is_empty(),
		"bench_next":not a.game.second_half and a.career.match_plan().role == "Substitute","big":last or derby or now.former_next and f.is_empty() or far and f.get("decider",false) or now.career_apps == 0}

func _during(a, list: Array, then: Callable) -> void:
	strip = a.game.kits[0]
	var g = a.game
	g.process_mode = Node.PROCESS_MODE_DISABLED
	g.visible = false
	var next := func(again_: Callable) -> void:
		if list.is_empty():
			strip = {}
			if is_instance_valid(g):
				g.visible = true
				g.process_mode = Node.PROCESS_MODE_INHERIT
				_lift(g)
			a.career._save()
			then.call()
			return
		run(a,list.pop_front(),again_.bind(again_))
	next.call(next)

## What was said reaches the legs, a little.
func _lift(g) -> void:
	if effect.is_empty(): return
	g.energy[g.STAR] = clampf(g.energy[g.STAR]+float(effect.get("form",0.0))*.22+float(effect.get("fitness",0.0))*.01,.4,1.0)
	for i in range(1,11): if i != g.STAR: g.energy[i] = clampf(g.energy[i]+float(effect.get("mates",0.0))*.006,.4,1.0)
	effect = {}

func run(a, what: Dictionary, then: Callable, repeat := false) -> void:
	app = a
	entry = what
	way_on = then
	again = repeat
	scene = Saga.scene(a.career,what)
	shots = scene.shots+([] if scene.get("loose",false) else [{"at":"card"}])
	seen_place = ""
	item = {"text":scene.head+".","kind":"saga "+what.key if Newsroom.book.has("saga "+what.key) else "other","x":what.x,"season":what.get("season",a.career.season),"week":what.get("week",mini(a.career.week,a.career.rounds()))}
	a.clear("cinema")
	a.desk.hurry()
	Newsroom._load()
	if not Newsroom.book.has(item.kind): item.kind = "other"
	art = Newsroom.article(a.career,item)
	a.rect(0,0,1920,1080,Color("020308"))
	_lens(a)
	pages = {}
	_page("screen",Vector2i(1280,720),_screen)
	_page("front",Vector2i(900,1240),_front)
	_page("wall",Vector2i(1600,900),_wall)
	_page("shirt",Vector2i(430,490),_shirt)
	_page("board",Vector2i(960,168),_board)
	_page("tactics",Vector2i(1024,620),_tactics)
	_page("crest",Vector2i(512,512),_badge,true)
	_page("name",Vector2i(440,85),_name_plate)
	_page("sign",Vector2i(1024,200),_sign,true)
	_page("chalk",Vector2i(1400,468),_chalk,true)
	_page("drawing",Vector2i(400,520),_drawing)
	refresh = 0.0
	overlay = a.paint(0,0,1920,1080,_over)
	a.home.footer(a,"",false,[["A","Next"],["B","Skip"]],1022)
	bed = null
	if not Sound.silent():
		Sound.buses()
		bed = AudioStreamPlayer.new()
		bed.bus = &"Crowd"
		bed.volume_db = -60.0
		room.add_child(bed)
		music = AudioStreamPlayer.new()
		music.bus = &"Crowd"
		music.volume_db = -60.0
		room.add_child(music)
	score = ""
	shot = -1
	_cut()

## The lens: the film itself, a small picture of distances, and the bath in which both become one.
func _lens(a) -> void:
	var share: float = a.options.SCALES[a.options.render_scale]/100.0
	var size := Vector2i(Vector2(a.get_window().size).clamp(Vector2(960,540),Vector2(1920,1080))*share)
	var world := World3D.new()
	stage = SubViewport.new()
	gauge = SubViewport.new()
	for view in [stage,gauge]:
		view.world_3d = world
		view.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	stage.size = size
	stage.msaa_3d = [Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][a.options.level(a.options.aa)]
	gauge.size = size/2
	probe = Camera3D.new()
	var plain := Environment.new()
	plain.background_mode = Environment.BG_COLOR
	plain.background_color = Color.BLACK
	probe.environment = plain
	probe.near = .06
	probe.far = 240.0
	gauge.add_child(probe)
	probe.current = true
	var cover := MeshInstance3D.new()
	cover.mesh = QuadMesh.new()
	cover.extra_cull_margin = 16000
	cover.layers = 1 << 19
	cover.position.z = -1
	ring = ShaderMaterial.new()
	ring.shader = preload("res://world/shaders/focus.gdshader")
	ring.render_priority = 127
	cover.material_override = ring
	probe.add_child(cover)
	bath = ShaderMaterial.new()
	bath.shader = preload("res://world/shaders/develop.gdshader")
	var fine: int = a.options.level(a.options.detail)
	bath.set_shader_parameter("taps",[18,34,56][fine])
	bath.set_shader_parameter("reach",size.y*.013)
	bath.set_shader_parameter("grain",.022)
	bath.set_shader_parameter("edge",.30)
	bath.set_shader_parameter("contrast",1.03)
	bath.set_shader_parameter("colour",.88)
	room = TextureRect.new()
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	room.material = bath
	a.put(room,0,0,1920,1080)
	room.add_child(stage)
	room.add_child(gauge)
	room.texture = stage.get_texture()
	bath.set_shader_parameter("measure",gauge.get_texture())
	standing = ""
	opened = 0.0

func _page(name: String, size: Vector2i, job: Callable, clear := false) -> void:
	var view := SubViewport.new()
	view.transparent_bg = clear
	view.size = size
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	stage.add_child(view)
	var sheet := Sheet.new()
	sheet.job = job
	sheet.size = Vector2(size)
	view.add_child(sheet)
	pages[name] = view

func _who() -> Dictionary: return app.career.squad()[9]

func _name() -> String: return app.career.squad()[9].name if app.career.mode == "player" else str(app.career.manager_name)

func _kit() -> Dictionary:
	if not strip.is_empty(): return strip
	# A match for the country is told in the shirt of the country.
	if entry.key in ["feat world","feat world_teen","feat nations","feat cap_young"]: return app.Kits.national(_who().nation)
	# A scene from the book is told in the colours of that time.
	if entry.get("club",app.career.club) != app.career.club: return Pictures.colours(app,entry.club).kit
	return app.club_kit()

func _tones() -> Array:
	var kit := _kit()
	var two: Color = kit.trim if app.Kits.distance(kit.shirt,kit.trim) > .25 else Color.WHITE if kit.shirt.get_luminance() < .6 else Color("20242e")
	return [kit.shirt,two]

# ---- the course of a scene ----

func _cut() -> void:
	shot += 1
	if shot >= shots.size():
		finish(app)
		return
	t = 0.0
	asked = false
	reply = {}
	Box.hush(app)
	for node in app.canvas.get_children(): if node.has_meta("choice"): node.queue_free()
	var now: Dictionary = shots[shot]
	words = now.get("line","")
	speaker = ""
	var real: Dictionary = now
	if MODERN.has(now.at) and not now.has("cast"): real = now.merged(MODERN[now.at],true)
	var said := 0.0
	if now.has("tv"):
		var told := []
		said = Box.recite(app,now.tv,app.career.squad()[9].name,told)
		words = told[0] if told.size() else ""
		speaker = real.get("who","anchor")
	elif now.has("who") and words != "":
		speaker = now.who
		said = Box.say(app,Cast.clip_of(app.career,now.who,now.get("raw","")),Cast.height_of(app.career,now.who))
	# As long as the voice, or as long as it takes to read.
	long = maxf(2.6,said+.55) if said > 0 else maxf(3.4 if speaker != "" else 4.2,1.7+words.length()*.056)
	if now.get("long",0.0) > 0: long = now.long
	match now.at:
		"papers": long = 6.4
		"phone": long = maxf(long,6.0)
		"presses": long = maxf(long,6.6)
		"card": long = 0.0
	if now.has("ask"):
		words = now.ask
		long = 0.0 if not again else 5.0
	_put_up(now,real)
	fresh = standing == "" or standing != seen_place
	seen_place = standing
	leaving = shot+1 >= shots.size() or _plan(shots[shot+1]) != standing
	room.visible = place != null
	_bed(real.at)
	_score(now)
	if now.at in ["square","parade"] and not Sound.silent(): Sound._play(app,"goal",randf_range(.97,1.03),-11.0,&"Crowd")
	refresh = 0.0
	if now.at == "card": _end_card()
	elif now.has("ask") and not again: _choices(now)
	else: _plain_button()
	overlay.queue_redraw()
	tick(app,0.0)

## Puts up the place of this shot. Lines that are spoken in the same place keep it.
func _put_up(now: Dictionary, real: Dictionary) -> void:
	if now.at in ["papers","phone","card","photo"]:
		_strike()
		return
	var kit := _kit()
	var tones := _tones()
	# Places with a crowd are drawn by world/scenery.gd.
	if not real.has("cast") and now.at in ["square","mural","parade","presses"] or not FilmSet.exists(real.at.get_slice("/",0)):
		_strike()
		place = Scenery.new()
		stage.add_child(place)
		place.make(now.at,{"who":_who(),"kit":kit,"one":tones[0],"two":tones[1],"screen":pages.screen.get_texture(),"front":pages.front.get_texture(),"wall":pages.wall.get_texture(),"shirt":pages.shirt.get_texture(),"board":pages.board.get_texture(),
			"portrait":_portrait(),"prize":_prize(),"crew":app.career.squad().slice(1,9),"seed":hash([entry.key,shot]),"joy":now.get("joy",scene.feat or scene.last),"asking":now.has("ask")})
		return
	var plan := _plan(now)
	if plan != standing or not is_instance_valid(place):
		_strike()
		standing = plan
		place = Stage.new()
		stage.add_child(place)
		place.open(app.career,real,kit,tones)
		_hang(real)
		if real.get("kids",false): place.play_ball(kit,int(scene.x.get("shirt",10)),Feed.surname(scene.x.get("p","")))
	if real.has("walk"): place.go("you",real.walk)
	if now.at == "home" and now.get("joy",scene.feat or scene.last): place.joy_at = place.clock+long*.42
	var row: Dictionary = real.duplicate()
	if row.get("do","") == "screen":
		# Close to the large screen behind the desk.
		place.line(row.merged({"do":"wide"},true),long)
		place.director.shot = {"kind":"screen","from":Vector3(.9,2.05,1.6),"to":Vector3(.25,2.35,-.9),"at":Vector3(0,2.42,-3.94),"fov":40.0,"focus":Vector3(0,2.42,-3.94),"shake":.002,"long":long}
	else: place.line(row,long)

## Shots with the same plan are filmed in the same place.
func _plan(now: Dictionary) -> String:
	var real: Dictionary = now.merged(MODERN[now.at],true) if MODERN.has(now.at) and not now.has("cast") else now
	return "%s|%s|%s|%s"%[real.at,real.get("cast",""),real.get("dark",false),real.get("kids",false)]

func _strike() -> void:
	if is_instance_valid(place): place.queue_free()
	place = null
	standing = ""

## Pictures of a set: windows, screens, badges, posters.
func _hang(real: Dictionary) -> void:
	var home: Node3D = place.place
	var where: String = place.where
	var night: bool = real.get("dark",false)
	if VIEWS.has(where): home.show_view("view",VIEWS[where][0],VIEWS[where][1],VIEWS[where][2],VIEWS[where][3]*(.4 if night else 1.0),2.2 if where in ["flat","board","lounge","gym"] else 1.6)
	if where == "bus":
		home.show_view("view","street",.2,.42,.8,2.6)
		home.show_view("view2","street",.7,.42,.8,2.6)
	home.show_view("light","arena",.5,.36,1.7,3.0)
	for pair in [["screen","screen"],["tv","screen"],["monitor","tactics"],["tactics","tactics"],["wall","wall"],["shirt","shirt"],["name","name"],["body","tactics"]]: home.show_sheet(pair[0],pages[pair[1]].get_texture(),1.15 if pair[0] in ["screen","tv","monitor"] else .92)
	for name in ["crest","crest2"]: home.show_sheet(name,pages.crest.get_texture(),.95,true)
	for name in ["sign"]: home.show_sheet(name,pages.sign.get_texture(),1.5,true)
	home.show_sheet("board",pages.chalk.get_texture(),.9,true)
	for name in ["drawing","drawing2","drawing3","note"]: home.show_sheet(name,pages.drawing.get_texture(),.9)
	var face := _portrait()
	for name in ["photo","poster","poster2","poster3"]: if home.sheets.has(name): home.show_sheet(name,face if face and name in ["photo","poster2"] else pages.front.get_texture(),.62)

func _score(now: Dictionary) -> void:
	if music == null: return
	var wish: String = now.get("music",score if shot > 0 else {"champion":"triumph","age":"hope","history":"triumph"}.get(scene.tone,"calm") if scene.feat else "calm")
	if wish == score or wish == "": return
	score = wish
	if not MUSIC.has(wish) or not ResourceLoader.exists("res://art/sound/score_%s.ogg"%wish):
		music.stop()
		return
	var stream: AudioStream = Sound._sample("score_"+wish)
	if "loop" in stream: stream.loop = true
	music.stream = stream
	music.volume_db = -40.0
	music.play()

func _bed(at: String) -> void:
	at = at.get_slice("/",0)
	if bed == null: return
	if not BEDS.has(at):
		bed.stop()
		return
	var stream: AudioStream = Sound._sample(BEDS[at][0])
	if "loop" in stream: stream.loop = true
	bed.stream = stream
	bed.volume_db = BEDS[at][1]
	bed.play(randf()*maxf(1.0,stream.get_length()-8.0))

func _prize() -> String:
	if scene.x.get("k","") != "": return scene.x.k
	return {"feat world":"World Cup","feat world_teen":"World Cup","feat nations":"nations","race won":"league","fairy champion":"league","feat title_first":"league","feat invincible":"league"}.get(entry.key,scene.x.t if app.career.Saga.CONTINENT.has(scene.x.get("t","")) else "cup")

func _plain_button() -> void:
	var next = app.button("",0,advance,0,1,1)
	next.modulate.a = 0.0
	next.set_meta("choice",true)
	app.first = next
	next.grab_focus()

func _choices(now: Dictionary) -> void:
	var list := []
	for i in now.options.size():
		var b = app.row(now.options[i].say,360,664+i*78,1200,70,_say.bind(i),func(s,ink,active):
			Style.text(s,i+1,Rect2(22,0,40,70),36,ink if active else LIME,true)
			Style.text(s,now.options[i].say,Rect2(76,0,1100,70),29,ink))
		b.set_meta("choice",true)
		list.append(b)
	app.first = list[0]
	list[0].grab_focus()

func _say(i: int) -> void:
	if asked: return
	asked = true
	reply = Saga.answer(app.career,entry.key,shot,shots[shot].options[i].i)
	reply.said = shots[shot].options[i].say
	effect = reply.by
	words = reply.said
	speaker = "star"
	t = 0.0
	long = 3.4+(words.length()+reply.words.length())*.042
	for node in app.canvas.get_children(): if node.has_meta("choice"): node.queue_free()
	_plain_button()

func _end_card() -> void:
	var go = app.button("Continue",812,advance,760,400,78)
	go.set_meta("choice",true)
	go.strong = true
	go.centred = true
	app.first = go
	go.grab_focus()

func advance() -> void:
	var now: Dictionary = shots[shot]
	if now.has("ask") and not again and not asked: return
	if t < .25: return
	_cut()

## The way out with one button. A question that was asked waits for its answer first.
func skip(_a) -> void:
	if shot >= shots.size()-1 and (again or asked or not shots[shot].has("ask")):
		finish(app)
		return
	for i in range(shot+(1 if asked or not shots[shot].has("ask") else 0),shots.size()):
		if shots[i].has("ask") and not again or shots[i].at == "card":
			if i == shot: return
			shot = i-1
			_cut()
			return
	finish(app)

func finish(_a) -> void:
	Box.hush(app)
	if bed: bed.stop()
	if music: music.stop()
	_strike()
	# Let go of it first: it may hold on to this page.
	var go := way_on
	way_on = Callable()
	go.call()

func tick(a, dt: float) -> void:
	t += dt
	refresh -= dt
	if refresh <= 0:
		# Portraits and pictures are ready a little later than the first frame.
		refresh = .45 if opened < 3.0 else 4.0
		for name in pages:
			pages[name].get_child(0).queue_redraw()
			pages[name].render_target_update_mode = SubViewport.UPDATE_ONCE
	opened += dt
	if is_instance_valid(place):
		if place is Stage:
			place.level = _loudness(dt)
			place.tick(dt,t,long if long > 0 else 9.0)
			_lens_on(place.view,place.focus,1.5)
		else:
			place.tick(dt,t,long if long > 0 else 14.0,speaker if t < long-.9 or long == 0 else "none")
			_lens_on(place.view,{"press":3.4,"presses":2.2}.get(place.kind,6.5),.55)
	if music and music.playing: music.volume_db = move_toward(music.volume_db,MUSIC.get(score,-15.0)-(5.0 if speaker != "" else 0.0),dt*14.0)
	overlay.queue_redraw()
	if long > 0 and t >= long: _cut()

func _lens_on(view: Camera3D, focus: float, softness: float) -> void:
	probe.global_transform = view.global_transform
	probe.fov = view.fov
	ring.set_shader_parameter("focus",focus)
	ring.set_shader_parameter("room",.26+focus*.12)
	ring.set_shader_parameter("softness",softness)
	bath.set_shader_parameter("seed",float(int(opened*12.0)%61))

## How loud the voice is at this moment, for the lips.
var lips := 0.0
func _loudness(dt: float) -> float:
	var at := AudioServer.get_bus_index("Voice")
	var now := 0.0
	if at >= 0 and speaker != "" and t < long: now = clampf(db_to_linear(AudioServer.get_bus_peak_volume_left_db(at,0))*2.6,0,1)
	lips = lerpf(lips,now,1-exp(-22*dt))
	return lips

# ---- what is printed, painted and shown ----

func _portrait() -> Texture2D: return app.faces.portrait(_who(),_kit())

func _views() -> Array: return Pictures.of(app,item,3)

## The large screen of the studio and of the square.
func _screen(s) -> void:
	var tones := _tones()
	Pictures.paint(app,s,_views()[0],Rect2(0,0,1280,720))
	Style.fade(s,Rect2(0,0,1280,720),Color(tones[0].darkened(.55),.10),Color(tones[0].darkened(.72),.55))
	Style.fade(s,Rect2(0,300,1280,420),Color("02040c00"),Color("02040cf2"),true)
	Style.slab(s,Rect2(48,40,236,54),Color("d81f2c"),Color("a8101c"),0,54*Style.SLANT)
	Style.text(s,"BREAKING",Rect2(48,40,236,54),36,WHITE,true,Style.CENTRE)
	var shout: String = scene.shout
	Style.banner(s,shout,Rect2(48,404 if shout.length() > 14 else 366,1184,200),150 if shout.length() <= 14 else 96,WHITE,2 if shout.length() > 14 else 1)
	Style.text(s,scene.head,Rect2(50,606,1180,60),34,Color(1,1,1,.92))
	s.draw_rect(Rect2(50,676,1180,4),LIME)

func _front(s) -> void:
	var c = app.career
	app.paper._front(s,app,c,item,art,art.outlet,scene.shout,_views()[0],true)

## A portrait as large as a house.
func _wall(s) -> void:
	var tones := _tones()
	var at: String = shots[shot].at if shot in range(shots.size()) else ""
	if at == "press":
		# The wall behind a press conference: badge and name, again and again.
		Style.fade(s,Rect2(0,0,1600,900),Color("f2f4f8"),Color("d5dae6"),true)
		for x in 8:
			for y in 6:
				var spot := Vector2(24+x*204+(y%2)*102,18+y*152)
				if (x+y)%2: app.home.paint_crest(s,app.home.index_of(app,app.career.club_id),Rect2(spot+Vector2(48,16),Vector2(84,92)))
				else: Style.text(s,app.career.club.to_upper(),Rect2(spot+Vector2(0,36),Vector2(184,52)),26,tones[0].darkened(.35),true,Style.CENTRE)
		return
	# Pale colours make a poor wall. The other one goes on first then.
	if tones[0].get_luminance() > .62: tones = [tones[1] if tones[1].get_luminance() < .62 else Color("23407c"),tones[0]]
	Style.fade(s,Rect2(0,0,1600,900),tones[0].lightened(.06),tones[0].darkened(.34),true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	# Broad strokes, rays and drops.
	for i in 18:
		var a := -PI*.96+i*PI*.92/17.0
		var from := Vector2(800,640)
		s.draw_line(from,from+Vector2(cos(a),sin(a))*1300,Color(tones[1],.20 if i%2 else .08),46)
	for i in 60:
		var y := rng.randf_range(0,900)
		var x := rng.randf_range(-40,1600)
		s.draw_line(Vector2(x,y),Vector2(x+rng.randf_range(60,240),y+rng.randf_range(-8,8)),Color(tones[1] if i%2 else tones[0].darkened(.4),.10),rng.randf_range(6,22))
	var face := _portrait()
	if face:
		for ghost in [[Vector2(-26,8),Color(tones[1],.75)],[Vector2(22,-6),Color(tones[0].darkened(.55),.75)]]: s.draw_texture_rect(face,Rect2(Vector2(410,30)+ghost[0],Vector2(780,780)),false,ghost[1])
		s.draw_texture_rect(face,Rect2(410,30,780,780),false)
	Style.slab(s,Rect2(150,668,1300,182),Color(tones[0].darkened(.25),.94),Color(tones[0].darkened(.45),.94),0,182*Style.SLANT)
	var ink: Color = tones[1] if app.Kits.distance(tones[0].darkened(.35),tones[1]) > .62 else Color.WHITE
	Style.text(s,Feed.surname(scene.x.p).to_upper(),Rect2(180,650,1240,216),190,ink,true,Style.CENTRE)
	Style.text(s,str(scene.x.get("shirt",10)),Rect2(1210,40,340,330),300,Color(tones[1] if app.Kits.distance(tones[0],tones[1]) > .62 else Color.WHITE,.92),true,Style.RIGHT)
	for i in 26:
		var x := rng.randf_range(120,1480)
		s.draw_line(Vector2(x,rng.randf_range(800,850)),Vector2(x,rng.randf_range(860,900)),tones[1],rng.randf_range(3,7))
	# The bricks show through.
	for y in 45: s.draw_line(Vector2(0,y*20),Vector2(1600,y*20),Color(0,0,0,.13),1.6)
	for y in 45: for x in 27: s.draw_line(Vector2(x*60+(y%2)*30,y*20),Vector2(x*60+(y%2)*30,y*20+20),Color(0,0,0,.10),1.6)

## The shirt on its hook, seen from behind.
func _shirt(s) -> void:
	var tones := _tones()
	if _who().get("position","") == "GK":
		# A goalkeeper has a colour of their own.
		var own: Color = _kit().get("keeper",Color("ffde39"))
		tones = [own,Color("20242e") if own.get_luminance() > .45 else Color.WHITE]
	s.draw_rect(Rect2(0,0,430,490),Color("8f6034"))
	var points := PackedVector2Array([Vector2(130,40),Vector2(180,58),Vector2(250,58),Vector2(300,40),Vector2(420,112),Vector2(372,196),Vector2(326,166),Vector2(330,470),Vector2(100,470),Vector2(104,166),Vector2(58,196),Vector2(10,112)])
	s.draw_colored_polygon(points,tones[0])
	s.draw_line(Vector2(100,452),Vector2(330,452),tones[1],12)
	s.draw_line(Vector2(178,58),Vector2(252,58),tones[1],10)
	Style.text(s,Feed.surname(scene.x.p).to_upper(),Rect2(104,104,222,50),40,tones[1],true,Style.CENTRE)
	Style.text(s,str(scene.x.get("shirt",10)),Rect2(80,140,270,250),220,tones[1],true,Style.CENTRE)

func _board(s) -> void:
	s.draw_rect(Rect2(0,0,960,168),Color("0c0f18"))
	Style.text(s,("CHAMPIONS" if scene.tone == "champion" else scene.x.get("c","").to_upper()),Rect2(10,0,940,168),150,GOLD,true,Style.CENTRE)

## A tactics board: a pitch with two teams and a few arrows.
func _tactics(s) -> void:
	s.draw_rect(Rect2(0,0,1024,620),Color("2f7a4a"))
	for k in 8: s.draw_rect(Rect2(k*128,0,64,620),Color("34854f"))
	var chalk := Color(1,1,1,.85)
	s.draw_rect(Rect2(30,30,964,560),chalk,false,4)
	s.draw_line(Vector2(512,30),Vector2(512,590),chalk,4)
	s.draw_arc(Vector2(512,310),82,0,TAU,48,chalk,4)
	for x in [30,854]: s.draw_rect(Rect2(x,170,140,280),chalk,false,4)
	var tones := _tones()
	var spots := [[90,310],[230,120],[210,250],[210,370],[230,500],[380,190],[360,310],[380,430],[560,130],[590,310],[560,490]]
	for i in 11:
		s.draw_circle(Vector2(spots[i][0],spots[i][1]),19,tones[0],true,-1,true)
		s.draw_circle(Vector2(spots[i][0],spots[i][1]),19,Color.WHITE,false,3,true)
		s.draw_circle(Vector2(1010-spots[i][0]*.82,620-spots[i][1]),15,Color("20242c"),true,-1,true)
	for row in [[[560,130],[720,110],[800,210]],[[590,310],[700,300],[820,330]],[[380,430],[520,420],[650,470]]]:
		for i in 2: s.draw_line(Vector2(row[i][0],row[i][1]),Vector2(row[i+1][0],row[i+1][1]),Color("ffe14a"),6,true)
		s.draw_circle(Vector2(row[2][0],row[2][1]),9,Color("ffe14a"),true,-1,true)

func _badge(s) -> void:
	if app.career.club_id >= 0: app.home.paint_crest(s,app.home.index_of(app,app.career.club_id),Rect2(16,8,480,496))

func _name_plate(s) -> void:
	var tones := _tones()
	s.draw_rect(Rect2(0,0,440,85),tones[0])
	Style.text(s,"%s  %s"%[str(scene.x.get("shirt",10)),Feed.surname(_name()).to_upper()],Rect2(0,0,440,85),52,tones[1],true,Style.CENTRE)

func _sign(s) -> void:
	var where: String = place.where if place is Stage else ""
	Style.text(s,"OFF THE BAR" if where == "podcast" else "ARRIVALS   →",Rect2(0,0,1024,200),150 if where == "podcast" else 120,Color("ffd0da") if where == "podcast" else Color("ffd21f"),true,Style.CENTRE)

func _chalk(s) -> void:
	var where: String = place.where if place is Stage else ""
	if where == "airport":
		s.draw_rect(Rect2(0,0,1400,468),Color("10141c"))
		for i in 5: Style.text(s,["09:40   LISBON            LANDED","09:55   MILAN              BAGGAGE","10:05   BUENOS AIRES   DELAYED","10:20   DAKAR             ON TIME","10:35   OSLO               ON TIME"][i],Rect2(40,20+i*86,1320,80),58,Color("ffd21f"),true)
		return
	Style.text(s,"WELCOME, %s!"%Feed.surname(_name()).to_upper(),Rect2(40,40,1320,170),130,Color(1,1,1,.86),true,Style.CENTRE)
	Style.text(s,"What does it take?   sleep   +   school   +   a ball",Rect2(40,250,1320,90),58,Color(1,1,.7,.8),false,Style.CENTRE)

## What a child draws: grass, sun, and somebody with very long arms.
func _drawing(s) -> void:
	var tones := _tones()
	s.draw_rect(Rect2(0,0,400,520),Color("fbfaf4"))
	for i in 26: s.draw_line(Vector2(i*16,500+(i%3)*6),Vector2(i*16+7,452+(i*7%5)*5),Color("4aa850"),5,true)
	s.draw_circle(Vector2(336,62),34,Color("ffc62a"),true,-1,true)
	for i in 9: s.draw_line(Vector2(336,62)+Vector2.from_angle(i*TAU/9)*42,Vector2(336,62)+Vector2.from_angle(i*TAU/9)*60,Color("ffc62a"),5,true)
	s.draw_circle(Vector2(190,150),40,Color("f2c6a0"),true,-1,true)
	s.draw_arc(Vector2(190,154),20,.3,PI-.3,12,Color("a33"),5,true)
	for x in [176,204]: s.draw_circle(Vector2(x,142),4,Color("222222"),true,-1,true)
	s.draw_colored_polygon(PackedVector2Array([Vector2(154,192),Vector2(228,192),Vector2(238,330),Vector2(146,330)]),tones[0])
	Style.text(s,str(scene.x.get("shirt",10)),Rect2(146,206,92,90),70,tones[1],true,Style.CENTRE)
	for side in [-1,1]:
		s.draw_line(Vector2(190+side*36,206),Vector2(190+side*150,96),Color("f2c6a0"),13,true)
		s.draw_line(Vector2(190+side*22,330),Vector2(190+side*32,456),Color("5a6a8a"),17,true)
	s.draw_circle(Vector2(300,440),24,Color("ffffff"),true,-1,true)
	s.draw_circle(Vector2(300,440),24,Color("222222"),false,4,true)

# ---- over the picture ----

func _over(s) -> void:
	if shot not in range(shots.size()): return
	var now: Dictionary = shots[shot]
	match now.at:
		"papers": _papers(s)
		"phone": _phone(s)
		"photo": _photo(s,now)
		_: _large(s,now)
		"card":
			_card(s)
			return
	# Every cut comes out of the dark.
	var dark := maxf(1.0-t/.32,0.0) if fresh and not asked else 0.0
	if long > 0 and leaving and not (now.has("ask") and not asked): dark = maxf(dark,1.0-(long-t)/.26)
	if dark > 0: s.draw_rect(Rect2(0,0,1920,1080),Color(.008,.012,.03,clampf(dark,0,1)))
	s.draw_rect(Rect2(0,0,1920,BAR),Color("020308"))
	s.draw_rect(Rect2(0,1080-BAR-40,1920,BAR+40),Color("020308"))
	if shot == 0 and t < 4.4:
		var show := smoothstep(.35,.9,t)*(1.0-smoothstep(3.8,4.4,t))
		Style.fade(s,Rect2(0,BAR,1500,170),Color(.01,.015,.04,.80*show),Color(.01,.015,.04,0))
		var kicker: String = scene.kicker if scene.feat or scene.name == "" else scene.name.to_upper()+("" if scene.chapter == 0 else "   •   CHAPTER %d"%scene.chapter)
		Style.tick(s,92-30*(1-show),158,88,Color(GOLD if scene.feat else LIME,show),13)
		Style.text(s,kicker,Rect2(140,150,1200,36),28,Color(GOLD if scene.feat else LIME,show))
		Style.text(s,scene.title.to_upper(),Rect2(138,180,1500,80),66,Color(1,1,1,show),true)
	if now.at in ["studio","expert","screen"]:
		s.draw_circle(Vector2(1716,60),9,Color(1,.18,.2,.5+.5*absf(sin(t*2.4))),true,-1,true)
		Style.text(s,"LIVE",Rect2(1738,36,120,48),32,WHITE,true)
		Style.text(s,"FE SPORT",Rect2(94,36,300,48),32,LIME,true)
	if now.has("ask"):
		_question(s,now)
		return
	if words == "": return
	var show := smoothstep(.15,.5,t)
	var tag: String = {"anchor":"NEWS","pundit":"THE EXPERT","star":Feed.surname(_name()).to_upper(),"":""}.get(speaker,"") if speaker in ["anchor","pundit","star",""] else Cast.name_of(app.career,speaker)
	if tag != "":
		var wide := Style.measure(tag,24,true)+44
		Style.slab(s,Rect2(960-wide*.5,872,wide,36),Color(LIME if speaker in ["star","you"] else Color("e7ecf6"),show),null,0,36*Style.SLANT)
		Style.text(s,tag,Rect2(960-wide*.5,872,wide,36),24,Color(NAVY,show),true,Style.CENTRE)
	_lines(s,words,926,38 if words.length() < 78 else 34,Color(1,1,1,show))

func _lines(s, text: String, y: float, px: int, tone: Color) -> void:
	# One or two lines in the middle.
	if Style.measure(text,px) <= 1560:
		Style.text(s,text,Rect2(160,y,1600,px*1.5),px,tone,false,Style.CENTRE)
		return
	var all := text.split(" ")
	var best := all.size()/2
	var least := INF
	for i in range(1,all.size()):
		var gap := absf(Style.measure(" ".join(all.slice(0,i)),px)-Style.measure(" ".join(all.slice(i)),px))
		if gap < least:
			least = gap
			best = i
	for i in 2: Style.text(s," ".join(all.slice(0,best) if i == 0 else all.slice(best)),Rect2(120,y-6+i*px*1.22,1680,px*1.4),px,tone,false,Style.CENTRE)

func _question(s, now: Dictionary) -> void:
	if not asked:
		Style.fade(s,Rect2(0,470,1920,610),Color("02030800"),Color("020308f4"),true)
		var two: bool = Style.measure(now.ask,40) > 1190
		Style.text(s,("A REPORTER ASKS" if not again else "THEY ASKED") if now.at == "press" and not now.has("cast") else "YOUR ANSWER" if now.ask.ends_with("?") else "WHAT DO YOU DO?",Rect2(360,522 if two else 560,1200,32),24,LIME)
		Style.banner(s,now.ask,Rect2(358,552 if two else 590,1204,104 if two else 66),36 if two else 40,WHITE,2 if two else 1)
		return
	var told: bool = now.has("cast")	# in these scenes an answer is also something that is done
	_lines(s,reply.said if told else "“%s”"%reply.said,928,33,WHITE)
	_lines(s,reply.words,976,29,Color(SOFT,smoothstep(1.2,1.9,t)))
	var x := 1826.0
	const NAMES := {"fans":"Supporters","mates":"Team mates","press":"Media","trust":"Manager","form":"Form","xp":"Experience","family":"Family","agent":"Agent","fitness":"Fitness","money":"Money","board":"Board","rep":"Reputation"}
	for key in reply.by:
		if not NAMES.has(key) or absf(reply.by[key]) < .04: continue
		var text := "%s %s%s"%[NAMES[key],"+" if reply.by[key] > 0 else "–","%.1f"%absf(reply.by[key]) if key in ["form","rep"] else app.career.Story.money(int(absf(reply.by[key]))) if key == "money" else str(maxi(1,roundi(absf(reply.by[key]))))]
		var wide := Style.measure(text,24)+36
		x -= wide+10
		Style.slab(s,Rect2(x,146,wide,42),Color("0a1430d8"),null,0,10)
		Style.text(s,text,Rect2(x,146,wide,42),24,Color("5ce08a") if reply.by[key] > 0 else Style.CORAL,false,Style.CENTRE)

## A photograph of the album, slowly moved over like in a film about somebody.
func _photo(s, now: Dictionary) -> void:
	if not now.has("picture"):
		var image := Image.load_from_file(Album.path(app.career,now.file)) if FileAccess.file_exists(Album.path(app.career,now.file)) else null
		now.picture = ImageTexture.create_from_image(image) if image else null
	var f := clampf(t/maxf(long,.1),0,1)
	if now.picture:
		var size: Vector2 = now.picture.get_size()
		var zoom := maxf(1920/size.x,860/size.y)*lerpf(1.04,1.16,f if shot%2 == 0 else 1.0-f)
		var area := size*zoom
		s.draw_texture_rect(now.picture,Rect2(Vector2(960,518)-area*.5+Vector2((f-.5)*(60 if shot%3 else -60),0),area),false)
		Style.fade(s,Rect2(0,560,1920,400),Color("02030800"),Color("020308c0"),true)
	else: Style.fade(s,Rect2(0,0,1920,1080),Color("10182c"),Color("04060d"),true)
	_large(s,now)

func _large(s, now: Dictionary) -> void:
	if now.get("big","") != "":
		var show := smoothstep(.3,.9,t)
		Style.text(s,now.big,Rect2(120,560,1680,190),170,Color(1,1,1,show),true)
		Style.text(s,now.small,Rect2(126,744,1600,60),42,Color(LIME,show),true)

## Front pages of six countries fall onto a table.
func _papers(s) -> void:
	Style.fade(s,Rect2(0,0,1920,1080),Color("33231a"),Color("150d08"),true)
	for i in 9: s.draw_rect(Rect2(0,i*128,1920,2),Color("0000004a"))
	var list: Array = CRY.get(shots[shot].get("tone",scene.tone),CRY.history)
	var views := _views()
	for i in 6:
		var go := clampf((t-.25-i*.42)/.42,0,1)
		if go <= 0: continue
		var ease := 1.0-pow(1.0-go,3)
		var at := Vector2(350+(i%3)*610,368+(i/3)*342)+Vector2(((i*53)%60)-30,((i*37)%40)-20)
		var turn := (((i*29)%17)-8)*.018+(1.0-ease)*.5
		var size := lerpf(1.5,.62,ease)
		s.draw_set_transform(at,turn,Vector2.ONE*size)
		_sheet_of(s,i,Newsroom._fill(list[i],scene.x),views[i%views.size()],ease)
		s.draw_set_transform(Vector2.ZERO)

func _sheet_of(s, i: int, cry: String, spec: Dictionary, ease: float) -> void:
	var area := Rect2(-272,-352,544,704)
	s.draw_rect(Rect2(area.position+Vector2(10,14),area.size),Color(0,0,0,.34*ease))
	s.draw_rect(area,Color(["efe9dc","f6d9dd","f1efe8","ecebe6","eeeadb","f0ece2"][i]))
	var hot := Color(WORLD[i][2])
	s.draw_rect(Rect2(-256,-338,512,64),hot)
	Style.text(s,WORLD[i][0].to_upper(),Rect2(-250,-338,500,64),46,Color("fbf7ec"),true,Style.CENTRE)
	Style.text(s,cry,Rect2(-258,-272,516,128),112 if cry.length() < 10 else 88 if cry.length() < 13 else 74,Color("17181c"),true,Style.CENTRE)
	Pictures.paint(app,s,spec,Rect2(-256,-140,512,300))
	Style.text(s,scene.x.p.to_upper(),Rect2(-256,166,512,50),40,hot,true)
	for col in 3: for k in 7: s.draw_rect(Rect2(-256+col*174,226+k*16,160-(40 if k == 6 else (k*13+col*7)%22),6),Color("17181c50"))

## A telephone that does not stop.
func _phone(s) -> void:
	Style.fade(s,Rect2(0,0,1920,1080),Color("101a33"),Color("05070f"),true)
	var shake := sin(t*46)*3.0*absf(sin(t*2.6))
	var body := Rect2(700+shake,150,520,770)
	Style.rounded(s,body.grow(14),Color("0b0d13"),62,Color("39404e"),3)
	Style.rounded(s,body,Color("121a30"),50)
	Style.text(s,"%02d:%02d"%[23,41+int(t/4)],Rect2(body.position.x,170,520,90),84,WHITE,true,Style.CENTRE)
	var many := int(pow(t/6.0,2.2)*maxi(420,app.career.Life.of(app.career).followers/60 if not app.Academy.active(app.career) else 60))
	Style.text(s,"%s new messages"%app.career.Life._money(many),Rect2(body.position.x,262,520,34),25,LIME,false,Style.CENTRE)
	var shown := int(t/.62)
	for k in 5:
		var n := shown-k
		if n < 0: break
		var pop := clampf((t-n*.62)/.18,0,1) if k == 0 else 1.0
		var y := 316.0+(k-1+pop)*112
		var tone := Color("1f2b4b")
		Style.rounded(s,Rect2(body.position.x+22,y,476,100),Color(tone,pop),22)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([entry.key,n])
		Style.text(s,"@"+Feed.handle(rng),Rect2(body.position.x+44,y+8,430,30),21,Color(LIME,pop))
		var row := (n*5+absi(hash(entry.key)))%TEXTS.size()
		Style.prose(s,Newsroom._fill(TEXTS[row],scene.x),Rect2(body.position.x+44,y+36,434,60),24,Color(1,1,1,pop),2)

## The chapter itself.
func _card(s) -> void:
	var show := smoothstep(0.0,.6,t)
	Style.fade(s,Rect2(0,0,1920,1080),Color("0a1430"),Color("03050c"),true)
	var tones := _tones()
	var glow: Color = GOLD if scene.feat else tones[0]
	if not _views().is_empty():
		Pictures.paint(app,s,_views()[0],Rect2(0,0,1920,1080))
		s.draw_rect(Rect2(0,0,1920,1080),Color(.02,.035,.09,.84+.16*(1.0-show)))
	for ring in 10: s.draw_circle(Vector2(960,360),900-ring*82,Color(glow,.012),true,-1,true)
	Style.icon(s,scene.icon,Vector2(960,222),110,Color(GOLD if scene.feat else LIME,show))
	var kicker: String = scene.kicker if scene.feat or scene.name == "" else scene.name.to_upper()+("" if scene.chapter == 0 else "   •   CHAPTER %d"%scene.chapter if not scene.last else "   •   THE END OF THIS STORY")
	Style.text(s,kicker,Rect2(160,300,1600,42),30,Color(GOLD if scene.feat else LIME,show),false,Style.CENTRE)
	Style.text(s,scene.title.to_upper(),Rect2(100,346,1720,132),112 if scene.title.length() < 26 else 84,Color(1,1,1,show),true,Style.CENTRE)
	var y := 510.0
	var all: PackedStringArray = scene.text.split(" ")
	var line := ""
	for i in all.size():
		var next := line+(" " if line != "" else "")+all[i]
		if Style.measure(next,36) > 1240:
			Style.text(s,line,Rect2(260,y,1400,52),36,Color(SOFT.lightened(.4),show),false,Style.CENTRE)
			y += 54
			line = all[i]
		else: line = next
	Style.text(s,line,Rect2(260,y,1400,52),36,Color(SOFT.lightened(.4),show),false,Style.CENTRE)

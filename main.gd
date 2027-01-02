extends Node

const Style = preload("res://ui/style.gd")
const Paint = preload("res://ui/paint.gd")
const Action = preload("res://ui/action.gd")
const Table = preload("res://ui/table.gd")
const Face = preload("res://ui/face.gd")
const Prompts = preload("res://ui/prompts.gd")
const INK = Color("08193a")
const BLUE = Color("2154ec")
static var LIME: Color:
	get: return Style.LIME
const PAPER = Color("f7fbff")
const DIM = Color("b4caee")
const PANEL = Color("0f2b58")
# Pages that belong to a loaded career and carry its club plate.
const CAREER_PAGES = ["youth","nations","summer","awards","news","article","life","academy","academy_sub","hub","tables","club","legacy","formation","global","offer","lineup","archive","tactics"]
const TACTICS = ["Contain","Balanced","Attack"]
const GUIDE = [
	["Move and aim","W A S D   /   Arrows","Left stick"],
	["Sprint","Shift","RB"],
	["Pass, held for far / request","J","A"],
	["Driven pass","Shift + J","RB + A"],
	["One-two","Q + J","LB + A"],
	["Through ball / tackle","Space","Y"],
	["High ball or cross, held for far","L","X"],
	["Low cross","Shift + L","RB + X"],
	["Lofted through ball","Q + L","LB + X"],
	["Shield or jockey","Ctrl","LT"],
	["Skill move / second man on the ball","E","RT"],
	["Your four skill moves","1 2 3 4","Right stick"],
	["Shoot / tell a teammate to shoot","K","B"],
	["Hit it clean: again on contact","K + K","B + B"],
	["Fake shot: call it off","K + J","B + A"],
	["Power shot","Shift + K","RB + B"],
	["Finesse shot","Ctrl + K","LT + B"],
	["Low hard shot","Shift + Ctrl + K","RB + LT + B"],
	["Chip","Q + K","LB + B"],
	["First touch into space","Shift + W A S D","RB + Left stick"],
	["Slide tackle","L","X"],
	["Send a teammate / switch player","Q","LB"],
	["Change camera / Pause","C   /   Esc","View   /   Start"]
]
var club_ui = preload("res://ui/club.gd").new()
var cups_ui = preload("res://ui/cups.gd").new()
var duties_ui = preload("res://ui/duties.gd").new()
var talks_ui = preload("res://ui/talks.gd").new()
var season_ui = preload("res://ui/season.gd").new()
var interest_ui = preload("res://ui/interest.gd").new()
var arrival_ui = preload("res://ui/arrival.gd").new()
var legend_ui = preload("res://ui/legend.gd").new()
var eleven_ui = preload("res://ui/eleven.gd").new()
var place_ui = preload("res://ui/place.gd").new()
var ahead_ui = preload("res://ui/ahead.gd").new()
var wings_ui = preload("res://ui/wings.gd").new()
var legacy_ui = preload("res://ui/legacy.gd").new()
var options = preload("res://ui/settings.gd").new()
var home_name = "Northport FC"
var reports = preload("res://ui/report.gd").new()
var last_screen = "pause"
var replay_bar: ColorRect
var reel := {}	# chance waiting to be shown again
var reel_age := 0.0
var since_replay := 99.0
var automatic := false	# the replay on screen started by itself
var breather := 0.0	# short pause before play goes on after a replay
var tactics_ui = preload("res://ui/tactics.gd").new()
var contract_ui = preload("res://ui/contract.gd").new()
var medical_ui = preload("res://ui/medical.gd").new()
const Styles = preload("res://game/styles.gd")
var interval_seen := false
var career = preload("res://career/career.gd").new()
const Kits = preload("res://game/kits.gd")
var global_ui = preload("res://ui/global.gd").new()
var selection = preload("res://ui/selection.gd").new()
var match_ids = [36,37]

func club_kit():
	if career.Contract.unattached(career):
		# Plain training clothes while there is no club.
		return {"shirt":Color("39414f"),"trim":Color("c9d2df"),"shorts":Color("1c222d"),"socks":Color("39414f"),"pattern":"plain","cut":0}
	var id = career.kit_id(career.club_id)
	return Kits.pair(id,id+1)[0]

var pad = preload("res://ui/pad.gd").new()
var faces = preload("res://ui/faces.gd").new()
var desk = preload("res://ui/photo_desk.gd").new()
var news_ui = preload("res://ui/news.gd").new()
var paper = preload("res://ui/paper.gd").new()
const Album = preload("res://career/album.gd")
const Newsroom = preload("res://career/newsroom.gd")
# Callbacks for the tab strip on screen, each with whether it is the open one.
var tabs := []
var formation = preload("res://ui/formation.gd").new()
const Academy = preload("res://career/academy.gd")
const LeagueStyle = preload("res://ui/league_style.gd")
const ChallengeUI = preload("res://ui/challenge.gd")
var academy_ui = preload("res://ui/academy.gd").new()
var youth_ui = preload("res://ui/youth.gd").new()
const Youth = preload("res://career/youth.gd")
const Nations = preload("res://career/nations.gd")
const Awards = preload("res://career/awards.gd")
const Prizes = preload("res://career/prizes.gd")
var nations_ui = preload("res://ui/nations.gd").new()
var summer_ui = preload("res://ui/summer.gd").new()
var awards_ui = preload("res://ui/awards.gd").new()
var gala_ui = preload("res://ui/gala.gd").new()
var tailor_ui = preload("res://ui/tailor.gd").new()
var wardrobe = preload("res://ui/wardrobe.gd").new()
## Palette of the league or tournament on screen. Empty on the shared pages.
var brand := {}
var home = preload("res://ui/home.gd").new()
var matchday = preload("res://ui/matchday.gd").new()
var canvas = Control.new()
var game
var first: Button
var page = "title"
var score: Label
var clock_label: Label
var board	# the scoreboard of a match
var added	# the plate and the board of added time
var drill := false
# On-pitch display. ui/matchday.gd fills these in and keeps them up to date.
var notice: Control
var bar: ColorRect
var force: Control	# power of a shot
var radar
var skip_hint	# only for goalkeepers
var lesson	# what the hands can do, in their first matches
var lesson_time := 0.0
var told_hands := false
var dead_ball
var tally
var drill_kind := "crossing"
var plates: Control
var goal_card: Control
var objectives: Control
var direction: Control
var rival_player := -1
var last_controlled := -1
var rival_time := 0.0
var hint_time := 0.0
var toast_time := 0.0
var shown_camera := ""
var rival = ""

func _exit_tree(): preload("res://world/athlete_look.gd").cool()

func _ready():
	preload("res://world/athlete_look.gd").warm()
	preload("res://game/controls.gd").install()
	# Only a match glides between its steps. Menus move with the picture anyway.
	get_tree().root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	RenderingServer.set_default_clear_color(Color("050f24"))
	var layer = CanvasLayer.new()
	add_child(layer)
	add_child(faces)
	add_child(desk)
	desk.badge = home.paint_crest
	layer.add_child(canvas)
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	options.restore(self)
	title()

func put(node,x,y,w,h):
	node.position = Vector2(x,y)
	node.size = Vector2(w,h)
	canvas.add_child(node)
	return node

func rect(x,y,w,h,color):
	var r = ColorRect.new()
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return put(r,x,y,w,h)

## Adds a node that draws itself with `job`, which receives the node.
func paint(x,y,w,h,job):
	return put(Paint.new(job),x,y,w,h)

func panel(x,y,w,h,heading="",note="",accent=LIME):
	return paint(x,y,w,h,func(s): Style.panel(s,Rect2(0,0,w,h),heading,note,accent))

## Table with typed columns. `marks` maps row index to an accent colour.
func table(x,y,w,columns,rows,step=52,marks={},head=38):
	var grid = Table.new()
	grid.app = self
	grid.columns = columns
	grid.rows = rows
	grid.marks = marks
	grid.row_h = step
	grid.head_h = head
	return put(grid,x,y,w,head+rows.size()*step)

## Grid of labelled figures.
func stats(x,y,w,h,facts,columns=3):
	return paint(x,y,w,h,func(s):
		var lines = ceili(facts.size()/float(columns))
		var cell = Vector2(w/float(columns),h/float(lines))
		for i in facts.size():
			var at = Vector2(i%columns,i/columns)*cell
			var tall = minf(64,cell.y*.52)
			var tone = LIME if facts[i].size()<3 else facts[i][2]
			s.draw_rect(Rect2(at.x,at.y+6,4,26+tall),Color(tone,.8))
			Style.text(s,facts[i][0],Rect2(at.x+18,at.y+2,cell.x-28,30),23,DIM)
			Style.text(s,facts[i][1],Rect2(at.x+18,at.y+32,cell.x-28,tall),roundi(tall),tone,true))

func label(value,x,y,size_px=30,color=PAPER,width=1400,heavy=false):
	var l = Label.new()
	l.text = str(value)
	l.add_theme_font_size_override("font_size",roundi(size_px*1.08))
	l.add_theme_font_override("font",Style.DISPLAY if heavy else Style.UI)
	l.add_theme_color_override("font_color",color)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return put(l,x,y,width,size_px*1.5)

func button(value,y,callback,x=108,w=548,h=74):
	var b = Action.new()
	b.text = value
	b.pressed.connect(preload("res://game/audio.gd").menu.bind(self))
	b.stepped.connect(preload("res://game/audio.gd").menu.bind(self))
	b.pressed.connect(callback)
	b.gui_input.connect(pad.hover.bind(b))
	put(b,x,y,w,h)
	if not first:
		first = b
		b.grab_focus()
	return b

## Links buttons that stand side by side. Wide rows above them would otherwise
## win the search for a neighbour.
func chain(buttons):
	for i in range(1,buttons.size()):
		buttons[i].focus_neighbor_left = buttons[i].get_path_to(buttons[i-1])
		buttons[i-1].focus_neighbor_right = buttons[i-1].get_path_to(buttons[i])

## Button drawn by `job`, which receives the node, ink colour and focus state.
func row(caption,x,y,w,h,callback,job):
	var b = button(caption,y,callback,x,w,h)
	b.content = job
	return b

## A lit plinth in club colours with a full figure on it. `caption` is the share
## of the height kept clear below the boots.
func stand(kit,x,y,w,h,caption=0.0,player=null,yaw=.30):
	var plate = preload("res://ui/portrait_backdrop.gd").new()
	plate.tone = kit.shirt
	plate.caption = caption
	if player!=null: plate.ghost = str(player.get("shirt",player.number))
	put(plate,x,y,w,h)
	var figure = preload("res://ui/player_preview.gd").new()
	figure.backdrop = plate
	figure.caption = caption
	put(figure,x,y,w,h)
	if player!=null: figure.studio(player,kit,yaw)
	return figure

## One player across a wide button: number, face, name, role and a figure.
func lineup_row(p,kit,x,y,w,callback,value,kind="rating",h=54):
	var b = row("%s, %s"%[p.name,p.position],x,y,w,h,callback,func(s,ink,active):
		var soft = ink if active else DIM
		Style.text(s,p.get("shirt",p.number),Rect2(16,0,44,h),28,soft,true,Style.CENTRE)
		Face.paint(s,Rect2(66,0,h,h),faces,p,kit,Color("ffffff22"))
		Style.text(s,p.position,Rect2(78+h,0,50,h),25,ink if active or s.disabled else LIME)
		Style.text(s,p.name,Rect2(136+h,0,w-h-(330 if kind=="energy" else 250),h),29,ink)
		if kind=="energy":
			Style.meter(s,Rect2(w-226,h*.5-6,130,12),value/100.0,INK if active else Color("49c96d") if value>70 else Style.GOLD if value>45 else Style.CORAL,Color("00000030") if active else Color("ffffff1c"))
			Style.text(s,"%d%%"%value,Rect2(w-90,0,72,h),27,ink,true,Style.RIGHT)
		elif kind=="used": Style.text(s,"Came on",Rect2(w-120,0,100,h),24,ink,false,Style.RIGHT)
		else: Style.rating(s,Rect2(w-88,(h-38)*.5,70,38),value,Color.TRANSPARENT,30)
		medical_ui.mark(s,p,Vector2(w-(112 if kind=="rating" else 252),h*.5),24))
	follow_faces(b)
	return b

## Redraws a node whenever another portrait is finished. The connection ends
## with the node.
func follow_faces(node):
	faces.ready_for.connect(node.queue_redraw.unbind(1))

# Pages during which the commentators keep talking.
const MATCH_PAGES = ["match","replay","preview","drill","goodbye","walkout","ceremony","lineups","wardrobe","kick","shootout","result","report"]
const HOUSE_PAGES = ["buttons","contest","classics","title","select","saves","leagues","registered","guide","settings"]

## Recolours the interface for a league, a tournament or, when empty, the house.
## Tells the kit room which season and which sponsor signings to show.
func _kit_room():
	var exhibition = is_instance_valid(game) and (game.mode=="quick" or cup_fixture.has("open")) or page in HOUSE_PAGES
	Kits.season = 1 if exhibition or career.mode=="" else maxi(1,career.season)
	Kits.signings = {} if exhibition else career.legacy.get("sponsors",{})

func wear(palette):
	brand = palette
	Style.theme(palette)
	if is_instance_valid(game) and palette.has("key"): matchday.hoardings(self)

func clear(next):
	pad.reset()
	tabs = []
	var moved = next!=page
	page = next
	_kit_room()
	wear({} if next in HOUSE_PAGES else LeagueStyle.resolve(self))
	first = null
	for child in canvas.get_children():
		canvas.remove_child(child)
		child.queue_free()
	if moved and page not in ["match","kick","replay"] and not OS.has_environment("FE_TEST"):
		_enter.call_deferred()

## New pages sweep in from the left. The backdrop stays put, so changing page
## never flashes.
func _enter():
	for child in canvas.get_children():
		if child.has_method("logo"): continue
		child.modulate.a = 0.0
		child.create_tween().tween_property(child,"modulate:a",1.0,.15).set_delay(clampf(child.position.x/1920.0,0,1)*.11)

func title():
	home.title(self)

## Page furniture for every secondary screen. Text after a slash becomes the
## line beside the title.
func header(text,back="Back"):
	home.base(self,true)
	var cut = text.find("/")
	home.heading(self,text.left(cut).strip_edges() if cut>=0 else text,text.substr(cut+1).strip_edges() if cut>=0 else "")
	home.footer(self,"",false,[["A","Select"],["B",back]],1022)

# The same for goalkeepers: without the ball on the left, with it on the right.
const GUIDE_HANDS = [
	["Move","W A S D   /   Arrows","Left stick"],
	["Dive to a side","K","B"],
	["Down at a striker's feet","K","B"],
	["Run out / claim a cross","Space","Y"],
	["Punch a cross","L","X"],
	["Stay on the right line","Ctrl","LT"],
	["Second man on the ball","E","RT"],
	["Defence higher or deeper","Q","LB"],
	["Skip ahead when it is quiet","Space","Y"],
	["Roll or throw, held for far","J","A"],
	["Kick, held for far","L","X"],
	["Kick as far as it goes","K","B"],
	["Into the path of a runner","Space","Y"],
	["Call for a back pass","J","A"],
	["Run faster","Shift","RB"],
	["Penalty: along the line","A   /   D","Left stick"],
	["Penalty: dive to a side","K","B"],
	["Change camera / Pause","C   /   Esc","View   /   Start"]
]

func guide(back,hands=null):
	if hands==null: hands = game!=null and is_instance_valid(game) and game.STAR==0 or career.mode=="player" and career.Keeper.mine(career)
	clear("guide")
	header("Controls    /    "+("Goalkeeper" if hands else "Keyboard and controller"))
	for half in 2:
		var x = 94+half*874
		var all = GUIDE_HANDS if hands else GUIDE
		var many = ceili(all.size()/2.0)
		var rows = all.slice(half*many,half*many+many)
		var high = 630.0/many
		panel(x,214,858,698)
		paint(x,214,858,698,func(s):
			Style.text(s,["WITHOUT THE BALL","WITH THE BALL AND MORE"][half] if hands else "ACTION",Rect2(30,16,300,34),22,Style.MUTE)
			Style.text(s,"KEYBOARD",Rect2(330,16,240,34),22,Style.MUTE)
			Style.text(s,"CONTROLLER",Rect2(640,16,190,34),22,Style.MUTE)
			s.draw_rect(Rect2(24,54,810,2),Color(Style.LINE,.35))
			for i in rows.size():
				var y = 60+i*high
				if i%2==0: s.draw_rect(Rect2(18,y,822,high-3),Color("ffffff0c"))
				Style.text(s,rows[i][0],Rect2(30,y,292,high-3),28 if many<10 else 25,PAPER)
				_combo(s,rows[i][1],Vector2(330,y+(high-40)*.5),true)
				_combo(s,rows[i][2],Vector2(640,y+(high-40)*.5)))
	button("Back",930,back,94,330,72)
	button("Outfield players" if hands else "Goalkeeper",930,guide.bind(back,not hands),1406,420,72)

## Draws a key combination such as "Shift + J" or "LB + X".
func _combo(s,value,at,plain=false):
	var glyphs = {"Left stick":"LS","Start":"START","View":"VIEW"}
	for choice in value.split("   /   "):
		if choice!=value.get_slice("   /   ",0):
			at.x += Style.text(s,"or",Rect2(at.x+6,at.y,40,36),24,DIM)+18
		var keys = choice.split(" + ") if "+" in choice else choice.split(" ") if choice.length()==7 and choice[1]==" " else PackedStringArray([choice])
		for i in keys.size():
			if i>0 and "+" in choice: at.x += Style.text(s,"+",Rect2(at.x+3,at.y,20,36),26,DIM)+9
			var word = preload("res://game/controls.gd").renamed(keys[i],not plain)
			at.x += Style.glyph(s,glyphs.get(word,word),at,36,plain)+4

func open_career(kind,index=0):
	career.slot = index
	if not career.resume(kind):
		if FileAccess.file_exists(career.slot_path(kind,index)):
			clear("error")
			club_ui.ask(self,"This save cannot be opened",["The file is kept as it is.","An automatic backup may still work."],["Main menu",title],["Recover backup",recover.bind(kind)],"file")
			return
		career.begin(kind,3)
	if kind=="player" and not career.squad()[9].get("created",false) and career.history.is_empty():
		profile(true)
		return
	hub()

func recover(kind):
	if career.restore_backup(kind):
		hub()
	else:
		home.type(self,"No working backup found.",410,790,30,1100,Style.CORAL,false,HORIZONTAL_ALIGNMENT_CENTER)

var launch = preload("res://ui/launch.gd").new()

func hub(tab="Central"):
	# A new season opens with the new kits, once.
	if tab in ["Central","Squad"] and career.Contract.unattached(career):
		if not career.squad()[9].unsigned.get("seen",true):
			contract_ui.ended(self)
			return
		tab = "Central"
	# Somebody without a club looks for the next one.
	if tab in ["Central","Squad"] and career.Office.idle(career):
		office_ui.open(self,"Jobs")
		return
	# An award night waits for nobody, but it is only opened once by itself.
	var show: String = Prizes.tonight(career)
	if tab=="Central" and show!="" and Prizes.invited(career,show) and not Academy.active(career) and str(career.legacy.get("gala_seen",""))!="%d %s"%[career.season,show]:
		career.legacy.gala_seen = "%d %s"%[career.season,show]
		gala_ui.open(self,show)
		return
	# What the season has to tell, before anything else is decided.
	if tab=="Central" and (not OS.has_environment("FE_TEST") or OS.has_environment("FE_SAGA")) and career.mode in ["player","manager"] and cinema.due(self,hub): return
	# After the last season of a player comes the farewell.
	if tab=="Central" and career.Story.active(career) and career.Story.of(career).has("goodbye"):
		if career.Farewell.due(career): farewell_ui.plan(self)
		else: story_ui.farewell(self)
		return
	# The season that is over is read out first.
	if tab=="Central" and (not OS.has_environment("FE_TEST") or OS.has_environment("FE_BOOK")) and season_ui.due(career):
		season_ui.open(self)
		return
	# The first day at a new club.
	if tab=="Central" and arrival_ui.wanted(career):
		arrival_ui.open(self)
		return
	# Before the new kits come the tournaments of the summer.
	if tab=="Central" and summer_ui.due(career):
		summer_ui.open(self)
		return
	if tab=="Central" and launch.due(career):
		launch.open(self)
		return
	if tab=="Squad":
		formation.show_panel(self)
		return
	# Somebody or something asks for a decision. It opens once and can wait.
	if tab=="Central" and options.interviews<2 and (not OS.has_environment("FE_TEST") or OS.has_environment("FE_MOMENTS")) and story_ui.due(self):
		story_ui.moment(self)
		return
	# A match started from the week leads back to the week, as long as it goes on.
	if tab=="Central" and agenda_ui.returns(self): return
	home.dashboard(self,tab)

func confirm_reset():
	selection.choose(self,career.mode)

func simulate():
	# The new season waits until the summer is over.
	if not Nations.summer(career).is_empty() and summer_ui.wanted(career):
		summer_ui.open(self)
		return
	var youth = Academy.active(career)
	career.simulate()
	if youth: academy_ui.review(self)
	else: hub("Results")

func train():
	career.train()
	hub()

func tactics():
	tactics_ui.open(self)

var shootout
var cup_fixture = {}
## The weather of a match: the real one of its place and day in a career, or what is chosen.
func sky_for(mode, fixture) -> Dictionary:
	var Climate = options.Climate
	if drill: return drills_ui.sky(self)
	if mode=="quick" or options.climate==1 or fixture.has("open"): return Climate.choice(options.weather).merged({"chosen":options.weather})
	return Climate.of_match(career,fixture)

func start_game(mode,show_intro=false,fixture={}):
	wardrobe.reset()
	shootout = null
	cup_fixture = fixture
	var national = fixture.has("country")
	var young = fixture.has("young")	# youth cups and youth internationals
	var academy = fixture.get("academy",false) or young and not national
	var trial = fixture.get("trial",false)
	var goodbye = fixture.get("farewell",false)
	if mode=="manager" and career.Office.idle(career) or mode=="player" and career.Contract.unattached(career) and fixture.is_empty():
		hub()
		return
	# The days before a match are over when it begins.
	if mode=="player" and not trial and not goodbye: career.Week.finish(career,fixture if not fixture.get("academy",false) else {})
	if mode=="player" and not young and not national and not academy and not goodbye and not career.match_plan().minutes:
		global_ui.absent(self)
		return
	interval_seen = false
	drill = mode=="practice" or mode.begins_with("practice ")
	drill_kind = mode.get_slice(" ",1) if " " in mode else "crossing"
	if drill:
		mode = "quick"
	match_ids = selection.sides.duplicate()
	if mode!="quick":
		match_ids = [career.kit_id(fixture.get("free",career.club_id)),career.kit_id(career.opponent_id())]
	if not fixture.is_empty(): match_ids[1] = fixture.id
	home_name = selection.name_for(match_ids[0])
	rival = selection.name_for(match_ids[1])
	if goodbye:
		match_ids[0] = fixture.home_id
		home_name = fixture.home
		rival = fixture.opponent
	if national:
		match_ids[0] = fixture.home_id
		home_name = fixture.country
		rival = fixture.opponent
	if is_instance_valid(game): game.queue_free()
	if drill:
		var played = preload("res://career/drills.gd").GAMES
		game = played[drill_kind].new() if played.has(drill_kind) else preload("res://game/crossing_drill.gd").new() if drill_kind=="crossing" else preload("res://game/set_piece_drill.gd").new()
		if drill_kind in ["free","penalty","corner"]: game.job = drill_kind
		game.session_complete.connect(drill_results)
	else:
		game = preload("res://game/match.gd").new()
	if not drill: game.duration_seconds = options.LENGTHS[options.length]*60.0
	game.configure("player" if drill and "phase" in game else mode,70 if mode=="quick" else career.skill,0 if mode=="quick" else career.tactic)
	if mode!="quick":
		if fixture.is_empty(): game.lineup = career.match_squads().duplicate(true)
	elif drill: drills_ui.cast(self,game,drill_kind)
	else:
		# Exhibitions field each club's opening eleven, so names, faces and
		# abilities match the squad shown on the selection page.
		for id in match_ids: game.lineup.append_array(selection.opening(id).players.slice(0,11).duplicate(true))
	var away = mode!="quick" and career.fixtures()[0][0]!=career.club_id
	if not fixture.is_empty():
		away = fixture.away
		if fixture.has("free"):
			# A free agent plays with the hopefuls against the club's first team.
			var host: int = fixture.free
			game.lineup = career.Contract.trial_side(career,host)+career.rosters[host].slice(0,11).duplicate(true)
			home_name = "Triallists"
			rival = career.CLUBS[host]
		elif trial:
			# The pro joins the academy side against the first team, whose number
			# ten is taken by a reserve.
			var first_team = career.squad().slice(0,11)
			first_team[9] = career.squad()[14]
			if career.Keeper.mine(career):
				first_team[9] = career.squad()[0]
				first_team[0] = career.squad()[11]
			game.lineup = Academy.side(career,career.club_id)+first_team.duplicate(true)
			home_name = "Academy XI"
			rival = "First team"
		elif young: game.lineup = Youth.sides(career,fixture)
		elif goodbye: game.lineup = career.Farewell.sides(career,fixture)
		elif academy:
			game.lineup = Academy.side(career,career.club_id)+Academy.side(career,fixture.other)
		elif national:
			var cups = preload("res://career/cups.gd")
			var youth = fixture.get("youth",false)
			game.lineup = cups.national_side(career,home_name,true,youth)+cups.national_side(career,rival,false,youth)
		else:
			game.lineup = (career.Roles.eleven(career)+fixture.roster.slice(0,11)).duplicate(true)
	# Good form and fresh legs, see career/sharpness.gd.
	if mode=="player" and not drill and game.lineup.size()==22 and game.lineup[game.STAR].get("id",-1)==career.squad()[9].id:
		var lift = career.Sharpness.boost(career)
		game.lineup[game.STAR] = career.Sharpness.lifted(game.lineup[game.STAR],lift)
		game.rating = minf(99,game.rating+lift)
		game.set_meta("lift",lift)
	var resting = [[],[]]	# numbers a club has given away for good
	if mode!="quick" and not national and not drill:
		for side in 2: if side==0 or match_ids[1]!=match_ids[0]: resting[side] = career.Farewell.resting(career,match_ids[side])
	preload("res://career/registrations.gd").shirts(game.lineup,mode=="player" or drill and game.STAR==9,resting)
	if not drill: career.Keeper.board(game)
	if drill: pass	# the bibs are on
	elif away:
		game.kits = Kits.pair(match_ids[1],match_ids[0])
		game.kits.reverse()
	else:
		game.kits = Kits.pair(match_ids[0],match_ids[1])
	if goodbye: game.kits = farewell_ui.kits(self,fixture)
	if national:
		game.kits = Kits.separate(Kits.national(rival if away else home_name),Kits.national(home_name if away else rival))
		if away: game.kits.reverse()
	game.set_meta("host",rival if away else home_name)
	game.set_meta("host_side",1 if away else 0)
	game.set_meta("stage",matchday.round_label(self,mode))
	if not national and not drill:
		var host_id = match_ids[int(away)]
		var host_name = career.CLUBS[fixture.get("free",career.club_id)] if trial else rival if away else home_name
		if fixture.get("ground","")!="":
			# A final on neutral ground.
			host_id = career.Universe.keys.find(fixture.ground)
			host_name = selection.name_for(host_id)
		game.set_meta("ground_profile",preload("res://world/grounds.gd").profile(career.Universe.keys[host_id],host_name,academy))
		game.set_meta("home_colour",Kits.strip(host_id if fixture.get("ground","")=="" else match_ids[0],0).shirt)
	if mode!="quick" and not drill and not national: game.set_meta("stand",career.Farewell.stand(career,match_ids[int(away)] if fixture.get("ground","")=="" else -1))
	if fixture.get("arena","")!="":
		var arena = preload("res://world/grounds.gd").profile("",fixture.arena)
		arena.name = fixture.arena
		if national: arena.style = 4 if "World Cup" in fixture.key or "Olympic" in fixture.key or fixture.get("summer",false) else 2
		game.set_meta("ground_profile",arena)
		game.set_meta("home_colour",game.kits[1 if away else 0].shirt)
	game.knockout = fixture.decider if young else fixture.get("cup",false) or not fixture.is_empty() and not academy and not fixture.get("youth",false) and fixture.get("decider",true)
	game.carry = fixture.get("carry",[0,0]).duplicate()
	game.finished.connect(result)
	game.melting.connect(func(): matchday.melt(self))
	game.cutting.connect(func(seconds,side): matchday.sweep(self,seconds,side))
	if mode!="quick" and fixture.is_empty(): game.risk = career.Medical.level
	if not drill:
		game.scene_ready.connect(keep_chance)
		reel = {}
		since_replay = 99.0
		breather = 0.0
		if national:
			for side in 2: game.set_style(side,Styles.nation([home_name,rival][side]))
		else:
			# Youth sides copy the first team.
			for side in 2: game.set_style(side,style_of(match_ids[side]),career.WingPlay.of(career) if side==0 and mode!="quick" and not trial and not goodbye else {})
	_benches(mode,fixture,trial or national or academy or young or goodbye or drill)
	game.set_meta("weather",sky_for(mode,fixture))
	game.set_meta("hint",not drill)
	add_child(game)
	options.apply(self)
	if trial:
		game.minute = 60
		game.second_half = true
		interval_seen = true
		for line in game.stats: line.minutes = 30
		game.say("Trial   •   2 saves or nothing conceded" if game.STAR==0 else "Trial   •   5 passes, 2 stops or a goal contribution",4.0)
	if fixture.get("senior",false) and fixture.minutes<90:
		var team = Nations.eleven(career,fixture.country)
		career.Selection.enter(career,game,{"role":"Substitute","minutes":fixture.minutes},team[9],Nations.quality(career,fixture.country)-Nations.quality(career,fixture.opponent))
	game.friendly = goodbye
	if mode=="player" and not national and not academy and not goodbye:
		career.Selection.enter(career,game,career.match_plan())
		if fixture.is_empty(): game.sets.assign(preload("res://career/duties.gd").order(career),career.squad()[9].id)
		if fixture.is_empty():
			ChallengeUI.Rules.start(game.stats[game.STAR],career.Roles.today(career),absi(hash([career.season,career.week,"job"]))%12 if career.week>1 else 0)
			if game.second_half: game.say("Check your match objectives",3.0)
		interval_seen = game.second_half
	desk.hurry()
	if not drill and mode!="quick":
		var man = preload("res://game/photographer.gd").new()
		game.add_child(man)
		man.setup(game)
	if not drill and not trial and game.get_child(0).quality>0:
		# Two people in suits in front of the dugouts.
		var bosses = preload("res://world/managers.gd").new()
		game.add_child(bosses)
		var names = [home_name,rival]
		if mode=="manager": names[0] = career.manager_name if career.manager_name!="" else home_name
		bosses.setup(game,names,preload("res://world/suit.gd").SETS[career.Office.of(career).suit][1].merged({"cut":0}) if mode=="manager" else {})
	if not drill:
		var star = mode=="player" and career.Life.active(career) and not national and not academy and not trial
		game.lead_out(star and (career.Life.captain(career) or goodbye))
		if star:
			var life = career.Life.of(career)
			game.bond = career.Life.bond(career)
			if career.Story.close(career,"friend"): game.friend = game.lineup.slice(0,11).find_custom(func(q): return q.id==career.Story.of(career).friend)
			var bye = career.Story.leaving(career) or goodbye
			if goodbye: game.bond = 1.0
			var cloth = career.Saga.cloth(career) if not bye else ""
			var standing = career.Legend.level(career)
			if (life.fans>=75 or standing>=2 or bye or life.fans>=45 and cloth!="") and not away and (goodbye or fixture.get("ground","")==""):
				var pro = career.squad()[9]
				game.get_child(0).banner(cloth if cloth!="" else (("THANK YOU  %s" if bye else str(pro.get("shirt",pro.number))+"  %s")%preload("res://career/feed.gd").surname(pro.name)).to_upper(),game.kits[0].shirt,preload("res://world/athlete_look.gd").ink(game.kits[0].shirt,game.kits[0].trim))
	matchday.honour(self,mode,away or national or academy or trial or goodbye or fixture.get("ground","")!="")
	if mode=="player" and not drill:
		if career.Roles.active(career): game.places.begin(career.squad()[9],game.lineup[game.STAR].position)
		game.perks = career.Skills.perks(career)
		if career.Flair.active(career) and career.squad()[9].position!="GK": game.tricks.know(game.STAR,career.Flair.mine(career))
		# Tired legs are tired from the first minute.
		game.fresh = clampf(.78+(career.fitness-45)*.0045,.78,1.0)
		if goodbye: game.fresh = 1.0
		game.energy[game.STAR] = game.fresh
		if fixture.is_empty() and career.Farewell.last_home(career):
			game.set_meta("last_home",true)
			game.get_child(0).tifo(1.0)
	if mode=="manager": game.sets.assign(preload("res://career/duties.gd").order(career))
	walkout.places = []
	story = matchday.story(self)
	game.box.story = story
	game.audio.host = game.get_meta("host_side",0)
	game.audio.derby = story.get("heat",0)>=2 or story.get("stakes","") in ["final","title"]
	game.audio.size = clampf(game.get_child(0).attendance/14000.0,.12,1.0)
	if show_intro and drill: drills_ui.intro(self)
	elif show_intro:
		if not cinema.before(self,func(): matchday.arrive(self)): matchday.arrive(self)
	else: hud()

## Who sits on the benches. Matches of youth and national teams are played by eleven.
func _benches(mode,fixture,none):
	if none or fixture.has("free") or game.lineup.size()!=22: return
	if mode=="quick":
		for side in 2: game.changes.bench(side,selection.opening(match_ids[side]).players,true)
		return
	game.changes.bench(0,career.Medical.arranged(career,career.club_id),mode=="player")
	game.changes.bench(1,career.Medical.arranged(career,career.opponent_id()) if fixture.is_empty() else fixture.get("roster",[]),true)

func drill_results(_completed,_scored):
	drills_ui.finish(self)

func retry_drill():
	game.queue_free()
	start_game("practice" if drill_kind=="crossing" else "practice "+drill_kind)

var story := {}	# what this match is about, see matchday.story
var caption
var walkout = preload("res://ui/walkout.gd").new()
var interview = preload("res://ui/interview.gd").new()
var life_ui = preload("res://ui/life.gd").new()
var office_ui = preload("res://ui/office.gd").new()
var story_ui = preload("res://ui/story.gd").new()
var week_ui = preload("res://ui/week.gd").new()
var agenda_ui = preload("res://ui/agenda.gd").new()
var positions_ui = preload("res://ui/positions.gd").new()
var onward_ui = preload("res://ui/onward.gd").new()
var cinema = preload("res://ui/cinema.gd").new()
var drills_ui = preload("res://ui/drills.gd").new()
var moves_ui = preload("res://ui/moves.gd").new()
var farewell_ui = preload("res://ui/farewell.gd").new()
var ceremony = preload("res://ui/ceremony.gd").new()
var open_match = preload("res://ui/open_match.gd").new()
var contest_ui = preload("res://ui/contest.gd").new()
var classics_ui = preload("res://ui/classics.gd").new()
var buttons_ui = preload("res://ui/buttons.gd").new()
var match_angle := 0
var tour_time := 0.0
var tour_button: Button

func preview_match():
	matchday.preview(self)

func next_angle():
	matchday.next_angle(self)

func begin_play():
	game.cursor.visible = true
	game.update_camera(1.0)


const SCORE_NAMES = {
	"AFC Bournemouth":"BOU","FC Bayern München":"BAY","Borussia Dortmund":"BVB",
	"Manchester City FC":"MCI","Manchester United FC":"MUN","Brighton & Hove Albion FC":"BHA",
	"FC Internazionale Milano":"INT","AC Milan":"MIL","Paris Saint-Germain FC":"PSG",
	"FC Barcelona":"BAR","Tottenham Hotspur FC":"TOT","Nottingham Forest FC":"NFO",
	"Atlético de Madrid":"ATM","Athletic Club":"ATH","RSC Anderlecht":"AND"
}

func score_codes(left:String,right:String) -> Array:
	var codes = []
	for club_name in [left,right]:
		var words = club_name.to_upper().split(" ",false)
		var code = words[0].left(3)
		if words.size()>1 and words[0] in ["REAL","FC","AC","AS","SC","SV","RC","RSC","AFC","CF","SSC","CA","CD","FK","SK","1.","VFL","VFB","TSV","UD"]:
			code = words[1].left(3)
		if code.length()<3: code = club_name.replace(" ","").left(3).to_upper()
		if club_name.begins_with("Real Madrid"): code = "RMA"
		if club_name.begins_with("Real Sociedad"): code = "RSO"
		codes.append(SCORE_NAMES.get(club_name,code))
	if codes[0]==codes[1]:
		for i in 2:
			var words = [left,right][i].to_upper().split(" ",false)
			if words.size()>1: codes[i]=words[0].left(1)+words[1].left(2)
	if codes[0]==codes[1]: codes[1]=codes[1].left(2)+("1" if codes[0].ends_with("2") else "2")
	return codes

func hud():
	matchday.hud(self)

func _process(delta):
	if page=="preview": matchday.tour(self,delta)
	if page=="walkout":
		walkout.tick(self,delta)
		return
	if page=="ceremony":
		ceremony.tick(self,delta)
		return
	if page=="interview": interview.tick(self,delta)
	if page=="onward": onward_ui.tick(self,delta)
	if page=="gala": gala_ui.tick(self,delta)
	if page=="cinema": cinema.tick(self,delta)
	if page=="paper": paper.tick(self,delta)
	if page in ["article","photo"]: news_ui.tick(self,delta)
	if page=="life": life_ui.tick(self,delta)
	if page=="goodbye": farewell_ui.tick(self,delta)
	if is_instance_valid(game) and game.get("box"): game.box.hushed = page not in MATCH_PAGES and not (page=="pause" and game.message=="Half time")
	if page=="kick":
		shootout.tick(self,delta)
		return
	pad.tick(self,delta)
	if page=="ahead":
		ahead_ui.tick(self,delta)
		return
	if page == "replay":
		if Input.is_action_just_pressed("camera"): game.rig.cycle(game)
		reel_age += delta
		var skip = automatic and reel_age>.3 and (Input.is_action_just_pressed("pass_ball") or Input.is_action_just_pressed("ui_accept"))
		if skip or not game.rig.playback(game,delta):
			stop_replay()
		else:
			replay_bar.size.x = 1732*game.rig.progress()

	if page == "match":
		if breather>0:
			breather -= delta
			if breather<=0: game.process_mode = Node.PROCESS_MODE_INHERIT
		if show_chance(delta): return
		if game.second_half and game.message=="Half time" and not interval_seen:
			interval_seen = true
			var rest = func():
				pause()
				game.box.interval()
			if cup_fixture.has("open") or not cinema.half(self,rest): rest.call()
			return
		matchday.tick(self,delta)
		if game.get("ahead")!=null and game.ahead.moments:
			ahead_ui.watch(self,delta)
			if page!="match": return
		# The board goes up in the farewell match, when the ball is at somebody's feet.
		if cup_fixture.get("farewell",false) and game.minute>=career.Farewell.LEAVE and game.possession>=0 and game.delay<=0 and not game.over:
			farewell_ui.depart(self)
			return

func _input(event):
	Prompts.watch(event,get_tree())
	if page=="buttons" and buttons_ui.take(self,event):
		get_viewport().set_input_as_handled()
		return
	if step_tab(event):
		get_viewport().set_input_as_handled()
		return
	if pad.handle(self,event):
		get_viewport().set_input_as_handled()
		return
	if page=="walkout" and walkout.clock>.4 and (event.is_action_pressed("ui_accept") or event.is_action_pressed("pass_ball")):
		walkout.finish(self)
		get_viewport().set_input_as_handled()
		return
	if page=="ceremony" and ceremony.clock>.8 and (event.is_action_pressed("ui_accept") or event.is_action_pressed("pass_ball")):
		ceremony.finish(self)
		get_viewport().set_input_as_handled()
		return
	if page=="goodbye" and farewell_ui.asking=="" and (event.is_action_pressed("ui_accept") or event.is_action_pressed("pass_ball")):
		farewell_ui.next(self)
		get_viewport().set_input_as_handled()
		return
	var back = event is InputEventJoypadButton and event.button_index==JOY_BUTTON_B and event.pressed and page!="match"
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F11:
		options.change(self,"fullscreen",page=="settings")
	if back or event.is_action_pressed("pause_game") or event.is_action_pressed("ui_cancel"):
		match page:
			"match":
				if event.is_action_pressed("pause_game"):
					pause()
			"pause": hud()
			"ahead": ahead_ui.leave(self)
			"walkout": walkout.finish(self)
			"ceremony": ceremony.finish(self)
			"interview": interview.next(self)
			"paper": paper.finish(self)
			"article","photo": news_ui.back(self)
			"news": hub()
			"life": life_ui.back(self)
			"preview","drill","practice_results": leave()
			"lineups","wardrobe": preview_match()
			"guide":
				if game: pause()
				else: title()
			"hub","error","saves": title()
			"registered","leagues": selection.panel(self)
			"select":
				if selection.kind=="quick" or career.slots(selection.kind).is_empty(): title()
				else: selection.choose(self,selection.kind)
			"academy_sub": academy_ui.show(self)
			"youth": youth_ui.back(self)
			"nations": nations_ui.back(self)
			"summer","awards": hub()
			"story": story_ui.back(self)
			"week": week_ui.back(self)
			"agenda": agenda_ui.back(self)
			"moment": story_ui.later(self)
			"farewell","testimonial": title()
			"goodbye": farewell_ui.skip(self)
			"office":
				if career.Office.idle(career): title()
				else: hub()
			"gala": gala_ui.finish(self)
			"cinema": cinema.skip(self)
			"academy","club","legacy","formation","tables","global","tactics": hub()
			"offer": club_ui.transfers(self)
			"report": return_from_stats()
			"bench": pause()
			"duties": duties_ui.way_back.call()
			"wings": tactics()
			"training","drills": drills_ui.back(self)
			"contest": contest_ui.back(self)
			"buttons": buttons_ui.back(self)
			"classics": classics_ui.back(self)
			"replay": stop_replay()
			"settings":
				if game: pause()
				else: title()
			"lineup": hub("Squad")
			"profile": creator.leave()
			"picker": picker.cancel()
			"launch": launch.done()
			"season": season_ui.back(self)
			"arrival": arrival_ui.back(self)
			"archive": hub("Records")
			"confirm": hub()
		get_viewport().set_input_as_handled()

## Bumpers, or Q and E, open the neighbouring tab or step the focused value.
func step_tab(event) -> bool:
	if page in ["match","replay","kick"] or not event.is_pressed() or event.is_echo(): return false
	if canvas.get_viewport().gui_get_focus_owner() is LineEdit: return false
	var way = 0
	if event is InputEventJoypadButton: way = {JOY_BUTTON_LEFT_SHOULDER:-1,JOY_BUTTON_RIGHT_SHOULDER:1}.get(event.button_index,0)
	elif event is InputEventKey: way = {KEY_Q:-1,KEY_E:1}.get(event.physical_keycode,0)
	if way==0: return false
	if tabs.is_empty():
		var held = canvas.get_viewport().gui_get_focus_owner()
		if held==null or not held.get("nudge") is Callable or not held.nudge.is_valid(): return false
		held.nudge.call(way)
		return true
	for i in tabs.size():
		if tabs[i][1]:
			var next = i+way
			if next in range(tabs.size()) and tabs[next][0].is_valid():
				preload("res://game/audio.gd").menu(self)
				tabs[next][0].call()
			return true
	return false

func pause():
	breather = 0.0
	matchday.pause(self)

## Next play style for the side you run in this match.
func change_style(back=pause,label="Style"):
	var keys = Styles.ORDER
	game.set_style(0,keys[(keys.find(game.plan_keys[0])+1)%keys.size()])
	back.call()
	for item in canvas.get_children():
		if item is Button and item.text.begins_with(label):
			item.grab_focus()
			break

## How a club plays this season. A manager's own choice comes first.
func style_of(id) -> String:
	if id<0: return "balanced"
	if career.mode=="manager" and Kits.season==career.season and id==career.kit_id(career.club_id) and Styles.ALL.has(career.legacy.get("style")):
		return career.legacy.style
	return Styles.of(career.Universe.keys[id],Kits.season,Kits.fame(id))

func change_plan():
	game.strategy = (game.strategy+2)%3-1
	pause()
	# Keep keyboard focus on the setting while cycling.
	for item in canvas.get_children():
		if item is Button and "Tactics" in item.text:
			item.grab_focus()
			break

## From the result back to the career, past the reporters if they want something.
func depart():
	if talk.is_empty(): morning()
	else:
		var list = talk
		talk = []
		interview.open(self,list,morning)

## Great matches are in the newspapers the next morning.
func morning():
	var story_now = {} if match_round.is_empty() or options.interviews==2 else Newsroom.big(career,match_round[0],match_round[1])
	match_round = []
	if story_now.is_empty(): leave()
	else: paper.open(self,story_now,leave)

var match_round = []	# season and round of the match that was just played

var talk = []	# questions that wait after this match

func leave():
	talk = []
	var summer = cup_fixture.get("summer",false)
	var back = cup_fixture.get("back") if cup_fixture.has("open") else null
	cup_fixture = {}
	var quick = game.mode=="quick"
	game.queue_free()
	game = null
	if drill:
		drill = false
		drills_ui.leave(self)
		return
	if back is Callable: back.call(self)
	elif quick: title()
	elif summer: summer_ui.open(self)
	elif new_offer(): academy_ui.contract(self)
	else: hub()

## The first time a first team contract is ready, it is put on the table.
func new_offer() -> bool:
	if career.mode!="player" or not Academy.ready(career): return false
	var r = Academy.record(career)
	if r.get("shown",0)==career.season: return false
	r.shown = career.season
	career._save()
	return true

func _penalties():
	shootout = preload("res://game/shootout.gd").new()
	shootout.setup(game)
	game.box.flush()
	game.box.speak("shootout",{},5,.4,4)
	shootout.panel(self)

var growth := 0.0	# overall gained in the last match

func result(home,away,goals,assists):
	if page=="ahead": ahead_ui.close(self)
	if cup_fixture.has("open"):
		if not open_match.settle(self,home,away): return
		growth = 0.0
		talk = []
		match_round = []
		var cup = ceremony.earned(self,0)
		if cup.is_empty() or OS.has_environment("FE_TEST") and not OS.has_environment("FE_CEREMONY"): result_screen()
		else: ceremony.open(self,cup)
		return
	var before = career.skill if game.mode=="player" else 0.0
	var season = career.season
	match_round = [career.season,career.week]
	# A winner in the last minutes is something to talk about in the dressing room.
	var late = game.incidents.filter(func(e): return e.kind=="goal" and e.player<11 and e.second_half and e.minute>=87)
	if game.mode=="player" and home==away+1 and late.size()>0: career.set_meta("late",true)
	if not _settle(home,away,goals,assists): return
	if game.mode=="player" and not drill and not cup_fixture.get("farewell",false) and game.STAR!=0 and career.Flair.active(career):
		career.Flair.after(career,game.stats[game.STAR])
		career._save()
	if game.mode=="player" and not drill and not cup_fixture.get("farewell",false): Awards.goal(career,game.strikes,rival,season)
	_print_pictures()
	growth = career.skill-before if game.mode=="player" else 0.0
	var won = ceremony.earned(self,season)
	talk = []
	var abroad = cup_fixture.get("senior",false)	# a match for the country
	if game.mode=="player" and career.Life.active(career) and (cup_fixture.is_empty() or cup_fixture.has("tour") or abroad):
		var facts = Nations.facts(career,cup_fixture) if abroad else career.Life.of(career).get("last",{}).duplicate()
		facts.title = won.get("kind","")=="league"
		talk = preload("res://career/press.gd").due(career,facts,options.interviews)
	var quiet = OS.has_environment("FE_TEST") and not OS.has_environment("FE_CEREMONY")
	if won.is_empty() and game.has_meta("last_home") and not quiet: farewell_ui.play(self,"home",result_screen)
	elif won.is_empty() or quiet: result_screen()
	else: ceremony.open(self,won)

## The photographers hand in their pictures.
func _print_pictures():
	var man = game.get_node_or_null("Photographer")
	if man==null or game.mode=="quick" or drill:
		match_round = []
		return
	var shots = man.harvest()
	for shot in shots:
		if shot.i>=0 and game.lineup.size()==22:
			shot.who = game.lineup[shot.i].id
			shot.name = game.lineup[shot.i].name
			shot.club = home_name if shot.i<11 else rival
	var rows = Album.store(career,shots,{"season":match_round[0],"week":match_round[1],"match":"%s %d–%d %s"%[home_name,game.home,game.away,rival]})
	for i in rows.size(): desk.keep("file:"+Album.path(career,rows[i].file),shots[i].image.duplicate())
	Newsroom.illustrate(career,rows,match_round[0],match_round[1])
	preload("res://career/feed.gd").illustrate(career,rows,match_round[0],match_round[1])
	Awards.photograph(career,rows,match_round[0])
	if rows.size(): career._save()

## The lift itself, taken after everything else had been handed in.
func _trophy_picture():
	var man = game.get_node_or_null("Photographer")
	if man==null or match_round.is_empty(): return
	var shots = man.roll.filter(func(p): return p.kind=="trophy")
	if shots.is_empty(): return
	var shot = shots.back()
	if game.lineup.size()==22: shot.merge({"who":game.lineup[shot.i].id,"name":game.lineup[shot.i].name,"club":home_name},true)
	var row = Album.store(career,[shot],{"season":match_round[0],"week":match_round[1],"match":"%s %d–%d %s"%[home_name,game.home,game.away,rival]})[0]
	desk.keep("file:"+Album.path(career,row.file),shot.image.duplicate())
	Newsroom.crown(career,row,match_round[0],match_round[1])
	career._save()

## Books a finished match. False while it is not decided or already counted.
func _settle(home,away,goals,assists) -> bool:
	if cup_fixture.get("farewell",false):
		if cup_fixture.get("booked",false): return false
		cup_fixture.booked = true
		game.performance(game.STAR)
		career.Farewell.book(career,cup_fixture,home,away,game.stats[game.STAR],farewell_ui.crowd(self),farewell_ui.said)
	elif cup_fixture.get("academy",false) or cup_fixture.get("youth",false):
		if cup_fixture.get("recorded",false): return false
		if cup_fixture.get("cup",false) and home==away and shootout==null:
			_penalties()
			return false
		cup_fixture.recorded = true
		if cup_fixture.get("youth",false):
			game.performance(game.STAR)
			career.learn(game.stats[game.STAR])
			preload("res://career/cups.gd").youth_fixture(career,[home,away,goals,assists])
			career._save()
		elif cup_fixture.has("free"):
			game.performance(game.STAR)
			career.Contract.trial_result(career,cup_fixture.free,game.stats[game.STAR])
		elif cup_fixture.get("trial",false):
			Academy.trial_result(career,game.stats[game.STAR])
		elif cup_fixture.cup:
			Academy.resolve_cup(career,[home,away,goals,assists,career.Keeper.ledger(game)],shootout.scores if shootout else [])
			career._save()
		else:
			career.simulate([home,away,goals,assists,career.Keeper.ledger(game)])
	elif cup_fixture.has("young"):
		if cup_fixture.get("booked",false): return false
		if cup_fixture.decider and home==away and shootout==null:
			_penalties()
			return false
		cup_fixture.booked = true
		game.performance(game.STAR)
		Youth.book(career,cup_fixture,[home,away,goals,assists],shootout.scores if shootout else [],game)
		if cup_fixture.decider:
			var kicks = shootout.scores if shootout else [0,0]
			cup_fixture.winner = home_name if home+kicks[0]>away+kicks[1] else rival
		career._save()
	elif cup_fixture.has("tour"):
		if cup_fixture.get("booked",false): return false
		if cup_fixture.decider and home+cup_fixture.carry[0]==away+cup_fixture.carry[1] and shootout==null:
			_penalties()
			return false
		cup_fixture.booked = true
		game.performance(game.STAR)
		career.learn(game.stats[game.STAR])
		var Tour = preload("res://career/tournaments.gd")
		Tour.book(career,cup_fixture,[home,away,goals,assists],shootout.scores if shootout else [],game)
		if cup_fixture.decider:
			var kicks = shootout.scores if shootout else [0,0]
			cup_fixture.winner = home_name if home+cup_fixture.carry[0]+kicks[0]>away+cup_fixture.carry[1]+kicks[1] else rival
		career._save()
	elif not cup_fixture.is_empty():
		if cup_fixture.has("winner"): return false
		if home==away and shootout==null:
			_penalties()
			return false
		game.performance(game.STAR)
		career.learn(game.stats[game.STAR])
		var cup = career.cups[career.season][cup_fixture.key]
		preload("res://career/cups.gd").resolve(career,cup_fixture.key,cup,[home,away,goals,assists],shootout.scores if shootout else [])
		for row in cup.games:
			if home_name in row.slice(0,2) and rival in row.slice(0,2): cup_fixture.winner = row[4]
		career._save()
	elif game.mode!="quick":
		career.advance(home,away,goals,assists,career.Keeper.ledger(game))
	return true

func result_screen():
	if shootout and shootout.kept>0 and career.Keeper.mine(career) and not cup_fixture.get("counted",false):
		cup_fixture.counted = true
		career.Keeper.shot_out(career,shootout.kept)
	matchday.result(self)

func lineup_screen(slot=-1):
	clear("lineup")
	header("Starting XI    /    Choose a starter, then a reserve")
	var squad = career.squad()
	var kit = club_kit()
	panel(94,214,1050,734,"Starters",TACTICS[career.tactic+1]+"   •   4–3–3")
	panel(1162,214,664,734,"Reserves","%.1f squad rating"%career.skill)
	var focus
	for i in 18:
		var p = squad[i]
		if i<11:
			var b = lineup_row(p,kit,112,270+i*60,1014,lineup_screen.bind(i),p.rating)
			b.chosen = slot==i
		else:
			var b = lineup_row(p,kit,1180,270+(i-11)*76,628,replace_player.bind(slot,i),p.rating,"rating",70)
			b.disabled = slot==-1 or (slot==0)!=(i==11) or career.Medical.out(p)
			if not b.disabled and not focus: focus = b
	if focus:
		focus.grab_focus()
	button("Back to squad",866,hub.bind("Squad"),1180,306,66)
	button("Medical room",866,medical_ui.open.bind(self,lineup_screen),1502,306,66).mark = "heart"

func replace_player(slot,reserve):
	career.select_starter(slot,reserve)
	lineup_screen()

var creator = preload("res://ui/creator.gd").new()
var picker = preload("res://ui/picker.gd").new()

func profile(new_player=false):
	creator.open(self,new_player)

func text_input(value,x,y,w):
	var field = LineEdit.new()
	field.max_length = 18
	field.text = value
	field.add_theme_font_override("font",Style.UI)
	field.add_theme_font_size_override("font_size",32)
	field.add_theme_color_override("font_color",PAPER)
	field.add_theme_color_override("caret_color",LIME)
	field.add_theme_color_override("selection_color",Color(LIME,.35))
	for state in [["normal",Color("7ea6ea80"),2],["focus",LIME,3]]:
		var box = StyleBoxFlat.new()
		box.bg_color = Style.blue("0a2149")
		box.border_color = state[1]
		box.set_border_width_all(state[2])
		box.content_margin_left = 20
		box.content_margin_right = 14
		field.add_theme_stylebox_override(state[0],box)
	return put(field,x,y,w,62)

func archive_screen(round_index=-1):
	clear("archive")
	var count = career.CLUBS.size()/2
	var total = career.archive.size()/count
	if round_index<0:
		round_index = total-1
	header("League archive    /    "+career.Universe.titles[career.league_id])
	if total==0:
		panel(94,214,1732,698,"No results yet")
		home.type(self,"Complete a round to see the results.",122,290,30,1500,DIM)
	else:
		var start = round_index*count
		var record = career.archive[start]
		panel(94,214,1732,698,"Season %d   •   Round %d"%[record[0],record[1]],"%d of %d rounds played"%[round_index+1,total])
		var step = mini(102,626/count)
		paint(312,276,1296,630,func(s):
			for i in count: home._score_row(self,s,career,career.archive[start+i],i*step,step,1296))
		if round_index>0:
			button("Previous round",930,archive_screen.bind(round_index-1),442,420,72)
		if round_index<total-1:
			button("Next round",930,archive_screen.bind(round_index+1),880,420,72)
	button("Back to records",930,hub.bind("Records"),94,330,72)

func show_stats():
	last_screen = page
	if game.mode=="player": reports.mine(self)
	else: reports.panel(self)

func return_from_stats():
	if last_screen=="result": result_screen()
	else: pause()

func start_replay():
	automatic = false
	if not game.rig.start_replay(game):
		label("Play a few seconds to record a replay.",716,924,25,DIM,400)
		return
	matchday.replay(self)

func stop_replay():
	game.rig.stop_replay(game)
	if not automatic:
		pause()
		return
	automatic = false
	since_replay = 0.0
	game.box.replay_over()
	matchday.sweep(self,0.0)
	hud()
	hint_time = 0.0
	# A moment to find your player again before the ball is live.
	game.process_mode = Node.PROCESS_MODE_DISABLED
	breather = .4

## The match reports goals, big saves and near misses. Goals are shown at once,
## everything else as soon as the ball is dead or in the goalkeeper's hands.
func keep_chance(kind,span):
	if drill or options.replays==2 or (options.replays==1 and kind!="goal"): return
	if kind!="goal" and since_replay<12: return
	reel = game.rig.clip(span)
	reel.kind = kind
	reel.shooter = game.last_touch if kind=="goal" else game.last_shot
	reel_age = 0.0

func show_chance(delta) -> bool:
	since_replay += delta
	if reel.is_empty(): return false
	reel_age += delta
	if reel.kind!="goal" and not (game.idle() or game.keeper_holds()):
		if reel_age>12: reel = {}
		return false
	if game.over or not game.rig.playable(reel):
		reel = {}
		return false
	# The wipe first, the picture changes behind it.
	if not reel.has("wipe"):
		reel.wipe = 0.0 if OS.has_environment("FE_TEST") else .19
		if reel.wipe > 0: matchday.sweep(self,.18,reel.shooter/11 if reel.kind=="goal" else -1)
	reel.wipe -= delta
	if reel.wipe > 0: return false
	var shown = reel
	reel = {}
	var last = shown.frames.size()-1
	var tail = maxi(0,last-62)
	# Goals get a second look from behind the net in slow motion.
	var passes = [[4,0,last,.85],[3,tail,last,.42]] if shown.kind=="goal" else [[3,0,last,.55]] if shown.kind=="save" else [[4 if randf()<.4 else 3,0,last,.6]]
	if not game.rig.start_replay(game,shown,passes): return false
	automatic = true
	reel_age = 0.0
	game.box.replay(shown.kind=="goal")
	game.process_mode = Node.PROCESS_MODE_DISABLED
	matchday.replay(self,shown)
	return true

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
const CAREER_PAGES = ["academy","academy_sub","hub","tables","club","legacy","formation","global","offer","lineup","archive"]
const TACTICS = ["Contain","Balanced","Attack"]
const GUIDE = [
	["Move and aim","W A S D   /   Arrows","Left stick"],
	["Sprint","Shift","RB"],
	["Pass or request","J","A"],
	["Driven pass","Shift + J","RB + A"],
	["Through ball / tackle","Space","Y"],
	["Cross or loft / slide tackle","L","X"],
	["Lofted through ball","Q + L","LB + X"],
	["Shoot","K","B"],
	["Power shot","Shift + K","RB + B"],
	["Finesse shot","Ctrl + K","LT + B"],
	["Chip","Q + K","LB + B"],
	["Shield or jockey","Ctrl","LT"],
	["Switch player","Q","LB"],
	["Change camera","C","View"],
	["Pause","Esc","Start"]
]
var club_ui = preload("res://ui/club.gd").new()
var legacy_ui = preload("res://ui/legacy.gd").new()
var options = preload("res://ui/settings.gd").new()
var home_name = "Northport FC"
var reports = preload("res://ui/report.gd").new()
var last_screen = "pause"
var replay_bar: ColorRect
var interval_seen := false
var career = preload("res://career/career.gd").new()
const Kits = preload("res://game/kits.gd")
var global_ui = preload("res://ui/global.gd").new()
var selection = preload("res://ui/selection.gd").new()
var match_ids = [36,37]

func club_kit():
	var id = career.kit_id(career.club_id)
	return Kits.pair(id,id+1)[0]

var pad = preload("res://ui/pad.gd").new()
var faces = preload("res://ui/faces.gd").new()
# Callbacks for the tab strip on screen, each with whether it is the open one.
var tabs := []
var formation = preload("res://ui/formation.gd").new()
const Academy = preload("res://career/academy.gd")
const LeagueStyle = preload("res://ui/league_style.gd")
const ChallengeUI = preload("res://ui/challenge.gd")
var academy_ui = preload("res://ui/academy.gd").new()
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
var drill := false
# On-pitch display. ui/matchday.gd fills these in and keeps them up to date.
var notice: Control
var bar: ColorRect
var radar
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
var identity: LineEdit

func _ready():
	preload("res://game/controls.gd").install()
	RenderingServer.set_default_clear_color(Color("050f24"))
	var layer = CanvasLayer.new()
	add_child(layer)
	add_child(faces)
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
		else: Style.rating(s,Rect2(w-88,(h-38)*.5,70,38),value,Color.TRANSPARENT,30))
	follow_faces(b)
	return b

## Redraws a node whenever another portrait is finished. The connection ends
## with the node.
func follow_faces(node):
	faces.ready_for.connect(node.queue_redraw.unbind(1))

const HOUSE_PAGES = ["title","select","saves","leagues","registered","guide","settings"]

## Recolours the interface for a league, a tournament or, when empty, the house.
func wear(palette):
	brand = palette
	Style.theme(palette)

func clear(next):
	pad.reset()
	tabs = []
	var moved = next!=page
	page = next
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

func guide(back):
	clear("guide")
	header("Controls    /    Keyboard and controller")
	for half in 2:
		var x = 94+half*874
		var rows = GUIDE.slice(half*8,half*8+8)
		panel(x,214,858,698)
		paint(x,214,858,698,func(s):
			Style.text(s,"ACTION",Rect2(30,16,300,34),22,Style.MUTE)
			Style.text(s,"KEYBOARD",Rect2(330,16,240,34),22,Style.MUTE)
			Style.text(s,"CONTROLLER",Rect2(640,16,190,34),22,Style.MUTE)
			s.draw_rect(Rect2(24,54,810,2),Color(Style.LINE,.35))
			for i in rows.size():
				var y = 62+i*78
				if i%2==0: s.draw_rect(Rect2(18,y,822,74),Color("ffffff0c"))
				Style.text(s,rows[i][0],Rect2(30,y,292,74),28,PAPER)
				_combo(s,rows[i][1],Vector2(330,y+19),true)
				_combo(s,rows[i][2],Vector2(640,y+19)))
	button("Back",930,back,94,330,72)

## Draws a key combination such as "Shift + J" or "LB + X".
func _combo(s,value,at,plain=false):
	var glyphs = {"Left stick":"LS","Start":"START","View":"VIEW"}
	for choice in value.split("   /   "):
		if choice!=value.get_slice("   /   ",0):
			at.x += Style.text(s,"or",Rect2(at.x+6,at.y,40,36),24,DIM)+18
		var keys = choice.split(" + ") if "+" in choice else choice.split(" ") if choice.length()==7 and choice[1]==" " else PackedStringArray([choice])
		for i in keys.size():
			if i>0 and "+" in choice: at.x += Style.text(s,"+",Rect2(at.x+3,at.y,20,36),26,DIM)+9
			at.x += Style.glyph(s,glyphs.get(keys[i],keys[i]),at,36,plain)+4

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

func hub(tab="Central"):
	if tab=="Squad":
		formation.show_panel(self)
		return
	home.dashboard(self,tab)

func confirm_reset():
	selection.choose(self,career.mode)

func simulate():
	var youth = Academy.active(career)
	career.simulate()
	if youth: academy_ui.review(self)
	else: hub("Results")

func train():
	career.train()
	hub()

func tactics():
	career.set_tactic((career.tactic+2)%3-1)
	hub()

var shootout
var cup_fixture = {}
func start_game(mode,show_intro=false,fixture={}):
	wardrobe.reset()
	shootout = null
	cup_fixture = fixture
	var national = fixture.has("country")
	var academy = fixture.get("academy",false)
	var trial = fixture.get("trial",false)
	if mode=="player" and not national and not academy and not career.match_plan().minutes:
		global_ui.absent(self)
		return
	interval_seen = false
	drill = mode=="practice"
	if drill:
		mode = "quick"
	match_ids = selection.sides.duplicate()
	if mode!="quick":
		match_ids = [career.kit_id(career.club_id),career.kit_id(career.opponent_id())]
	if not fixture.is_empty(): match_ids[1] = fixture.id
	home_name = selection.name_for(match_ids[0])
	rival = selection.name_for(match_ids[1])
	if national:
		match_ids[0] = fixture.home_id
		home_name = fixture.country
		rival = fixture.opponent
	if drill:
		game = preload("res://game/crossing_drill.gd").new()
		game.session_complete.connect(drill_results)
	else:
		game = preload("res://game/match.gd").new()
	if not drill: game.duration_seconds = options.LENGTHS[options.length]*60.0
	game.configure(mode,70 if mode=="quick" else career.skill,0 if mode=="quick" else career.tactic)
	if mode!="quick":
		if fixture.is_empty(): game.lineup = career.match_squads().duplicate(true)
	elif not drill:
		# Exhibitions field each club's opening eleven, so names, faces and
		# abilities match the squad shown on the selection page.
		for id in match_ids: game.lineup.append_array(selection.opening(id).players.slice(0,11).duplicate(true))
	var away = mode!="quick" and career.fixtures()[0][0]!=career.club_id
	if not fixture.is_empty():
		away = fixture.away
		if trial:
			# The pro joins the academy side against the first team, whose number
			# ten is taken by a reserve.
			var first_team = career.squad().slice(0,11)
			first_team[9] = career.squad()[14]
			game.lineup = Academy.side(career,career.club_id)+first_team.duplicate(true)
			home_name = "Academy XI"
			rival = "First team"
		elif academy:
			game.lineup = Academy.side(career,career.club_id)+Academy.side(career,fixture.other)
		elif national:
			var cups = preload("res://career/cups.gd")
			var youth = fixture.get("youth",false)
			game.lineup = cups.national_side(career,home_name,true,youth)+cups.national_side(career,rival,false,youth)
		else:
			game.lineup = (career.squad().slice(0,11)+fixture.roster.slice(0,11)).duplicate(true)
	preload("res://career/registrations.gd").shirts(game.lineup,mode=="player")
	if away:
		game.kits = Kits.pair(match_ids[1],match_ids[0])
		game.kits.reverse()
	else:
		game.kits = Kits.pair(match_ids[0],match_ids[1])
	if national:
		game.kits = Kits.separate(Kits.national(rival if away else home_name),Kits.national(home_name if away else rival))
		if away: game.kits.reverse()
	game.set_meta("host",rival if away else home_name)
	game.set_meta("host_side",1 if away else 0)
	game.set_meta("stage",matchday.round_label(self,mode))
	if not national and not drill:
		var host_id = match_ids[int(away)]
		var host_name = career.club if trial else rival if away else home_name
		game.set_meta("ground_profile",preload("res://world/grounds.gd").profile(career.Universe.keys[host_id],host_name,academy))
		game.set_meta("home_colour",Kits.strip(host_id,0).shirt)
	game.knockout = fixture.get("cup",false) or not fixture.is_empty() and not academy and not fixture.get("youth",false)
	game.finished.connect(result)
	add_child(game)
	options.apply(self)
	if trial:
		game.minute = 60
		game.second_half = true
		interval_seen = true
		for line in game.stats: line.minutes = 30
		game.say("Trial   •   5 passes, 2 stops or a goal contribution",4.0)
	if mode=="player" and not national and not academy:
		career.Selection.enter(career,game,career.match_plan())
		if fixture.is_empty():
			ChallengeUI.Rules.start(game.stats[9],career.squad()[9].position)
			if game.second_half: game.say("Check your match objectives",3.0)
		interval_seen = game.second_half
	if show_intro: preview_match()
	else: hud()

func drill_results(completed,scored):
	matchday.practice(self,completed,scored)

func retry_drill():
	game.queue_free()
	start_game("practice")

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
	if page=="kick":
		shootout.tick(self,delta)
		return
	pad.tick(self,delta)
	if page == "replay":
		if Input.is_action_just_pressed("camera"): game.rig.cycle(game)
		if not game.rig.playback(game,delta):
			stop_replay()
		else:
			replay_bar.size.x = 1732*game.rig.progress()

	if page == "match":
		if game.second_half and game.message=="Half time" and not interval_seen:
			interval_seen = true
			pause()
			return
		matchday.tick(self,delta)

func _input(event):
	Prompts.watch(event,get_tree())
	if step_tab(event):
		get_viewport().set_input_as_handled()
		return
	if pad.handle(self,event):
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
			"preview","practice_results": leave()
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
			"academy","club","legacy","formation","tables","global": hub()
			"offer": club_ui.transfers(self)
			"report": return_from_stats()
			"bench": pause()
			"replay": stop_replay()
			"settings":
				if game: pause()
				else: title()
			"lineup": hub("Squad")
			"profile": exit_profile()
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
	matchday.pause(self)

func change_plan():
	game.strategy = (game.strategy+2)%3-1
	pause()
	# Keep keyboard focus on the setting while cycling.
	for item in canvas.get_children():
		if item is Button and "Tactics" in item.text:
			item.grab_focus()
			break

func leave():
	cup_fixture = {}
	var quick = game.mode=="quick"
	game.queue_free()
	game = null
	if quick: title()
	else: hub()

func _penalties():
	shootout = preload("res://game/shootout.gd").new()
	shootout.setup(game)
	shootout.panel(self)

func result(home,away,goals,assists):
	if cup_fixture.get("academy",false) or cup_fixture.get("youth",false):
		if cup_fixture.get("recorded",false): return
		if cup_fixture.get("cup",false) and home==away and shootout==null:
			_penalties()
			return
		cup_fixture.recorded = true
		if cup_fixture.get("youth",false):
			preload("res://career/cups.gd").youth_fixture(career,[home,away,goals,assists])
			career._save()
		elif cup_fixture.get("trial",false):
			Academy.trial_result(career,game.stats[9])
		elif cup_fixture.cup:
			Academy.resolve_cup(career,[home,away,goals,assists,game.stats],shootout.scores if shootout else [])
			career._save()
		else:
			career.simulate([home,away,goals,assists,game.stats])
	elif not cup_fixture.is_empty():
		if cup_fixture.has("winner"): return
		if home==away and shootout==null:
			_penalties()
			return
		var cup = career.cups[career.season][cup_fixture.key]
		preload("res://career/cups.gd").resolve(career,cup_fixture.key,cup,[home,away,goals,assists],shootout.scores if shootout else [])
		for row in cup.games:
			if home_name in row.slice(0,2) and rival in row.slice(0,2): cup_fixture.winner = row[4]
		career._save()
	elif game.mode!="quick":
		career.advance(home,away,goals,assists,game.stats)
	result_screen()

func result_screen():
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
			b.disabled = slot==-1 or (slot==0)!=(i==11)
			if not b.disabled and not focus: focus = b
	if focus:
		focus.grab_focus()
	button("Back to squad",866,hub.bind("Squad"),1180,628,66)

func replace_player(slot,reserve):
	career.select_starter(slot,reserve)
	lineup_screen()

const Looks = preload("res://world/athlete_look.gd")
const OPTIONS = [
	["Fair","Tan","Brown","Deep"],
	["Cropped","Quiff","Curls","Shaved","Textured","Fringe","Long","Afro","Ponytail"],
	["Black","White","Lime","Coral","Sky","Pink"],
	["Playmaker","Finisher","Sprinter"],
	["Clean","Freckles","Moustache","Beard","Stubble","Goatee"],
	["None","White tape","Black tape","Long sleeves"],
	["Salute","Wings","Fist pump"],
	["Prospect","Young pro","Established"],
	["Right","Left"],
	["England","Brazil","France","Japan","Spain","Nigeria","Belgium","Portugal","Ghana","Argentina","Canada","Italy","DR Congo","Germany","Colombia","USA","Senegal","Morocco","Netherlands","Uruguay"],
	[178,181,184,187,190,193,196,166,169,172,175],
	[73,76,79,82,85,88,91,61,64,67,70],
	[10,19,20,21,22,23,24,25,27,30,33,44,55,66,77,88,99],
	preload("res://career/development.gd").POSITIONS,
	["1","2","3","4","5","6","7","8","9","10","11","12"],
	Looks.HAIR_NAMES
]
const PROMPTS = ["Skin tone","Hair","Boots","Play style","Facial hair","Accessory","Celebration","Entry","Foot","Nation","Height","Weight","Shirt","Position","Face","Hair colour"]
const ABILITIES = ["Sharper passing","Stronger shooting","Higher sprint speed"]
# Section number, its tab and the options on it, in screen order.
const SECTIONS = [[0,"LOOK",[0,14,1,15,4,5]],[2,"STYLE",[2,3,6]],[1,"BIOGRAPHY",[13,7,8,9,10,11,12]]]
# Nearest original choice for older builds that only know four of each.
const OLD_HAIR = [0,1,2,3,1,1,1,2,1]
const OLD_BOOTS = [0,1,2,3,0,1]
const OLD_FACE = [0,1,2,3,0,2]
var appearance = []
var selectors = {}
var preview
var description
var creating := false
var name_draft = ""
var city_draft = ""
var section = 0
var card: Control
var birthplace: LineEdit

func profile(new_player=false):
	creating = new_player
	var p = career.squad()[9]
	name_draft = p.name
	city_draft = p.birthplace
	appearance = [p.skin,p.get("cut",p.hair),p.get("boot",p.boots),p.style,p.get("beard",p.get("face",0)),p.get("accessory",0),p.get("celebration",0),p.stage]
	for i in range(8,14):
		var current = [p.foot,p.nation,p.height_cm,p.weight_kg,p.shirt,p.position][i-8]
		appearance.append(maxi(0,OPTIONS[i].find(current)))
	# Start from the face this player already wears.
	var seen = Looks.resolve(Looks.identity(p,70),p.skin,appearance[1],p)
	appearance.append_array([seen.face,2 if new_player else seen.colour_id])
	draw_profile(0)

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

func draw_profile(tab):
	if page=="profile":
		name_draft = identity.text
		city_draft = birthplace.text
	clear("profile")
	section = tab
	home.base(self,true)
	home.heading(self,"Create your player" if creating else "Edit your player")
	selectors.clear()
	# Figure first, so the panels on the left stay on top of it.
	var kit = club_kit()
	preview = stand(kit,980,40,846,872,.10)
	preview.interactive = true
	preview.mouse_filter = Control.MOUSE_FILTER_PASS
	card = paint(980,40,846,872,_profile_card)
	label("FULL NAME",96,204,20,DIM,400)
	label("BIRTHPLACE",534,204,20,DIM,400)
	identity = text_input(name_draft,94,236,424)
	birthplace = text_input(city_draft,532,236,428)
	var fields = []
	for i in SECTIONS.size():
		var part = SECTIONS[i]
		var tab_button = home.tile(self,94+i*290,316,300,54,draw_profile.bind(part[0]))
		tab_button.caption = part[1]
		tab_button.tab = true
		tab_button.current = part[0]==tab
		tab_button.accessibility_name = part[1]
		tabs.append([draw_profile.bind(part[0]),part[0]==tab])
		if part[0]==tab: fields = part[2]
	for n in fields.size():
		var i = fields[n]
		var b = button("",386+n*75,cycle_option.bind(i),94,866,67)
		b.nudge = func(by): cycle_option(i,by)
		b.sideways = true
		b.disabled = not creating and i in [7,8,9,13]
		b.content = _option_row.bind(i)
		b.focus_entered.connect(_look_closer.bind(i))
		selectors[i] = b
	if section==2:
		var cheer = button("Play celebration",386+fields.size()*75,try_celebration,94,866,67)
		cheer.mark = "forward"
	description = label("",96,386+7*75-62 if section!=1 else 898,25 if section!=1 else 22,LIME,866)
	button("Start career" if creating else "Save changes",930,save_name,94,520,72).strong = true
	button("Cancel",930,exit_profile,632,328,72)
	button("Rotate",930,preview.turn,980,414,72)
	button("Zoom",930,preview.zoom,1412,414,72)
	home.footer(self,"",false,[["DPAD","Change"],["LB+RB","Switch tab"],["B","Cancel"]],1022)
	identity.text_submitted.connect(func(_value): birthplace.grab_focus())
	birthplace.text_submitted.connect(func(_value): _first_option().grab_focus())
	identity.text_changed.connect(func(_value): card.queue_redraw())
	refresh_player()
	first = _first_option()
	first.grab_focus()

func _first_option():
	for i in selectors:
		if not selectors[i].disabled: return selectors[i]
	return selectors.values()[0]

## The camera follows the option being changed.
func _look_closer(index):
	preview.shot = {0:"head",1:"head",4:"head",14:"head",15:"head",2:"boots",5:"arms"}.get(index,"body")

func _option_row(s,ink,active,i):
	var options = OPTIONS[i]
	var at = appearance[i]
	var wide = s.size.x
	Style.text(s,PROMPTS[i],Rect2(28,0,300,67),29,ink)
	var value = str(options[at])+(" cm" if i==10 else " kg" if i==11 else "")
	var swatch = null
	match i:
		0: swatch = [Color("eebf9f"),Color("c68e63"),Color("8a5735"),Color("523322")][at]
		2: swatch = Color(Looks.BOOTS[at])
		15: swatch = Color(Looks.HAIR_COLOURS[at]).lightened(.12)
	if not s.disabled:
		Style.chevron(s,Vector2(382,33),-9,ink if active else LIME)
		Style.chevron(s,Vector2(wide-30,33),9,ink if active else LIME)
	Style.text(s,value,Rect2(410,-5 if options.size()<=12 else 0,wide-470,67),32,ink if active or s.disabled else PAPER,true,Style.CENTRE)
	if swatch:
		Style.rounded(s,Rect2(wide-98,17,34,34),swatch,6,Color("ffffff80"),2)
	if i==9: preload("res://ui/flag.gd").paint(s,Rect2(wide-116,17,52,34),value)
	if options.size()<=12 and not s.disabled:
		var x = 410+(wide-470-options.size()*18)*.5
		for k in options.size():
			s.draw_rect(Rect2(x+k*18,54,13,4),(INK if active else LIME) if k==at else Color(ink,.25))

func _profile_card(s):
	var info = player_details()
	Style.text(s,"%02d"%info.shirt,Rect2(30,14,220,120),124,Color("ffffffd0"),true)
	Style.text(s,_overall(),Rect2(620,18,196,92),88,LIME,true,Style.RIGHT)
	Style.text(s,"OVERALL",Rect2(620,102,196,30),23,DIM,false,Style.RIGHT)
	Style.fade(s,Rect2(2,732,842,138),Style.blue("04102a00"),Style.blue("04102ae0"),true)
	preload("res://ui/flag.gd").paint(s,Rect2(30,780,72,48),OPTIONS[9][appearance[9]] if creating else career.squad()[9].nation)
	Style.text(s,identity.text.to_upper() if identity.text!="" else "YOUR NAME",Rect2(122,762,690,52),48,PAPER,true)
	Style.text(s,"%s   •   Age %d   •   %d cm   •   %s"%[OPTIONS[13][appearance[13]] if creating else career.squad()[9].position,_age(),info.height_cm,career.club],Rect2(124,812,690,34),25,DIM)

func _age():
	return [16,18,25][appearance[7]] if creating else career.squad()[9].age

func _overall():
	return [60,67,78][appearance[7]] if creating else roundi(career.skill)

func try_celebration():
	preview.celebrate()

func cycle_option(index,by=1):
	appearance[index] = posmod(appearance[index]+by,OPTIONS[index].size())
	refresh_player()

func player_details():
	return {"height_cm":OPTIONS[10][appearance[10]],"weight_kg":OPTIONS[11][appearance[11]],
		"shirt":OPTIONS[12][appearance[12]],"foot":OPTIONS[8][appearance[8]],
		"face":OLD_FACE[appearance[4]],"beard":appearance[4],"accessory":appearance[5],"celebration":appearance[6],
		"cut":appearance[1],"boot":appearance[2],"look":appearance[14],"hair_colour":appearance[15]}

func refresh_player():
	var info = player_details()
	for i in selectors:
		# Kept as text for screen readers; the row draws itself.
		selectors[i].text = PROMPTS[i]+"   /   "+str(OPTIONS[i][appearance[i]])
		selectors[i].queue_redraw()
	description.text = ["Left and right change a row. Drag the player to turn.","",ABILITIES[appearance[3]]][section]
	info.kit = club_kit()
	info.position = OPTIONS[13][appearance[13]]
	preview.show_kit(appearance[0],appearance[1],appearance[2],info)
	card.queue_redraw()

func exit_profile():
	if creating: title()
	else: hub()

func save_name():
	if identity.text.strip_edges().is_empty():
		description.text = "Enter a name to continue."
		identity.grab_focus()
		return
	if creating:
		career.set_origin(appearance[7],OPTIONS[8][appearance[8]],OPTIONS[9][appearance[9]],OPTIONS[13][appearance[13]])
	var p = career.squad()[9]
	p.merge(player_details(),true)
	p.birthplace = birthplace.text.strip_edges()
	career.customize(identity.text,appearance[0],OLD_HAIR[appearance[1]],OLD_BOOTS[appearance[2]],appearance[3])
	hub()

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
	reports.panel(self)

func return_from_stats():
	if last_screen=="result": result_screen()
	else: pause()

func start_replay():
	if not game.rig.start_replay(game):
		label("Play a few seconds to record a replay.",716,924,25,DIM,400)
		return
	matchday.replay(self)

func stop_replay():
	game.rig.stop_replay(game)
	pause()

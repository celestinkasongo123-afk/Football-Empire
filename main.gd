extends Node

const INK = Color("101d35")
const BLUE = Color("2154ec")
const LIME = Color("cbff40")
const PAPER = Color("eff4ff")
const DIM = Color("b2c5e6")
const PANEL = Color("1c3050")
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
var formation = preload("res://ui/formation.gd").new()
const Academy = preload("res://career/academy.gd")
var academy_ui = preload("res://ui/academy.gd").new()
var wardrobe = preload("res://ui/wardrobe.gd").new()
var home = preload("res://ui/home.gd").new()
var canvas = Control.new()
var game
var first: Button
var page = "title"
const LeagueStyle = preload("res://ui/league_style.gd")
var brand = {}

func themed(color):
	if brand.is_empty(): return color
	if color==LIME: return brand.accent
	if color==PANEL: return brand.panel
	if color==INK: return brand.base
	return color
var score: Label
var clock_label: Label
var drill := false
var status: Label
var notice: Label
var bar: ColorRect
var radar
var rival = ""
var identity: LineEdit
var direction: Label
var bold = FontVariation.new()

func _ready():
	preload("res://game/controls.gd").install()
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 0.55
	var layer = CanvasLayer.new()
	add_child(layer)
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
	r.color = themed(color)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return put(r,x,y,w,h)

func label(value,x,y,size_px=30,color=PAPER,width=1400,heavy=false):
	var l = Label.new()
	l.text = str(value)
	l.add_theme_font_size_override("font_size",size_px)
	if heavy:
		l.add_theme_font_override("font",bold)
	l.add_theme_color_override("font_color",themed(color))
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return put(l,x,y,width,size_px*1.5)

func button(value,y,callback,x=108,w=548,h=74):
	var b = Button.new()
	b.text = "   "+value
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size",29)
	b.add_theme_font_override("font",bold)
	for state in ["normal","hover","focus","pressed"]:
		var style = StyleBoxFlat.new()
		style.bg_color = themed(PANEL if state in ["normal","hover"] else LIME)
		style.set_border_width(SIDE_LEFT,4)
		style.border_color = brand.get("stripe",Color("5282c3")) if state in ["normal","hover"] else themed(LIME)
		b.add_theme_stylebox_override(state,style)
		b.add_theme_color_override("font_"+state+"_color",PAPER if state in ["normal","hover"] else INK)
	b.pressed.connect(preload("res://game/audio.gd").menu.bind(self))
	b.pressed.connect(callback)
	b.gui_input.connect(pad.hover.bind(b))
	put(b,x,y,w,h)
	if not first:
		first = b
		b.grab_focus()
	return b

func clear(next):
	pad.reset()
	page = next
	brand = {} if next in ["title","select","saves","leagues","registered","guide","settings"] else LeagueStyle.resolve(self)
	first = null
	for child in canvas.get_children():
		canvas.remove_child(child)
		child.queue_free()

func title():
	home.title(self)

func header(text):
	home.base(self,true)
	home.type(self,text,107,115,54,1700,PAPER,true)

func guide(back):
	clear("guide")
	header("Controls")
	for i in GUIDE.size():
		var y = 220+i*46
		rect(110,y,1700,43,PANEL)
		for j in 3:
			label(GUIDE[i][j],145+550*j,y+3,24,LIME if j==0 else PAPER)
	button("Back",935,back)

func open_career(kind,index=0):
	career.slot = index
	if not career.resume(kind):
		if FileAccess.file_exists(career.slot_path(kind,index)):
			clear("error")
			header("Cannot open this save. The file has been preserved.")
			button("Main menu",360,title)
			button("Recover backup",449,recover.bind(kind))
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
		label("No valid backup found.",110,580,30,Color.ORANGE_RED)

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
	if youth:
		academy_ui.review(self)
		return
	hub("Results")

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
	if mode=="player" and not national and not fixture.get("academy",false) and not career.match_plan().minutes:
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
	if mode!="quick" and fixture.is_empty():
		game.lineup = career.match_squads().duplicate(true)
	var away = mode!="quick" and career.fixtures()[0][0]!=career.club_id
	if not fixture.is_empty():
		away = fixture.away
		if fixture.get("trial",false):
			var first_team = career.squad().slice(0,11)
			first_team[9] = career.squad()[14]
			game.lineup = Academy.side(career,career.club_id)+first_team.duplicate(true)
			home_name = "Academy XI"
			rival = "First team"
		elif fixture.get("academy",false):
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
	if not national and not drill:
		var host_id = match_ids[int(away)]
		var host_name = rival if away else home_name
		if fixture.get("trial",false): host_name = career.club
		game.set_meta("ground_profile",preload("res://world/grounds.gd").profile(career.Universe.keys[host_id],host_name,fixture.get("academy",false)))
		game.set_meta("home_colour",Kits.strip(host_id,0).shirt)
	game.knockout = fixture.get("cup",false) or not fixture.is_empty() and not fixture.get("academy",false) and not fixture.get("youth",false)
	game.finished.connect(result)
	add_child(game)
	options.apply(self)
	if fixture.get("trial",false):
		game.minute = 60
		game.second_half = true
		interval_seen = true
		for line in game.stats: line.minutes = 30
		game.say("Trial   •   5 passes, 2 stops or a goal contribution",4.0)
	if mode=="player" and not national and not fixture.get("academy",false):
		career.Selection.enter(career,game,career.match_plan())
		if fixture.is_empty():
			preload("res://career/challenge.gd").start(game.stats[9],career.squad()[9].position)
			if game.second_half: game.say("Check your match objectives",3.0)
		interval_seen = game.second_half
	if show_intro: preview_match()
	else: hud()

func drill_results(completed,scored):
	clear("practice_results")
	header("Crossing practice")
	home.type(self,"%d / 8"%completed,106,291,136,755,LIME,true)
	home.type(self,"CROSSES COMPLETED",115,470,42,795)
	home.type(self,str(scored),963,291,136,755,LIME,true)
	home.type(self,"GOALS",973,470,42,795)
	button("Try again",745,retry_drill)
	button("Main menu",844,leave)

func retry_drill():
	game.queue_free()
	start_game("practice")

func team_mark(i,x,y,w):
	if not cup_fixture.has("country"):
		var d = career.Universe.locate(match_ids[i])
		home.crest(self,match_ids[i]-career.Universe.offsets[d],x,y,w,d)
		return
	show_flag([home_name,rival][i],x,y,w)

func show_flag(country,x,y,w):
	var flag = TextureRect.new()
	flag.texture = Kits.flag(country)
	flag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	flag.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	flag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	put(flag,x,y,w,w)

var match_angle := 0
var tour_time := 0.0
var tour_button: Button

func next_angle():
	match_angle = (match_angle+1)%4
	tour_time = 0
	tour_button.text = "   View   /   "+["Wide","Home end","Touchline","Tunnel"][match_angle]
	tour_camera()

func tour_camera():
	var sweep = sin(tour_time*.18)
	var campus = game.get_child(0).venue==7
	match match_angle:
		0:
			game.view.position = Vector3(-44+sweep*6,16 if campus else 20,32)
			game.view.fov = 62
			game.view.look_at(Vector3(0,3,0))
		1:
			game.view.position = Vector3(6,4,sweep*9)
			game.view.fov = 43
			game.view.look_at(Vector3(65,12 if not campus else 1,0))
		2:
			game.view.position = Vector3(-30+sweep*17,1.6,34)
			game.view.fov = 61
			game.view.look_at(Vector3(0,6,-32))
		3:
			game.view.position = Vector3(0,1.7,-38+sweep*2)
			game.view.fov = 73
			game.view.look_at(Vector3(0,3,8))

func preview_match():
	clear("preview")
	game.process_mode = Node.PROCESS_MODE_DISABLED
	game.cursor.visible = false
	match_angle = 0
	tour_time = 0
	tour_camera()
	var ground = game.get_child(0)
	rect(0,0,1920,96,Color("051632ed"))
	home.mark(self,84,18)
	home.type(self,"MATCHDAY",233,17,40,595,PAPER,true)
	home.type(self,ground.venue_name.to_upper(),647,15,42,1173,PAPER,true,HORIZONTAL_ALIGNMENT_RIGHT)
	if not game.minute:
		rect(83,733,688,124,Color("051632ed"))
		rect(83,733,7,124,LIME)
		home.type(self,ground.club,110,742,34,630,PAPER,true)
		home.type(self,"%s    /    %d IN ATTENDANCE"%[ground.WEATHER[ground.weather].to_upper(),ground.attendance],111,798,24,633,LIME)
	rect(0,878,1920,202,Color("051632ef"))
	rect(0,878,1920,6,LIME)
	for i in 2: team_mark(i,83+i*794,908,123)
	var banner = "EXHIBITION" if game.mode=="quick" else "LEAGUE      /      ROUND %02d"%career.week
	if not cup_fixture.is_empty():
		banner = "NATIONAL CUP" if cup_fixture.key==career.competition_key else cup_fixture.key.to_upper()
	home.type(self,banner,222,912,27,641,LIME,false,HORIZONTAL_ALIGNMENT_CENTER)
	home.type(self,(home_name+"   v   "+rival).to_upper(),222,958,42,641,PAPER,true,HORIZONTAL_ALIGNMENT_CENTER)
	if cup_fixture.get("trial",false):
		home.type(self,"30 MINUTE TRIAL    /    U18 v FIRST TEAM",86,789,33,840,LIME,true)
	elif game.minute>0:
		home.type(self,"COMING ON    /    %d′     •     %d – %d"%[game.minute,game.home,game.away],88,790,38,921,LIME,true)
	button("Enter match    →" if game.minute else "Kick off    →",941,hud,1385,435,84)
	tour_button = button("View   /   Wide",792,next_angle,954,405,70)
	if not drill and (cup_fixture.has("country") or (match_ids[0]>=36 and match_ids[1]>=36)):
		button("Choose kits",792,wardrobe.open.bind(self),1385,435,70)
	if game.lineup.size()==22:
		button("Lineups",941,reports.lineups.bind(self),1049,310,84)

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

const ChallengeUI=preload("res://ui/challenge.gd")
var objective_label

func hud():
	if page=="preview": begin_play()
	clear("match")
	game.process_mode = Node.PROCESS_MODE_INHERIT
	if drill:
		rect(60,54,519,62,INK)
		rect(60,54,127,62,LIME)
		clock_label = home.type(self,"",60,58,35,127,INK,true,HORIZONTAL_ALIGNMENT_CENTER)
		score = home.type(self,"",190,61,29,384,PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
	else:
		LeagueStyle.broadcast(self)
	notice = label("",760,195,36,LIME,900,true)
	notice.add_theme_constant_override("outline_size",6)
	rect(60,927,506,85,INK)
	status = home.type(self,"",84,942,34,475,PAPER,true)
	bar = rect(60,1007,506,9,LIME)
	objective_label=ChallengeUI.live(self) if game.mode=="player" and cup_fixture.is_empty() else null
	radar = preload("res://ui/radar.gd").new()
	radar.game = game
	put(radar,834,872,252,163)
	rect(1490,54,365,55,INK)
	direction = home.type(self,"",1490,60,27,365,PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)

func _process(delta):
	if page=="preview":
		tour_time+=delta
		tour_camera()
	if page=="kick":
		shootout.tick(self,delta)
		return
	pad.tick(self,delta)
	if page == "replay":
		if Input.is_action_just_pressed("camera"): game.rig.cycle(game)
		if not game.rig.playback(game,delta):
			stop_replay()
		else:
			replay_bar.size.x = 802*game.rig.progress()

	if page == "match":
		if game.second_half and game.message=="Half time" and not interval_seen:
			interval_seen = true
			pause()
			return
		if drill:
			clock_label.text = "%d / 8"%game.attempt
			score.text = "CROSSES   %d      /      GOALS   %d"%[game.deliveries,game.home]
		else:
			clock_label.text = "%02d:%02d"%[int(game.minute),int(game.minute*60)%60]
			score.text = "%d  –  %d"%[game.home,game.away]
		direction.text = "ATTACK  %s     /     ESC   PAUSE"%("UP" if game.camera_name in ["Chase","Pro"] else "RIGHT")
		var nameplate = game.mode.capitalize()
		if game.lineup.size():
			nameplate = game.lineup[game.controlled].name
		var shirt = game.lineup[game.controlled].get("shirt",game.lineup[game.controlled].number) if game.lineup.size() else game.controlled+1
		status.text = "#%02d    %s    /    %s"%[shirt,nameplate,game.camera_name]
		bar.size.x = 506*game.stamina
		if objective_label: ChallengeUI.refresh(objective_label,game.stats[9])
		notice.text = game.message
		if drill and game.waiting:
			notice.text = "L  /  X     Cross into the box"
		if game.message=="GOAL!" and not game.incidents.is_empty():
			var incident = game.incidents.back()
			notice.text = "GOAL!   "+incident.get("name","No. %d"%(incident.player%11+1))
			if incident.kind=="own_goal": notice.text += "  (OG)"
		radar.queue_redraw()

func _input(event):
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
			"registered": selection.panel(self)
			"leagues": selection.panel(self)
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

func pause():
	clear("pause")
	game.process_mode = Node.PROCESS_MODE_DISABLED
	rect(0,0,1920,1080,Color("101d35de"))
	label("Half time" if game.message=="Half time" else "Paused",106,170,72,LIME,900,true)
	button("Resume",370,hud)
	button("Controls",460,guide.bind(pause))
	button("Tactics   /   "+TACTICS[game.strategy+1],550,change_plan)
	button("Match report",640,show_stats,108,548)
	button("Instant replay",730,start_replay,108,548)
	button("Settings",820,options.panel.bind(self),108,548)
	button("Leave match",910,leave)
	if game.mode=="manager":
		button("Substitutions",836,club_ui.bench.bind(self),950,735)
	label("LIVE STATS",950,334,24,LIME)
	var total = game.time_on_ball[0]+game.time_on_ball[1]
	var share = roundi(100*game.time_on_ball[0]/total) if total>0 else 50
	var lines = [
		["Score",game.home,game.away],
		["Possession (%)",share,100-share],
		["Shots",game.shots[0],game.shots[1]],
		["Passes attempted",game.passes[0],game.passes[1]],
		["Saves",game.saves[0],game.saves[1]],
		["Fouls",game.fouls[0],game.fouls[1]]
	]
	for i in lines.size():
		var line = lines[i]
		label(line[0],950,389+i*58,28)
		label(line[1],1440,389+i*58,30,LIME)
		label(line[2],1610,389+i*58,30,Color("ffad67"))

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

func result(home,away,goals,assists):
	if cup_fixture.get("academy",false):
		if cup_fixture.get("recorded",false): return
		if cup_fixture.cup and home==away and shootout==null:
			shootout = preload("res://game/shootout.gd").new()
			shootout.setup(game)
			shootout.panel(self)
			return
		cup_fixture.recorded = true
		if cup_fixture.get("trial",false):
			Academy.trial_result(career,game.stats[9])
		elif cup_fixture.cup:
			Academy.resolve_cup(career,[home,away,goals,assists,game.stats],shootout.scores if shootout else [])
			career._save()
		else:
			career.simulate([home,away,goals,assists,game.stats])
	elif cup_fixture.get("youth",false):
		if cup_fixture.get("recorded",false): return
		cup_fixture.recorded = true
		preload("res://career/cups.gd").youth_fixture(career,[home,away,goals,assists])
		career._save()
	elif not cup_fixture.is_empty():
		if cup_fixture.has("winner"): return
		if home==away and shootout==null:
			shootout = preload("res://game/shootout.gd").new()
			shootout.setup(game)
			shootout.panel(self)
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
	clear("result")
	var heading = "Full time"
	if cup_fixture.get("trial",false):
		heading = "First team trial   /   Review"
	elif cup_fixture.get("academy",false):
		var win = Academy.record(career).history[0].get("win",false)
		heading = cup_fixture.key+"   /   "+("Won" if win else "Lost" if cup_fixture.cup else "Full time")
		if shootout: heading+="   •   Penalties %d–%d"%shootout.scores
	elif cup_fixture.get("youth",false):
		heading = "U18 friendly   /   Full time"
	elif not cup_fixture.is_empty():
		heading = "Tie winner   /   "+cup_fixture.winner+("   •   Penalties %d–%d"%shootout.scores if shootout else "   •   AET" if game.extra_period else "")
	header(heading)
	label("%s     %d   –   %d     %s"%[home_name,game.home,game.away,rival],108,282,62,LIME,1700,true)
	var stats = {"Shots":game.shots,"Pass attempts":game.passes,"Seconds in control":game.time_on_ball,"Saves":game.saves,"Fouls":game.fouls}
	var y = 407
	for stat in stats:
		label(stat,110,y,34,DIM)
		label("%d     /     %d"%stats[stat],670,y,34)
		y+=63
	if game.mode=="player":
		label("Your goals   %d     /     Assists   %d     /     Rating   %.1f"%[game.goals,game.assists,game.stats[9].rating],110,752,32,LIME)
		if cup_fixture.is_empty(): ChallengeUI.report(self)
	if cup_fixture.get("trial",false):
		var report = Academy.record(career).trials[career.season]
		var grade = "Passed    /    +3 merit" if report.passed else "Trial complete"
		label("%s    •    %d passes    •    %d stops    •    +%d trust"%[grade,report.passes,report.stops,report.trust],108,710,28,PAPER,1650)
	elif cup_fixture.get("academy",false):
		var line = Academy.record(career).history[0]
		label("Academy merit   +%d     •     %s"%[line.points,"First team offer available" if Academy.ready(career) else "Open Academy for your review"],108,709,27,PAPER,1650)
	button("Continue",845,leave)
	button("Match report",845,show_stats,700)

func lineup_screen(slot=-1):
	clear("lineup")
	header("Starting XI   /   Choose a starter, then a reserve")
	label("STARTERS",110,231,22,LIME)
	label("RESERVES",1030,231,22,LIME)
	var focus
	for i in 18:
		var p = career.squad()[i]
		var text = "%02d     %s     %s     •     %d OVR     /     Age %d"%[p.number,p.position,p.name,p.rating,p.age]
		if i<11:
			button(text,276+65*i,lineup_screen.bind(i),110,860,56)
			if slot==i:
				rect(95,276+65*i,9,56,LIME)
		elif slot!=-1 and (slot==0)==(i==11):
			var option = button(text,276+65*(i-11),replace_player.bind(slot,i),1030,825,56)
			if not focus:
				focus = option
		else:
			label(text,1055,284+65*(i-11),26,DIM,805)
	if focus:
		focus.grab_focus()
	button("Back to squad",878,hub.bind("Squad"),1030,825)

func replace_player(slot,reserve):
	career.select_starter(slot,reserve)
	lineup_screen()

const OPTIONS = [
	["Fair","Tan","Brown","Deep"],
	["Cropped","Quiff","Curls","Shaved"],
	["Black","White","Lime","Coral"],
	["Playmaker","Finisher","Sprinter"],
	["Clean","Freckles","Moustache","Beard"],
	["None","White tape","Black tape","Long sleeves"],
	["Salute","Wings","Fist pump"],
	["Prospect","Young pro","Established"],
	["Right","Left"],
	["England","Brazil","France","Japan","Spain","Nigeria","Belgium","Portugal","Ghana","Argentina","Canada","Italy","DR Congo","Germany","Colombia","USA","Senegal","Morocco","Netherlands","Uruguay"],
	[178,181,184,187,190,193,196,166,169,172,175],
	[73,76,79,82,85,88,91,61,64,67,70],
	[10,19,20,21,22,23,24,25,27,30,33,44,55,66,77,88,99],
	preload("res://career/development.gd").POSITIONS
]
const PROMPTS = ["Skin tone","Hair","Boots","Play style","Face","Accessory","Celebration","Entry","Foot","Nation","Height","Weight","Shirt","Position"]
const ABILITIES = ["Sharper passing","Stronger shooting","Higher sprint speed"]
var appearance = []
var selectors = {}
var preview
var description
var creating := false
var name_draft = ""
var city_draft = ""
var section = 0
var number_label
var rating_label
var birthplace: LineEdit

func profile(new_player=false):
	creating = new_player
	var p = career.squad()[9]
	name_draft = p.name
	city_draft = p.birthplace
	appearance = [p.skin,p.hair,p.boots,p.style,p.get("face",0),p.get("accessory",0),p.get("celebration",0),p.stage]
	for i in range(8,14):
		var current = [p.foot,p.nation,p.height_cm,p.weight_kg,p.shirt,p.position][i-8]
		appearance.append(maxi(0,OPTIONS[i].find(current)))
	draw_profile(0)

func text_input(value,x,y,w):
	var field = LineEdit.new()
	field.max_length = 18
	field.text = value
	field.add_theme_font_size_override("font_size",29)
	return put(field,x,y,w,65)

func draw_profile(tab):
	if page=="profile":
		name_draft = identity.text
		city_draft = birthplace.text
	clear("profile")
	section = tab
	header("Create your player" if creating else "Edit your player")
	selectors.clear()
	for i in 2:
		button(["Appearance","Biography"][i],235,draw_profile.bind(i),110+i*404,392,60)
		if i==section:
			rect(110+i*404,300,392,5,LIME)
	label("FULL NAME",110,333,21,DIM)
	label("BIRTHPLACE",514,333,21,DIM)
	identity = text_input(name_draft,110,368,392)
	birthplace = text_input(city_draft,514,368,392)
	var fields = [0,1,2,3,4,5,6] if section==0 else [7,8,9,10,11,12,13]
	for n in fields.size():
		var i = fields[n]
		var x = 110+404*(n%2)
		var y = 457+83*(n/2)
		if not creating and i in [7,8,9,13]:
			label(PROMPTS[i]+"   /   "+str(OPTIONS[i][appearance[i]]),x,y+15,24,DIM,380)
			continue
		var b = button("",y,cycle_option.bind(i),x,392,69)
		b.add_theme_font_size_override("font_size",23)
		selectors[i] = b
	if section==0:
		button("Try celebration",706,try_celebration,514,392,69).add_theme_font_size_override("font_size",24)
	description = label("",110,809,25,LIME,855)
	button("Start career" if creating else "Save changes",920,save_name,110,415)
	button("Cancel",920,exit_profile,543,363)
	put(preload("res://ui/portrait_backdrop.gd").new(),1000,100,808,790)
	preview = put(preload("res://ui/player_preview.gd").new(),1000,100,808,790)
	number_label = label("",1040,117,83,PAPER,190,true)
	rating_label = label("",1620,149,31,LIME,185,true)
	button("Rotate",920,preview.turn,1000,395)
	button("Zoom",920,preview.zoom,1413,395)
	identity.text_submitted.connect(func(_value): birthplace.grab_focus())
	birthplace.text_submitted.connect(func(_value): selectors.values()[0].grab_focus())
	refresh_player()
	selectors.values()[0].grab_focus()

func try_celebration():
	preview.celebrate()

func cycle_option(index):
	appearance[index] = (appearance[index]+1)%OPTIONS[index].size()
	refresh_player()

func player_details():
	return {"height_cm":OPTIONS[10][appearance[10]],"weight_kg":OPTIONS[11][appearance[11]],
		"shirt":OPTIONS[12][appearance[12]],"foot":OPTIONS[8][appearance[8]],
		"face":appearance[4],"accessory":appearance[5],"celebration":appearance[6]}

func refresh_player():
	var info = player_details()
	for i in selectors:
		var suffix = " cm" if i==10 else (" kg" if i==11 else "")
		selectors[i].text = "   "+PROMPTS[i]+"   /   "+str(OPTIONS[i][appearance[i]])+suffix+"  ›"
	description.text = ABILITIES[appearance[3]]+"     •     Select a row to cycle"
	if section==1:
		var age = [16,18,25][appearance[7]] if creating else career.squad()[9].age
		description.text = "Age %d    /    %s    /    %s"%[age,OPTIONS[13][appearance[13]],career.club]
	number_label.text = "%02d"%info.shirt
	rating_label.text = "%d OVR"%([60,67,78][appearance[7]] if creating else roundi(career.skill))
	info.kit = club_kit()
	preview.show_kit(appearance[0],appearance[1],appearance[2],info)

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
	career.customize(identity.text,appearance[0],appearance[1],appearance[2],appearance[3])
	hub()

func archive_screen(round_index=-1):
	clear("archive")
	var count = career.CLUBS.size()/2
	var total = career.archive.size()/count
	if round_index<0:
		round_index = total-1
	header("League archive")
	if total==0:
		label("Complete a round to see the results.",110,300)
	else:
		var start = round_index*count
		var record = career.archive[start]
		label("SEASON  %02d      /      ROUND  %02d"%[record[0],record[1]],110,249,30,LIME)
		for i in count:
			var item = career.archive[start+i]
			var y = 316+i*45
			rect(110,y,1635,42,PANEL)
			var color = LIME if career.club_id in [item[2],item[3]] else PAPER
			label(career.CLUBS[item[2]],150,y+1,26,color)
			label("%d     –     %d"%[item[4],item[5]],820,y+1,26,color)
			label(career.CLUBS[item[3]],1170,y+1,26,color)
		if round_index>0:
			button("Previous round",882,archive_screen.bind(round_index-1),110,475)
		if round_index<total-1:
			button("Next round",882,archive_screen.bind(round_index+1),640,475)
	button("Back to records",882,hub.bind("Records"),1170,575)

func show_stats():
	last_screen = page
	reports.panel(self)

func return_from_stats():
	if last_screen=="result": result_screen()
	else: pause()

func start_replay():
	if not game.rig.start_replay(game):
		label("Play a few seconds to record a replay.",950,939,25,DIM)
		return
	clear("replay")
	rect(80,66,802,63,INK)
	label("REPLAY     /     C   Camera angle     •     Esc   Close",105,78,26,LIME)
	replay_bar = rect(80,129,1,6,LIME)

func stop_replay():
	game.rig.stop_replay(game)
	pause()

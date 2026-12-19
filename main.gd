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
	["Loft / sliding tackle","L","X"],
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
var canvas = CanvasLayer.new()
var game
var first: Button
var page = "title"
var score: Label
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
	add_child(canvas)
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

func label(value,x,y,size_px=30,color=PAPER,width=1400,heavy=false):
	var l = Label.new()
	l.text = str(value)
	l.add_theme_font_size_override("font_size",size_px)
	if heavy:
		l.add_theme_font_override("font",bold)
	l.add_theme_color_override("font_color",color)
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
		style.bg_color = PANEL if state == "normal" else LIME
		style.set_corner_radius_all(6)
		b.add_theme_stylebox_override(state,style)
		b.add_theme_color_override("font_"+state+"_color",PAPER if state=="normal" else INK)
	b.pressed.connect(preload("res://game/audio.gd").menu.bind(self))
	b.pressed.connect(callback)
	b.mouse_entered.connect(b.grab_focus)
	put(b,x,y,w,h)
	if not first:
		first = b
		b.grab_focus()
	return b

func clear(next):
	page = next
	first = null
	for child in canvas.get_children():
		canvas.remove_child(child)
		child.queue_free()

func title():
	clear("title")
	put(preload("res://ui/art.gd").new(),0,0,1920,1080)
	label("F E     /     S I N G L E   P L A Y E R",110,73,23,LIME)
	label("FOOTBALL",96,143,126,PAPER,900,true)
	label("EMPIRE",96,268,126,LIME,850,true)
	button("Player Career",500,open_career.bind("player"))
	button("Manager Career",590,open_career.bind("manager"))
	button("Kick Off",680,start_game.bind("quick",true))
	button("Controls",770,guide.bind(title))
	button("Settings",860,options.panel.bind(self),108,315)
	button("Exit",860,get_tree().quit,438,218)
	label("Navigate    ↑ ↓     /     Select    Enter  •  A",110,981,23,DIM)

func header(text):
	rect(0,0,1920,1080,INK)
	rect(0,0,1920,9,LIME)
	label("FE    /    FOOTBALL EMPIRE",108,55,26,LIME,800,true)
	label(text,105,119,60,PAPER,1700,true)

func guide(back):
	clear("guide")
	header("Controls")
	for i in GUIDE.size():
		var y = 220+i*46
		rect(110,y,1700,43,PANEL)
		for j in 3:
			label(GUIDE[i][j],145+550*j,y+3,24,LIME if j==0 else PAPER)
	button("Back",935,back)

func open_career(kind):
	if not career.resume(kind):
		if FileAccess.file_exists("user://"+kind+".career"):
			clear("error")
			header("Cannot open this save. The file has been preserved.")
			button("Main menu",360,title)
			button("Recover backup",449,recover.bind(kind))
			return
		career.begin(kind)
	if kind=="player" and not career.squad()[9].get("created",false) and career.history.is_empty():
		profile(true)
		return
	hub()

func recover(kind):
	if career.restore_backup(kind):
		hub()
	else:
		label("No valid backup found.",110,580,30,Color.ORANGE_RED)

func hub(tab="League"):
	clear("hub")
	var player = career.mode=="player"
	rect(0,0,1920,1080,INK)
	rect(0,0,1920,8,LIME)
	label("FE    /    "+career.mode.to_upper()+" CAREER",92,43,22,LIME,750,true)
	label(career.club,88,85,57,PAPER,865,true)
	label("%d / %02d       •       ROUND  %02d / 22"%[2025+career.season,(2026+career.season)%100,career.week],962,58,24,DIM)
	button("Saves",55,club_ui.saves.bind(self),1420,177,64)
	button("Menu",55,title,1611,216,64)
	rect(90,201,590,208,BLUE)
	var venue = "HOME" if career.fixtures()[0][0]==career.club_id else "AWAY"
	label(venue+"      /      "+career.match_date().to_upper(),120,224,22,LIME)
	label(career.opponent(),116,266,47,PAPER,536,true)
	label("Target reached   •   OVR bonus" if career.target_met else "Season target   %d / %d %s"%[career.progress(),career.objective(),"G + A" if player else "points"],120,350,23,PAPER,532)
	button("Play match    →",432,start_game.bind(career.mode,true),90,590,76).grab_focus()
	button("Simulate",522,simulate,90,289)
	button("Calendar",522,club_ui.calendar.bind(self),391,289)
	button("Development" if player else ("Trained" if career.trained else "Train squad"),610,club_ui.development.bind(self) if player else train,90,289)
	button(TACTICS[career.tactic+1]+"   ›",610,tactics,391,289)
	button("Transfers" + ("  •  %d"%career.offers.size() if player and career.offers.size() else ""),698,club_ui.transfers.bind(self),90,289)
	button("Edit player" if player else "Starting XI",698,profile if player else lineup_screen,391,289)
	button("Legacy",786,legacy_ui.show_panel.bind(self,"Legacy"),90,289)
	button("News",786,legacy_ui.show_panel.bind(self,"News"),391,289)
	rect(90,887,590,114,PANEL)
	var headline = career.squad()[9].name if player else "Manager"
	label(headline,112,900,28,PAPER,400,true)
	label("%.1f OVR"%career.skill,533,905,23,LIME,140,true)
	var summary = "%d goals    /    %d assists    /    %d titles"%[career.goals,career.assists,career.titles] if player else "%d titles     /     %d targets met"%[career.titles,career.targets_met]
	label(summary,113,948,23,DIM,540)
	label("Save failed • check disk" if career.save_error else "Autosave enabled",91,1017,20,Color.ORANGE_RED if career.save_error else DIM)
	for i in 5:
		var item = ["League","Squad","Results","Records","Season"][i]
		button(item,201,hub.bind(item),718+i*224,213,65)
		if item==tab:
			rect(718+i*224,268,213,5,LIME)
	rect(718,296,1109,642,PANEL)
	match tab:
		"Season":
			label("SEASON TARGET",759,370,22,LIME)
			label(career.objective_text(),759,418,32,PAPER,1040,true)
			label("League titles     %d       /       Targets met     %d"%[career.titles,career.targets_met],759,510,30)
			if career.mode=="player":
				label("Goals     %d       /       Assists     %d"%[career.season_goals,career.season_assists],759,569,30)
			label("PAST SEASONS",759,657,22,LIME)
			if career.season_log.is_empty():
				label("Finish a season to see your record here.",759,714,28,DIM)
			for i in mini(4,career.season_log.size()):
				var past = career.season_log[-1-i]
				label("S%02d     #%d     %d pts     %d wins    /    %d draws    /    %d losses"%[past.season,past.rank,past.pts,past.wins,past.draws,past.losses],759,710+i*50,25)
		"League":
			row(["CLUB","P","W","D","L","GD","PTS"],350,DIM)
			var rank = 1
			for t in career.standings():
				row(["%02d   "%rank+t.name,t.played,t.wins,t.draws,t.losses,t.gd,t.pts],350+rank*44,LIME if t.name==career.club else PAPER)
				rank+=1
		"Squad":
			for i in career.squad().size():
				var p = career.squad()[i]
				var x = 744+540*(i/9)
				var y = 362+60*(i%9)
				label("%02d  %s   %s"%[p.get("shirt",p.number),p.position,p.name],x,y,23,LIME if p.number==10 else PAPER,412)
				label(str(p.rating),x+428,y,24,LIME)
		"Results","Records":
			var entries = career.results if tab=="Results" else career.records
			if entries.is_empty():
				label("Complete a round." if tab=="Results" else "Complete a season.",755,370,30,DIM)
			if tab=="Records":
				button("Browse league archive",860,archive_screen,752,590,60)
			for i in mini(9,entries.size()):
				label(entries[-1-i],755,353+55*i,25,PAPER,1030)
	if career.history.size():
		label("LAST MATCH     /     "+career.history.back(),720,966,24,LIME,1100)

func row(values,y,color):
	for i in values.size():
		label(values[i],750+[0,462,548,636,724,812,932][i],y,25,color,455 if i==0 else 90)

func confirm_reset():
	clear("confirm")
	header("Erase your "+career.mode+" career and start over?")
	button("Keep career",350,hub)
	button("Erase and restart",440,reset_slot)

func reset_slot():
	career.begin(career.mode)
	if career.mode=="player": profile(true)
	else: hub()

func simulate():
	career.simulate()
	hub("Results")

func train():
	career.train()
	hub()

func tactics():
	career.set_tactic((career.tactic+2)%3-1)
	hub()

func start_game(mode,show_intro=false):
	interval_seen = false
	home_name = "Northport FC" if mode=="quick" else career.club
	rival = "Eastvale" if mode=="quick" else career.opponent()
	game = preload("res://game/match.gd").new()
	game.configure(mode,70 if mode=="quick" else career.skill,0 if mode=="quick" else career.tactic)
	if mode!="quick":
		game.lineup = career.match_squads().duplicate(true)
	game.finished.connect(result)
	add_child(game)
	options.apply(self)
	if show_intro: preview_match()
	else: hud()

func preview_match():
	clear("preview")
	game.process_mode = Node.PROCESS_MODE_DISABLED
	game.cursor.visible = false
	game.view.position = Vector3(-54,22,36)
	game.view.fov = 61
	game.view.look_at(Vector3(-10,0,0))
	rect(0,0,1920,90,INK)
	label("FE     /     MATCHDAY",88,21,30,LIME,900,true)
	label("EMPIRE PARK     /     11 v 11",1330,22,26,PAPER,580)
	rect(0,878,1920,202,INK)
	rect(0,878,1920,6,LIME)
	label("EXHIBITION" if game.mode=="quick" else "LEAGUE      /      ROUND %02d"%career.week,88,909,23,LIME)
	label(home_name+"    v    "+rival,84,951,42,PAPER,942,true)
	button("Kick off    →",941,hud,1385,435,84)
	if game.lineup.size()==22:
		button("Lineups",941,reports.lineups.bind(self),1049,310,84)

func begin_play():
	game.cursor.visible = true
	game.update_camera(1.0)


func hud():
	if page=="preview": begin_play()
	clear("match")
	game.process_mode = Node.PROCESS_MODE_INHERIT
	rect(60,54,620,72,INK)
	rect(60,54,11,72,BLUE)
	rect(669,54,11,72,Color.ORANGE)
	score = label("",94,65,32,PAPER,560,true)
	notice = label("",760,155,36,LIME,900,true)
	notice.add_theme_constant_override("outline_size",6)
	rect(60,927,506,85,INK)
	status = label("",84,947,28,PAPER,475)
	bar = rect(60,1007,506,9,LIME)
	radar = preload("res://ui/radar.gd").new()
	radar.game = game
	put(radar,834,872,252,163)
	rect(1490,54,365,55,INK)
	direction = label("Attack  →     /     Esc   Pause",1510,63,23,PAPER)

func _process(delta):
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
		score.text = "%02d:%02d    %s    %d   –   %d    %s"%[int(game.minute),int(game.minute*60)%60,home_name.left(3).to_upper(),game.home,game.away,rival.left(3).to_upper()]
		direction.text = "Attack  %s     /     Esc   Pause"%("↑" if game.camera_name in ["Chase","Pro"] else "→")
		var nameplate = game.mode.capitalize()
		if game.lineup.size():
			nameplate = game.lineup[game.controlled].name
		var shirt = game.lineup[game.controlled].get("shirt",game.lineup[game.controlled].number) if game.lineup.size() else game.controlled+1
		status.text = "#%02d    %s    /    %s"%[shirt,nameplate,game.camera_name]
		bar.size.x = 506*game.stamina
		notice.text = game.message
		if game.message=="GOAL!" and not game.incidents.is_empty():
			var incident = game.incidents.back()
			notice.text = "GOAL!   "+incident.get("name","No. %d"%(incident.player%11+1))
			if incident.kind=="own_goal": notice.text += "  (OG)"
		radar.queue_redraw()

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F11:
		options.change(self,"fullscreen",page=="settings")
	if event.is_action_pressed("pause_game") or event.is_action_pressed("ui_cancel"):
		match page:
			"match":
				if event.is_action_pressed("pause_game"):
					pause()
			"pause": hud()
			"preview": leave()
			"lineups": preview_match()
			"guide":
				if game: pause()
				else: title()
			"hub","error": title()
			"club","legacy": hub()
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
	var quick = game.mode=="quick"
	game.queue_free()
	game = null
	if quick: title()
	else: hub()

func result(home,away,goals,assists):
	clear("result")
	if game.mode!="quick":
		career.advance(home,away,goals,assists,game.stats)
	result_screen()

func result_screen():
	clear("result")
	header("Full time")
	label("%s     %d   –   %d     %s"%[home_name,game.home,game.away,rival],108,282,62,LIME,1700,true)
	var stats = {"Shots":game.shots,"Pass attempts":game.passes,"Seconds in control":game.time_on_ball,"Saves":game.saves,"Fouls":game.fouls}
	var y = 407
	for stat in stats:
		label(stat,110,y,34,DIM)
		label("%d     /     %d"%stats[stat],670,y,34)
		y+=63
	if game.mode=="player":
		label("Your goals   %d     /     Assists   %d     /     Rating   %.1f"%[game.goals,game.assists,game.stats[9].rating],110,752,32,LIME)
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
	var total = career.archive.size()/6
	if round_index<0:
		round_index = total-1
	header("League archive")
	if total==0:
		label("Complete a round to see the results.",110,300)
	else:
		var start = round_index*6
		var record = career.archive[start]
		label("SEASON  %02d      /      ROUND  %02d"%[record[0],record[1]],110,249,30,LIME)
		for i in 6:
			var item = career.archive[start+i]
			var y = 330+i*80
			rect(110,y,1635,74,PANEL)
			var color = LIME if career.club_id in [item[2],item[3]] else PAPER
			label(career.CLUBS[item[2]],150,y+14,30,color)
			label("%d     –     %d"%[item[4],item[5]],820,y+14,30,color)
			label(career.CLUBS[item[3]],1170,y+14,30,color)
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

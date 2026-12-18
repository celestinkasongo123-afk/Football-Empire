extends Node

const INK = Color("101d35")
const BLUE = Color("2154ec")
const LIME = Color("cbff40")
const PAPER = Color("eff4ff")
const DIM = Color("b2c5e6")
const PANEL = Color("1c3050")
const TACTICS = ["Contain","Balanced","Attack"]
const GUIDE = [
	["Move","W A S D   /   Arrows","Left stick"],
	["Sprint","Shift","RB"],
	["Pass  /  Call","J","A"],
	["Shoot","K","B"],
	["Lofted pass","L","X"],
	["Tackle","Space","Y"],
	["Switch player","Q","LB"],
	["Change camera","C","View"],
	["Pause","Esc","Start"]
]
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
	button("Kick Off",680,start_game.bind("quick"))
	button("Controls",770,guide.bind(title))
	button("Exit",860,get_tree().quit)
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
		var y = 247+i*71
		rect(110,y,1700,66,PANEL)
		for j in 3:
			label(GUIDE[i][j],145+550*j,y+11,28,LIME if j==0 else PAPER)
	button("Back",935,back)

func open_career(kind):
	if not career.resume(kind):
		if FileAccess.file_exists("user://"+kind+".career"):
			clear("error")
			header("Cannot open this save. The file has been preserved.")
			button("Main menu",360,title)
			return
		career.begin(kind)
	hub()

func hub(tab="League"):
	clear("hub")
	header(career.club+"   /   "+career.mode.capitalize()+" Career")
	label("SEASON  %02d      •      ROUND  %02d / 22" % [career.season,career.week],1270,65,26,DIM)
	rect(108,234,548,176,BLUE)
	label("NEXT OPPONENT",136,256,23,PAPER)
	label(career.opponent(),136,303,43,PAPER,510,true)
	button("Play match",436,start_game.bind(career.mode))
	button("Simulate round",518,simulate)
	if not career.trained:
		button("Train   /   %.1f OVR"%career.skill,600,train)
	else:
		label("Training complete   •   %.1f OVR"%career.skill,135,615,27,LIME)
	button("Tactics   /   "+TACTICS[career.tactic+1],682,tactics)
	button("Main menu",764,title)
	if career.mode=="manager":
		button("Select starting XI",846,lineup_screen)
		button("Reset career…",928,confirm_reset)
	else:
		button("Reset career…",846,confirm_reset)
	label("Save failed • check disk" if career.save_error else "Autosave enabled",110,1015,23,Color.ORANGE_RED if career.save_error else DIM)
	for i in 4:
		var item = ["League","Squad","Results","Records"][i]
		button(item,234,hub.bind(item),718+i*277,265,65)
		if item==tab:
			rect(718+i*277,301,265,5,LIME)
	rect(718,329,1096,610,PANEL)
	match tab:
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
				label("%02d  %s   %s"%[p.number,p.position,p.name],x,y,23,LIME if p.number==10 else PAPER,412)
				label(str(p.rating),x+428,y,24,LIME)
		"Results","Records":
			var entries = career.results if tab=="Results" else career.records
			if entries.is_empty():
				label("Complete a round." if tab=="Results" else "Complete a season.",755,370,30,DIM)
			if tab=="Records":
				button("Browse league archive",860,archive_screen,752,590,60)
			for i in mini(9,entries.size()):
				label(entries[-1-i],755,353+55*i,25,PAPER,1030)
	var summary = "Goals  %d     Assists  %d"%[career.goals,career.assists] if career.mode=="player" else "Team  %.1f"%career.skill
	if career.history.size():
		summary+="      /      "+career.history.back()
	label(summary,720,965,24,LIME,1100)
	if career.mode=="player":
		button("Edit player name",928,profile)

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
	hub()

func simulate():
	career.simulate()
	hub("Results")

func train():
	career.train()
	hub()

func tactics():
	career.set_tactic((career.tactic+2)%3-1)
	hub()

func start_game(mode):
	rival = "Eastvale" if mode=="quick" else career.opponent()
	game = preload("res://game/match.gd").new()
	game.configure(mode,70 if mode=="quick" else career.skill,0 if mode=="quick" else career.tactic)
	if mode!="quick":
		game.lineup = career.match_squads()
	game.finished.connect(result)
	add_child(game)
	hud()

func hud():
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

func _process(_delta):
	if page == "match":
		score.text = "%02d′    NOR    %d   –   %d    %s"%[game.minute,game.home,game.away,rival.left(3).to_upper()]
		direction.text = "Attack  %s     /     Esc   Pause"%("→" if game.camera_name=="Broadcast" else "↑")
		var nameplate = game.mode.capitalize()
		if game.lineup.size():
			nameplate = game.lineup[game.controlled].name
		status.text = "#%02d    %s    /    %s"%[game.controlled+1,nameplate,game.camera_name]
		bar.size.x = 506*game.stamina
		notice.text = game.message
		radar.queue_redraw()

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F11:
		var window = get_window()
		window.mode = Window.MODE_WINDOWED if window.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	if event.is_action_pressed("pause_game") or event.is_action_pressed("ui_cancel"):
		match page:
			"match":
				if event.is_action_pressed("pause_game"):
					pause()
			"pause": hud()
			"guide":
				if game: pause()
				else: title()
			"hub": title()
			"lineup","profile": hub("Squad")
			"archive": hub("Records")
			"confirm": hub()
		get_viewport().set_input_as_handled()

func pause():
	clear("pause")
	game.process_mode = Node.PROCESS_MODE_DISABLED
	rect(0,0,1920,1080,Color("101d35de"))
	label("Paused",106,170,72,LIME,900,true)
	button("Resume",370,hud)
	button("Controls",460,guide.bind(pause))
	button("Leave match",550,leave)

func leave():
	var quick = game.mode=="quick"
	game.queue_free()
	game = null
	if quick: title()
	else: hub()

func result(home,away,goals,assists):
	clear("result")
	if game.mode!="quick":
		career.advance(home,away,goals,assists)
	header("Full time")
	label("Northport FC     %d   –   %d     %s"%[home,away,rival],108,282,62,LIME,1700,true)
	var stats = {"Shots":game.shots,"Pass attempts":game.passes,"Seconds in control":game.time_on_ball}
	var y = 435
	for stat in stats:
		label(stat,110,y,34,DIM)
		label("%d     /     %d"%stats[stat],670,y,34)
		y+=75
	if game.mode=="player":
		label("Your goals   %d     /     Assists   %d"%[goals,assists],110,704,32,LIME)
	button("Continue",845,leave)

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

func profile():
	clear("profile")
	var p = career.squad()[9]
	header("Player profile   /   No. 10")
	label("Age %d     •     %.1f OVR     •     %d goals     •     %d assists"%[p.age,career.skill,career.goals,career.assists],110,270,34,LIME)
	identity = LineEdit.new()
	identity.max_length = 18
	identity.text = p.name
	identity.add_theme_font_size_override("font_size",34)
	put(identity,110,380,650,85)
	button("Save name",540,save_name)
	button("Cancel",630,hub)
	identity.text_submitted.connect(func(_value): save_name())
	identity.grab_focus()
	identity.select_all()

func save_name():
	career.rename_player(identity.text)
	hub("Squad")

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
			var color = LIME if 0 in [item[2],item[3]] else PAPER
			label(career.CLUBS[item[2]],150,y+14,30,color)
			label("%d     –     %d"%[item[4],item[5]],820,y+14,30,color)
			label(career.CLUBS[item[3]],1170,y+14,30,color)
		if round_index>0:
			button("Previous round",882,archive_screen.bind(round_index-1),110,475)
		if round_index<total-1:
			button("Next round",882,archive_screen.bind(round_index+1),640,475)
	button("Back to records",882,hub.bind("Records"),1170,575)

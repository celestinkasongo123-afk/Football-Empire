extends RefCounted
## Title screen, career hub and the page furniture every screen shares.

const Art = preload("res://ui/art.gd")
const Agenda = preload("res://career/agenda.gd")
const Tile = preload("res://ui/tile.gd")
const Style = preload("res://ui/style.gd")
const Rivals = preload("res://career/rivals.gd")
const Crest = preload("res://ui/crest.gd")
const Emblem = preload("res://ui/emblem.gd")
const Prompts = preload("res://ui/prompts.gd")
const Flag = preload("res://ui/flag.gd")
const Legacy = preload("res://career/legacy.gd")
const Cups = preload("res://career/cups.gd")
const Tour = preload("res://career/tournaments.gd")
const Coach = preload("res://career/coach.gd")
static var LIME: Color:
	get: return Style.LIME
const WHITE = Style.WHITE
const SOFT = Style.SOFT
const NAVY = Style.NAVY
const PRACTICE = preload("res://art/menu_practice.webp")
const CUP = preload("res://art/menu_cup.webp")
const GREAT = preload("res://art/menu_great.webp")
static var logos := {}
static var recent := {}
static var faint := []

class Mark extends Control:
	var scale_by := 1.0
	func _draw():
		Art.logo(self,16*scale_by,2,scale_by)

func type(a,value,x,y,px,w,tone=WHITE,display=false,align=HORIZONTAL_ALIGNMENT_LEFT):
	var l = Label.new()
	l.text = str(value)
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_font_override("font",Art.DISPLAY if display else Art.UI)
	l.add_theme_color_override("font_color",tone)
	l.horizontal_alignment = align
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return a.put(l,x,y,w,px*1.5)

func mark(a,x,y,scale=1.0):
	var m = Mark.new()
	m.scale_by = scale
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.put(m,x,y,134*scale,60*scale)

# ---- club badges ----

func index_of(a,id,league=-1):
	return id+a.career.Universe.offsets[a.career.league_id if league<0 else league]

func short(a,index):
	return Crest.TEXT[index] if index<12 else Crest.short(a.selection.name_for(index))

var app
func paint_crest(s,index,area):
	if not logos.has(index):
		var badge = app.Kits.crest(index)
		logos[index] = badge if badge else short(app,index)
	if logos[index] is String:
		Crest.paint(s,area,index,logos[index])
		return
	if faint.is_empty(): faint = JSON.parse_string(FileAccess.get_file_as_string("res://data/badge_tones.json"))
	if app.career.Universe.keys[index] in faint:
		# Navy and black badges need something pale behind them on dark plates.
		s.draw_circle(area.get_center(),minf(area.size.x,area.size.y)*.56,Color("eef3fbe6"),true,-1,true)
		area = area.grow(-minf(area.size.x,area.size.y)*.09)
	var whole = logos[index].get_size()
	var k = minf(area.size.x/whole.x,area.size.y/whole.y)
	s.draw_texture_rect(logos[index],Rect2(area.position+(area.size-whole*k)*.5,whole*k),false)

func crest(a,id,x,y,w,league=-1):
	var index = index_of(a,id,league)
	a.paint(x,y,w,w*1.07,func(s): paint_crest(s,index,Rect2(0,0,w,w*1.07)))

# ---- page furniture ----

func tone_of(a):
	return Style.vivid(a.club_kit().shirt) if not a.career.mode.is_empty() else Color.TRANSPARENT

func base(a,sub=false):
	app = a
	var art = Art.new()
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.dim = sub
	if a.page in a.CAREER_PAGES:
		art.glow = tone_of(a)
	a.put(art,0,0,1920,1080)
	if sub:
		mark(a,82,36,.62)
		_sign(a,196,55,46)
		type(a,a.brand.get("title","FOOTBALL EMPIRE"),176+(48 if a.brand.has("key") else 0),35,30,900,SOFT,true)
	else:
		mark(a,82,42,1.08)
		_sign(a,284,74,78)
		type(a,a.brand.get("title","FOOTBALL EMPIRE"),244+(88 if a.brand.has("key") else 0),33,58,920,WHITE,true)
	if a.page in a.CAREER_PAGES:
		club_chip(a)

## The emblem of the league or tournament a page belongs to.
func _sign(a, x: float, y: float, size: float) -> void:
	if a.brand.has("key"): a.paint(x-size*.5,y-size*.5,size,size,func(s): Emblem.paint(s,a.brand,Vector2(size,size)*.5,size))

## Club, season and round on a leaning plate at the top right.
func club_chip(a):
	var c = a.career
	var index = index_of(a,c.club_id)
	var season = "%d–%02d"%[2025+c.season,(2026+c.season)%100]
	var role = "MANAGER   "+c.manager_name.to_upper() if not c.manager_name.is_empty() else c.mode.to_upper()+" CAREER"
	a.paint(1206,28,620,84,func(s):
		var area = Rect2(0,0,620,84)
		Style.slab(s,area,Style.blue("0f2f63e0"),Style.blue("081c3fec"),0,84*Style.SLANT)
		Style.slab(s,Rect2(0,79,620-79*Style.SLANT,5),tone_of(a),null,0,5*Style.SLANT)
		if c.Contract.unattached(c): Style.icon(s,"person",Vector2(568,42),54,LIME)
		else: paint_crest(s,index,Rect2(536,8,66,68))
		Style.text(s,"FREE AGENT" if c.Contract.unattached(c) else c.club.to_upper(),Rect2(40,8,482,40),36,WHITE,true,Style.RIGHT)
		Style.text(s,role+"    •    "+season+"    •    ROUND %d OF %d"%[c.week,c.rounds()],Rect2(40,45,482,28),22,SOFT,false,Style.RIGHT))

## Large page title with an optional line beside it.
func heading(a,title,sub=""):
	if title=="": return
	a.paint(94,96,1500,92,func(s):
		Style.tick(s,0,17,56,LIME,13)
		var used = Style.text(s,title.to_upper(),Rect2(46,8,1100 if sub!="" else 1440,76),70,WHITE,true)
		if sub!="":
			Style.text(s,sub,Rect2(74+used,26,1400-74-used,52),34,SOFT))

func tile(a,x,y,w,h,callback,photo=-1,anchor=.5):
	var b = Tile.new()
	b.photo = photo
	b.anchor = anchor
	b.pressed.connect(preload("res://game/audio.gd").menu.bind(a))
	b.pressed.connect(callback)
	a.put(b,x,y,w,h)
	return b

## Tab strip. The bumpers step through the same list.
func nav(a,items,active="HOME"):
	a.paint(94,132,1732,60,func(s): Style.slab(s,Rect2(0,0,1732,60),Style.blue("0a2149e6"),Style.blue("061737ee"),0,60*Style.SLANT))
	var x = 94
	a.tabs = []
	for entry in items:
		var b = tile(a,x,132,entry[1],60,entry[2])
		b.caption = entry[0]
		b.tab = true
		b.current = entry[0]==active
		b.accessibility_name = entry[0]
		b.text = entry[0].capitalize()
		a.tabs.append([entry[2],b.current])
		x+=entry[1]-60*Style.SLANT+4
	return a.canvas.get_children().slice(-items.size())

func footer(a,detail,warn=false,items=null,y=976):
	var bar = Prompts.new()
	bar.items = [["A","Select"],["DPAD","Navigate"]] if items==null else items
	bar.detail = detail
	bar.warn = warn
	a.put(bar,94,y,1732,44)

func tag(a,text,x,y,w):
	a.paint(x,y,w,39,func(s): Style.chip(s,Rect2(0,0,w,39),text))

# ---- title screen ----

## Summary of the career played last, read once and kept until it changes.
func latest(a):
	var best = {}
	for kind in ["player","manager"]:
		for slot in a.career.slots(kind):
			var path = a.career.slot_path(kind,slot)
			var time = FileAccess.get_modified_time(path)
			if best.is_empty() or time>best.time: best = {"kind":kind,"slot":slot,"time":time,"path":path}
	if best.is_empty(): return {}
	var live = a.career.mode==best.kind and a.career.slot==best.slot
	if not live and recent.get("path","")==best.path and recent.time==best.time: return recent
	var data = a.career if live else a.career.Storage.read(best.path)
	if not live and (data.is_empty() or not data.get("rosters") is Array): return {}
	var league = data.get("league_id")
	var team = data.get("club_id")
	best.league = league if league is int else 0
	best.club = team if team is int else 0
	if best.league not in range(a.career.Universe.groups.size()) or best.club not in range(data.rosters.size()): return {}
	best.season = data.season
	best.week = data.week
	best.skill = data.skill
	best.pro = data.rosters[best.club][9].duplicate()
	recent = best
	return best

## Everything that can be practised, with medals.
func training(a): a.drills_ui.open(a,"title")

func title(a):
	a.clear("title")
	base(a)
	var hero = tile(a,94,214,856,716,a.selection.choose.bind(a,"player"),0)
	var manager = tile(a,970,214,856,226,a.selection.choose.bind(a,"manager"),2,.19)
	var quick = tile(a,970,459,418,226,a.selection.choose.bind(a,"quick"),1,.56)
	var cup = tile(a,1408,459,418,226,a.contest_ui.open.bind(a))
	var great = tile(a,970,704,418,226,a.classics_ui.open.bind(a))
	var practice = tile(a,1408,704,418,226,training.bind(a))
	cup.picture = CUP
	great.picture = GREAT
	practice.picture = PRACTICE
	var tabs = nav(a,[["HOME",190,hero.grab_focus],["CONTROLS",240,a.guide.bind(a.title)],["SETTINGS",226,a.options.panel.bind(a)],["EXIT",160,a.get_tree().quit]])
	var resume = not a.career.slots("player").is_empty()
	for part in [[hero,"PLAYER\nCAREER","Take control of your pro" if resume else "Create your pro and earn your place",128,"CAREERS" if resume else "NEW CAREER"],
		[manager,"MANAGER CAREER","Lead the club",84,""],[quick,"KICK OFF","One match, any two clubs",62,""],
		[cup,"TOURNAMENT","World Cup, Champions League or your own",62,""],[great,"GREAT MATCHES","Fifty-two famous games from both sides",54,""],[practice,"TRAINING\nGROUND","Seventeen drills, three medals",54,""]]:
		part[0].title = part[1]
		part[0].note = part[2]
		part[0].px = part[3]
		part[0].badge = part[4]
	var last = latest(a)
	if last.is_empty():
		type(a,"SINGLE PLAYER",1366,53,33,460,WHITE,false,HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		_resume_chip(a,last,tabs,hero)
	footer(a,"VERSION "+ProjectSettings.get_setting("application/config/version"))
	a.first = hero
	hero.grab_focus()
	hero.focus_neighbor_right = hero.get_path_to(manager)
	for pair in [[manager,quick],[quick,great],[cup,practice]]:
		pair[0].focus_neighbor_bottom = pair[0].get_path_to(pair[1])
		pair[1].focus_neighbor_top = pair[1].get_path_to(pair[0])
	cup.focus_neighbor_top = cup.get_path_to(manager)
	a.chain([quick,cup])
	a.chain([great,practice])
	for left in [manager,quick,great]: left.focus_neighbor_left = left.get_path_to(hero)

## One press back into the career played last.
func _resume_chip(a,last,tabs,hero):
	var index = index_of(a,last.club,last.league)
	var chip = tile(a,1226,28,600,88,a.open_career.bind(last.kind,last.slot))
	var who = last.pro.name if last.kind=="player" else a.selection.name_for(index)
	chip.accessibility_name = "Continue. "+who
	var kit = a.Kits.pair(index,index+1)[0]
	var pro = last.pro
	a.follow_faces(chip)
	chip.content = func(s,ink,active):
		paint_crest(s,index,Rect2(508,9,70,70))
		if last.kind=="player":
			a.Face.paint(s,Rect2(22,2,84,84),a.faces,pro,kit)
		Style.text(s,"CONTINUE",Rect2(116,8,380,26),23,ink if active else LIME)
		Style.text(s,who.to_upper(),Rect2(116,30,380,32),33,ink,true)
		Style.text(s,"%s   •   SEASON %d   •   ROUND %d"%[a.selection.name_for(index).to_upper() if last.kind=="player" else "MANAGER CAREER",last.season,last.week],Rect2(116,60,384,22),19,ink if active else SOFT)
	for tab in tabs:
		tab.focus_neighbor_top = tab.get_path_to(chip)
	chip.focus_neighbor_bottom = chip.get_path_to(tabs[-1])
	chip.focus_neighbor_left = chip.get_path_to(tabs[-1])

# ---- career hub ----

func form_of(c,team,count=5) -> String:
	var out = ""
	for n in range(c.archive.size()-1,-1,-1):
		var row = c.archive[n]
		if row[0]!=c.season or out.length()>=count: break
		if team not in [row[2],row[3]]: continue
		var gap = row[4]-row[5] if row[2]==team else row[5]-row[4]
		out = ("W" if gap>0 else "L" if gap<0 else "D")+out
	return out

func ordinal(n) -> String:
	return str(n)+("TH" if n%100 in [11,12,13] else {1:"ST",2:"ND",3:"RD"}.get(n%10,"TH"))

func hub_nav(a,tab):
	return nav(a,[["CENTRAL",196,a.hub],["SQUAD",172,a.hub.bind("Squad")],["LEAGUE",184,a.hub.bind("League")],
		["RESULTS",192,a.hub.bind("Results")],["SEASON",184,a.hub.bind("Season")],["RECORDS",196,a.hub.bind("Records")],
		["LEGACY",184,a.legacy_ui.show_panel.bind(a,"Legacy")],["SAVES",168,a.club_ui.saves.bind(a)],["MENU",160,a.title]],tab.to_upper())

const TABS = [["A","Select"],["LB+RB","Switch tab"],["B","Main menu"]]
const SUBTABS = [["A","Select"],["LB+RB","Switch tab"],["B","Back"]]

## Match the hub offers next: a youth call-up, then the academy, then the club.
func next_match(a,c) -> Dictionary:
	var summer = a.Nations.today(c)
	if not summer.is_empty(): return summer
	# Youth internationals, youth cups and cup nights come before the league match of the round,
	# in the order of the agenda.
	var due = Agenda.next(c)
	if not due.is_empty() and due.rank<11: return due.fixture
	return a.Academy.fixture(c)

## Knockout or national fixture waiting this round, if there is one.
func cup_action(a,c):
	if a.Academy.active(c): return ["YOUTH CUPS",_youth_note(a,c),"trophy",a.youth_ui.show.bind(a)]
	for key in [c.competition_key,"Champions League"]:
		if not Cups.fixture(c,key).is_empty():
			return ["PLAY CUP MATCH","Knockout tie","trophy",a.global_ui.cups.bind(a,c.competition_key,c.season,key)]
	if a.summer_ui.wanted(c) and not a.Nations.summer(c).is_empty(): return ["NATIONAL TEAM",c.squad()[9].nation,"globe",a.nations_ui.show.bind(a)]
	if c.mode=="player":
		for key in Cups.NATIONAL:
			if not Cups.fixture(c,key).is_empty():
				return ["INTERNATIONAL","National team","globe",a.global_ui.cups.bind(a,c.competition_key,c.season,key)]
	# The country, when its next match is close and the player is called up.
	if c.mode=="player" and a.Nations.role(c)["in"]:
		for t in a.Nations.edition(c).values():
			var up = a.Youth.upcoming(c,t)
			if not up.is_empty() and up.week-c.week in [0,1]: return ["NATIONAL TEAM","%s, %s"%[up.other if up.other!="" else up.stage,"now" if up.week==c.week else "next round"],"globe",a.nations_ui.show.bind(a)]
	# Otherwise the next cup match of the club.
	var best = {}
	for t in Tour.edition(c).values():
		var next = Tour.upcoming(c,t)
		if not next.is_empty() and (best.is_empty() or next.week<best.week): best = next.merged({"cup":t})
	if not best.is_empty():
		var when = "tonight" if best.week==c.week else "round %d"%best.week
		return ["CUPS","%s, %s"%[best.stage,when],"trophy",a.global_ui.cups.bind(a,c.competition_key,c.season,best.cup.key)]
	return ["WORLD FOOTBALL","Leagues and cups","globe",a.global_ui.show_panel.bind(a)]

## The next youth cup or youth international.
func _youth_note(a,c) -> String:
	var best = {}
	for t in a.Youth.edition(c).values():
		if t.key=="Under-21 League" or c.mode=="player" and c.squad()[9].age>t.age: continue
		var next = a.Youth.upcoming(c,t)
		if not next.is_empty() and next.week>=c.week and (best.is_empty() or next.week<best.week): best = next.merged({"name":t.name})
	if best.is_empty(): return "Clubs and nations"
	return "%s, %s"%[best.name.replace("European Championship","Euros").replace("Africa Cup of Nations","AFCON").replace("Olympic Football Tournament","Olympics"),"now" if best.week==c.week else "round %d"%best.week]

## The next match of the week, or how many days are left.
func _week_note(c) -> String:
	var W = c.Week
	var open = Agenda.matches(c).filter(func(m): return not m.done)
	if open.size()==1: return "%s: %s"%[W.weekday(c,open[0].before).left(3),Agenda.brief(open[0].name)]
	if open.size()>1: return "%d more matches before %s"%[open.size(),W.weekday(c,0)]
	var left = W.ahead(c).size()
	if not W.planned(c): return "%d free afternoon%s"%[W.slots(c).size(),"" if W.slots(c).size()==1 else "s"]
	return "Match day" if left==0 else "%d day%s to go, fitness %d"%[left,"" if left==1 else "s",W.forecast(c)]

func _boss_note(c) -> String:
	var open = Agenda.matches(c).filter(func(m): return not m.done)
	return "%s before the league"%Agenda.brief(open[0].name) if open.size() else c.match_date()

## What is new off the pitch.
func _life_note(c) -> String:
	var life = c.Life.of(c)
	if life.offers.size(): return "%d sponsor offer%s"%[life.offers.size(),"" if life.offers.size()==1 else "s"]
	var fresh = int(life.get("fresh",0))
	return "%d new post%s"%[fresh,"" if fresh==1 else "s"] if fresh>0 else c.Life.short(life.followers)+" followers"

func dashboard(a,tab="Central"):
	var c = a.career
	var player = c.mode=="player"
	a.clear("hub" if tab=="Central" else "tables")
	base(a,tab!="Central")
	var tabs = hub_nav(a,tab)
	if tab!="Central":
		for i in tabs.size():
			if tabs[i].current:
				a.first = tabs[i]
				tabs[i].grab_focus()
		tables(a,c,tab)
		footer(a,_status(c),c.save_error,SUBTABS)
		return
	var decision = c.match_plan()
	var youth = next_match(a,c)
	var in_academy = a.Academy.active(c)
	var free = c.Contract.unattached(c)
	var play = tile(a,94,214,770,404,a.start_game.bind(c.mode,true,youth))
	play.picture = Art.STADIUM
	play.anchor = .62
	play.accessibility_name = "Next match, "+youth.get("country",c.club)+" against "+youth.get("opponent",c.opponent())
	play.content = _fixture.bind(a,c,decision,youth)
	var summer = a.Nations.summer(c) if a.summer_ui.wanted(c) else {}
	if not summer.is_empty() and youth.is_empty():
		play.pressed.disconnect(a.start_game.bind(c.mode,true,youth))
		play.pressed.connect(a.summer_ui.open.bind(a))
		play.accessibility_name = "The summer, day %d"%summer.day
		play.content = _summer.bind(a,c,summer)
	elif free and not youth.get("senior",false):
		play.pressed.disconnect(a.start_game.bind(c.mode,true,youth))
		play.pressed.connect(a.club_ui.transfers.bind(a) if c.offers.size() else a.simulate)
		play.accessibility_name = "Without a club, %d offers"%c.offers.size()
		play.content = a.contract_ui.hero.bind(a,c)
	a.first = play
	play.grab_focus()

	# The positions have a button of their own below the card.
	var jobs: bool = player and c.Roles.active(c)
	var low = 70 if player else 0
	var growth = tile(a,884,214,440,404-low,a.club_ui.development.bind(a) if player else a.office_ui.open.bind(a),-1 if player else 2,.2)
	growth.accessibility_name = "Development" if player else "Manager's office"
	if player:
		var pro = c.squad()[9]
		growth.content = func(s,ink,active):
			if not active:
				Style.fade(s,Rect2(70,2,370,300),Color(tone_of(a),0),Color(tone_of(a),.30))
			Style.text(s,"%.1f"%c.skill,Rect2(26,26,200,78),84,ink if active else LIME,true)
			Style.text(s,"OVERALL",Rect2(30,106,150,28),24,ink if active else SOFT)
			Style.text(s,pro.position,Rect2(30,140,120,40),38,ink,true)
			if jobs: return
			var also: Array = c.Roles.list(pro).slice(1,3) if c.Roles.active(c) else []
			if also.size(): Style.text(s,"  ".join(also),Rect2(32,180,120,30),25,ink if active else SOFT,true)
		var portrait = a.put(preload("res://ui/player_preview.gd").new(),1010,222,312,268)
		portrait.bust(pro,a.club_kit())
		a.paint(884,484-low,440,134,func(s):
			Style.slab(s,Rect2(0,0,440,134),Style.blue("0a2149f2"),Style.blue("071a3afa"),0)
			Style.text(s,pro.name.to_upper(),Rect2(26,8,390,46),42,WHITE,true)
			Style.text(s,("U18   •   " if in_academy else "")+"Form %.1f   •   trust %d   •   fitness %d"%[c.form,c.trust,c.fitness],Rect2(27,52,390,30),24,SOFT)
			var words = "DEVELOPMENT" if not c.trained else "SESSION COMPLETE"
			var review = Coach.report(c)
			if not review.is_empty(): words = "COACH TARGET  %d OF 2"%review.hits if review.active else "COACH REVIEW READY"
			var duel: Dictionary = c.Place.now(c)
			if not duel.is_empty() and words=="DEVELOPMENT": words = "BATTLE FOR YOUR PLACE  %+d"%roundi(duel.bar)
			if c.Sharpness.boost(c) and words=="DEVELOPMENT": words = "FORM BOOST  +%d OVERALL"%c.Sharpness.boost(c)
			Style.text(s,words,Rect2(27,86,340,34),29,LIME,true)
			Style.chevron(s,Vector2(372,103),9,LIME))
		# Goals and assists of the season, in every competition, always in sight.
		var mine: Array = c.Keeper.two(pro,c.Tally.total(c))
		var tally = tile(a,884,554,440 if not jobs else 172,64,a.season_ui.totals.bind(a))
		tally.accessibility_name = "%d %s, %d %s, all competitions this season"%[mine[0][3],mine[0][0].to_lower(),mine[1][3],mine[1][0].to_lower()]
		tally.content = func(s,ink,active):
			if not jobs:
				Style.text(s,"THIS SEASON",Rect2(20,4,200,32),25,ink,true)
				Style.text(s,"All competitions",Rect2(20,33,200,26),20,ink if active else SOFT)
			for i in 2:
				var x := (10.0 if jobs else 232.0)+i*(80.0 if jobs else 104.0)
				Style.text(s,mine[i][3],Rect2(x,2,72,38),35,ink if active else LIME,true,Style.CENTRE)
				Style.text(s,mine[i][1] if mine[i][1].length() < 8 else mine[i][2],Rect2(x-4,38,80,22),17,ink if active else SOFT,false,Style.CENTRE)
		if jobs:
			var known: Array = c.Roles.list(pro)
			var learns: String = c.Roles.learning(c)
			var more: String = "  ".join(known.slice(1,4)) if known.size()>1 else "learning %s"%learns if learns!="" else "add a second one"
			var place = tile(a,1064,554,126,64,a.club_ui.pathway.bind(a,5))
			place.accessibility_name = "Positions, %s"%("also "+", ".join(known.slice(1)) if known.size()>1 else more)
			place.content = func(s,ink,active):
				Style.text(s,"POSITIONS",Rect2(0,3,126,34),23,ink,true,Style.CENTRE)
				Style.text(s,pro.position+"  "+"  ".join(known.slice(1,3)) if known.size()>1 else "Learn one" if learns=="" else "%s, learning"%learns,Rect2(4,33,118,26),19,ink if active else SOFT,false,Style.CENTRE)
			var craft = tile(a,1198,554,126,64,a.story_ui.open.bind(a,"Skill moves"))
			craft.accessibility_name = "Skill moves, %d stars"%c.Flair.stars(pro)
			craft.content = func(s,ink,active):
				Style.text(s,"SKILLS",Rect2(0,3,126,34),23,ink,true,Style.CENTRE)
				a.moves_ui.stars(s,Vector2(17,38),c.Flair.stars(pro),17,ink if active else Style.GOLD)
	else:
		var office: Dictionary = c.Office.of(c)
		growth.title = "MANAGER'S OFFICE"
		growth.note = "A question from the press" if office.has("question") else "%d bid%s for your players"%[office.bids.size(),"" if office.bids.size()==1 else "s"] if office.bids.size() else "Board, training, staff, scouts"
		growth.px = 44
		growth.content = func(s,ink,active):
			Style.text(s,"%.1f"%c.skill,Rect2(34,22,200,78),84,LIME,true)
			Style.text(s,"SQUAD RATING",Rect2(38,102,200,28),24,SOFT)
			Style.text(s,"BOARD",Rect2(38,146,120,26),22,SOFT)
			Style.text(s,c.Office.mood(office.confidence),Rect2(160,146,250,26),23,Style.CORAL if office.confidence<c.Office.WARN else WHITE,false,Style.RIGHT)
			Style.meter(s,Rect2(38,176,372,14),office.confidence/100.0,Style.CORAL if office.confidence<c.Office.WARN else LIME)

	var league = tile(a,1344,214,482,404,a.academy_ui.show.bind(a,true) if in_academy else a.hub.bind("League"))
	league.accessibility_name = "Under 18 table" if in_academy else "League table"
	league.content = _mini_table.bind(a,c,in_academy)

	var cup = cup_action(a,c)
	var away = c.Medical.absent(c,c.club_id).size()
	var actions = [
		["SIMULATE","Skip to the result","forward",a.simulate],["THIS WEEK",_week_note(c),"calendar",a.week_ui.open.bind(a)] if player else ["THIS WEEK",_boss_note(c),"calendar",a.agenda_ui.open.bind(a,"hub")],
		["TRANSFERS",_market_note(c) if player else "League business","transfer",a.club_ui.transfers.bind(a)],
		["TACTICS",a.Styles.title(a.style_of(c.kit_id(c.club_id))),"tactics",a.tactics] if not player else ["LIFE",_life_note(c),"heart",a.life_ui.open.bind(a)],
		["EDIT PLAYER","Look and biography","shirt",a.profile] if player else ["STARTING XI","Pick the team" if away==0 else "1 player out" if away==1 else "%d players out"%away,"people",a.lineup_screen],
		cup]
	if not summer.is_empty(): actions[0] = ["SUMMER","Day %d of the tournaments"%summer.day,"forward",a.summer_ui.open.bind(a)]
	var show: String = a.Prizes.tonight(c)
	if show!="" and not in_academy: actions[4 if player else 1] = ["AWARD NIGHT",a.Prizes.night(c,c.season-1,show).title,"star",a.gala_ui.open.bind(a,show)]
	if player and c.squad()[9].has("uid") and show=="": actions[4] = ["PLAYER FILE","Record and history","file",a.selection.biography.bind(a)]
	if free: actions = a.contract_ui.actions(a,c)+actions.slice(4)
	for i in actions.size():
		var b = tile(a,94+i*291,636,277,150,actions[i][3])
		b.title = actions[i][0]
		b.note = actions[i][1]
		b.mark = actions[i][2]
		b.px = 34

	var wide = 1142
	if c.mode!="":
		# The inbox shares the row with the news.
		wide = 700
		var mail = c.Inbox.unread(c)
		var box = tile(a,808,804,428,126,a.club_ui.inbox.bind(a))
		box.accessibility_name = ("Agent inbox" if player else "Inbox")+", %d unread"%mail
		box.content = func(s,ink,active):
			Style.icon(s,"mail",Vector2(58,63),56,ink if active else LIME)
			if mail>0:
				s.draw_circle(Vector2(82,40),17,Style.CORAL,true,-1,true)
				Style.text(s,mail,Rect2(65,23,34,34),24,NAVY,true,Style.CENTRE)
			var latest_mail = c.Inbox.rows(c)
			Style.text(s,"ACADEMY INBOX" if in_academy else "AGENT INBOX" if player else "INBOX",Rect2(108,18,290,28),25,ink if active else LIME)
			Style.prose(s,latest_mail[0].title if latest_mail.size() else "No messages yet",Rect2(108,46,300,66),27,ink,2)
	# The kit room sits between the news and the inbox.
	wide -= 212
	var room = tile(a,94+wide+12,804,200,126,a.launch.open.bind(a))
	room.accessibility_name = "Club kits and sponsor"
	room.content = func(s,ink,active):
		var strips = a.Kits.season_set(c.kit_id(c.club_id)) if c.kit_id(c.club_id)>=36 or c.season>1 else [a.club_kit()]
		Style.text(s,"KITS",Rect2(18,14,120,30),27,ink if active else LIME,true)
		for i in strips.size(): _jersey(s,Rect2(16+i*58,46,52,62),strips[i])
	var story = tile(a,94,804,wide,126,a.news_ui.open.bind(a))
	var top = a.news_ui.stories(a,"Top stories")[0]
	var line = a.Newsroom.headline(c,top)
	var view = a.news_ui.Pictures.of(a,top)[0]
	story.accessibility_name = "Club news. "+line
	story.content = func(s,ink,active):
		a.news_ui.Pictures.paint(a,s,view,Rect2(8,8,196,110))
		Style.text(s,"NEWS",Rect2(222,12,wide-240,28),25,ink if active else LIME)
		Style.banner(s,line,Rect2(222,40,wide-246,76),34 if wide>900 else 30,ink,2)
	a.desk.developed.connect(story.queue_redraw.unbind(1))
	if player and (in_academy or c.squad()[9].has("academy")):
		var r = a.Academy.record(c)
		var path = tile(a,1250,804,576,126,a.academy_ui.show.bind(a))
		var words = "FIRST TEAM OFFER" if a.Academy.ready(c) else "ACADEMY PROGRESS" if in_academy else "ACADEMY HISTORY"
		path.accessibility_name = words.capitalize()
		path.content = func(s,ink,active):
			Style.icon(s,"star",Vector2(56,63),58,ink if active else LIME)
			Style.text(s,words,Rect2(108,18,300,28),25,ink if active else LIME)
			Style.text(s,"%d apps"%r.apps,Rect2(400,18,150,28),25,ink,false,Style.RIGHT)
			for i in 3:
				var fact = [["Apps",a.Academy.apps(r),6],["Merit",r.merit,12],["Trust",c.trust,45]][i]
				Style.text(s,"%s  %d/%d"%fact,Rect2(110+i*148,48,138,28),23,ink if active else SOFT)
				Style.meter(s,Rect2(110+i*148,82,136,14),float(fact[1])/fact[2],NAVY if active else LIME,Color("00000030") if active else Color("ffffff22"))
		footer(a,_status(c),c.save_error,TABS)
		return
	if player:
		var S = c.Story
		var points: int = c.Skills.points(c)
		var wait: Dictionary = S.waiting(c)
		var worth: String = S.money(S.value(c))
		var rank: String = S.title(c)
		var part: float = c.squad()[9].xp.have/c.Skills.need(c.squad()[9].xp.earned)
		var now: Dictionary = c.Saga.strap(c)
		if now.has("stake"): part = c.Saga.share(now.stake)
		var marks: int = c.Milestones.waiting(c)
		var book = tile(a,1250,804,576,126,a.story_ui.moment.bind(a) if not wait.is_empty() else a.story_ui.open.bind(a,"Milestones") if marks and now.is_empty() else a.story_ui.open.bind(a,"Storyline" if points==0 or not now.is_empty() else "Abilities"))
		book.accessibility_name = "Your story"
		book.content = func(s,ink,active):
			Style.icon(s,"talk" if not wait.is_empty() else now.get("icon","star"),Vector2(56,63),58,ink if active else LIME)
			Style.text(s,"A MOMENT FOR YOU" if not wait.is_empty() else now.name.to_upper() if not now.is_empty() else "YOUR STORY",Rect2(108,16,280,28),25,ink if active else LIME)
			Style.text(s,worth,Rect2(400,14,152,32),30,ink,true,Style.RIGHT)
			Style.text(s,wait.title if not wait.is_empty() else (now.title if now.title.to_lower()!=now.name.to_lower() or not now.has("stake") else now.stake.text) if not now.is_empty() else "%d milestone%s to collect"%[marks,"" if marks==1 else "s"] if marks else "%d ability point%s to spend"%[points,"" if points==1 else "s"] if points>0 else rank,Rect2(108,44,440,38),29,ink)
			var spare := points>0 and not now.is_empty() and wait.is_empty()
			Style.meter(s,Rect2(110,94,300 if spare else 436,12),part,NAVY if active else LIME,Color("00000030") if active else Color("ffffff22"))
			if spare: Style.text(s,"+%d ability"%points,Rect2(420,82,130,34),23,ink if active else Style.GOLD,false,Style.RIGHT)
		footer(a,_status(c),c.save_error,TABS)
		return
	var target = tile(a,1250,804,576,126,a.hub.bind("Season"))
	target.accessibility_name = "Season target"
	target.content = func(s,ink,active):
		Style.icon(s,"target",Vector2(56,63),58,ink if active else LIME)
		Style.text(s,"SEASON TARGET",Rect2(108,18,240,28),25,ink if active else LIME)
		Style.text(s,"%d / %d %s"%[c.progress(),c.objective(),"clean sheets" if c.Keeper.mine(c) else "goals + assists" if player else "points"],Rect2(300,18,250,28),25,ink,false,Style.RIGHT)
		Style.meter(s,Rect2(110,66,436,20),float(c.progress())/c.objective(),NAVY if active else LIME,Color("00000030") if active else Color("ffffff22"))
	footer(a,_status(c),c.save_error,TABS)

## Offers, or else the clubs that are interested.
func _market_note(c) -> String:
	if c.offers.size(): return "1 offer" if c.offers.size()==1 else "%d offers"%c.offers.size()
	var eyes: int = c.Interest.list(c).size()
	return "%d club%s watching"%[eyes,"" if eyes==1 else "s"] if eyes else "No offers"

## Small flat shirt in a kit's colours.
func _jersey(s,box,kit):
	var at = func(x,y): return box.position+Vector2(x,y)*box.size
	var body = PackedVector2Array([at.call(.26,.02),at.call(.40,.02),at.call(.50,.10),at.call(.60,.02),at.call(.74,.02),at.call(.80,.30),at.call(.78,1.0),at.call(.22,1.0),at.call(.20,.30)])
	s.draw_colored_polygon(PackedVector2Array([at.call(.26,.02),at.call(.0,.22),at.call(.10,.44),at.call(.24,.34)]),kit.get("arms",kit.shirt))
	s.draw_colored_polygon(PackedVector2Array([at.call(.74,.02),at.call(1.0,.22),at.call(.90,.44),at.call(.76,.34)]),kit.get("arms",kit.shirt))
	s.draw_colored_polygon(body,kit.shirt)
	var ink = kit.get("weave_ink",kit.trim)
	match kit.pattern:
		"rails","fadestripes","stripe": for k in 3: s.draw_rect(Rect2(at.call(.28+k*.17,.12),Vector2(.09*box.size.x,.86*box.size.y)),ink)
		"hooped","ribs","hoops","hoopfade": for k in 4: s.draw_rect(Rect2(at.call(.22,.24+k*.19),Vector2(.56*box.size.x,.09*box.size.y)),ink)
		"halves": s.draw_rect(Rect2(at.call(.5,.10),Vector2(.28*box.size.x,.90*box.size.y)),ink)
		"sash": s.draw_line(at.call(.27,.10),at.call(.74,.92),ink,box.size.x*.13)
		"centre": s.draw_rect(Rect2(at.call(.40,.10),Vector2(.20*box.size.x,.90*box.size.y)),ink)
		"twin","band": s.draw_rect(Rect2(at.call(.21,.36),Vector2(.58*box.size.x,.20*box.size.y)),ink)
	body.append(body[0])
	s.draw_polyline(body,Color("ffffff60"),1.2,true)

func _status(c):
	return "SAVE FAILED   •   CHECK DISK SPACE" if c.save_error else "AUTOSAVE ON"

## A cup night on the large tile, in the colours of the competition.
func _cup_night(s,active,a,c,decision,f):
	var tour = f.get("tour",f.get("young",""))
	var look = a.LeagueStyle.tournament(tour) if tour in a.LeagueStyle.CUPS else {}
	var glow: Color = look.get("accent",LIME)
	Style.fade(s,Rect2(0,0,770,300),Color(look.get("base",Color("04102a")),.86),Color(look.get("panel",Color("04102a")),.55),true)
	Style.text(s,f.key.to_upper(),Rect2(34,18,440,40),36,glow,true)
	var minutes = f.get("minutes",90)
	var where = "" if f.has("country") else "NEUTRAL GROUND" if f.final else "AWAY" if f.away else "HOME"
	var leg = ["","   •   FIRST LEG","   •   SECOND LEG"][f.leg]
	Style.text(s,f.stage.to_upper()+leg+("   •   "+where if where!="" else ""),Rect2(330,22,406,34),25,WHITE,false,Style.RIGHT)
	var pair = [c.kit_id(c.club_id),f.id]
	var names = [f.get("country",c.club),f.opponent]
	if f.away:
		pair.reverse()
		names.reverse()
	for i in 2:
		var x = 60+i*400
		if f.has("country"): Flag.paint(s,Rect2(x+38,90,180,120),names[i])
		else: paint_crest(s,pair[i],Rect2(x+60,72,136,146))
		Style.text(s,names[i].to_upper(),Rect2(x-30,226,316,38),35,WHITE,true,Style.CENTRE)
	Style.text(s,"V",Rect2(335,86,100,80),66,glow,true,Style.CENTRE)
	_sky(s,a,c,f)
	if f.leg==2:
		var sum = [f.carry[1],f.carry[0]] if f.away else f.carry
		Style.text(s,"%d – %d from the first leg"%sum,Rect2(185,266,400,28),25,SOFT,false,Style.CENTRE)
	elif f.get("summer",false): Style.text(s,"%s   •   %s"%[f.arena,"You start" if minutes==90 else "You come on for the last %d minutes"%minutes],Rect2(135,266,500,28),23,SOFT,false,Style.CENTRE)
	elif minutes<90: Style.text(s,"You come on for the last %d minutes"%minutes,Rect2(185,266,400,28),23,SOFT,false,Style.CENTRE)
	else:
		var rest = Agenda.matches(c).filter(func(m): return not m.done).slice(1)
		var then = "%s against %s"%[Agenda.brief(rest[0].name),rest[0].other] if rest.size() else "the academy match" if a.Academy.active(c) else "the league match"
		Style.text(s,"%s: %s"%[a.career.Week.weekday(c,rest[0].before if rest.size() else 0).left(3),then] if rest.size() else "Then comes "+then,Rect2(135,266,500,28),23,SOFT,false,Style.CENTRE)
	var bar = Rect2(0,316,770,88)
	var ink = NAVY
	if active: Style.slab(s,bar,Style.HOT,Style.WARM,40)
	else: ink = Style.action(s,bar,40)
	Style.text(s,"PLAY THE FINAL" if f.final and f.has("young") else "PLAY FOR %s"%f.country.to_upper() if f.has("country") else "PLAY YOUTH MATCH" if f.has("young") else "COME ON AS SUB" if decision.role=="Substitute" else "PLAY CUP FINAL" if f.final else "PLAY CUP MATCH",Rect2(34,322,430,76),54,ink,true)
	Style.icon(s,"trophy",Vector2(664,360),52,ink)
	Style.chevron(s,Vector2(730,356),13,ink,4.5)

## Kick-off, weather and temperature between the two crests.
func _sky(s, a, c, fixture: Dictionary) -> void:
	if a.options.climate==1: return
	var w: Dictionary = a.options.Climate.of_match(c,fixture)
	Style.text(s,a.options.Climate.clock(w.hour),Rect2(325,160,120,28),24,WHITE,true,Style.CENTRE)
	Style.icon(s,w.icon,Vector2(361,208),32,Style.sky_tone(w.icon))
	Style.text(s,"%d°"%w.temp,Rect2(382,190,60,36),25,WHITE)

## The large tile while national teams play their tournaments.
func _summer(s,_ink,active,a,c,now):
	Style.fade(s,Rect2(0,0,770,300),Style.blue("04102ac8"),Style.blue("04102a60"),true)
	Style.text(s,"THE SUMMER OF %d"%a.Nations.year(now.season),Rect2(34,20,440,46),42,LIME,true)
	Style.text(s,"DAY %d"%now.day,Rect2(480,26,256,34),28,WHITE,true,Style.RIGHT)
	for i in mini(4,now.open.size()):
		var t = now.open[i]
		var tone = Color(a.LeagueStyle.CUPS.get(t.key,"0 0 ffd35c 0 0").split(" ")[2])
		Style.slab(s,Rect2(28,78+i*54,714,48),Color(tone,.24),Color(tone,.05),12)
		Style.icon(s,"trophy",Vector2(60,102+i*54),30,tone)
		Style.text(s,t.name,Rect2(92,78+i*54,380,48),28,WHITE)
		Style.text(s,a.Youth.stage(t,t.done),Rect2(470,78+i*54,256,48),23,SOFT,false,Style.RIGHT)
	var bar = Rect2(0,316,770,88)
	var ink = NAVY
	if active: Style.slab(s,bar,Style.HOT,Style.WARM,40)
	else: ink = Style.action(s,bar,40)
	Style.text(s,"FOLLOW THE TOURNAMENTS",Rect2(34,322,560,76),54,ink,true)
	Style.icon(s,"globe",Vector2(664,360),52,ink)
	Style.chevron(s,Vector2(730,356),13,ink,4.5)

func _fixture(s,_ink,active,a,c,decision,youth):
	if youth.has("tour") or youth.has("young"):
		_cup_night(s,active,a,c,decision,youth)
		return
	var called = youth.has("country")
	var junior = youth.get("academy",false)
	var pair = [c.club_id,youth.other if junior else c.opponent_id()]
	var home = not youth.away if not youth.is_empty() else c.fixtures()[0][0]==c.club_id
	if not home: pair.reverse()
	var table = (a.Academy.standings(c,c.season) if junior else c.standings()).map(func(r):return r.name)
	Style.fade(s,Rect2(0,0,770,300),Style.blue("04102ac8"),Style.blue("04102a60"),true)
	Style.text(s,"ROUND %d"%c.week,Rect2(34,22,240,34),32,LIME,true)
	Style.text(s,c.match_date().to_upper()+"   •   "+("HOME" if home else "AWAY"),Rect2(280,22,456,34),25,WHITE,false,Style.RIGHT)
	for i in 2:
		var x = 60+i*400
		if called:
			var nation = youth.country if i==0 else youth.opponent
			Flag.paint(s,Rect2(x+38,96,180,120),nation)
			Style.text(s,nation.to_upper(),Rect2(x-30,232,316,42),38,WHITE,true,Style.CENTRE)
			continue
		paint_crest(s,index_of(a,pair[i]),Rect2(x+60,72,136,146))
		Style.text(s,c.CLUBS[pair[i]].to_upper(),Rect2(x-30,226,316,38),35,WHITE,true,Style.CENTRE)
		if junior:
			Style.text(s,"UNDER 18   •   "+ordinal(table.find(c.CLUBS[pair[i]])+1),Rect2(x-30,268,316,26),24,SOFT,false,Style.CENTRE)
			continue
		var form = form_of(c,pair[i])
		Style.text(s,ordinal(table.find(c.CLUBS[pair[i]])+1),Rect2(x-30,268,(316-form.length()*29)*.5 if form!="" else 316,26),24,SOFT,false,Style.RIGHT if form!="" else Style.CENTRE)
		for k in form.length():
			Style.outcome(s,Rect2(x-30+(316-form.length()*29)*.5+14+k*29,269,24,24),form[k])
	Style.text(s,"V",Rect2(335,86,100,80),66,LIME,true,Style.CENTRE)
	_sky(s,a,c,youth)
	if not junior and not called:
		var derby = Rivals.between(Rivals.key_of(c,pair[0]),Rivals.key_of(c,pair[1]))
		if not derby.is_empty():
			var label = derby.name.to_upper()
			var wide = Style.measure(label,25,true)+46
			Style.chip(s,Rect2(385-wide*.5,60,wide,36),label,Style.GOLD,NAVY,25,true)
	# Call to action along the bottom edge.
	var bar = Rect2(0,316,770,88)
	var ink = NAVY
	if active: Style.slab(s,bar,Style.HOT,Style.WARM,40)
	else: ink = Style.action(s,bar,40)
	if not youth.is_empty():
		Style.text(s,"PLAY FOR YOUR COUNTRY" if called else "PLAY ACADEMY MATCH",Rect2(34,322,440,76),50,ink,true)
		var r = a.Academy.record(c)
		Style.text(s,youth.key.to_upper(),Rect2(440,328,270,32),25,ink,false,Style.RIGHT)
		Style.text(s,"FIRST TEAM OFFER WAITING" if a.Academy.ready(c) else "FORM %.1f   •   TRUST %d"%[c.form,c.trust],Rect2(440,360,270,28),23,ink,false,Style.RIGHT)
		Style.chevron(s,Vector2(730,356),13,ink,4.5)
		return
	var verb = "SIMULATE ROUND" if not decision.minutes else "COME ON AS SUB" if decision.role=="Substitute" else "PLAY MATCH"
	if c.mode=="player" and decision.minutes and decision.position!=c.squad()[9].position: verb = "PLAY AS "+decision.position if decision.role=="Starter" else "SUB AS "+decision.position
	Style.text(s,verb,Rect2(34,322,430,76),54,ink,true)
	if c.mode=="player":
		var pro = c.squad()[9]
		var gone = c.Medical.away(pro)
		Style.text(s,c.Medical.reason(pro).to_upper() if gone else decision.status.to_upper(),Rect2(440,328,270,32),27,ink,false,Style.RIGHT)
		Style.text(s,"OUT FOR %d ROUND%s"%[gone,"" if gone==1 else "S"] if gone else "TRUST %d   •   FITNESS %d"%[c.trust,c.fitness],Rect2(440,360,270,28),23,ink,false,Style.RIGHT)
	Style.chevron(s,Vector2(730,356),13,ink,4.5)

func _mini_table(s,ink,active,a,c,junior=false):
	var table = a.Academy.standings(c,c.season) if junior else c.standings()
	var rank = table.map(func(r):return r.name).find(c.club)
	Style.text(s,"U18 TABLE" if junior else "LEAGUE TABLE",Rect2(26,16,300,40),36,ink,true)
	Style.text(s,"P",Rect2(330,20,40,34),23,ink if active else SOFT,false,Style.CENTRE)
	Style.text(s,"PTS",Rect2(394,20,58,34),23,ink if active else SOFT,false,Style.CENTRE)
	var start = clampi(rank-3,0,maxi(0,table.size()-7))
	for i in mini(7,table.size()):
		var n = start+i
		var row = table[n]
		var y = 66+i*47
		var own = rank==n
		if own: Style.slab(s,Rect2(10,y,462,43),Color(LIME,.20) if not active else Color("ffffff80"),Color(LIME,.05) if not active else Color("ffffff40"))
		var tone = (LIME if own else WHITE) if not active else ink
		Style.text(s,n+1,Rect2(22,y,38,43),25,tone,false,Style.CENTRE)
		paint_crest(s,index_of(a,c.CLUBS.find(row.name)),Rect2(68,y+4,34,36))
		Style.text(s,row.name,Rect2(114,y,212,43),27,tone)
		Style.text(s,row.played,Rect2(330,y,40,43),25,tone,false,Style.CENTRE)
		Style.text(s,row.pts,Rect2(394,y,58,43),28,tone,true,Style.CENTRE)

# ---- league, results, season and records tabs ----

func tables(a,c,tab):
	match tab:
		"League": _league(a,c)
		"Results": _results(a,c)
		"Season": _season(a,c)
		"Records": _records(a,c)

func _league(a,c):
	var rows = c.standings()
	var count = rows.size()
	a.panel(94,214,1160,734,c.Universe.titles[c.league_id],"Round %d of %d"%[c.week,c.rounds()])
	var data = []
	for n in count:
		var row = rows[n]
		var id = c.CLUBS.find(row.name)
		data.append([n+1,index_of(a,id),row.name,row.played,row.wins,row.draws,row.losses,row.gf,row.ga,"%+d"%row.gd if row.gd else "0",row.pts,form_of(c,id)])
	var columns = [{"title":"","w":58,"align":1},{"kind":"crest","w":56},{"title":"CLUB","w":330}]
	for key in ["P","W","D","L","GF","GA","GD"]:
		columns.append({"title":key,"w":68,"align":1,"tone":SOFT})
	columns.append({"title":"PTS","w":78,"align":1,"display":true})
	columns.append({"title":"FORM","w":140,"align":1,"kind":"form"})
	var grid = a.table(112,274,1128,columns,data,mini(52,roundi(630.0/count)),{rows.map(func(r):return r.name).find(c.club):LIME})
	grid.px = 27 if count<=14 else 24
	# Scorers and the next round fill the side column.
	a.panel(1272,214,554,372,"Top scorers","This season")
	var scorers = Legacy.ranked(c.legacy,true,"All","goals") if not c.legacy.is_empty() else []
	scorers = scorers.filter(func(p):return p.goals>0)
	if scorers.is_empty():
		type(a,"Goals appear after the first round.",1300,290,27,500,SOFT)
	else:
		var lines = []
		var own = {}
		for i in mini(6,scorers.size()):
			var p = scorers[i]
			lines.append([i+1,index_of(a,c.CLUBS.find(p.club)) if p.club in c.CLUBS else null,p.name,p.goals])
			if p.club==c.club: own[i] = LIME
		a.table(1288,268,522,[{"w":50,"align":1},{"kind":"crest","w":54},{"title":"PLAYER","w":326},{"title":"GOALS","w":92,"align":1,"display":true}],lines,45,own,30)
	a.panel(1272,604,554,344,"This round",c.match_date())
	var games = c.fixtures()
	var step = mini(46,266/games.size())
	a.paint(1288,662,522,280,func(s):
		for i in games.size():
			var y = i*step
			var mine = c.club_id in games[i]
			if i%2==0: s.draw_rect(Rect2(0,y,522,step-2),Color("ffffff0c"))
			for k in 2:
				var tone = LIME if mine else WHITE
				var edge = mini(32,step-6)
				Style.text(s,c.CLUBS[games[i][k]],Rect2(6 if k==0 else 312,y,204,step-2),mini(25,step-7),tone,false,Style.RIGHT if k==0 else Style.LEFT)
				paint_crest(s,index_of(a,games[i][k]),Rect2(216 if k==0 else 274,y+(step-2-edge)*.5,edge,edge))
			Style.text(s,"v",Rect2(248,y,26,step-2),22,Style.MUTE,false,Style.CENTRE))

func _score_row(a,s,c,row,y,step,width):
	var mine = c.club_id in [row[2],row[3]]
	var strip = Rect2(0,y,width,step-4)
	if mine:
		Style.fade(s,strip,Color(LIME,.22),Color(LIME,.05))
		s.draw_rect(Rect2(0,y,6,step-4),LIME)
	else:
		s.draw_rect(strip,Color("ffffff0e"))
	var middle = width*.5
	var edge = mini(46,step-10)
	for k in 2:
		var won = row[4+k]>row[5-k]
		var tone = LIME if mine and row[2+k]==c.club_id else WHITE if won or row[4]==row[5] else SOFT
		Style.text(s,c.CLUBS[row[2+k]],Rect2(20 if k==0 else middle+124,y,middle-144,step-4),mini(30,step-14),tone,false,Style.RIGHT if k==0 else Style.LEFT)
		paint_crest(s,index_of(a,row[2+k]),Rect2(middle-114 if k==0 else middle+68,y+(step-4-edge)*.5,edge,edge))
	Style.slab(s,Rect2(middle-58,y+4,116,step-12),Style.blue("1a4185"),Style.blue("123064"),0,(step-12)*Style.SLANT)
	Style.text(s,"%d – %d"%[row[4],row[5]],Rect2(middle-58,y,116,step-4),mini(34,step-12),WHITE,true,Style.CENTRE)

func _results(a,c):
	var count = c.CLUBS.size()/2
	var latest_round = c.archive.slice(-count) if c.archive.size() else []
	a.panel(94,214,1060,734,"Latest results","Season %d   •   Round %d"%[latest_round[0][0],latest_round[0][1]] if latest_round.size() else "")
	if latest_round.is_empty():
		type(a,"Complete a round to see the scores.",122,300,30,980,SOFT)
	else:
		var step = mini(72,648/count)
		a.paint(112,284,1024,656,func(s):
			for i in count: _score_row(a,s,c,latest_round[i],i*step,step,1024))
	# Every competition, not only the league.
	var mine = Agenda.played(c,10)
	a.panel(1172,214,654,560,"Your season","Every match, the newest first")
	if mine.is_empty():
		type(a,"No matches played yet.",1200,300,28,600,SOFT)
	else:
		a.paint(1172,270,654,500,func(s):
			for i in mine.size():
				var m = mine[i]
				var y = 2+i*49.0
				if i%2==0: s.draw_rect(Rect2(10,y,634,48),Color("ffffff0c"))
				Style.text(s,m.week,Rect2(14,y,44,48),24,SOFT,false,Style.CENTRE)
				Style.icon(s,m.icon,Vector2(76,y+24),22,{"globe":Color("8fd0ff"),"ball":Style.MUTE}.get(m.icon,Style.GOLD))
				if m.nation: Flag.paint(s,Rect2(100,y+10,44,28),m.other)
				else:
					var index = index_of(a,m.club) if m.has("club") else a.Newsroom.locate(c,m.other)
					if index>=0: paint_crest(s,index,Rect2(102,y+5,38,38))
				Style.text(s,m.other,Rect2(156,y+(0 if m.icon=="ball" else 2),300,48 if m.icon=="ball" else 27),25 if m.icon=="ball" else 23,WHITE)
				if m.icon!="ball": Style.text(s,Agenda.full(m.name,m.stage),Rect2(156,y+26,300,20),17,SOFT)
				if m.place!="": Style.text(s,m.place,Rect2(456,y,30,48),21,SOFT,false,Style.CENTRE)
				Style.text(s,"%d – %d"%m.score,Rect2(486,y,100,48),30,WHITE,true,Style.CENTRE)
				Style.outcome(s,Rect2(598,y+9,30,30),["L","D","W"][signi(m.score[0]-m.score[1])+1]))
	# Somebody who plays has a book of the season as well.
	var book: bool = c.mode == "player"
	var tiles := [["TOP ELEVEN","Team of the week","shield",a.eleven_ui.open.bind(a)],["SIMULATE ON","More rounds","forward",a.onward_ui.open.bind(a)]]
	# The archive has a tile under Records as well.
	if book: tiles.push_front(["YOUR SEASON",c.Tally.short(c),"chart",a.season_ui.open.bind(a)])
	else: tiles.insert(1,["ARCHIVE","Every score","calendar",a.archive_screen])
	var wide := 210.0
	for i in tiles.size():
		var t = tile(a,1172+i*(wide+12),792,wide,156,tiles[i][3])
		t.title = tiles[i][0]
		t.note = tiles[i][1]
		t.mark = tiles[i][2]
		t.px = 29

func _season(a,c):
	var player = c.mode=="player"
	# The way that is furthest stands in large, the others below it.
	var aims = c.aims()
	aims.sort_custom(func(x,y): return float(x[1])/x[2]>float(y[1])/y[2])
	var aim = aims[0]
	var ratio = clampf(float(aim[1])/aim[2],0,1)
	a.panel(94,214,860,360,"Season target","Reached" if c.target_met else "Raises your overall by 1")
	a.paint(94,274,860,300,func(s):
		Style.text(s,aim[1],Rect2(28,6,320,150),160,LIME,true)
		var wide = Style.measure(aim[1],160,true)
		Style.text(s,"/ %d"%aim[2],Rect2(48+wide,54,300,80),76,WHITE,true)
		Style.text(s,aim[0],Rect2(440,70,390,50),36,SOFT,false,Style.RIGHT)
		Style.meter(s,Rect2(32,182,796,26),ratio)
		Style.text(s,"Target complete. Your overall went up." if c.target_met else "%d more to go with %d rounds left"%[maxi(0,aim[2]-aim[1]),c.rounds()-c.week+1],Rect2(32,216,796,38),29,WHITE)
		if aims.size()>1 and not c.target_met: Style.text(s,"or  "+"   or  ".join(aims.slice(1).map(func(x): return "%d of %d %s"%[x[1],x[2],x[0]])),Rect2(32,254,796,34),25,SOFT))
	a.panel(972,214,854,360,"Career so far","All competitions" if player else c.club)
	var facts = [["Overall","%.1f"%c.skill],["Titles",c.titles],["Targets met",c.targets_met],["League position",ordinal(c.standings().map(func(r):return r.name).find(c.club)+1)]]
	if player: facts = [["Overall","%.1f"%c.skill]]+c.Keeper.tiles(c.squad()[9],a.club_ui._ever(c))+[["Titles",c.titles],["Targets met",c.targets_met],["Form","%.1f"%c.form]]
	a.stats(1000,286,800,266,facts,3 if player else 2)
	a.panel(94,592,1732,356,"Past seasons")
	if c.season_log.is_empty():
		type(a,"Finish a season to start your record here.",122,670,30,1500,SOFT)
		return
	var lines = []
	for i in mini(5,c.season_log.size()):
		var past = c.season_log[-1-i]
		var sums: Dictionary = c.Tally.total(c,past.season) if player else {}
		lines.append(["%d–%02d"%[2025+past.season,(2026+past.season)%100],past.club,ordinal(past.rank).to_lower(),past.pts,past.wins,past.draws,past.losses,c.Keeper.two(c.squad()[9],sums)[0][3] if player else "–",c.Keeper.two(c.squad()[9],sums)[1][3] if player else "–","Met" if past.target_met else "Missed",past.winner])
	a.table(112,648,1696,[{"title":"SEASON","w":150},{"title":"CLUB","w":310},{"title":"FINISH","w":110,"align":1,"display":true},{"title":"PTS","w":90,"align":1},{"title":"W","w":80,"align":1},{"title":"D","w":80,"align":1},{"title":"L","w":80,"align":1},{"title":c.Keeper.two(c.squad()[9])[0][1],"w":110,"align":1},{"title":c.Keeper.two(c.squad()[9])[1][1],"w":120,"align":1},{"title":"TARGET","w":160,"align":1},{"title":"CHAMPIONS","w":406}],lines,50)

func _records(a,c):
	a.panel(94,214,1160,734,"Season records")
	if c.season_log.is_empty():
		type(a,"Complete a season to add the first line.",122,300,30,1080,SOFT)
	else:
		a.paint(112,284,1124,656,func(s):
			for i in mini(7,c.season_log.size()):
				var past = c.season_log[-1-i]
				var y = i*92
				var won = past.rank==1
				Style.slab(s,Rect2(0,y,1124,84),Color(Style.GOLD,.22) if won else Color("ffffff10"),Color("ffffff08"),20)
				Style.icon(s,"trophy" if won else "medal" if past.rank<=3 else "shield",Vector2(48,y+42),52,Style.GOLD if won else SOFT)
				Style.text(s,"%d–%02d"%[2025+past.season,(2026+past.season)%100],Rect2(94,y,150,84),36,WHITE,true)
				Style.text(s,past.club,Rect2(250,y+10,360,34),29,WHITE)
				Style.text(s,"%d wins   %d draws   %d losses"%[past.wins,past.draws,past.losses],Rect2(250,y+43,360,30),23,SOFT)
				Style.text(s,ordinal(past.rank),Rect2(620,y,130,84),46,Style.GOLD if won else LIME,true,Style.CENTRE)
				Style.text(s,"%d pts"%past.pts,Rect2(752,y,110,84),28,WHITE,false,Style.CENTRE)
				Style.text(s,"Champions" if won else "Champions: "+past.winner,Rect2(870,y+10,236,34),24,SOFT,false,Style.RIGHT)
				Style.text(s,("%d %s   %d %s"%[c.Keeper.two(c.squad()[9],past)[0][3],c.Keeper.two(c.squad()[9])[0][2],c.Keeper.two(c.squad()[9],past)[1][3],c.Keeper.two(c.squad()[9])[1][2]]+("   •   " if past.target_met else "") if c.mode=="player" else "")+("Target met" if past.target_met else ""),Rect2(870,y+43,236,30),23,LIME,false,Style.RIGHT))
	var best = c.season_log.map(func(p):return p.rank)
	a.panel(1272,214,554,396,"Best marks")
	a.stats(1300,286,500,300,[["Titles",c.titles],["Best finish",ordinal(best.min()) if best.size() else "–"],["Seasons",c.season_log.size()],["Targets met",c.targets_met]],2)
	var archive = tile(a,1272,628,554,152,a.archive_screen)
	archive.title = "LEAGUE ARCHIVE"
	archive.note = "Every score from every round"
	archive.mark = "calendar"
	archive.px = 38
	var honours = tile(a,1272,796,554,152,a.legacy_ui.show_panel.bind(a,"Awards"))
	honours.title = "SEASON AWARDS"
	honours.note = "Winners and shortlists"
	honours.mark = "trophy"
	honours.px = 38

extends RefCounted

const Art = preload("res://ui/art.gd")
const Tile = preload("res://ui/tile.gd")
const LIME = Art.LIME
const WHITE = Color("f7fbff")
const SOFT = Color("bbd6fc")
const NAVY = Color("061735")

class Mark extends Control:
	var accent = Art.LIME
	func _draw():
		Art.logo(self,16,2,accent)

func type(a,value,x,y,px,w,tone=WHITE,display=false,align=HORIZONTAL_ALIGNMENT_LEFT):
	var l = a.label(value,x,y,px,tone,w)
	l.add_theme_font_override("font",Art.DISPLAY if display else Art.UI)
	l.horizontal_alignment = align
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l

func mark(a,x,y):
	var m = Mark.new()
	m.accent = a.themed(LIME)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.put(m,x,y,134,60)

func crest(a,id,x,y,w,league=-1):
	var index = id+a.career.Universe.offsets[a.career.league_id if league<0 else league]
	var texture = a.Kits.crest(index)
	if texture:
		var mark = TextureRect.new()
		mark.texture = texture
		mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		a.put(mark,x,y,w,w)
		return
	var badge = preload("res://ui/crest.gd").new()
	badge.club = id
	badge.primary = a.Kits.pair(index,index+1)[0].shirt
	if index>=12:
		badge.code = a.selection.name_for(index).left(3).to_upper()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.put(badge,x,y,w,w*1.1)

func base(a,sub=false):
	var art = Art.new()
	art.brand = a.brand
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.dim = sub
	a.put(art,0,0,1920,1080)
	mark(a,94,54)
	type(a,"FOOTBALL EMPIRE",244,42,53,530,WHITE,true)

func tile(a,x,y,w,h,callback,photo=-1,anchor=.5):
	var b = Tile.new()
	b.brand = a.brand
	b.photo = photo
	b.anchor = anchor
	b.pressed.connect(preload("res://game/audio.gd").menu.bind(a))
	b.pressed.connect(callback)
	a.put(b,x,y,w,h)
	return b

func nav(a,items,active="HOME"):
	a.rect(94,148,1732,63,Color("061531e0"))
	var x = 94
	for entry in items:
		var b = tile(a,x,148,entry[1],63,entry[2])
		b.caption = entry[0]
		b.tab = true
		b.current = entry[0]==active
		x+=entry[1]

func footer(a,detail,warn=false):
	a.rect(94,961,1732,2,Color("b2caff60"))
	type(a,"ENTER  /  A",94,980,25,120,LIME)
	type(a,"Select",219,980,25,125)
	type(a,"STICK  /  D-PAD",334,980,25,190,LIME)
	type(a,"Navigate",541,980,25,150)
	type(a,detail,750,979,25,1076,Color.ORANGE_RED if warn else SOFT,false,HORIZONTAL_ALIGNMENT_RIGHT)

func tag(a,text,x,y,w):
	a.rect(x,y,w,39,LIME)
	type(a,text,x,y,25,w,NAVY,false,HORIZONTAL_ALIGNMENT_CENTER)

func title(a):
	a.clear("title")
	base(a)
	type(a,"SINGLE PLAYER",1366,53,33,460,WHITE,false,HORIZONTAL_ALIGNMENT_RIGHT)
	a.rect(94,237,1732,686,Color("03112770"))
	var hero = tile(a,94,237,977,686,a.selection.choose.bind(a,"player"),0)
	var quick = tile(a,1093,237,733,333,a.selection.choose.bind(a,"quick"),1,.56)
	var manager = tile(a,1093,590,733,333,a.selection.choose.bind(a,"manager"),2,.19)
	nav(a,[["HOME",185,hero.grab_focus],["CROSSING PRACTICE",335,a.start_game.bind("practice")],["CONTROLS",210,a.guide.bind(a.title)],["SETTINGS",197,a.options.panel.bind(a)],["EXIT",134,a.get_tree().quit]])
	type(a,"PLAY",1638,157,28,155,SOFT,false,HORIZONTAL_ALIGNMENT_RIGHT)
	var resume = not a.career.slots("player").is_empty()
	tag(a,"CAREERS" if resume else "NEW CAREER",143,289,156)
	type(a,"PLAYER",136,497,117,660,WHITE,true)
	type(a,"CAREER",136,600,117,660,LIME,true)
	a.rect(147,785,60,5,LIME)
	type(a,"Take control of your pro." if resume else "Create your pro and earn your place.",146,811,32,814)
	tag(a,"11  v  11",1133,273,106)
	type(a,"KICK OFF",1127,395,78,635,WHITE,true)
	type(a,"Play an exhibition match",1134,496,30,633)
	tag(a,"CAREERS" if not a.career.slots("manager").is_empty() else "NEW CAREER",1133,626,156)
	type(a,"MANAGER CAREER",1126,769,62,683,WHITE,true)
	type(a,"Build your squad and lead the club",1134,851,29,642)
	footer(a,"FOOTBALL EMPIRE    /    "+ProjectSettings.get_setting("application/config/version"))
	a.first = hero
	hero.grab_focus()
	hero.focus_neighbor_right = hero.get_path_to(quick)
	hero.focus_neighbor_bottom = hero.get_path_to(manager)

func dashboard(a,tab="Central"):
	var c = a.career
	var player = c.mode=="player"
	a.clear("hub" if tab=="Central" else "tables")
	base(a)
	if not a.brand.is_empty():
		a.rect(659,51,375,56,a.brand.panel)
		a.rect(659,51,7,56,a.brand.stripe)
		type(a,a.brand.title,677,60,26,348,a.brand.accent,true,HORIZONTAL_ALIGNMENT_CENTER)
	crest(a,c.club_id,1755,41,70)
	type(a,c.club.to_upper(),1041,28,38,688,WHITE,true,HORIZONTAL_ALIGNMENT_RIGHT)
	type(a,("MANAGER   •   "+c.manager_name.to_upper() if not c.manager_name.is_empty() else c.mode.to_upper()+" CAREER")+"     /     %d–%02d"%[2025+c.season,(2026+c.season)%100],1041,82,25,688,SOFT,false,HORIZONTAL_ALIGNMENT_RIGHT)
	var youth = preload("res://career/cups.gd").youth_call(c)
	var in_academy = a.Academy.active(c)
	var called = not youth.is_empty()
	var academy = a.Academy.fixture(c) if not called else {}
	var junior = not academy.is_empty()
	var play = tile(a,94,237,704,395,a.start_game.bind(c.mode,true,academy if junior else youth),3)
	nav(a,[["CENTRAL",206,play.grab_focus if tab=="Central" else a.hub],["SQUAD",182,a.hub.bind("Squad")],["LEAGUE",183,a.hub.bind("League")],
		["RESULTS",187,a.hub.bind("Results")],["SEASON",190,a.hub.bind("Season")],["RECORDS",195,a.hub.bind("Records")],
		["LEGACY",187,a.legacy_ui.show_panel.bind(a,"Legacy")],["SAVES",163,a.club_ui.saves.bind(a)],["MENU",139,a.title]],tab.to_upper())
	var pair = [c.club_id,academy.other if junior else c.opponent_id()]
	var decision = c.match_plan()
	tag(a,"PLAY U18" if called else "ACADEMY" if junior else "SIMULATE" if not decision.minutes else "COME ON" if decision.role=="Substitute" else "PLAY MATCH",127,266,166)
	type(a,"ROUND %02d    /    "%c.week+c.match_date().to_upper(),309,265,26,455,WHITE,false,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 2:
		var name = c.CLUBS[pair[i]]
		if called:
			name = youth.country if i==0 else youth.opponent
			a.show_flag(name,202+i*354,334,136)
		else:
			crest(a,pair[i],202+i*354,334,136)
		type(a,name.to_upper(),100+i*354,491,32,341,WHITE,true,HORIZONTAL_ALIGNMENT_CENTER)
	type(a,"V",393,351,64,106,LIME,true,HORIZONTAL_ALIGNMENT_CENTER)
	if called:
		type(a,"U18 INTERNATIONAL FRIENDLY",135,543,23,620,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)
		type(a,"CALLED UP   /   STARTING XI     •     PLAY BEFORE ADVANCING",117,580,22,645,LIME,false,HORIZONTAL_ALIGNMENT_CENTER)
	elif junior:
		type(a,academy.key.to_upper()+("    /    AWAY" if academy.away else "    /    HOME"),135,543,23,620,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)
		var r = a.Academy.record(c)
		type(a,"FIRST TEAM OFFER   •   OPEN ACADEMY" if a.Academy.ready(c) else "%d APPS    /    %d MERIT    /    %d TRUST"%[r.apps,r.merit,c.trust],117,580,22,645,LIME,false,HORIZONTAL_ALIGNMENT_CENTER)
	else:
		if player:
			type(a,decision.status.to_upper()+"    /    "+decision.role.to_upper()+"    •    TRUST "+str(c.trust),117,580,22,645,LIME,false,HORIZONTAL_ALIGNMENT_CENTER)
		type(a,("HOME" if c.fixtures()[0][0]==c.club_id else "AWAY")+"   •   "+c.Universe.titles[c.league_id].to_upper(),135,543,23,620,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)
	var cup_screen = ["WORLD FOOTBALL",a.global_ui.show_panel.bind(a)]
	for key in [c.competition_key,"Champions League"]:
		if not preload("res://career/cups.gd").fixture(c,key).is_empty():
			cup_screen = ["PLAY CUP MATCH",a.global_ui.cups.bind(a,c.competition_key,c.season,0 if key==c.competition_key else 1)]
			break
	if player:
		var cups = preload("res://career/cups.gd")
		for key in cups.NATIONAL:
			if not cups.fixture(c,key).is_empty():
				var index = cups.NATIONAL.keys().find(key)+(2 if c.league_id>=3 else 1)
				cup_screen = ["INTERNATIONAL",a.global_ui.cups.bind(a,c.competition_key,c.season,index)]
				break

	var actions = [
		["SIMULATE",a.simulate],["CALENDAR",a.club_ui.calendar.bind(a)],
		["TRANSFERS"+("   •   %d"%c.offers.size() if player and c.offers.size() else ""),a.club_ui.transfers.bind(a)],
		["TACTICS   /   "+a.TACTICS[c.tactic+1].to_upper(),a.tactics],
		["EDIT PLAYER" if player else "STARTING XI",a.profile if player else a.lineup_screen],
		cup_screen]
	if player and c.squad()[9].has("uid"): actions[4]=["PLAYER FILE",a.selection.biography.bind(a)]
	for i in actions.size():
		var x = 94+361*(i%2)
		var y = 651+97*(i/2)
		tile(a,x,y,343,80,actions[i][1])
		type(a,actions[i][0],x+24,y+15,32,307,WHITE,true)
	var who = c.squad()[9].name if player else c.club
	footer(a,"SAVE FAILED   •   CHECK DISK" if c.save_error else (("INBOX  %d     /     "%c.Inbox.unread(c)) if player and c.Inbox.unread(c)>0 else "")+"AUTOSAVE ON     /     ROUND %02d OF %02d"%[c.week,c.rounds()],c.save_error)
	a.first = play
	play.grab_focus()
	if tab!="Central":
		tables(a,c,tab)
		return
	tile(a,817,237,490,395,a.club_ui.development.bind(a) if player else a.train,-1 if player else 2)
	if player:
		var pro = c.squad()[9]
		var backdrop = preload("res://ui/portrait_backdrop.gd").new()
		backdrop.compact = true
		backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		a.put(backdrop,819,239,486,211)
		var portrait = a.put(preload("res://ui/player_preview.gd").new(),992,239,313,211)
		portrait.show_kit(pro.skin,pro.hair,pro.boots,pro.merged({"kit":a.club_kit()},true))
		portrait.zoom()
		portrait.stage.render_target_update_mode = SubViewport.UPDATE_ONCE
	type(a,"%.1f"%c.skill,848,265,77,238,LIME,true)
	type(a,"OVERALL",852,363,26,233)
	type(a,who.to_upper(),847,448,45,436,WHITE,true)
	if in_academy:
		var youth_stats = a.Academy.record(c)
		type(a,"U18    %d G     /     %d A"%[youth_stats.goals,youth_stats.assists],851,511,26,423,SOFT)
	else:
		type(a,("GOALS   %d    /    ASSISTS   %d"%[c.season_goals,c.season_assists]) if player else ("TITLES   %d"%c.titles),851,511,26,423,SOFT)
	var dev_title="DEVELOPMENT   ›"
	if player:
		var review=preload("res://career/coach.gd").report(c)
		if not review.is_empty():
			dev_title="DEV   /   TARGET %d OF 2   ›"%review.hits if review.active else "DEV   /   REVIEW READY   ›"
	type(a,dev_title if player else ("SQUAD TRAINED" if c.trained else "TRAIN SQUAD   ›"),851,566,30,414,LIME)
	tile(a,1326,237,500,395,a.academy_ui.show.bind(a,true) if in_academy else a.hub.bind("League"))
	type(a,"U18 TABLE" if in_academy else "LEAGUE TABLE",1354,251,38,320,WHITE,true)
	type(a,"P       PTS",1690,263,24,126,SOFT)
	var table = a.Academy.standings(c,c.season) if in_academy else c.standings()
	var rank = table.map(func(r):return r.name).find(c.club)
	for i in 6:
		var n = rank if i==5 and rank>5 else i
		var row = table[n]
		var y = 327+i*48
		var color = LIME if rank==n else WHITE
		a.rect(1349,y-4,445,1,Color("456087"))
		type(a,"%02d"%(n+1),1354,y,25,48,color)
		crest(a,c.CLUBS.find(row.name),1400,y+2,31)
		type(a,row.name,1448,y,25,222,color)
		type(a,row.played,1691,y,25,55,color)
		type(a,row.pts,1760,y,25,60,color)
	tile(a,817,651,1009,156,a.legacy_ui.show_panel.bind(a,"News"),2 if player else 1,.25)
	type(a,"CLUB NEWS",849,665,26,758,LIME)
	var news = c.legacy.get("news",[])
	var text = news[0].text if news.size() else c.club+" face "+c.opponent()+" in the season opener"
	var headline = type(a,text,848,711,31,742)
	headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	headline.size.y = 87
	if player and (in_academy or c.squad()[9].has("academy")):
		var youth_record = a.Academy.record(c)
		tile(a,817,824,1009,101,a.academy_ui.show.bind(a))
		type(a,"FIRST TEAM OFFER   ›" if a.Academy.ready(c) else "ACADEMY PROGRESS   ›" if in_academy else "ACADEMY HISTORY   ›",847,851,30,530,WHITE,true)
		type(a,"%d APPS   /   %d MERIT"%[youth_record.apps,youth_record.merit],1370,851,28,420,LIME,true,HORIZONTAL_ALIGNMENT_RIGHT)
		return
	tile(a,817,824,1009,101,a.hub.bind("Season"))
	type(a,"SEASON TARGET",847,851,30,275,WHITE,true)
	var ratio = clampf(float(c.progress())/c.objective(),0,1)
	a.rect(1101,870,343,10,Color("435379"))
	a.rect(1101,870,343*ratio,10,LIME)
	type(a,"%d / %d  "%[c.progress(),c.objective()]+("G + A" if player else "POINTS"),1481,851,30,315,LIME)

func tables(a,c,tab):
	a.rect(817,237,1009,688,Color("071a35f6"))
	type(a,{"League":"LEAGUE TABLE","Records":"SEASON RECORDS","Season":"SEASON PROGRESS","Results":"LATEST RESULTS"}[tab],852,248,40,890,LIME,true)
	a.rect(852,319,937,2,Color("547297"))
	match tab:
		"League":
			for j in 6:
				type(a,["P","W","D","L","GD","PTS"][j],1331+j*78,331,22,68,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)
			type(a,"CLUB",854,331,22,390,SOFT)
			var n = 0
			for row in c.standings():
				var step = 540/c.CLUBS.size()
				var px = mini(step-4,26)
				var y = 372+n*step
				n+=1
				var color = LIME if row.name==c.club else WHITE
				if n%2:
					a.rect(819,y-2,1005,step,Color("193353"))
				type(a,"%02d"%n,854,y,px,64,color)
				crest(a,c.CLUBS.find(row.name),914,y+1,mini(step-4,34))
				type(a,row.name,976,y,px,345,color)
				for j in 6:
					type(a,[row.played,row.wins,row.draws,row.losses,row.gd,row.pts][j],1331+j*78,y,px,68,color,j==5,HORIZONTAL_ALIGNMENT_CENTER)
		"Season":
			type(a,c.objective_text(),852,357,32,940)
			type(a,"TITLES   %d        TARGETS MET   %d"%[c.titles,c.targets_met],852,441,27,923,SOFT)
			var total = "GOALS   %d        ASSISTS   %d"%[c.goals,c.assists] if c.mode=="player" else "MANAGER"
			type(a,"CAREER     /     "+total+"        OVERALL   %.1f"%c.skill,852,495,27,935,SOFT)
			type(a,"PAST SEASONS",852,583,32,923,LIME,true)
			if c.season_log.is_empty():
				type(a,"Finish a season to see your record here.",852,657,29,917)
			for i in mini(4,c.season_log.size()):
				var past = c.season_log[-1-i]
				type(a,"S%02d     #%d     %d pts     %d wins    /    %d draws    /    %d losses"%[past.season,past.rank,past.pts,past.wins,past.draws,past.losses],852,657+i*56,27,931)
		"Results","Records":
			var entries = c.results if tab=="Results" else c.records
			if entries.is_empty():
				type(a,"Complete a round." if tab=="Results" else "Complete a season.",852,363,31,905,SOFT)
			for i in mini(9,entries.size()):
				var text = entries[-1-i]
				type(a,text,852,348+51*i,27,928,LIME if c.club in text else WHITE)
			tile(a,852,839,938,63,a.archive_screen)
			type(a,"BROWSE LEAGUE ARCHIVE   ›",877,849,28,837)

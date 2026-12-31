extends RefCounted
## Career saves, club choice and the list of registered players.

const Registry = preload("res://career/registrations.gd")
const Kits = preload("res://game/kits.gd")
const U = preload('res://career/universe.gd')
const Career = preload("res://career/career.gd")
const Bin = preload("res://career/bin.gd")
const Style = preload("res://ui/style.gd")
const Flag = preload("res://ui/flag.gd")
static var LIME: Color:
	get: return Style.LIME
const WHITE = Style.WHITE
const SOFT = Style.SOFT
var sides = [36,37]
var kind = "quick"
const FIRST = 3

func name_for(id):
	var d = U.locate(id)
	return U.groups[d][id-U.offsets[d]]

func choose(a,mode,page=0):
	kind = mode
	var slots = [] if mode=="quick" else Career.slots(mode)
	if slots.is_empty():
		panel(a)
		return
	a.clear("saves")
	a.header(mode.capitalize()+" Career    /    %d save%s"%[slots.size(),"" if slots.size()==1 else "s"])
	var fresh = a.home.tile(a,94,214,420,698,panel.bind(a),0 if mode=="player" else 2,.5 if mode=="player" else .19)
	fresh.title = "NEW\nCAREER"
	fresh.note = "Starts in its own save"
	fresh.px = 84
	a.first = fresh
	fresh.grab_focus()
	for row in mini(5,slots.size()-page*5):
		var n = slots[page*5+row]
		var c = Career.new()
		c.slot = n
		var ok = c.resume(mode)
		_save_row(a,c,ok,mode,n,Rect2(532,214+row*140,1182,128))
		var gone = a.row("Delete save %02d"%(n+1),1726,214+row*140,100,128,_ask_delete.bind(a,mode,n,page,_about(c,ok,mode)),func(s,ink,active): Style.icon(s,"bin",Vector2(50,64),46,ink if active else SOFT))
		gone.tint = Style.CORAL
	a.button("Back",930,a.title,94,330,72)
	if page>0: a.button("Newer",930,choose.bind(a,mode,page-1),532,320,72)
	if (page+1)*5<slots.size(): a.button("Older",930,choose.bind(a,mode,page+1),870,320,72)
	var binned = Bin.list().filter(func(r): return r.kind==mode)
	if binned.size(): a.button("Deleted careers  (%d)"%binned.size(),930,deleted.bind(a,mode),1406,420,72).mark = "bin"

func _about(c,ok,mode) -> Array:
	if not ok: return ["This save cannot be opened.",""]
	return [c.squad()[9].name+", "+c.club if mode=="player" else c.club,"Season %d, round %d   •   Overall %d   •   %d title%s"%[c.season,c.week,roundi(c.skill),c.titles,"" if c.titles==1 else "s"]]

## Two answers, and the safe one holds the focus. What is deleted can be brought back for a while.
func _ask_delete(a,mode,n,page,about,back=null):
	a.clear("saves")
	a.club_ui.ask(a,"Delete this career?",[about[0],about[1],"The last five deleted careers can be brought back."],
		["Keep it",back if back is Callable else choose.bind(a,mode,page)],["Delete",_delete.bind(a,mode,n)],"bin")

func _delete(a,mode,n):
	var ok = Bin.throw(mode,n)
	if ok and a.career.mode==mode and a.career.slot==n: a.career = Career.new()
	a.home.recent = {}
	if Career.slots(mode).is_empty() and Bin.list().any(func(r): return r.kind==mode): deleted(a,mode)
	else: choose(a,mode)
	a.paint(926,1012,900,44,func(s): Style.text(s,"Career deleted." if ok else "The files could not be moved.",Rect2(0,0,900,44),29,LIME if ok else Style.CORAL,true,Style.RIGHT))

## The bin.
func deleted(a,mode):
	a.clear("saves")
	a.header("Deleted careers    /    "+mode.capitalize()+" Career")
	var rows = Bin.list().filter(func(r): return r.kind==mode)
	if rows.is_empty(): a.home.type(a,"Nothing here.",122,230,32,1200,SOFT)
	for i in mini(5,rows.size()):
		var data = Bin.read(rows[i].id)
		var ok = data.get("rosters") is Array and data.get("club_id") is int and data.club_id<data.rosters.size()
		var who = data.rosters[data.club_id][9] if ok else {}
		var league = data.get("league_id",0)
		var index = data.club_id+U.offsets[league] if ok and league in range(U.offsets.size()) else 0
		var title = (who.name if mode=="player" else name_for(index)) if ok else "Unreadable save"
		var when = Time.get_datetime_dict_from_unix_time(rows[i].time+Time.get_time_zone_from_system().bias*60)
		a.paint(94,214+i*140,1300,128,func(s):
			Style.panel(s,Rect2(0,0,1300,128))
			if ok:
				a.home.paint_crest(s,index,Rect2(26,18,86,92))
				if mode=="player": a.Face.paint(s,Rect2(130,4,124,124),a.faces,who,Kits.pair(index,index+1)[0])
			Style.text(s,title.to_upper(),Rect2(276,16,640,54),46,WHITE,true)
			if ok: Style.text(s,"Season %d, round %d   •   Overall %d"%[data.season,data.week,roundi(data.skill)],Rect2(278,70,640,38),27,SOFT)
			Style.text(s,"Deleted %02d.%02d.%d, %02d:%02d"%[when.day,when.month,when.year,when.hour,when.minute],Rect2(920,0,356,128),24,SOFT,false,Style.RIGHT))
		var b = a.button("Bring it back",214+i*140,_restore.bind(a,mode,rows[i].id),1412,414,128)
		b.mark = "clock"
		if i==0:
			a.first = b
			b.grab_focus()
	var back = a.button("Back",930,(a.title if Career.slots(mode).is_empty() else choose.bind(a,mode)),94,330,72)
	if Career.slots(mode).is_empty(): a.button("New career",930,panel.bind(a),442,330,72)
	if rows.is_empty(): back.grab_focus()

func _restore(a,mode,id):
	var n = Bin.restore(id)
	a.home.recent = {}
	choose(a,mode)
	a.paint(926,1012,900,44,func(s): Style.text(s,"Back as save %02d."%(n+1) if n>=0 else "It could not be brought back.",Rect2(0,0,900,44),29,LIME if n>=0 else Style.CORAL,true,Style.RIGHT))

func _save_row(a,c,ok,mode,n,area):
	var title = c.squad()[9].name if ok and mode=="player" else c.club if ok else "Recovery"
	var stamp = FileAccess.get_modified_time(Career.slot_path(mode,n))
	var local = Time.get_datetime_dict_from_unix_time(stamp+Time.get_time_zone_from_system().bias*60)
	var when = "%02d %s %d, %02d:%02d"%[local.day,["Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"][local.month-1],local.year,local.hour,local.minute]
	var index = c.club_id+U.offsets[c.league_id] if ok else 0
	var kit = Kits.pair(index,index+1)[0]
	var b = a.row("Save %02d, %s"%[n+1,title],area.position.x,area.position.y,area.size.x,area.size.y,a.open_career.bind(mode,n),func(s,ink,active):
		var quiet = ink if active else SOFT
		Style.text(s,"%02d"%(n+1),Rect2(22,0,70,128),46,quiet,true,Style.CENTRE)
		if not ok:
			Style.text(s,"SAVE NEEDS RECOVERY",Rect2(300,18,700,52),44,ink,true)
			Style.text(s,"Select to try the backup.",Rect2(302,72,700,36),26,quiet)
			return
		if mode=="player": a.Face.paint(s,Rect2(100,4,124,124),a.faces,c.squad()[9],kit)
		a.home.paint_crest(s,index,Rect2(232,18,86,92))
		var over = area.size.x-434
		Style.text(s,title.to_upper(),Rect2(344,16,over-354,54),46,ink,true)
		Style.text(s,(c.club+"   •   " if mode=="player" else "")+U.titles[c.league_id],Rect2(346,70,over-356,38),27,quiet)
		var facts = [["SEASON",c.season],["ROUND",c.week],["OVR",roundi(c.skill)],["TITLES",c.titles]]
		for i in 4:
			Style.text(s,facts[i][1],Rect2(over+i*98,18,96,50),42,ink,true,Style.CENTRE)
			Style.text(s,facts[i][0],Rect2(over+i*98,64,96,28),20,quiet,false,Style.CENTRE)
		Style.text(s,when,Rect2(over,94,386,26),20,quiet,false,Style.CENTRE))
	a.follow_faces(b)

## Opening squads by club, worked out one league at a time. A new career always
## starts from these same players.
static var squads := {}
func opening(id) -> Dictionary:
	if not squads.has(id):
		var c = Career.new()
		c.background = true
		var division = U.locate(id)
		c.begin("manager",division,0,false)
		for team in c.rosters.size():
			var total = 0
			var years = 0
			for p in c.rosters[team]:
				# Background leagues shift the IDs that decide a player's looks.
				p.id -= 1000000*(division+1)
				years += p.age
				if p.number<12: total += p.rating
			squads[U.offsets[division]+team] = {"players":c.rosters[team],"rating":roundi(total/11.0),
				"age":years/float(c.rosters[team].size()),"budget":c.budgets[team]}
	return squads[id]

func strength(id) -> int:
	return opening(id).rating

## The players to build around, beside the club card of a new career.
func _key_players(a,id,x,w,count):
	var wide = w>600
	var kit = Kits.pair(id,id+1)[0]
	var data = opening(id)
	# A new pro takes the number ten shirt, so that player is not listed.
	var best = data.players.filter(func(p): return kind!="player" or p.number!=10)
	best.sort_custom(func(m,n): return m.rating>n.rating if m.rating!=n.rating else m.number<n.number)
	a.panel(x,214,w,698,"Key players")
	var list = a.paint(x,214,w,698,func(s):
		for i in count:
			var p = best[i]
			var y = 62+i*84.0
			if i%2==0: s.draw_rect(Rect2(14,y,w-28,82),Color("ffffff0c"))
			a.Face.paint(s,Rect2(20,y,82,82),a.faces,p,kit)
			Style.person(s,p.name,Rect2(116,y+6,w-226 if not wide else 330,42),30,WHITE)
			Style.text(s,"%s   •   Age %d"%[p.position,p.age],Rect2(117,y+44,240,30),23,SOFT)
			if wide:
				Flag.paint(s,Rect2(470,y+23,54,36),p.nation)
				Style.text(s,p.nation,Rect2(538,y,190,82),26,SOFT)
			Style.rating(s,Rect2(w-98,y+18,74,46),p.rating)
		s.draw_rect(Rect2(20,582,w-40,1.5),Color(Style.LINE,.35))
		var facts = [["AVERAGE AGE","%.1f"%data.age],["BUDGET",a.club_ui.millions(data.budget)]]
		for i in 2:
			var at = 24+i*(w-48)*.5
			Style.text(s,facts[i][0],Rect2(at,594,(w-48)*.5,28),21,Style.MUTE)
			Style.text(s,facts[i][1],Rect2(at,620,(w-48)*.5,56),48,LIME if i==0 else Style.GOLD,true))
	a.follow_faces(list)

func panel(a,focus_index=0):
	var quick = kind=="quick"
	a.clear("select")
	a.header("Kick off    /    Choose teams" if quick else "New career    /    Choose your club")
	var kits = Kits.pair(sides[0],sides[1])
	var controls = []
	# Quick matches show two clubs. A new career shows one and its key players.
	var left = 532 if kind=="player" else 94
	for i in (2 if quick else 1):
		var x = left+i*874
		var id = sides[i]
		var division = U.locate(id)
		var kit = kits[i]
		var plate = preload("res://ui/portrait_backdrop.gd").new()
		plate.plinth_x = .735
		plate.tone = kit.shirt
		a.put(plate,x,214,858,520)
		var model = a.put(preload("res://ui/player_preview.gd").new(),x+426,214,410,520)
		model.yaw = .32 if i==0 else -.32
		model.show_kit((id+1)%4,id%4,id%6,{"kit":kit,"shirt":10,"look":(id*5)%12,"hair_colour":id%3})
		var changed = i==1 and kit.shirt!=Kits.pair(id,sides[0])[0].shirt
		var count = Registry.rows(U.keys[id]).size()
		var power = strength(id)
		a.paint(x,214,858,520,func(s):
			Style.chip(s,Rect2(30,26,150,38),("HOME" if i==0 else "AWAY") if quick else kind.to_upper(),LIME,Style.NAVY,26,true)
			if changed: Style.chip(s,Rect2(188,26,170,38),"CHANGE KIT",Style.GOLD,Style.NAVY,24,true)
			a.home.paint_crest(s,id,Rect2(34,92,196,208))
			Style.text(s,power,Rect2(262,116,170,96),92,Style.grade(power),true)
			Style.text(s,"SQUAD",Rect2(266,204,160,30),23,Color(WHITE,.85))
			for k in 5:
				var full = clampf((power-54)/6.0-k,0,1)
				_star(s,Vector2(278+k*32,258),13,full)
			Style.text(s,name_for(id).to_upper(),Rect2(32,326,440,76),62,WHITE,true)
			Style.text(s,U.titles[division],Rect2(34,400,420,36),28,WHITE)
			Style.text(s,("%d real players"%count) if count else "Generated players",Rect2(34,438,420,34),24,Color(WHITE,.78))
			s.draw_rect(Rect2(34,484,300,8),kit.shirt)
			s.draw_rect(Rect2(334,484,60,8),kit.trim))
		for part in [["League",U.titles[division],true],["Club",name_for(id),false]]:
			var b = a.button(part[0]+"    /    "+part[1]+"   ›",750+(0 if part[2] else 86),leagues.bind(a,i) if part[2] else clubs.bind(a,i),x,858,76)
			b.nudge = func(by): cycle(a,i,part[2],by)
			controls.append(b)
	if kind=="player":
		var known = a.home.tile(a,94,214,420,698,players.bind(a),1)
		known.title = "REGISTERED\nPLAYERS"
		known.note = "Take over a real name"
		known.px = 60
		_key_players(a,sides[0],1408,418,6)
	elif not quick:
		_key_players(a,sides[0],968,858,6)
	var start = a.button("Kick off   →" if quick else "Continue   →",930,confirm.bind(a),968,858,72)
	start.strong = true
	controls.append(start)
	a.button("Back",930,a.title,94,330,72)
	# Down from either club leads to the button that carries on.
	for i in range(1,controls.size()-1,2): controls[i].focus_neighbor_bottom = controls[i].get_path_to(start)
	start.focus_neighbor_top = start.get_path_to(controls[-2])
	controls[focus_index].grab_focus()

func _star(s,at,r,full):
	var points = PackedVector2Array()
	for i in 10:
		var k = r if i%2==0 else r*.44
		points.append(at+Vector2(sin(i*PI/5),-cos(i*PI/5))*k)
	s.draw_colored_polygon(points,Color("ffffff2e"))
	if full>=.99: s.draw_colored_polygon(points,Style.GOLD)
	elif full>=.4:
		var half = Geometry2D.intersect_polygons(points,PackedVector2Array([at+Vector2(-r,-r),at+Vector2(0,-r),at+Vector2(0,r),at+Vector2(-r,r)]))
		for piece in half: s.draw_colored_polygon(piece,Style.GOLD)
	points.append(points[0])
	s.draw_polyline(points,Color(Style.GOLD,.75) if full>=.4 else Color("ffffff40"),1.2,true)

## Every league on one page, so nobody has to step through 24 of them.
func leagues(a,side):
	a.clear("leagues")
	a.header("Choose a league"+("    /    "+["Home","Away"][side]+" team" if kind=="quick" else ""))
	var here = U.locate(sides[side])
	for d in range(FIRST,U.groups.size()):
		var n = d-FIRST
		var key = U.ids[d]
		var palette = a.LeagueStyle.palette(key,"",a.LeagueStyle.PALETTES[key])
		var b = a.row(U.titles[d],94+n%3*582,214+n/3*88,568,80,select_league.bind(a,side,d),func(s,ink,active):
			if not active:
				Style.slab(s,Rect2(0,0,568,80),palette.panel,palette.base,18)
				s.draw_rect(Rect2(0,0,7,80),palette.accent)
			if Flag.paint(s,Rect2(26,20,60,40),a.global_ui.country(key))==0: Style.icon(s,"globe",Vector2(56,40),40,ink)
			Style.text(s,a.global_ui.short_title(d),Rect2(108,8,380,40),31,ink,true)
			Style.text(s,"%s   •   %d clubs"%[a.global_ui.country(key),U.groups[d].size()],Rect2(109,44,380,28),22,ink if active else SOFT)
			if d==here: Style.icon(s,"star",Vector2(462,40),30,ink if active else palette.accent)
			preload("res://ui/emblem.gd").paint(s,palette,Vector2(522,40),66,ink if active else Color.TRANSPARENT))
		b.tint = palette.accent
		if d==here: b.grab_focus()
	a.button("Back",930,panel.bind(a,side*2),94,330,72)
	a.home.type(a,"%d leagues   •   %d clubs"%[U.groups.size()-FIRST,U.keys.size()-U.offsets[FIRST]],1100,947,28,726,SOFT,false,HORIZONTAL_ALIGNMENT_RIGHT)

## Every club of the league on one page, with a player in its shirt beside it.
func clubs(a,side):
	var d = U.locate(sides[side])
	var ids = range(U.groups[d].size()).map(func(n): return U.offsets[d]+n)
	ids.erase(sides[1-side] if kind=="quick" else -1)
	ids.sort_custom(func(m,n): return name_for(m).naturalnocasecmp_to(name_for(n))<0)
	var held = [null]
	a.picker.open(a,{"title":"Choose a club","note":U.titles[d],"words":ids.map(func(id): return name_for(id)),"at":maxi(0,ids.find(sides[side])),"tile":Vector2(280,150),
		"figure":func(window):
			var at = window.FIGURE
			held[0] = a.stand(Kits.pair(sides[side],sides[side]+1)[0],at.position.x,at.position.y,at.size.x,at.size.y,.17),
		"card":func(s,i):
			Style.text(s,name_for(ids[i]).to_upper(),Rect2(10,48,s.size.x-20,60),46,WHITE,true,Style.CENTRE)
			Style.text(s,"Squad %d"%strength(ids[i]),Rect2(0,112,s.size.x,50),38,LIME,true,Style.CENTRE),
		"paint":func(s,i,area,ink,active):
			a.home.paint_crest(s,ids[i],Rect2(area.size.x*.5-44,10,88,94))
			Style.text(s,name_for(ids[i]),Rect2(8,106,area.size.x-16,40),25,ink,false,Style.CENTRE),
		"try_on":func(i):
			var id = ids[i]
			held[0].show_kit((id+1)%4,id%4,id%6,{"kit":Kits.pair(id,id+1)[0],"shirt":10,"look":(id*5)%12,"hair_colour":id%3}),
		"done":func(i):
			if i>=0: sides[side] = ids[i]
			panel(a,side*2+1)})

func select_league(a,side,d):
	var id = U.offsets[d]
	if id==sides[1-side]: id += 1
	sides[side] = id
	panel(a,side*2)

func cycle(a,i,league,by=1):
	var id = sides[i]
	var division = U.locate(id)
	var offset = U.offsets[division]
	# The fictional leagues stay for older saves only.
	var destination = FIRST+posmod(division-FIRST+by,U.groups.size()-FIRST)
	var next = U.offsets[destination]+(id-offset)%U.groups[destination].size() if league else offset+posmod(id-offset+by,U.groups[division].size())
	if next==sides[1-i]:
		if kind=="quick":
			var d = U.locate(next)
			next = U.offsets[d]+posmod(next-U.offsets[d]+by,U.groups[d].size())
		else:
			sides[1] = id
	sides[i] = next
	panel(a,i*2+int(not league))

func confirm(a):
	if kind=="quick":
		a.start_game("quick",true)
	else:
		var division = U.locate(sides[0])
		a.career.use_new_slot(kind)
		a.career.begin(kind,division,sides[0]-U.offsets[division],kind!="player")
		if kind=="player":
			a.profile(true)
		else:
			a.office_ui.note = "Welcome. Tell them who you are."
			a.office_ui.open(a,"Jobs")

# Browser state: a league index or -1 for all, and the search text.
var division := -1
var search := ""

func available() -> Array:
	var out = []
	var wanted = _plain(search)
	for n in U.keys.size():
		var key = U.keys[n]
		var league = U.locate(n)
		if division>=0 and league!=division: continue
		var plan = Registry.plan(key,true)
		for slot in plan:
			if slot in [0,11]: continue
			var card = plan[slot]
			if wanted!="" and wanted not in _plain(card.name) and wanted not in _plain(name_for(n)) and wanted not in _plain(card.nation): continue
			out.append([n,slot,card,Registry.estimate(card)])
	out.sort_custom(func(x,y): return x[3]>y[3] if x[3]!=y[3] else x[2].uid<y[2].uid)
	return out

const LETTERS = {"a":"àáâãäåāăą","c":"çćč","d":"ďđð","e":"èéêëēęě","g":"ğ","i":"ìíîïīı","l":"łľ","n":"ñńň","o":"òóôõöøō","r":"ř","s":"śšşș","t":"ťţț","u":"ùúûüūů","y":"ýÿ","z":"źżž"}
static func _plain(text: String) -> String:
	text = text.to_lower()
	for letter in LETTERS:
		for mark in LETTERS[letter]: text = text.replace(mark,letter)
	return text.replace("ß","ss").replace("i̇","i").strip_edges()

func players(a,page=0,focus_filter=false):
	a.clear("registered")
	a.header("Real players    /    Take over a career")
	var list = available()
	var pages = maxi(1,ceili(list.size()/8.0))
	page = clampi(page,0,pages-1)
	var leagues = [-1]
	for n in U.keys.size():
		if U.locate(n) not in leagues and Registry.plan(U.keys[n]).size()>0: leagues.append(U.locate(n))
	var titles = leagues.map(func(d): return "All leagues" if d<0 else U.titles[d])
	var filter = a.button("",122,func():
		a.picker.open(a,{"title":"League","note":"Show real players of one league","words":titles,"at":maxi(0,leagues.find(division)),"tile":Vector2(404,96),
			"paint":func(s,i,area,ink,_active):
				if i==0 or Flag.paint(s,Rect2(20,24,72,48),a.global_ui.country(U.ids[leagues[i]]))==0: Style.icon(s,"globe",Vector2(56,48),44,ink)
				Style.text(s,titles[i],Rect2(110,0,area.size.x-122,area.size.y),29,ink),
			"done":func(i):
				if i>=0: division = leagues[i]
				players(a,0,true)}),800,500,66)
	filter.nudge = func(by):
		division = leagues[posmod(leagues.find(division)+by,leagues.size())]
		players(a,0,true)
	filter.sideways = true
	filter.text = "League   /   "+("All leagues" if division<0 else U.titles[division])
	filter.content = func(s,ink,active):
		Style.text(s,"League",Rect2(24,0,100,66),26,ink)
		Style.text(s,"All leagues" if division<0 else U.titles[division],Rect2(146,0,310,66),27,ink if active else WHITE,true,Style.CENTRE)
		s.stepper(130,474,33,ink if active else LIME)
	var box = a.text_input(search,1316,124,510)
	box.placeholder_text = "Search player, club or country"
	box.text_submitted.connect(func(text):
		search = text
		players(a,0,true))
	a.panel(94,214,1732,698,"%d real players"%list.size(),"Squad lists of July 2026   •   Ratings are estimates   •   Looks are resemblances")
	for i in mini(8,list.size()-page*8):
		var item = list[page*8+i]
		var id = item[0]
		var card = item[2]
		var kit = Kits.pair(id,id+1)[0]
		var spot = card.role if card.role in a.career.Development.POSITIONS else Career.ROLES[item[1]]
		var who = {"uid":card.uid,"nation":card.nation,"age":Registry.age_of(card.dob),"position":spot}
		var b = a.row(card.name,112,276+i*78,1696,71,start_registered.bind(a,id,item[1]),func(s,ink,active):
			var quiet = ink if active else SOFT
			a.Face.paint(s,Rect2(24,0,71,71),a.faces,who,kit)
			Style.text(s,card.name,Rect2(118,0,470,72),34,ink)
			Style.text(s,spot,Rect2(596,0,70,72),30,ink if active else LIME,true,Style.CENTRE)
			Flag.paint(s,Rect2(700,18,54,36),card.nation)
			Style.text(s,card.nation,Rect2(770,0,250,72),27,quiet)
			Style.text(s,"Age %d"%who.age,Rect2(1030,0,110,72),27,quiet)
			a.home.paint_crest(s,id,Rect2(1160,8,54,56))
			Style.text(s,name_for(id),Rect2(1232,0,330,72),29,ink)
			Style.text(s,item[3],Rect2(1560,0,76,72),36,ink if active else LIME,true,Style.RIGHT)
			Style.chevron(s,Vector2(1668,36),9,ink if active else LIME))
		a.follow_faces(b)
		if i==0 and not focus_filter: a.first = b
	if list.is_empty(): a.home.type(a,"No player matches. Clear the search or pick another league.",94,540,32,1732,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)
	a.button("Back",930,panel.bind(a),94,330,72)
	if page>0:
		a.button("Previous",930,players.bind(a,page-1),442,320,72)
		a.tabs.append([players.bind(a,page-1),false])
	a.tabs.append([players.bind(a,page),true])
	if page<pages-1:
		a.button("Next",930,players.bind(a,page+1),780,320,72)
		a.tabs.append([players.bind(a,page+1),false])
	a.home.type(a,"Page %d of %d"%[page+1,pages],1500,947,27,326,SOFT,false,HORIZONTAL_ALIGNMENT_RIGHT)
	if focus_filter or list.is_empty(): a.first = filter
	a.first.grab_focus()

func start_registered(a,id,slot):
	var division = U.locate(id)
	a.career.use_new_slot("player")
	a.career.begin("player",division,id-U.offsets[division],false)
	if Registry.take_over(a.career,slot): a.hub()
	else: a.label("Could not save this career.",1130,947,26,Style.CORAL,360)

func biography(a,page=0):
	var p = a.career.squad()[9]
	var row = Registry.record(p.uid)
	var card = Registry.card(p.uid)
	if row.is_empty(): row = {"name":card.get("name",p.name),"dob":card.get("dob",p.get("dob","")),"uid":p.uid,"history":[]}
	a.clear("club")
	a.header(row.name+"    /    Player file")
	var kit = a.club_kit()
	var tone = a.home.tone_of(a)
	a.panel(94,214,520,698)
	var side = a.paint(94,214,520,698,func(s):
		Style.fade(s,Rect2(2,2,516,360),Color(tone,.10),Color(tone,.55))
		a.Face.paint(s,Rect2(80,2,360,360),a.faces,p,kit)
		Flag.paint(s,Rect2(28,28,72,48),p.nation)
		var facts = [["Club in this save",a.career.club],["National team",p.nation],["Born",row.dob],["Estimated overall",p.rating],["Estimated potential",p.potential]]
		for i in facts.size():
			var y = 380+i*62
			Style.text(s,facts[i][0],Rect2(28,y,240,56),25,SOFT)
			Style.text(s,facts[i][1],Rect2(250,y,242,56),29,LIME if i>2 else WHITE,i>2,Style.RIGHT))
	a.follow_faces(side)
	if row.history.is_empty():
		a.panel(632,214,1194,698,"Source record","FIFA World Cup 2026 squad lists, open data")
		var known = [["Listed club",name_for(U.keys.find(card.club)) if card.get("club","")!="" else "–"],["Country",card.get("nation",p.nation)],
			["Position",{"DEF":"Defender","MID":"Midfielder","FWD":"Forward"}.get(card.get("role",""),card.get("role",p.position))],["Height","%d cm"%card.height if card.get("height",0)>0 else "–"],
			["Strong foot",card.foot if card.get("foot","")!="" else "Not listed"],["Caps before the tournament",str(card.caps) if card.get("caps",0)>0 else "–"]]
		a.table(650,268,1158,[{"title":"FACT","w":520,"tone":SOFT},{"title":"SOURCE VALUE","w":638}],known,62)
		a.home.type(a,"Ratings, potential, contracts and results in this career are simulated.",650,868,22,1158,Style.MUTE)
		a.button("Back to club",930,a.hub,94,330,72)
		return
	a.panel(632,214,1194,698,"Reported team history","Wikidata %s"%row.uid)
	var lines = []
	for i in mini(10,row.history.size()-10*page):
		var spell = row.history[i+page*10]
		lines.append([Registry.database.labels.get(spell.team,spell.team),spell.start.left(4)+" – "+(spell.end.left(4) if spell.end!="" else "?"),
			spell.appearances.trim_prefix("+") if spell.appearances!="" else "–",spell.goals.trim_prefix("+") if spell.goals!="" else "–",spell.as_of if spell.as_of!="" else "Undated"])
	a.table(650,268,1158,[{"title":"TEAM","w":500},{"title":"YEARS","w":210,"tone":SOFT},{"title":"APPS","w":120,"align":1},{"title":"GOALS","w":120,"align":1},{"title":"TOTALS AS OF","w":208,"align":2,"tone":SOFT}],lines,56)
	a.home.type(a,"Source totals can be newer than the squad list.",650,868,22,1158,Style.MUTE)
	a.button("Back to club",930,a.hub,94,330,72)
	if page>0: a.button("Previous",930,biography.bind(a,page-1),632,320,72)
	if row.history.size()>(page+1)*10: a.button("Next",930,biography.bind(a,page+1),970,320,72)

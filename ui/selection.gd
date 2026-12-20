extends RefCounted
const Registry = preload("res://career/registrations.gd")
const Kits = preload("res://game/kits.gd")
const U = preload('res://career/universe.gd')
const Career = preload("res://career/career.gd")
var sides = [36,37]
var kind = "quick"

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
	a.header(mode.capitalize()+" Career")
	a.button("New Career    +",237,panel.bind(a),108,620)
	a.home.type(a,"START IN A SEPARATE SAVE",765,251,29,950,a.LIME)
	a.home.type(a,"CONTINUE    /    SELECT A SAVE",110,350,30,1350,a.DIM)
	for row in mini(5,slots.size()-page*5):
		var n = slots[page*5+row]
		var c = Career.new()
		c.slot = n
		var ok = c.resume(mode)
		var title = c.squad()[9].name if ok and mode=="player" else c.club if ok else "Recovery"
		var y = 407+row*90
		a.button("Save %02d    /    "%(n+1)+title,y,a.open_career.bind(mode,n),108,665)
		var note = "%s    •    %s    /    S%02d    ROUND %02d"%[c.club,U.titles[c.league_id],c.season,c.week] if ok else "Unable to read this career. Select to try backup."
		a.home.type(a,note,810,y+15,28,1010)
	a.button("Back",915,a.title,108,330)
	if page>0: a.button("Newer",915,choose.bind(a,mode,page-1),463,320)
	if (page+1)*5<slots.size(): a.button("Older",915,choose.bind(a,mode,page+1),806,320)

func panel(a,focus_index=0):
	var quick = kind=="quick"
	a.clear("select")
	a.header("Choose teams" if quick else "Choose your club")
	var kits = Kits.pair(sides[0],sides[1])
	var controls = []
	for i in (2 if quick else 1):
		var x = 108+i*865 if quick else 540
		var id = sides[i]
		var division = U.locate(id)
		var kit = kits[i]
		var title = ("HOME" if i==0 else "AWAY") if quick else kind.to_upper()+" CAREER"
		var panel_bg = preload("res://ui/portrait_backdrop.gd").new()
		panel_bg.plinth_x = .755
		a.put(panel_bg,x,215,830,474)
		a.home.tag(a,title,x+32,246,220)
		a.home.crest(a,id-U.offsets[division],x+37,338,166,division)
		a.home.type(a,name_for(id).to_upper(),x+29,550,36,429,a.PAPER,true)
		var count = Registry.rows(U.keys[id]).size()
		a.home.type(a,("%d IMPORTED   •   %d GENERATED"%[count,18-count]) if count and not quick else "GENERATED PLAYERS",x+32,623,23,395,a.DIM)
		var model = a.put(preload("res://ui/player_preview.gd").new(),x+423,215,407,474)
		model.show_kit((id+1)%4,id%4,0,{"kit":kit,"shirt":10})
		if i==1 and kit.shirt!=Kits.pair(id,sides[0])[0].shirt:
			a.home.type(a,"CHANGE KIT",x+277,245,27,209,a.LIME)
		a.rect(x,684,830,7,kit.shirt)
		controls.append(a.button(U.titles[division]+"   ›",705,leagues.bind(a,i),x,830))
		controls.append(a.button(name_for(id)+"   ›",790,cycle.bind(a,i,false),x,830))
	if kind=="player":
		a.button("Existing player   ›",316,players.bind(a),97,404)
		a.home.type(a,"WIKIDATA    /    DEC 2025",106,404,24,390,a.DIM)
	controls.append(a.button("Continue   →",909,confirm.bind(a),540,543))
	a.button("Back",909,a.title,1097,273)
	controls[focus_index].grab_focus()

func leagues(a,side):
	a.clear("leagues")
	a.header("Select league    /    "+("Home" if side==0 else "Away") if kind=="quick" else "Select league")
	for d in range(3,U.groups.size()):
		var pos = d-3
		var x = 108+pos%3*572
		var y = 219+pos/3*84
		var b = a.button(U.titles[d],y,select_league.bind(a,side,d),x,555,75)
		b.add_theme_font_size_override("font_size",25)
		if d==U.locate(sides[side]): b.grab_focus()
	a.button("Back",914,panel.bind(a,side*2),108,390)
	a.home.type(a,"24 LEAGUES    /    442 CLUBS",1010,930,28,790,a.LIME,true,HORIZONTAL_ALIGNMENT_RIGHT)

func select_league(a,side,d):
	var id = U.offsets[d]
	if id==sides[1-side]: id+=1
	sides[side] = id
	panel(a,side*2)

func cycle(a,i,league):
	var id = sides[i]
	var division = U.locate(id)
	var offset = U.offsets[division]
	var destination = 3+(division-2)%(U.groups.size()-3)
	var next = U.offsets[destination]+(id-offset)%U.groups[destination].size() if league else offset+(id-offset+1)%U.groups[division].size()
	if next==sides[1-i]:
		if kind=="quick":
			var d = U.locate(next)
			next = U.offsets[d]+(next-U.offsets[d]+1)%U.groups[d].size()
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
			a.hub()

func players(a,page=0):
	a.clear("registered")
	a.header("Player Career    /    Existing player")
	var available = []
	for key in U.keys:
		for row in Registry.rows(key):
			if int(row.slot) not in [0,11]: available.append([key,row])
	a.home.type(a,"WIKIDATA    /    DECEMBER 2025     •     PARTIAL SQUADS     /     GAME RATINGS ESTIMATED",110,202,25,1650,a.LIME)
	for i in mini(8,available.size()-page*8):
		var item = available[page*8+i]
		var row = item[1]
		var y = 262+i*78
		var id = U.keys.find(item[0])
		var division = U.locate(id)
		a.button(row.name,y,start_registered.bind(a,id,int(row.slot)),108,550,67)
		a.home.crest(a,id-U.offsets[division],684,y+5,51,division)
		a.home.type(a,name_for(id),754,y+11,27,423)
		a.home.type(a,Career.ROLES[int(row.slot)],1180,y+11,27,90,a.LIME)
		a.home.type(a,row.nation,1290,y+11,26,263)
		a.home.type(a,row.dob,1560,y+11,26,245,a.DIM)
	a.button("Back",920,panel.bind(a),108,360)
	if page>0: a.button("Previous",920,players.bind(a,page-1),490,355)
	if available.size()>(page+1)*8: a.button("Next",920,players.bind(a,page+1),870,330)
	a.home.type(a,"PAGE %d / %d"%[page+1,ceili(available.size()/8.0)],1450,939,25,320,a.DIM)

func start_registered(a,id,slot):
	var division = U.locate(id)
	a.career.use_new_slot("player")
	a.career.begin("player",division,id-U.offsets[division],false)
	if Registry.take_over(a.career,slot): a.hub()
	else: a.label("Could not save this career.",110,872,26,Color.ORANGE_RED)

func biography(a,page=0):
	Registry.rows("")
	var p = a.career.squad()[9]
	var row = {}
	for club in Registry.database.clubs.values():
		for item in club:
			if item.uid==p.uid: row=item
	if row.is_empty(): return
	a.clear("club")
	a.header(row.name+"    /    Player file")
	a.home.type(a,"WIKIDATA    /    "+row.uid+"    •    BORN "+row.dob+"    •    MEMBERSHIP SNAPSHOT  31 DEC 2025",108,210,26,1700,a.LIME)
	var panels = [["CLUB IN SAVE",a.career.club],["SIMULATED NATIONAL TEAM",p.nation],["ESTIMATED OVR",str(p.rating)],["ESTIMATED POTENTIAL",str(p.potential)]]
	for i in 4:
		var x = 108+i*428
		a.rect(x,278,412,127,a.PANEL)
		a.home.type(a,panels[i][0],x+18,292,22,380,a.DIM)
		a.home.type(a,panels[i][1],x+18,328,35,380,a.PAPER,true)
	a.home.type(a,"REPORTED TEAM HISTORY    /    SOURCE TOTALS CAN POSTDATE THE SQUAD SNAPSHOT",109,441,24,1660,a.DIM)
	for i in mini(6,row.history.size()-6*page):
		var spell = row.history[i+page*6]
		var y = 496+i*62
		a.rect(108,y,1695,58,a.INK if i%2 else a.PANEL)
		var label = Registry.database.labels.get(spell.team,spell.team)
		a.home.type(a,label,130,y+9,26,590)
		a.home.type(a,spell.start.left(4)+" – "+(spell.end.left(4) if spell.end!="" else "?"),740,y+9,25,245,a.DIM)
		a.home.type(a,("Apps  "+spell.appearances.trim_prefix("+") if spell.appearances!="" else "Apps  —"),1000,y+9,25,178)
		a.home.type(a,("Goals  "+spell.goals.trim_prefix("+") if spell.goals!="" else "Goals  —"),1190,y+9,25,190)
		a.home.type(a,spell.as_of if spell.as_of!="" else "Undated total",1430,y+9,25,320,a.DIM)
	a.button("Back to club",920,a.hub,108,400)
	if page>0: a.button("Previous",920,biography.bind(a,page-1),540,350)
	if row.history.size()>(page+1)*6: a.button("Next",920,biography.bind(a,page+1),910,350)

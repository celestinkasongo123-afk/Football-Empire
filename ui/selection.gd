extends RefCounted
const Kits = preload("res://game/kits.gd")
const U = preload('res://career/universe.gd')
const Career = preload("res://career/career.gd")
var sides = [0,1]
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
		a.home.type(a,"GENERATED PLAYERS" if division>=3 else "FICTIONAL LEAGUE",x+32,623,23,395,a.DIM)
		var model = a.put(preload("res://ui/player_preview.gd").new(),x+423,215,407,474)
		model.show_kit((id+1)%4,id%4,0,{"kit":kit,"shirt":10})
		if i==1 and kit.shirt!=Kits.pair(id,sides[0])[0].shirt:
			a.home.type(a,"CHANGE KIT",x+277,245,27,209,a.LIME)
		a.rect(x,684,830,7,kit.shirt)
		controls.append(a.button(U.titles[division]+"   ›",705,cycle.bind(a,i,true),x,830))
		controls.append(a.button(name_for(id)+"   ›",790,cycle.bind(a,i,false),x,830))
	controls.append(a.button("Continue   →",909,confirm.bind(a),540,543))
	a.button("Back",909,a.title,1097,273)
	controls[focus_index].grab_focus()

func cycle(a,i,league):
	var id = sides[i]
	var division = U.locate(id)
	var offset = U.offsets[division]
	var destination = (division+1)%U.groups.size()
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

extends RefCounted
const Kits = preload("res://game/kits.gd")
const Career = preload("res://career/career.gd")
var sides = [0,1]
var kind = "quick"

func name_for(id):
	return Career.DIVISIONS[id/12][id%12]

func choose(a,mode):
	if mode!="quick" and FileAccess.file_exists("user://"+mode+".career"):
		a.open_career(mode)
		return
	kind = mode
	panel(a)

func panel(a,focus_index=0):
	var quick = kind=="quick"
	a.clear("select")
	a.header("Choose teams" if quick else "Choose your club")
	var kits = Kits.pair(sides[0],sides[1])
	var controls = []
	for i in (2 if quick else 1):
		var x = 108+i*865 if quick else 540
		var id = sides[i]
		var division = id/12
		var kit = kits[i]
		var title = ("HOME" if i==0 else "AWAY") if quick else kind.to_upper()+" CAREER"
		var panel_bg = preload("res://ui/portrait_backdrop.gd").new()
		panel_bg.plinth_x = .755
		a.put(panel_bg,x,215,830,474)
		a.home.tag(a,title,x+32,246,220)
		a.home.crest(a,id%12,x+37,338,166,division)
		a.home.type(a,name_for(id).to_upper(),x+29,564,52,440,a.PAPER,true)
		var model = a.put(preload("res://ui/player_preview.gd").new(),x+423,215,407,474)
		model.show_kit((id+1)%4,id%4,0,{"kit":kit,"shirt":10})
		if i==1 and kit.shirt!=Kits.pair(id,sides[0])[0].shirt:
			a.home.type(a,"CHANGE KIT",x+277,245,27,209,a.LIME)
		a.rect(x,684,830,7,kit.shirt)
		controls.append(a.button(Career.LEAGUES[division]+"   ›",705,cycle.bind(a,i,true),x,830))
		controls.append(a.button(name_for(id)+"   ›",790,cycle.bind(a,i,false),x,830))
	controls.append(a.button("Continue   →",909,confirm.bind(a),540,543))
	a.button("Back",909,a.title,1097,273)
	controls[focus_index].grab_focus()

func cycle(a,i,league):
	var id = sides[i]
	var next = (id+12)%36 if league else id/12*12+(id+1)%12
	if next==sides[1-i]:
		if kind=="quick":
			next = next/12*12+(next+1)%12
		else:
			sides[1] = id
	sides[i] = next
	panel(a,i*2+int(not league))

func confirm(a):
	if kind=="quick":
		a.start_game("quick",true)
	else:
		a.career.begin(kind,sides[0]/12,sides[0]%12,kind!="player")
		if kind=="player":
			a.profile(true)
		else:
			a.hub()

extends RefCounted
const Kits = preload("res://game/kits.gd")
const U = preload("res://career/universe.gd")
const TITLES = ["Matchday","Home","Away","Third"]
var initial = []
var chosen = [-1,-1]
var draft = []
var models = []
var pair = []
var keepers = false

func reset():
	initial = []
	chosen = [-1,-1]
	models.clear()

func open(a):
	if initial.is_empty(): initial = a.game.kits.duplicate(true)
	draft = chosen.duplicate()
	keepers = false
	show(a,0)

func cycle(a,i):
	draft[i] = (draft[i]+2)%4-1
	show(a,i)

func rotate():
	for model in models: model.turn()

func toggle(a):
	keepers = not keepers
	show(a,3)

func apply(a):
	if Kits.distance(pair[0].shirt,pair[1].shirt)<.65: return
	chosen = draft.duplicate()
	a.game.change_kits(pair.duplicate(true))
	a.preview_match()

func show(a,focus):
	a.clear("wardrobe")
	a.header("Matchday   /   Choose kits")
	models.clear()
	var options = []
	for i in 2:
		options.append(initial[i].duplicate() if draft[i]<0 else Kits.strip(a.match_ids[i],draft[i]))
	pair = Kits.keepers(options[0],options[1])
	var clash = Kits.distance(pair[0].shirt,pair[1].shirt)<.65
	var buttons = []
	for i in 2:
		var x = 100+i*870
		var id = a.match_ids[i]
		var d = U.locate(id)
		var kit = pair[i]
		var bg = preload("res://ui/portrait_backdrop.gd").new()
		bg.plinth_x = .72
		a.put(bg,x,218,842,542)
		a.home.crest(a,id-U.offsets[d],x+40,262,135,d)
		a.home.type(a,["HOST","VISITOR"][int(i!=a.game.get_meta("host_side"))],x+40,420,25,360,a.LIME,true)
		a.home.type(a,[a.home_name,a.rival][i],x+40,464,38,353,a.PAPER,true)
		a.home.type(a,"GOALKEEPER" if keepers else kit.pattern.to_upper(),x+40,555,25,360,a.DIM)
		var colours = [kit.keeper,Color("182239"),kit.keeper] if keepers else [kit.shirt,kit.shorts,kit.socks]
		for j in 3:
			a.rect(x+40+110*j,626,100,34,colours[j])
			a.home.type(a,["Shirt","Shorts","Socks"][j],x+40+110*j,670,21,104,a.PAPER)
		var model = a.put(preload("res://ui/player_preview.gd").new(),x+377,218,460,542)
		model.show_kit(i+1,i,0,{"kit":kit,"shirt":1 if keepers else 10,"position":"GK" if keepers else "ST"})
		models.append(model)
		buttons.append(a.button(TITLES[draft[i]+1]+"   ›",770,cycle.bind(a,i),x,842,70))
	buttons.append(a.button("Rotate",937,rotate,100,330))
	buttons.append(a.button("View outfield" if keepers else "View keepers",937,toggle.bind(a),449,413))
	a.button("Cancel",937,a.preview_match,881,310)
	if clash:
		a.home.type(a,"Shirt colours clash. Change one kit to continue.",100,860,29,1600,Color("ffbd75"),true)
	else:
		a.home.type(a,"Matchday uses automatic colours. Changes apply to this fixture only.",100,860,26,1600,a.DIM)
		a.button("Apply kits   →",937,apply.bind(a),1210,602)
	buttons[focus].grab_focus()

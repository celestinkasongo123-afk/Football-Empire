extends RefCounted
## Kit selection before kick-off. Choices apply to this match only.

const Kits = preload("res://game/kits.gd")
const Style = preload("res://ui/style.gd")
const TITLES = ["Matchday","Home","Away","Third"]
const NAMES = {"rails":"Stripes","sash":"Sash","halves":"Halves","check":"Checks","pinstripe":"Pinstripes","arrows":"Arrows","racing":"Racing bands","fade":"Fade","quarters":"Quarters","ribs":"Hoops","chevron":"Chevron"}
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

func cycle(a,i,by=1):
	draft[i] = posmod(draft[i]+1+by,4)-1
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
	a.header("Choose kits    /    "+("Goalkeepers" if keepers else a.home_name+" v "+a.rival))
	models.clear()
	var options = []
	for i in 2:
		if draft[i]<0: options.append(initial[i].duplicate())
		elif initial[i].has("country"): options.append(Kits.national(initial[i].country,draft[i]))
		else: options.append(Kits.strip(a.match_ids[i],draft[i]))
	pair = Kits.keepers(options[0],options[1])
	var clash = Kits.distance(pair[0].shirt,pair[1].shirt)<.65
	var buttons = []
	for i in 2:
		var x = 94+i*874
		var kit = pair[i]
		var plate = preload("res://ui/portrait_backdrop.gd").new()
		plate.plinth_x = .72
		plate.tone = kit.keeper if keepers else kit.shirt
		a.put(plate,x,214,858,560)
		var model = a.put(preload("res://ui/player_preview.gd").new(),x+392,214,452,560)
		model.yaw = .28 if i==0 else -.28
		model.show_kit(i+1,i,i,{"kit":kit,"shirt":1 if keepers else 10,"position":"GK" if keepers else "ST","look":3+i*4})
		models.append(model)
		var parts = [["Shirt",kit.keeper],["Shorts",Color("182239")],["Socks",kit.keeper]] if keepers else [["Shirt",kit.shirt],["Trim",kit.trim],["Shorts",kit.shorts],["Socks",kit.socks]]
		a.paint(x,214,858,560,func(s):
			Style.chip(s,Rect2(28,26,130,38),["HOST","VISITOR"][int(i!=a.game.get_meta("host_side"))],Style.LIME,Style.NAVY,25,true)
			a.matchday.emblem(a,s,i,Rect2(32,88,168,178))
			Style.text(s,[a.home_name,a.rival][i].to_upper(),Rect2(32,288,400,70),56,Style.WHITE,true)
			Style.text(s,"Goalkeeper" if keepers else NAMES.get(kit.pattern,kit.pattern.capitalize()),Rect2(34,356,380,38),29,Color(Style.WHITE,.9))
			for j in parts.size():
				Style.rounded(s,Rect2(34+j*94,418,80,44),parts[j][1],7,Color("ffffff80"),2)
				Style.text(s,parts[j][0],Rect2(34+j*94,466,80,30),21,Color(Style.WHITE,.85),false,Style.CENTRE))
		var b = a.button("Kit    /    "+TITLES[draft[i]+1]+"   ›",790,cycle.bind(a,i),x,858,76)
		b.nudge = func(by): cycle(a,i,by)
		buttons.append(b)
	a.home.type(a,"The shirts are too alike. Change one of them to continue." if clash else "Matchday picks the colours for you. A change lasts for this match.",98,876,27,1500,Style.CORAL if clash else Style.SOFT)
	buttons.append(a.button("Rotate",930,rotate,442,330,72))
	buttons.append(a.button("Outfield kits" if keepers else "Goalkeepers",930,toggle.bind(a),790,330,72))
	a.button("Back",930,a.preview_match,94,330,72)
	var go = a.button("Apply kits",930,apply.bind(a),1386,440,72)
	go.strong = not clash
	go.disabled = clash
	buttons[focus].grab_focus()

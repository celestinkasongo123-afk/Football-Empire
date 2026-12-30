extends RefCounted
## Every position on one pitch: how good the player would be there, how well the job is
## known, and what to do about it. The last tab of "My career".

const Style = preload("res://ui/style.gd")
const Roles = preload("res://career/roles.gd")
const WHITE = Style.WHITE
const SOFT = Style.SOFT
const GOLD = Style.GOLD
const NAVY = Style.NAVY
static var LIME: Color:
	get: return Style.LIME
const PITCH := Rect2(94,214,900,698)
const SIDE := Rect2(1012,214,814,698)
const NODE := Vector2(196,118)
# Middle of each node on the pitch, our goal at the bottom.
const SPOTS := {"LB":Vector2(140,534),"CB":Vector2(450,620),"RB":Vector2(760,534),"DM":Vector2(450,489),"CM":Vector2(450,357),"AM":Vector2(450,225),"LW":Vector2(140,176),"ST":Vector2(450,93),"RW":Vector2(760,176)}
# left, up, right, down
const WAYS := {"LB":["LB","LW","CB","CB"],"CB":["LB","DM","RB","CB"],"RB":["CB","RW","","CB"],"DM":["LB","CM","RB","CB"],"CM":["LB","AM","RB","DM"],"AM":["LW","ST","RW","CM"],"LW":["LW","LW","AM","LB"],"ST":["LW","ST","RW","AM"],"RW":["AM","RW","","RB"]}
const TONES := [Color("5d6f8f"),Color("4aa3d8"),Color("49c96d"),Color("cdff25"),Color("ffd23c")]
var shown := ""
var note := ""
var nodes := {}
var actions := []
var detail: Control

static func tone(much: float) -> Color: return TONES[Roles.step(much)]

func show(a) -> void:
	var c = a.career
	var p: Dictionary = c.squad()[9]
	if shown == "" or shown not in Roles.LIST: shown = Roles.learning(c) if Roles.learning(c) != "" else p.position
	nodes.clear()
	actions.clear()
	a.paint(PITCH.position.x,PITCH.position.y,PITCH.size.x,PITCH.size.y,_pitch)
	var plan: Dictionary = c.match_plan()
	for role in Roles.LIST: nodes[role] = _node(a,c,p,role,plan)
	detail = a.paint(SIDE.position.x,SIDE.position.y,SIDE.size.x,SIDE.size.y,_detail.bind(a,c,p,plan))
	for i in 3:
		var b = a.row(["Learn","Main position","Shadow play"][i],SIDE.position.x+18,SIDE.position.y+462+i*76,SIDE.size.x-36,70,_do.bind(a,i),func(s,ink,active):
			var now := _action(c,p,i)
			var on: bool = now[2]
			Style.icon(s,["cone","star","tactics"][i],Vector2(44,35),38,ink if active else LIME if on else Style.MUTE)
			Style.text(s,now[0],Rect2(84,0,390,70),30,ink if on or active else SOFT,true)
			Style.text(s,now[1],Rect2(430,0,324,70),22,ink if active else SOFT,false,Style.RIGHT))
		actions.append(b)
	for role in nodes:
		var b: Control = nodes[role]
		for side in 4:
			var to: String = WAYS[role][side]
			b.set_focus_neighbor(side,b.get_path_to(actions[0] if to == "" else nodes[to]))
	for i in 3:
		actions[i].focus_neighbor_left = actions[i].get_path_to(nodes.RW)
		if i > 0:
			actions[i].focus_neighbor_top = actions[i].get_path_to(actions[i-1])
			actions[i-1].focus_neighbor_bottom = actions[i-1].get_path_to(actions[i])
	var foot := [a.button("Development",930,a.club_ui.development.bind(a),94,300,72),a.button("Career hub",930,a.hub,408,250,72)]
	foot.append(_wish(a,c,p))
	var week = a.button("This week",930,a.week_ui.open.bind(a),1576,250,72)
	week.mark = "calendar"
	foot.append(week)
	a.chain(foot)
	nodes.CB.focus_neighbor_bottom = nodes.CB.get_path_to(foot[1])
	actions[2].focus_neighbor_bottom = actions[2].get_path_to(foot[2])
	for b in foot: b.focus_neighbor_top = b.get_path_to(nodes.CB if b != foot[3] and b != foot[2] else actions[2])
	for tab in a.canvas.get_children(): if tab is Button and tab.get("tab"): tab.focus_neighbor_bottom = tab.get_path_to(nodes[shown])
	for role in ["LW","ST","RW"]:
		var up = a.canvas.get_children().filter(func(t): return t is Button and t.get("tab") and t.get("current"))
		if up.size(): nodes[role].focus_neighbor_top = nodes[role].get_path_to(up[0])
	a.first = nodes[shown]
	nodes[shown].grab_focus()

func _pitch(s) -> void:
	var area := Rect2(Vector2.ZERO,PITCH.size)
	Style.slab(s,area,Color("0a3a45"),Color("0b4b40"),26)
	for i in 8: if i%2: s.draw_rect(Rect2(3,6+i*86.0,area.size.x-6,86),Color("ffffff08"))
	var ink := Color("bff5dc50")
	var in_ := Rect2(26,18,area.size.x-52,area.size.y-36)
	s.draw_rect(in_,ink,false,2.2)
	s.draw_line(Vector2(26,349),Vector2(area.size.x-26,349),ink,2.2)
	s.draw_arc(Vector2(450,349),92,0,TAU,64,ink,2.2,true)
	for top in [true,false]:
		for box in [[250,92],[118,36]]:
			s.draw_rect(Rect2(450-box[0],18 if top else area.size.y-18-box[1],box[0]*2,box[1]),ink,false,2.2)

func _node(a, c, p: Dictionary, role: String, plan: Dictionary):
	var at: Vector2 = PITCH.position+SPOTS[role]-NODE*.5
	var much := Roles.know(p,role)
	var level := Roles.rating(p,role)
	var main: bool = role == p.position
	var learning: bool = Roles.learning(c) == role
	var today: bool = plan.position == role and plan.role != "Omitted"
	var b = a.row("%s, overall %d, %s, %d percent"%[Roles.words(role).capitalize(),level,Roles.title(much).to_lower(),roundi(much)],at.x,at.y,NODE.x,NODE.y,func():
		shown = role
		actions[0].grab_focus(),func(s,ink,active):
		if not active: Style.slab(s,Rect2(Vector2.ZERO,NODE),Color(tone(much),.34 if main or learning else .20),Color("06182fd8"),16)
		Style.text(s,role,Rect2(16,4,100,56),50,ink if active else GOLD if main else WHITE,true)
		Style.text(s,level,Rect2(96,6,84,56),52,ink if active else Style.grade(level),true,Style.RIGHT)
		Style.text(s,"MAIN" if main else "LEARNING" if learning else Roles.title(much),Rect2(16,58,166,28),21,ink if active else GOLD if main else LIME if learning else SOFT)
		Style.meter(s,Rect2(16,94,164,10),much/100.0,NAVY if active else tone(much),Color("00000030") if active else Color("ffffff22"))
		if today: Style.icon(s,"shirt",Vector2(170,72),24,ink if active else LIME))
	b.focus_entered.connect(func():
		shown = role
		if is_instance_valid(detail): detail.queue_redraw()
		for one in actions: one.queue_redraw())
	b.chosen = false
	return b

## Words, small words and whether it can be done.
func _action(c, p: Dictionary, i: int) -> Array:
	var main: bool = shown == p.position
	match i:
		0:
			if main: return ["YOUR MAIN POSITION","You know it inside out",false]
			if Roles.know(p,shown) >= 100: return ["NOTHING LEFT TO LEARN","A natural",false]
			if Roles.learning(c) == shown: return ["STOP LEARNING","What you know stays",true]
			return ["LEARN THIS POSITION","Instead of %s"%Roles.learning(c) if Roles.learning(c) != "" else "In training, your week and matches",true]
		1:
			if main: return ["MAIN POSITION","Clubs see you here",false]
			var why := Roles.why_not(c,shown)
			return ["MAKE IT YOUR MAIN POSITION",why if why != "" else "Overall %d to %d"%[p.rating,Roles.after_change(p,shown)],why == ""]
	return ["SHADOW PLAY","Best %d points"%int(preload("res://career/drills.gd").best(c,"shape").best) if preload("res://career/drills.gd").best(c,"shape").has("best") else "Drill: be in the right place",true]

func _do(a, i: int) -> void:
	var c = a.career
	var p: Dictionary = c.squad()[9]
	if not _action(c,p,i)[2]: return
	match i:
		0:
			Roles.learn(c,"" if Roles.learning(c) == shown else shown)
			note = "%s: extra sessions wait in your week."%Roles.words(shown).capitalize() if Roles.learning(c) == shown else ""
			again(a,0)
		1:
			var after := Roles.after_change(p,shown)
			a.clear("club")
			var stay = a.club_ui.ask(a,"New main position",["%s instead of %s."%[Roles.words(shown).capitalize(),Roles.words(p.position)],"Clubs, coaches and the national team will see you there. Overall %d, now %d."%[after,p.rating],"This is possible once a season."],["Stay "+p.position,a.club_ui.pathway.bind(a,5)],["Change",func():
				Roles.adopt(c,shown)
				a.club_ui.pathway(a,5)],"star")
			a.first = stay
			stay.grab_focus()
		2:
			a.drills_ui.from = "career"
			a.drills_ui.session = {}
			a.drills_ui.start(a,"shape")

func again(a, i: int) -> void:
	a.club_ui.pathway(a,5)
	actions[i].grab_focus()

## Where the player wants to be on match day.
func _wish(a, c, p: Dictionary):
	var all: Array = ["",p.position]+Roles.LIST.filter(func(r): return r != p.position and Roles.refusal(c,r) == "")
	var now: int = maxi(0,all.find(Roles.wish(c)))
	var step := func(by: int):
		Roles.ask(c,all[posmod(now+by,all.size())])
		a.club_ui.pathway(a,5)
		for b in a.canvas.get_children(): if b is Button and not b.is_queued_for_deletion() and b.text == "Match day": b.grab_focus()
	var b = a.button("Match day",930,step.bind(1),672,890,72)
	b.nudge = step
	b.sideways = true
	b.content = func(s,ink,active):
		Style.icon(s,"shirt",Vector2(40,36),34,ink if active else LIME)
		Style.text(s,"On match day",Rect2(72,0,200,72),25,ink if active else SOFT)
		s.stepper(270,860,36,ink if active else LIME,10)
		Style.text(s,"The coach decides where you help most" if now == 0 else "Always "+all[now] if now == 1 else "Ask for "+all[now],Rect2(292,0,546,72),30,ink,true,Style.CENTRE)
	return b

func _detail(s, a, c, p: Dictionary, plan: Dictionary) -> void:
	var much := Roles.know(p,shown)
	var level := Roles.rating(p,shown)
	Style.panel(s,Rect2(Vector2.ZERO,SIDE.size))
	Style.text(s,Roles.words(shown).to_upper(),Rect2(28,14,620,66),56,WHITE,true)
	Style.text(s,level,Rect2(650,8,136,80),78,Style.grade(level),true,Style.RIGHT)
	Style.text(s,"%s   •   %d %%"%[Roles.title(much),roundi(much)],Rect2(29,80,500,34),26,tone(much))
	Style.text(s,"OVERALL HERE",Rect2(560,84,226,28),21,SOFT,false,Style.RIGHT)
	# The way from new to natural.
	var bar := Rect2(28,126,758,16)
	Style.meter(s,bar,much/100.0,tone(much))
	for mark in [[Roles.USEFUL,"The coach can use you"],[Roles.TOP,"Only matches help from here"]]:
		var x: float = bar.position.x+bar.size.x*mark[0]/100.0
		s.draw_rect(Rect2(x-1.5,120,3,28),WHITE)
		Style.text(s,mark[1],Rect2(x-250,148,244,28) if mark[0] > 60 else Rect2(x-130,148,260,28),19,SOFT,false,Style.RIGHT if mark[0] > 60 else Style.CENTRE)
	# What counts there.
	Style.text(s,"WHAT COUNTS HERE",Rect2(28,188,370,28),21,LIME)
	var order := range(6)
	order.sort_custom(func(x,y): return Roles.WEIGHTS[shown][x] > Roles.WEIGHTS[shown][y])
	for k in 4:
		var id: String = Roles.TRAITS[order[k]]
		var y := 220+k*38
		Style.text(s,id.capitalize(),Rect2(28,y,130,34),25,WHITE)
		Style.meter(s,Rect2(160,y+12,166,11),p[id]/100.0,Style.grade(p[id]))
		Style.text(s,p[id],Rect2(334,y,52,34),28,Style.grade(p[id]),true,Style.RIGHT)
	# What happened there, and who has the place.
	var row := Roles.places(p,shown)
	Style.text(s,"YOUR MATCHES HERE",Rect2(420,188,366,28),21,LIME)
	if row.is_empty(): Style.text(s,"None yet",Rect2(420,218,366,36),26,SOFT)
	else:
		for k in 4:
			var x := 420+k*94
			Style.text(s,[row.apps,row.goals,row.assists,"%.1f"%(row.sum/row.apps)][k],Rect2(x,214,90,44),36,WHITE,true)
			Style.text(s,["Played","Goals","Assists","Rating"][k],Rect2(x,254,94,26),19,SOFT)
	Style.text(s,"IN THE TEAM",Rect2(420,292,366,28),21,LIME)
	Style.prose(s,standing(c,p,shown,plan),Rect2(420,320,366,70),22,WHITE,2)
	Style.prose(s,note if note != "" else advice(c,p,shown),Rect2(28,392,758,62),23,SOFT,2)

## One line about the place in the club.
func standing(c, p: Dictionary, role: String, plan: Dictionary) -> String:
	if c.Contract.unattached(c): return "You have no club at the moment."
	if plan.role != "Omitted" and plan.position == role: return ("You start here in the next match." if plan.role == "Starter" else "You come on here in the next match.")
	var owner: Dictionary = c.squad()[c.Roles.home(c,role)]
	if role == p.position: return "This is your place."
	return "%s plays here, overall %d."%[owner.name,owner.rating]

func advice(c, p: Dictionary, role: String) -> String:
	var much := Roles.know(p,role)
	if role == p.position: return "Pick another position to see how good you would be there."
	var help := Roles.teacher(c,role)
	if help != "": return "You are close to %s, who plays here. That makes learning a fifth faster."%help
	if much >= 100: return "You know both jobs. If you like, change your main position once a season."
	if much >= Roles.HOME: return "You feel at home here. The rest comes with matches."
	if much >= Roles.USEFUL: return "The coach may move you here when somebody is missing or you would sit on the bench."
	if much >= Roles.ASK: return "You can already ask to play here. Matches teach most."
	if Roles.suited(p,role) >= p.rating-3: return "Your abilities fit. Only the habits are missing."
	return "A long way. Sessions in your week and shadow play are the quickest start."

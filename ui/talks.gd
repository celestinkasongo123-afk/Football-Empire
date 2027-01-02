extends RefCounted
## The coach's door: where you stand, four things to talk about, and the word you gave.

const Style = preload("res://ui/style.gd")
const Talks = preload("res://career/talks.gd")
const WHITE = Style.WHITE
const SOFT = Style.SOFT

func open(a, focus := "") -> void:
	var c = a.career
	if not Talks.active(c):
		a.hub()
		return
	var t := Talks.of(c)
	var plan: Dictionary = c.match_plan()
	a.clear("club")
	a.header("The coach    /    "+("You have talked this round" if Talks.spoken(c) else "One talk in a round"))
	a.stand(a.club_kit(),94,214,430,698,0.0,c.squad()[9])
	a.panel(542,214,1284,200,plan.role,plan.status)
	a.paint(542,272,1284,140,func(s):
		Style.text(s,plan.reason,Rect2(28,0,1228,40),29,WHITE)
		for i in 3:
			var fact = [["Trust",c.trust,c.trust/100.0],["Fitness",c.fitness,c.fitness/100.0],["Form","%.1f"%c.form,c.form/10.0]][i]
			Style.text(s,fact[0],Rect2(28+i*412,54,160,34),25,SOFT)
			Style.text(s,fact[1],Rect2(230+i*412,48,150,40),40,Style.LIME,true,Style.RIGHT)
			Style.meter(s,Rect2(28+i*412,98,352,12),fact[2]))
	a.first = null
	var ids: Array = Talks.TOPICS.keys()
	for i in ids.size():
		var id: String = ids[i]
		var no := Talks.why(c,id)
		var b = a.home.tile(a,542+(i%2)*651,432+(i/2)*142,633,132,_say.bind(a,id))
		b.content = func(s,ink,active):
			var tone: Color = Color(ink,.45) if no!="" else ink
			Style.icon(s,Talks.TOPICS[id][1],Vector2(60,66),56,tone if active or no!="" else Style.LIME)
			Style.text(s,Talks.TOPICS[id][0].to_upper(),Rect2(112,18,500,50),38,tone,true)
			Style.text(s,no if no!="" else Talks.words(c,id),Rect2(113,72,504,36),22,ink if active else SOFT)
		b.disabled = no!=""
		b.accessibility_name = Talks.TOPICS[id][0]
		if no=="" and (a.first==null or id==focus): a.first = b
	var said: String = t.get("said","") if Talks.spoken(c) else ""
	a.paint(542,720,1284,192,func(s):
		Style.panel(s,Rect2(0,0,1284,192))
		Style.icon(s,"talk",Vector2(62,52),54,Style.LIME)
		Style.text(s,said if said!="" else "What is on your mind?",Rect2(116,16,1140,72),32,WHITE if said!="" else SOFT)
		var lines := []
		if t.has("promise"): lines.append("Your promise: %d of %d, %d match%s left"%[t.promise.have,t.promise.need,t.promise.left,"" if t.promise.left==1 else "es"])
		if t.has("hint"): lines.append("The next session in %s counts twice"%c.Keeper.label(c.squad()[9],t.hint).to_lower())
		for i in lines.size(): Style.text(s,lines[i],Rect2(116,96+i*42,1140,38),27,Style.GOLD))
	var back = a.button("Back",930,a.club_ui.development.bind(a),94,330,72)
	a.button("Coach review",930,a.club_ui.coach_review.bind(a),442,420,72).mark = "chart"
	a.button("Manager",930,a.club_ui.pathway.bind(a,1),880,420,72).mark = "talk"
	a.button("Your place",930,a.place_ui.open.bind(a),1318,508,72).mark = "swap"
	if a.first==null: a.first = back
	a.first.grab_focus()

func _say(a, id: String) -> void:
	Talks.say(a.career,id)
	open(a,id)

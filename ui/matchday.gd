extends RefCounted
## Match screens: pre-match titles, the on-pitch display, pause, replay and
## full time. main.gd owns the match and forwards to the functions here.

const Style = preload("res://ui/style.gd")
const Flag = preload("res://ui/flag.gd")
const Art = preload("res://ui/art.gd")
const DeadBall = preload("res://ui/dead_ball.gd")
const LiveMark = preload("res://ui/live_mark.gd")
static var LIME: Color:
	get: return Style.LIME
const WHITE = Style.WHITE
const SOFT = Style.SOFT
const NAVY = Style.NAVY

## One line message under the score. Redraws only when the words change.
class Toast extends Control:
	var text := "":
		set(value):
			if text != value:
				text = value
				queue_redraw()
	func _ready():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw():
		if text == "": return
		var wide := minf(size.x,Style.measure(text,34,true)+88)
		var area := Rect2((size.x-wide)*.5,0,wide,size.y)
		Style.slab(self,area,Style.blue("0f2f63f2"),Style.blue("07193aF2"),0,size.y*Style.SLANT)
		Style.slab(self,Rect2(area.position,Vector2(26,size.y)),Style.LIME,null,0,size.y*Style.SLANT)
		Style.text(self,text,area.grow_individual(-36,0,-18,0),34,WHITE,true,Style.CENTRE)

## What the commentators are saying, above the radar.
class Caption extends Control:
	var box
	var shown := ""
	func _ready(): mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(_dt):
		var words: String = box.speaker+":  "+box.caption if is_instance_valid(box) and box.caption != "" else ""
		if words != shown:
			shown = words
			queue_redraw()
	func _draw():
		if shown == "": return
		var wide := minf(size.x,Style.measure(shown,27)+56)
		Style.rounded(self,Rect2((size.x-wide)*.5,0,wide,size.y),Color("030a1cc8"),10)
		var left := (size.x-wide)*.5+26
		var name := shown.get_slice(":",0)+":  "
		Style.text(self,name,Rect2(left,0,200,size.y),27,Style.LIME if name.begins_with("R") else Style.GOLD)
		var used := Style.measure(name,27)
		Style.text(self,shown.substr(name.length()),Rect2(left+used,0,wide-48-used,size.y),27,Style.WHITE)

# ---- shared pieces ----

func competition(a) -> String:
	if a.drill: return a.drills_ui.Drills.LIST[a.drill_kind][0]
	if a.cup_fixture.has("open"): return a.cup_fixture.comp.to_upper()
	if not a.cup_fixture.is_empty():
		return "NATIONAL CUP" if a.cup_fixture.key==a.career.competition_key else a.cup_fixture.key.to_upper()
	if a.game.mode=="quick": return "EXHIBITION"
	return a.career.Universe.titles[a.career.league_id].to_upper()

## Worked out at kick-off and kept on the match, because the career has moved
## on by the time the result is shown.
func round_label(a,mode="") -> String:
	if mode=="": return a.game.get_meta("stage","")
	if mode=="quick" or a.drill or a.cup_fixture.get("farewell",false): return ""
	if a.cup_fixture.get("academy",false) or a.cup_fixture.get("youth",false):
		return "ROUND %d"%a.career.week if a.cup_fixture.key=="Academy League" else ""
	if a.cup_fixture.has("young"): return a.cup_fixture.stage.to_upper()
	if a.cup_fixture.has("tour"):
		return a.cup_fixture.stage.to_upper()+["","   •   FIRST LEG","   •   SECOND LEG"][a.cup_fixture.leg]
	if not a.cup_fixture.is_empty():
		var cup = a.career.cups.get(a.career.season,{}).get(a.cup_fixture.key,{})
		return {8:"QUARTER-FINAL",4:"SEMI-FINAL",2:"FINAL"}.get(cup.get("teams",[]).size(),"KNOCKOUT")
	return "ROUND %d"%a.career.week

## Club badge, or the flag in a national fixture.
func emblem(a,s,side,area):
	var guests: String = a.cup_fixture.get("kind","") if a.cup_fixture.get("farewell",false) and side==1 else ""
	if a.cup_fixture.has("open"): a.open_match.emblem(a,s,a.cup_fixture.badges[side],area)
	elif guests=="world": Style.icon(s,"globe",area.get_center(),minf(area.size.x,area.size.y)*.86,Style.GOLD)
	elif a.cup_fixture.has("country") or guests=="nation":
		var high = minf(area.size.y*.66,area.size.x/1.5)
		Flag.paint(s,Rect2(area.position.x+(area.size.x-high*1.5)*.5,area.position.y+(area.size.y-high)*.5,high*1.5,high),[a.home_name,a.rival][side])
	else:
		a.home.paint_crest(s,a.match_ids[side],area)

func shirt_number(g,i) -> int:
	return int(g.lineup[i].get("shirt",g.lineup[i].number)) if g.lineup.size()>i else i%11+1

func player_name(a,i) -> String:
	return a.game.lineup[i].name if a.game.lineup.size()==22 else "Player %02d"%(i%11+1)

func surname(value:String) -> String:
	return value.get_slice(" ",value.get_slice_count(" ")-1)

## Goals as readable lines for one side, own goals credited to the scorer's rivals.
func scorers(a,side) -> Array:
	var rows = {}
	for item in a.game.incidents:
		if item.kind not in ["goal","own_goal"]: continue
		var team = item.player/11
		if item.kind=="own_goal": team = 1-team
		if team!=side: continue
		var who = item.get("name","No. %d"%(item.player%11+1))+(" (OG)" if item.kind=="own_goal" else "")
		if not rows.has(who): rows[who] = []
		rows[who].append("%s′"%item.get("label",str(item.minute)))
	return rows.keys().map(func(k): return [k,", ".join(rows[k])])

## Figures compared on the pause and full-time cards: label, ours, theirs, unit.
func figures(g) -> Array:
	var total = g.time_on_ball[0]+g.time_on_ball[1]
	var share = roundi(100*g.time_on_ball[0]/total) if total>0 else 50
	var sums = [{},{}]
	for i in g.stats.size():
		for key in ["on_target","completed","tackles","interceptions","aerials","xg","crosses"]:
			sums[i/11][key] = sums[i/11].get(key,0)+g.stats[i][key]
	var accuracy = [0,1].map(func(t): return roundi(100.0*sums[t].completed/g.passes[t]) if g.passes[t] else 0)
	return [["Possession",share,100-share,"%"],["Shots",g.shots[0],g.shots[1],""],["On target",sums[0].on_target,sums[1].on_target,""],
		["Expected goals",snappedf(sums[0].xg,.01),snappedf(sums[1].xg,.01),""],["Passes",g.passes[0],g.passes[1],""],
		["Pass accuracy",accuracy[0],accuracy[1],"%"],["Tackles",sums[0].tackles,sums[1].tackles,""],
		["Saves",g.saves[0],g.saves[1],""],["Fouls",g.fouls[0],g.fouls[1],""],["Interceptions",sums[0].interceptions,sums[1].interceptions,""],["Headers won",sums[0].aerials,sums[1].aerials,""],
		["Crosses",sums[0].crosses,sums[1].crosses,""],["Chances from the wings",g.wings.count(0,"chance"),g.wings.count(1,"chance"),""],
		["Attacks out wide",100-directions(g,0)[1],100-directions(g,1)[1],"%"] if directions(g,0)[3]>0 and directions(g,1)[3]>0 else ["Attacks out wide",0,0,"%"]]

## Where a side attacks, in per cent: left, middle, right, and the seconds it is taken from.
func directions(g, side: int) -> Array:
	var all: Array = g.lanes[side]
	var sum: float = all[0]+all[1]+all[2]
	if sum<=0.0: return [0,0,0,0.0]
	var left := roundi(100*all[0]/sum)
	var right := roundi(100*all[2]/sum)
	return [left,100-left-right,right,sum]

## A pitch with three arrows for each side, as long as that way is used. Ours go to the right.
func arrows(s, g, area: Rect2) -> void:
	var tone = tones(g)
	var mid := area.get_center()
	Style.text(s,"WHERE THE ATTACKS GO",Rect2(area.position.x,area.position.y,area.size.x,24),20,SOFT,false,Style.CENTRE)
	var field := Rect2(area.position+Vector2(0,28),area.size-Vector2(0,28))
	s.draw_rect(field,Color(Style.LINE,.10))
	s.draw_rect(field,Color(Style.LINE,.40),false,1.5)
	s.draw_line(Vector2(mid.x,field.position.y),Vector2(mid.x,field.end.y),Color(Style.LINE,.40),1.5)
	s.draw_arc(field.get_center(),field.size.y*.24,0,TAU,40,Color(Style.LINE,.40),1.5,true)
	for end in 2: s.draw_rect(Rect2(field.position.x if end==0 else field.end.x-46,field.position.y+field.size.y*.2,46,field.size.y*.6),Color(Style.LINE,.40),false,1.5)
	var step := field.size.y/3
	for side in 2:
		var part := directions(g,side)
		var way := 1.0 if side==0 else -1.0
		for lane in 3:
			# On the way to the right the left wing is at the top, the other way round at the bottom.
			var y := field.position.y+step*((lane if side==0 else 2-lane)+.5)
			var from := mid.x+way*20
			var far: float = 40+(field.size.x*.5-150)*part[lane]/100.0*1.35
			var tall := minf(step*.5,17)
			var tip := from+way*minf(far,field.size.x*.5-104)
			s.draw_colored_polygon(PackedVector2Array([Vector2(from,y-tall*.5),Vector2(tip-way*12,y-tall*.5),Vector2(tip-way*12,y-tall*.85),Vector2(tip+way*8,y),Vector2(tip-way*12,y+tall*.85),Vector2(tip-way*12,y+tall*.5),Vector2(from,y+tall*.5)]),Color(tone[side],.95 if part[lane]==part.slice(0,3).max() else .55))
			Style.text(s,"%d%%"%part[lane],Rect2(tip+16 if side==0 else tip-86,y-15,70,30),25,WHITE,true,Style.LEFT if side==0 else Style.RIGHT)

func tones(g) -> Array:
	var a = Style.vivid(g.kits[0].shirt)
	var b = Style.vivid(g.kits[1].shirt)
	if a.is_equal_approx(b) or Vector3(a.r-b.r,a.g-b.g,a.b-b.b).length()<.35: b = Style.vivid(g.kits[1].trim)
	if Vector3(a.r-b.r,a.g-b.g,a.b-b.b).length()<.35: b = Color("ffad67")
	return [a,b]

func stat_rows(s,g,area,step,from=0,count=99):
	var rows = figures(g).slice(from,from+count)
	var tone = tones(g)
	for i in rows.size():
		var y = area.position.y+i*step
		var row = rows[i]
		var left = ("%.2f"%row[1] if row[1] is float else str(row[1]))+row[3]
		var right = ("%.2f"%row[2] if row[2] is float else str(row[2]))+row[3]
		Style.text(s,left,Rect2(area.position.x,y,120,step-16),32,WHITE if row[1]>=row[2] else SOFT,true)
		Style.text(s,right,Rect2(area.end.x-120,y,120,step-16),32,WHITE if row[2]>=row[1] else SOFT,true,Style.RIGHT)
		Style.text(s,row[0],Rect2(area.position.x+120,y,area.size.x-240,step-16),25,SOFT,false,Style.CENTRE)
		Style.duel(s,Rect2(area.position.x,y+step-17,area.size.x,7),row[1],row[2],tone[0],tone[1])

## Crests, names and score across a plate.
func score_plate(a,s,area,px=96):
	var g = a.game
	var mid = area.get_center().x
	var edge = area.size.y*.62
	for side in 2:
		var x = mid-px*1.35-edge if side==0 else mid+px*1.35
		# Long names stop short of the minute in the middle.
		var room = minf(edge*1.05,absf(x+edge*.5-mid)-72)
		emblem(a,s,side,Rect2(x,area.position.y+area.size.y*.10,edge,edge*1.07))
		Style.text(s,[a.home_name,a.rival][side].to_upper(),Rect2(x+edge*.5-room,area.position.y+area.size.y*.76,room*2,area.size.y*.20),roundi(area.size.y*.155),WHITE,true,Style.CENTRE)
	Style.text(s,"%d – %d"%[g.home,g.away],Rect2(mid-px*1.4,area.position.y+area.size.y*.10,px*2.8,edge),px,LIME,true,Style.CENTRE)

# ---- before the match ----

const Scorebug = preload("res://ui/scorebug.gd")
const Emblem = preload("res://ui/emblem.gd")
const Rivals = preload("res://career/rivals.gd")

## What the commentators find worth saying about the weather, the word of their lines.
static func topic(sky: Dictionary) -> String:
	if sky.snow > 0.0 or sky.cover > .15: return "snow"
	if sky.rain > .62: return "storm"
	if sky.rain > 0.0: return "rain"
	if sky.fog > .3: return "fog"
	if sky.wind >= 8.5: return "wind"
	if sky.temp >= 29: return "heat"
	if sky.temp <= 1: return "cold"
	return {0:"sun",4:"night"}.get(sky.look,"")

## What is worth telling about this match: for the commentators, the walk-out
## and the titles.
func story(a) -> Dictionary:
	var g = a.game
	var c = a.career
	var out := {"titles":[a.home_name,a.rival],"host":g.get_meta("host_side",0),"ground":g.get_child(0).venue_name,
		"sky":topic(g.get_child(0).sky),"clubs":["",""]}
	if a.cup_fixture.has("open"):
		out.host = maxi(0,out.host)
		out.clubs = a.cup_fixture.get("clubs",["",""])
		out.merge(a.cup_fixture.get("story",{}),true)
		var known = Rivals.between(out.clubs[0],out.clubs[1])
		if not known.is_empty(): out.merge({"derby":known.id,"derby_name":known.name,"heat":known.heat})
		return out
	if a.cup_fixture.has("country"): out.clubs = [a.home_name,a.rival]
	elif not a.drill and not a.cup_fixture.get("trial",false):
		out.clubs = [c.Universe.keys[a.match_ids[0]],c.Universe.keys[a.match_ids[1]]]
		var derby = Rivals.between(out.clubs[0],out.clubs[1])
		if not derby.is_empty() and not a.cup_fixture.get("academy",false): out.merge({"derby":derby.id,"derby_name":derby.name,"heat":derby.heat})
	if g.mode=="quick" or a.drill: return out
	var league = a.cup_fixture.is_empty()
	if league:
		out.stakes = Rivals.stakes(c)
		out.champions = Rivals.crown(c)
		var gap = c._strength(c.club_id)-c._strength(c.opponent_id())
		if absf(gap)>=6.5: out.outsider = 0 if gap<0 else 1
	elif a.cup_fixture.get("farewell",false):
		out.merge({"stakes":"","fame":"loved","facts":"The last match","clubs":["",""]},true)
		for key in ["derby","derby_name","heat"]: out.erase(key)
		return out
	elif round_label(a)=="FINAL": out.stakes = "final"
	elif a.cup_fixture.has("country") and (not a.cup_fixture.has("young") or a.cup_fixture.get("senior",false)): out.stakes = "international"
	elif a.cup_fixture.get("stage","").begins_with("Matchday") or a.cup_fixture.get("stage","").begins_with("Group"): out.stakes = "group"
	elif not a.cup_fixture.get("academy",false): out.stakes = "knockout"
	if a.cup_fixture.has("tour"):
		out.night = "europe" if a.cups_ui.Tour.PLANS.get(a.cup_fixture.tour,{}).get("region","")=="Europe" else "cup"
		out.leg = a.cup_fixture.leg
		out.carry = a.cup_fixture.carry
	if g.mode!="player" or a.cup_fixture.get("academy",false) or a.cup_fixture.has("young"): return out
	var p = c.squad()[9]
	var life = c.legacy.get("lifetime",{}).get(p.id,{})
	var season = c.legacy.get("current",{}).get(p.id,{})
	var goals = int(life.get("goals",0))
	out.first_ever = goals==0
	var hands = c.Keeper.mine(c)
	if league:
		if int(life.get("apps",0))==0: out.star = "debut"
		elif p.get("clubs_served",[]).has(c.opponent()): out.star = "return"
		elif int(season.get("streak",0))>=3: out.star = "form"
		for mark in c.Legacy.MILESTONES:
			if hands: break
			if goals<mark and mark-goals<=4 and mark>=25:
				out.milestone = mark-goals
				if mark-goals==1 and not out.has("star"): out.star = "milestone"
				break
	var known = c.Life.of(c) if c.Life.active(c) else {}
	if not known.is_empty():
		# What the box may say about the player's standing.
		if c.Life.captain(c): out.fame = "captain"
		elif known.fans>=78 and out.host==0: out.fame = "loved"
		elif known.fans<24: out.fame = "doubted"
	var facts = [p.position if a.game.STAR==0 else a.game.lineup[a.game.STAR].position]
	if hands and int(season.get("clean",0)): facts.append("%d clean sheet%s this season"%[season.clean,"" if season.clean==1 else "s"])
	elif int(season.get("goals",0)): facts.append("%d goal%s this season"%[season.goals,"" if season.goals==1 else "s"])
	elif int(season.get("apps",0)): facts.append("%d appearance%s this season"%[season.apps,"" if season.apps==1 else "s"])
	else: facts.append("First appearance of the season")
	var lift: int = a.game.get_meta("lift",0)
	facts.append("%d overall"%(int(c.skill)+lift)+(", +%d from form"%lift if lift else ""))
	out.facts = "   •   ".join(facts)
	return out

## First screen of a match: the walk-out, or the titles when it is switched off.
func arrive(a):
	if a.cup_fixture.get("farewell",false) and a.options.walkout==0 and not OS.has_environment("FE_TEST"):
		# Both teams are already waiting.
		if a.walkout.places.is_empty(): a.walkout.places = a.game.players.map(func(p): return p.transform)
		a.farewell_ui.play(a,"entrance",preview.bind(a))
		return
	if a.options.walkout==0 and not a.drill and a.game.minute<=0 and not OS.has_environment("FE_TEST"): a.walkout.open(a)
	else:
		preview(a)
		if not OS.has_environment("FE_TEST") and a.game.minute<=0: a.game.box.intro()

func preview(a):
	var g = a.game
	a.clear("preview")
	g.process_mode = Node.PROCESS_MODE_DISABLED
	g.cursor.visible = false
	a.tour_time = 0.0
	_frame(a)
	var stadium = g.get_child(0)
	var sky: Dictionary = stadium.sky
	var evening = sky.name+"   •   %d°"%sky.temp+("   •   "+a.options.Climate.clock(sky.hour) if sky.has("hour") else "")
	var sky_line = a.options.Climate.advice(sky)
	# The stands show one supporter for several seats of a real ground.
	var ground = g.get_meta("ground_profile",{})
	var crowd = roundi(stadium.attendance*{3:1.6,4:5.4,7:.1}.get(int(ground.get("style",1)),2.7))
	var place = stadium.venue_name
	a.paint(0,0,1920,1080,func(s):
		Style.fade(s,Rect2(0,0,1920,250),Color(Style.blue("030c22d8"),.97),Style.blue("030c2200"),true)
		Style.fade(s,Rect2(0,640,1920,440),Style.blue("030c2200"),Style.blue("030c22f2"),true)
		Art.logo(s,96,46,.95)
		Style.text(s,"MATCHDAY",Rect2(232,40,500,66),54,WHITE,true)
		Style.text(s,place.to_upper(),Rect2(1100,40,726,44),38,WHITE,true,Style.RIGHT)
		Style.text(s,evening+("   •   %s in attendance"%a.club_ui.thousands(crowd) if crowd else "")+"   •   %d minutes"%roundi(g.duration_seconds/60.0),Rect2(1000,82,826,34),25,SOFT,false,Style.RIGHT)
		var wide = Style.measure(sky_line,24,false)
		Style.icon(s,sky.icon,Vector2(1826-wide-26,136),30,Style.sky_tone(sky.icon))
		Style.text(s,sky_line,Rect2(1000,118,826,36),24,WHITE,false,Style.RIGHT))
	var tone = tones(g)
	a.paint(94,716,1732,206,func(s):
		var area = Rect2(0,0,1732,206)
		Style.slab(s,area,Style.blue("0d2c5cf4"),Style.blue("071a3af8"),0,206*Style.SLANT)
		var lean = 206*Style.SLANT
		Style.slab(s,Rect2(0,0,120+lean,206),Color(tone[0],.95),Color(tone[0],.80).darkened(.3),0,lean)
		Style.slab(s,Rect2(1612-lean,0,120+lean,206),Color(tone[1],.95),Color(tone[1],.80).darkened(.3),0,lean)
		emblem(a,s,0,Rect2(150,24,150,160))
		emblem(a,s,1,Rect2(1428,24,150,160))
		Style.text(s,a.home_name.to_upper(),Rect2(334,58,420,90),64,WHITE,true)
		Style.text(s,a.rival.to_upper(),Rect2(980,58,420,90),64,WHITE,true,Style.RIGHT)
		Style.text(s,a.Styles.title(g.plan_keys[0]).to_upper(),Rect2(337,24,420,36),26,LIME,true)
		Style.text(s,a.Styles.title(g.plan_keys[1]).to_upper(),Rect2(977,24,420,36),26,LIME,true,Style.RIGHT)
		Style.slab(s,Rect2(776,0,182,206),Style.HOT,Style.WARM,0,lean)
		Style.text(s,"V" if g.minute<=0 else "%d – %d"%[g.home,g.away],Rect2(790,44,154,118),104 if g.minute<=0 else 60,NAVY,true,Style.CENTRE)
		if g.mode!="quick" and not a.cup_fixture.has("country") and not a.cup_fixture.has("open"):
			var c = a.career
			var ids = [c.club_id,c.opponent_id()] if a.cup_fixture.is_empty() else []
			for side in ids.size():
				Style.text(s,a.medical_ui.missing(c,ids[side]),Rect2(337 if side==0 else 957,173,440,28),21,Style.GOLD,false,Style.LEFT if side==0 else Style.RIGHT)
				var form = a.home.form_of(c,ids[side])
				for k in form.length():
					Style.outcome(s,Rect2(336+k*34 if side==0 else 1398-(form.length()-k)*34+4,141,30,30),form[k]))
	var label = competition(a)
	if round_label(a)!="": label += "   •   "+round_label(a)
	var derby = a.story.get("derby_name","").to_upper()
	a.paint(94,656,1500,50,func(s):
		var wide = Style.measure(label,28,true)+58
		Style.chip(s,Rect2(44,0,wide,46),label,LIME,NAVY,28,true)
		Emblem.paint(s,a.brand,Vector2(8,23),64)
		if derby!="": Style.chip(s,Rect2(58+wide,0,Style.measure(derby,28,true)+58,46),derby,Style.GOLD,NAVY,28,true)
		var past = meetings(a)
		if past!="": Style.text(s,past,Rect2(80+wide+(Style.measure(derby,28,true)+72 if derby!="" else 0.0),2,900,44),24,SOFT))
	var now: Dictionary = a.career.Saga.strap(a.career) if g.mode=="player" and not a.cup_fixture.has("country") and not a.cup_fixture.has("open") else {}
	if not now.is_empty():
		# What this match means for the story of the player.
		a.paint(94,596,1732,52,func(s):
			var wide = Style.measure(now.name.to_upper(),26,true)+98
			Style.slab(s,Rect2(44,2,wide,46),Style.blue("0f2f63f2"),Style.blue("0b2552f2"),12)
			Style.icon(s,now.icon,Vector2(80,25),28,Style.GOLD)
			Style.text(s,now.name.to_upper(),Rect2(108,2,wide,46),26,Style.GOLD,true)
			var line: String = now.title if now.title.to_lower()!=now.name.to_lower() else ""
			if now.has("stake"): line += ("   •   " if line!="" else "")+now.stake.text+"   %d / %d"%[now.stake.now,now.stake.of]
			Style.text(s,line,Rect2(66+wide,2,1200,46),25,WHITE))
	if g.minute>0:
		var words = ("COMING ON IN MINUTE %d" if not a.cup_fixture.has("open") else "FROM MINUTE %d")%g.minute
		var wide = Style.measure(words,28,true)+58
		a.paint(1782-wide,656,wide,50,func(s): Style.chip(s,Rect2(0,0,wide,46),words,Style.GOLD,NAVY,28,true))
	var start = a.button("Enter match    →" if g.minute else "Kick off    →",944,a.hud,1386,440,76)
	start.strong = true
	if g.lineup.size()==22:
		a.button("Lineups",944,a.reports.lineups.bind(a),1060,310,76)
	a.tour_button = a.button("View    /    "+ANGLES[a.match_angle],140,a.next_angle,94,300,64)
	a.tour_button.mark = "camera"
	var row = [a.tour_button]
	if a.cup_fixture.has("open"): pass
	elif not a.cup_fixture.get("farewell",false) and (a.cup_fixture.has("country") or (a.match_ids[0]>=36 and a.match_ids[1]>=36)):
		row.append(a.button("Choose kits",140,a.wardrobe.open.bind(a),408,300,64))
		row[-1].mark = "shirt"
	if g.mode!="player":
		row.append(a.button("Play style    /    "+a.Styles.title(g.plan_keys[0]),140,a.change_style.bind(preview.bind(a),"Play style"),94+314*row.size(),460,64))
		row[-1].mark = "tactics"
	if g.mode=="player" and a.ahead_ui.allowed(a) and g.lineup.size()==22:
		row.append(a.button("Key moments only",140,func():
			a.hud()
			a.ahead_ui.highlights(a),94+314*row.size(),360,64))
		row[-1].mark = "star"
	a.chain(row)
	start.focus_neighbor_top = start.get_path_to(row[mini(1,row.size()-1)])
	a.home.footer(a,"",false,[["A","Select"],["B","Leave match"]],962)

## Record against this opponent: ours in this career, or the last real results.
func meetings(a) -> String:
	if a.story.get("clubs",["",""])[1]=="" or a.cup_fixture.get("old",false) or a.cup_fixture.has("country") or a.cup_fixture.get("academy",false): return ""
	if a.game.mode!="quick" and not a.cup_fixture.has("open"):
		var row = Rivals.record(a.career,a.story.clubs[1])
		if row[0]+row[1]+row[2]: return "Your league record   •   W%d  D%d  L%d"%row.slice(0,3)
	var past = Rivals.history(a.career,a.story.clubs[0],a.story.clubs[1])
	if past.is_empty(): return ""
	var tally = [0,0,0]
	for row in past:
		var lead = (row[3]-row[4])*(1 if row[1]==a.story.clubs[0] else -1)
		tally[0 if lead>0 else 1 if lead==0 else 2] += 1
	return "Last %d meetings   •   W%d  D%d  L%d"%[past.size(),tally[0],tally[1],tally[2]] if past.size()>1 else "Last meeting   •   %s"%["Won","Drawn","Lost"][tally.find(1)]

const ANGLES = ["Wide","Home end","Touchline","Tunnel"]

func next_angle(a):
	a.match_angle = (a.match_angle+1)%4
	a.tour_time = 0.0
	a.tour_button.text = "View    /    "+ANGLES[a.match_angle]
	_frame(a)

## The view behind the match titles drifts slowly around the ground.
func tour(a,delta):
	a.tour_time += delta
	_frame(a)

func _frame(a):
	var view = a.game.view
	var sweep = sin(a.tour_time*.18)
	var campus = a.game.get_child(0).venue>=6
	match a.match_angle:
		0:
			view.position = Vector3(-52+sweep*6,15 if campus else 22,36)
			view.fov = 61
			view.look_at(Vector3(-10+sweep*3,2 if campus else 0,0))
		1:
			view.position = Vector3(4,3.4,sweep*9)
			view.fov = 47
			view.look_at(Vector3(65,3 if campus else 12,0))
		2:
			view.position = Vector3(-30+sweep*17,1.5,34)
			view.fov = 61
			view.look_at(Vector3(0,3 if campus else 8,-32))
		3:
			view.position = Vector3(0,1.7,-38+sweep*2)
			view.fov = 72
			view.look_at(Vector3(0,2 if campus else 6,10))

# ---- during the match ----

func hud(a):
	if a.page in ["preview","drill"]: a.begin_play()
	a.clear("match")
	var g = a.game
	g.process_mode = Node.PROCESS_MODE_INHERIT
	a.walkout.restore(a)
	g.open_play()
	a.shown_camera = g.camera_name
	a.hint_time = 7.0
	a.toast_time = 0.0
	if not a.drill: _score_bug(a)
	a.notice = Toast.new()
	a.put(a.notice,510,182 if Scorebug.centred(a.brand) else 140,900,58)
	a.goal_card = a.paint(460,760,1000,230,_goal.bind(a))
	a.goal_card.visible = false
	a.plates = a.paint(0,900,1920,180,_nameplates.bind(a))
	a.caption = null
	if a.options.captions==0 and not a.drill:
		a.caption = Caption.new()
		a.caption.box = g.box
		a.put(a.caption,360,806,1200,50)
	a.bar = a.rect(150,1036,300,9,LIME)
	a.force = a.paint(110,936,380,40,_force.bind(a))
	a.force.visible = false
	a.dead_ball = DeadBall.new()
	a.dead_ball.app = a
	a.put(a.dead_ball,0,0,1920,1080)
	var strap = preload("res://ui/change_strap.gd").new()
	strap.app = a
	a.put(strap,0,0,1920,1080)
	a.objectives = a.cup_fixture.live.call(a) if a.cup_fixture.has("live") else a.ChallengeUI.live(a) if g.mode=="player" and a.cup_fixture.is_empty() and not a.drill else null
	a.lesson = null
	if g.STAR==0 and g.mode=="player" and not a.drill and a.career.Keeper.book(a.career).all.apps<3 and not a.told_hands:
		# The first matches between the posts.
		a.lesson = a.paint(60,300,560,372,_lesson)
		a.lesson_time = 22.0
	if g.mode=="player" and not a.drill and a.options.grade==0:
		var live = LiveMark.new()
		live.app = a
		a.put(live,0,0,1920,1080)
	a.radar = preload("res://ui/radar.gd").new()
	a.radar.game = g
	a.radar.modulate.a = .92
	a.put(a.radar,834,868,252,163)
	a.skip_hint = null
	if g.STAR==0 and g.mode=="player" and not a.drill:
		a.skip_hint = a.home.Prompts.new()
		a.skip_hint.plate = true
		a.skip_hint.items = [["Y","Skip ahead"]]
		a.skip_hint.names = preload("res://ui/dead_ball.gd").KEYS.merged({"Y":"SPACE"})
		a.put(a.skip_hint,1140,1000,240,52)
		a.skip_hint.visible = false
	a.radar.visible = not a.drill or a.drill_kind=="shape"
	if a.drill: a.radar.position = Vector2(1608,850)	# nobody else has a plate there, and the player often runs in the middle
	a.direction = a.home.Prompts.new()
	a.direction.items = [["START","Pause"],["VIEW","Camera"]]
	a.direction.plate = true
	a.put(a.direction,1520,48,370,52)
	if a.drill: a.drills_ui.bug(a)

## The boards around the pitch wear the colours of the competition.
func hoardings(a) -> void:
	var ground = a.game.get_child(0) if a.game.get_child_count() else null
	if ground == null or not "board_material" in ground: return
	var back: Color = a.brand.stripe if Color(a.brand.stripe).get_luminance()<.62 else a.brand.panel
	ground.board_material.set_shader_parameter("ground",back.darkened(.12))
	ground.board_material.set_shader_parameter("letters",a.brand.accent if absf(Color(a.brand.accent).get_luminance()-back.get_luminance())>.35 else Emblem.ink(back))

## A name that fits beside a score: without the letters of the kind of club.
func brief_name(value: String) -> String:
	var words = Array(value.split(" ")).filter(func(w): return w not in ["FC","CF","SC","AC","SV","AS","SS","RC","CD","UD","SD","AFC","VfB","VfL","TSG","RB","1.","04","05","09","1899","1909","1907","1913","Club","Calcio","FK","SK","BK","IF"])
	var out = " ".join(words) if words.size() else value
	if Style.measure(out,27)>180 and words.size()>1:
		# Of a long one the longest word says most.
		words.sort_custom(func(m,n): return m.length()>n.length())
		out = words[0]
	return out

## The scoreboard of this competition, see ui/scorebug.gd.
func _score_bug(a):
	var g = a.game
	var codes = a.score_codes(a.home_name,a.rival)
	if a.cup_fixture.has("country"): codes = [a.Kits.NATIONAL[a.home_name].left(3),a.Kits.NATIONAL[a.rival].left(3)]
	elif a.cup_fixture.has("open"): codes = a.cup_fixture.codes
	elif a.cup_fixture.get("trial",false): codes = ["TRI" if a.cup_fixture.has("free") else "U18","1ST"]
	var board = Scorebug.new()
	board.app = a
	board.codes = Array(codes)
	board.label = competition(a)
	if round_label(a)!="": board.label += "   •   "+round_label(a)
	board.goals = [g.home,g.away]
	# Coming back from the pause nobody needs the name of the competition again.
	var held = g.get_meta("board",[0.0,0])
	board.age = 0.0 if g.minute<1.0 else maxf(14.0,held[0])
	board.told = held[1]
	a.put(board,0,0,1920,1080)
	a.board = board
	# What it says, for everybody who reads it instead of looking.
	a.clock_label = a.home.type(a,"",0,0,20,10,NAVY)
	a.score = a.home.type(a,"",0,0,20,10,NAVY)
	a.tally = a.home.type(a,"",0,0,20,10,NAVY) if a.cup_fixture.get("leg",0)==2 else null
	for note in [a.clock_label,a.score,a.tally]: if note: note.visible = false
	var added = preload("res://ui/added_time.gd").new()
	added.app = a
	a.put(added,0,0,1920,1080)
	a.added = added

## Our player on the left, the opponent nearest the ball on the right.
func _nameplates(s,a):
	var g = a.game
	if not is_instance_valid(g): return
	var pair = [g.controlled,a.rival_player]
	for side in 2:
		var i = pair[side]
		if i<0 or (side==1 and a.drill): continue
		var wide = 430.0
		var x = 60.0 if side==0 else 1860.0-wide
		var area = Rect2(x,86,wide,66)
		var lean = 66*Style.SLANT
		Style.slab(s,area,Style.blue("0f2f63e8"),Style.blue("07193af0"),0,lean)
		Style.slab(s,Rect2(x if side==0 else x+wide-86,86,86,66),g.kits[side].shirt,g.kits[side].shirt.darkened(.22),0,lean)
		var ink = Color.WHITE if g.kits[side].shirt.get_luminance()<.5 else NAVY
		Style.text(s,shirt_number(g,i),Rect2(x if side==0 else x+wide-86,86,86,66),42,ink,true,Style.CENTRE)
		var who = player_name(a,i) if g.lineup.size() else "Opponent" if side==1 else (["Left wing","Right wing"][int(i==10)] if i in [8,10] else "Your player")
		var inner = Rect2(x+98 if side==0 else x+34,90,wide-146,36)
		Style.text(s,surname(who).to_upper() if g.lineup.size() else who.to_upper(),inner,33,WHITE,true,Style.LEFT if side==0 else Style.RIGHT)
		if side==1:
			var role = g.lineup[i].position if g.lineup.size() else "Marking"
			Style.text(s,role,Rect2(inner.position.x,122,inner.size.x,26),22,SOFT,false,Style.RIGHT)
		else:
			s.draw_rect(Rect2(150,136,300,9),Color("ffffff26"))

func _goal(s,a):
	var g = a.game
	if not is_instance_valid(g) or g.incidents.is_empty(): return
	var item = g.incidents.back()
	if item.kind not in ["goal","own_goal"]: return
	var side = item.player/11
	if item.kind=="own_goal": side = 1-side
	var tone = g.kits[side].shirt
	var area = Rect2(0,46,1000,150)
	var lean = 150*Style.SLANT
	Style.slab(s,area,Style.blue("0f2f63f6"),Style.blue("07193af8"),0,lean)
	Style.slab(s,Rect2(0,46,300,150),Style.HOT,Style.WARM,0,lean)
	Style.text(s,"GOAL!",Rect2(14,46,272,150),110,NAVY,true,Style.CENTRE)
	Style.slab(s,Rect2(958,46,42,150),tone,tone.darkened(.2),0,lean)
	var left = 336
	if g.lineup.size()==22:
		a.Face.paint(s,Rect2(296,0,196,196),a.faces,g.lineup[item.player],g.kits[item.player/11])
		left = 500
	Style.text(s,item.get("name","No. %d"%(item.player%11+1)).to_upper(),Rect2(left,64,440,60),52,WHITE,true)
	Style.text(s,("Own goal   •   " if item.kind=="own_goal" else "")+"%s′   •   %s %d – %d %s"%[item.get("label",str(item.minute)),a.home_name,g.home,g.away,a.rival],Rect2(left,128,430,36),26,SOFT)
	var line: String = _meaning(a,g,item)
	if line!="":
		var wide = Style.measure(line,28,true)+64
		Style.slab(s,Rect2(958-wide,196,wide,40),Style.GOLD,Style.GOLD.darkened(.12),0,40*Style.SLANT)
		Style.text(s,line,Rect2(958-wide,196,wide,40),28,NAVY,true,Style.CENTRE)

## What a goal of the player means for the storyline. Worked out once.
static func _meaning(a, g, item: Dictionary) -> String:
	if item.has("means"): return item.means
	item.means = ""
	if a.cup_fixture.has("open"): return ""
	if g.mode=="player" and item.kind=="goal" and item.player==g.STAR and not a.drill and not g.friendly: item.means = a.career.Saga.goal(a.career,g.stats[g.STAR].goals,g.minute,a.rival)
	return item.means

## What the hands can do, in the first matches of a goalkeeper.
static func _lesson(s: Control) -> void:
	Style.slab(s,Rect2(0,0,560,372),Style.blue("0f2f63e8"),Style.blue("07193af0"),22)
	Style.text(s,"YOU ARE IN GOAL",Rect2(28,12,500,50),40,Style.LIME,true)
	var rows := [["K","B","Dive. Hold a direction for the side"],["SPACE","Y","Run out, or claim a cross"],["L","X","Punch a cross"],["CTRL","LT","Stay on the right line"],["J","A","Roll it out. L kicks it"],["Q","LB","Defence higher or deeper"]]
	var pad: bool = preload("res://ui/prompts.gd").pad
	for i in rows.size():
		var y := 74+i*47
		Style.glyph(s,rows[i][1] if pad else rows[i][0],Vector2(28,y),36,not pad)
		Style.text(s,rows[i][2],Rect2(150,y,390,36),27,WHITE)

## How much power is in the shot while the button is held.
static func _force(s: Control, a) -> void:
	var g = a.game
	if not is_instance_valid(g): return
	var share: float = g.footwork.power()
	var slant := func(x: float, w: float, y: float, h: float) -> PackedVector2Array: return PackedVector2Array([Vector2(x+h*.35,y),Vector2(x+w+h*.35,y),Vector2(x+w,y+h),Vector2(x,y+h)])
	s.draw_colored_polygon(slant.call(0,340,8,24),Color(Style.NAVY,.82))
	for k in 17:
		var on := share*17.0 > k
		var tone: Color = LIME.lerp(Style.GOLD,smoothstep(3.0,10.0,k)).lerp(Style.CORAL,smoothstep(11.0,15.0,k))
		s.draw_colored_polygon(slant.call(8+k*19.2,15,12,16),tone if on else Color(1,1,1,.10))

## Called every frame while the match is on screen.
func tick(a,delta):
	var g = a.game
	if a.drill: a.drills_ui.tick(a)
	else:
		# After the 45th and the 90th minute the plate beside the score goes on counting.
		var now: float = minf(g.minute,g.whistle.limit())
		a.clock_label.text = "%02d:%02d"%[int(now),int(now*60)%60]
		a.score.text = "%d  –  %d"%[g.home,g.away]
		if is_instance_valid(a.tally): a.tally.text = "AGG  %d – %d"%[g.home+g.carry[0],g.away+g.carry[1]]
		if is_instance_valid(a.board): a.board.tell(a.clock_label.text,g.home,g.away,a.tally.text if is_instance_valid(a.tally) else "")
	if a.objectives and a.cup_fixture.has("live"): a.objectives.queue_redraw()
	elif a.objectives: a.ChallengeUI.tick(a.objectives,g.stats[g.STAR])
	if not a.drill: a.hint_time = maxf(0,a.hint_time-delta)
	a.direction.modulate.a = clampf(a.hint_time,0,1)
	a.rival_time -= delta
	if a.rival_time<=0:
		a.rival_time = .3
		var next = g.possession if g.possession>=11 else g.nearest(1,g.ground())
		if next!=a.rival_player or a.last_controlled!=g.controlled:
			a.rival_player = next
			a.last_controlled = g.controlled
			a.plates.queue_redraw()
	if a.last_controlled!=g.controlled:
		a.last_controlled = g.controlled
		a.plates.queue_redraw()
	var pushing: float = g.footwork.charging if g.footwork.charging > .10 else -1.0
	if a.force.visible != (pushing >= 0): a.force.visible = pushing >= 0
	if pushing >= 0: a.force.queue_redraw()
	a.bar.size.x = 300*g.stamina
	a.bar.color = LIME if g.stamina>.45 else Style.GOLD if g.stamina>.22 else Style.CORAL
	if a.radar and g.STAR==0:
		# Behind the goal the goalkeeper stands where the radar usually is.
		var from_behind = g.camera_name=="Keeper" and not g.gloves.skipping
		a.radar.position = Vector2(1608,800) if from_behind else Vector2(834,868)
		# Nothing may cover the ring while a shot comes in.
		var danger = from_behind and not g.gloves.shot.is_empty()
		a.radar.modulate.a = move_toward(a.radar.modulate.a,.10 if danger else .92,delta*7)
		if is_instance_valid(a.lesson): a.lesson.self_modulate.a = move_toward(a.lesson.self_modulate.a,.12 if danger else 1.0,delta*7)
	if is_instance_valid(a.lesson):
		a.lesson_time -= delta
		a.lesson.modulate.a = clampf(a.lesson_time,0,1)
		a.lesson.visible = a.game.sets.kind!="penalty"
		if a.lesson_time<=0:
			a.lesson.queue_free()
			a.lesson = null
			a.told_hands = true
	if is_instance_valid(a.skip_hint):
		var flies = g.gloves.skipping
		var spot = g.sets.kind=="penalty" and g.sets.team==1
		if spot!=a.skip_hint.get_meta("spot",false):
			a.skip_hint.set_meta("spot",spot)
			a.skip_hint.items = [["LS","Step and side"],["B","Dive"]] if spot else [["Y","Skip ahead"]]
			a.skip_hint.size.x = 400 if spot else 240
			a.skip_hint.position = Vector2(1020 if spot else 1140,1000)
			a.skip_hint.queue_redraw()
		a.skip_hint.visible = spot or flies or g.gloves.calm() and g.gloves.quiet>.8 and g.delay<=0
		if a.skip_hint.visible and flies!=a.skip_hint.get_meta("flies",false):
			a.skip_hint.set_meta("flies",flies)
			a.skip_hint.items = [["Y","Stop"]] if flies else [["Y","Skip ahead"]]
			a.skip_hint.position = Vector2(840,816) if flies else Vector2(1140,1000)
			a.skip_hint.queue_redraw()
	if a.shown_camera!=g.camera_name:
		a.shown_camera = g.camera_name
		a.toast_time = 1.6
	a.toast_time = maxf(0,a.toast_time-delta)
	var scored = g.message=="GOAL!" and not g.incidents.is_empty() and not a.drill
	if scored!=a.goal_card.visible:
		a.goal_card.visible = scored
		if is_instance_valid(a.caption): a.caption.position.y = 736 if scored else 806
		a.goal_card.queue_redraw()
	elif scored and Engine.get_process_frames()%6==0:
		a.goal_card.queue_redraw()
	var words = "" if scored else g.message
	if a.drill:
		if "phase" in g: words = ""
		elif a.drill_kind=="crossing" and g.waiting: words = "Pick your moment and cross into the box"
	if words=="" and a.toast_time>0: words = "Camera   •   "+a.shown_camera
	a.notice.text = words
	var busy = a.dead_ball.busy()
	a.radar.visible = not (scored or busy or a.drill and a.drill_kind!="shape")
	a.plates.visible = not busy
	a.bar.visible = not busy
	a.radar.queue_redraw()

# ---- pause ----

func pause(a):
	var g = a.game
	var half = g.message=="Half time"
	a.clear("pause")
	g.process_mode = Node.PROCESS_MODE_DISABLED
	a.paint(0,0,1920,1080,func(s):
		s.draw_rect(Rect2(0,0,1920,1080),Style.blue("04102a5c"))
		Style.fade(s,Rect2(0,0,1080,1080),Style.blue("051636f8"),Style.blue("05163600"))
		Style.fade(s,Rect2(980,0,940,1080),Style.blue("05163600"),Style.blue("051636b8"))
		Style.fade(s,Rect2(0,900,1920,180),Style.blue("030c2200"),Style.blue("030c22cc"),true)
		Art.logo(s,96,52,.62)
		Style.text(s,competition(a)+("   •   "+round_label(a) if round_label(a)!="" else ""),Rect2(186,48,800,42),28,SOFT,true)
		Style.tick(s,94,122,62,LIME,14)
		Style.text(s,"HALF TIME" if half else "PAUSED",Rect2(146,106,700,92),88,WHITE,true))
	var items = [["Resume",a.hud,"forward"],["Controls",a.guide.bind(a.pause),"pad"]]
	if a.drill: items.append(["Start again",a.retry_drill,"swap"])
	else: items.append(["Tactics    /    "+a.TACTICS[g.strategy+1],a.change_plan,"tactics"])
	if not a.drill and g.places.choices().size()>1: items.append(["Position    /    "+g.places.role,_place.bind(a),"swap"])
	if not a.drill and g.mode!="player": items.append(["Style    /    "+a.Styles.title(g.plan_keys[0]),a.change_style,"tactics"])
	if g.mode=="manager": items.append(["Substitutions    /    %d of 5"%g.used_reserves.size(),a.club_ui.bench.bind(a),"swap"])
	if not a.drill: items.append(["Match report",a.show_stats,"chart"])
	items.append_array([["Instant replay",a.start_replay,"clock"],["Settings",a.options.panel.bind(a),"gear"],["Leave training" if a.drill else "Leave match",a.leave,"exit"]])
	if a.ahead_ui.allowed(a):
		items.insert(2,["Simulate the rest",a.ahead_ui.open.bind(a,true),"forward"])
		if g.mode=="player": items.insert(3,["Play everything myself",func():
			g.ahead.moments = false
			a.hud(),"star"] if g.ahead.moments else ["Key moments only",a.ahead_ui.highlights.bind(a),"star"])
	var high: int = mini(84,770/items.size())
	for i in items.size():
		var b = a.button(items[i][0],226+i*high,items[i][1],94,600,high-10)
		b.mark = items[i][2]
		if i==0: b.strong = true
	a.panel(1130,214,696,762,"","")
	a.paint(1130,214,696,762,func(s):
		if a.drill:
			a.drills_ui.paused(s,a)
			return
		score_plate(a,s,Rect2(0,16,696,176),86)
		Style.chip(s,Rect2(284,150,128,34),"%d′"%int(g.minute),LIME,NAVY,25)
		var wing: bool = directions(g,0)[3]+directions(g,1)[3]>4.0
		stat_rows(s,g,Rect2(34,222,628,520),55 if wing else 59,0,7 if wing else 9)
		if wing: arrows(s,g,Rect2(34,610,628,134)))
	a.home.footer(a,"",false,[["A","Select"],["B","Resume"]],1006)

## The next position the player knows. The others make room.
func _place(a):
	var p = a.game.places
	var all: Array = p.choices()
	var why: String = p.why_not()
	if why=="": p.move(all[(all.find(p.role)+1)%all.size()])
	pause(a)
	for item in a.canvas.get_children():
		if item is Button and item.text.begins_with("Position") and not item.is_queued_for_deletion():
			if why!="": item.text = "Position    /    "+why
			item.grab_focus()

const SCENES = {"goal":"GOAL","save":"BIG SAVE","miss":"SO CLOSE","post":"OFF THE WOODWORK"}

var wiper: CanvasLayer

## The picture is about to jump. `side` picks the crest, -1 the colours of the league.
## What the ground has for somebody who means something to the club: cards before the kick-off,
## a stand with a name, and a song after a goal or when nothing got past.
func honour(a, mode: String, elsewhere: bool) -> void:
	if mode != "player" or elsewhere or a.drill or a.career.mode != "player": return
	var g = a.game
	var standing: int = a.career.Legend.level(a.career)
	if standing < 2: return
	var ground = g.get_child(0)
	if standing >= 3: ground.tifo(1.0)
	if standing >= 4: ground.name_stand(a.career.Farewell.surname_of(a.career)+" STAND")
	var words: String = a.career.Legend.song(a.career)
	g.set_meta("song",words)
	g.moment.connect(func(kind,i):
		# For somebody in goal it is a save late in a match in which nothing has got past.
		var due: bool = kind == "save" and g.away == 0 and g.minute > 55 and not g.get_meta("sung",false) if g.STAR == 0 else kind == "goal"
		if not due or i != g.STAR: return
		g.set_meta("sung",true)
		await a.get_tree().create_timer(1.6).timeout
		if is_instance_valid(g): sing(g,words))

func sing(g, words: String) -> void:
	g.audio.sing(.2)
	g.say("The stand sings:   "+words,4.5)

var veil: TextureRect	# the last picture of the camera before, on its way out
var fading: Tween

## Keeps what is on the screen and lets it fade while another camera takes over.
func melt(a, seconds := .38) -> void:
	if a.page != "match" or DisplayServer.get_name() == "headless": return
	var image: Image = a.get_viewport().get_texture().get_image()
	if image == null or image.is_empty(): return
	if veil == null or not is_instance_valid(veil):
		veil = TextureRect.new()
		veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		veil.process_mode = Node.PROCESS_MODE_ALWAYS
		veil.set_anchors_preset(Control.PRESET_FULL_RECT)
		veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		veil.stretch_mode = TextureRect.STRETCH_SCALE
		var layer := CanvasLayer.new()
		layer.layer = 40
		a.add_child(layer)
		layer.add_child(veil)
	veil.texture = ImageTexture.create_from_image(image)
	veil.modulate.a = 1.0
	veil.visible = true
	if fading and fading.is_valid(): fading.kill()
	var fade := veil.create_tween()
	fading = fade
	fade.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade.tween_property(veil,"modulate:a",0.0,seconds)
	fade.tween_callback(func():
		veil.visible = false
		veil.texture = null)

func sweep(a, seconds: float, side := -1) -> void:
	if a.drill or OS.has_environment("FE_TEST"): return
	if wiper == null or not is_instance_valid(wiper):
		wiper = preload("res://ui/wipe.gd").new()
		a.add_child(wiper)
	var two := [Style.HOT,Style.WARM]
	if side >= 0:
		var kit: Dictionary = a.game.kits[side]
		two = [Color(kit.shirt).lerp(Color("0a1430"),.12),Color(kit.trim)]
		if two[0].get_luminance() > .55: two[0] = two[0].darkened(.45)
	wiper.sweep(seconds,two,(func(s,area): emblem(a,s,side,area)) if side >= 0 else (func(s,area): Emblem.paint(s,a.brand,area.get_center(),300)))

func replay(a,scene={}):
	a.clear("replay")
	if not scene.is_empty(): _scene_card(a,scene)
	a.paint(0,0,1920,1080,func(s):
		Style.fade(s,Rect2(0,0,1920,170),Style.blue("030c22b0"),Style.blue("030c2200"),true)
		Style.fade(s,Rect2(0,900,1920,180),Style.blue("030c2200"),Style.blue("030c22d0"),true)
		Style.slab(s,Rect2(94,50,250,62),Style.HOT,Style.WARM,0,62*Style.SLANT)
		s.draw_colored_polygon(PackedVector2Array([Vector2(128,66),Vector2(156,81),Vector2(128,96)]),NAVY)
		Style.text(s,"REPLAY",Rect2(168,50,160,62),46,NAVY,true)
		if not a.drill:
			var line = "%s  %d – %d  %s"%[a.home_name.to_upper(),a.game.home,a.game.away,a.rival.to_upper()]
			Style.slab(s,Rect2(336,50,Style.measure(line,36,true)+92,62),Style.blue("0f2f63f2"),Style.blue("07193af2"),0,62*Style.SLANT)
			Style.text(s,line,Rect2(382,50,1200,62),36,WHITE,true)
			Emblem.paint(s,a.brand,Vector2(1770,82),92)
		s.draw_rect(Rect2(94,968,1732,6),Color("ffffff30")))
	a.replay_bar = a.rect(94,968,1,6,LIME)
	if a.options.captions==0 and not a.drill:
		a.caption = Caption.new()
		a.caption.box = a.game.box
		a.put(a.caption,360,770,1200,50)
	a.home.footer(a,"",false,[["VIEW","Camera angle"],["B","Close"]] if scene.is_empty() else [["A","Skip"],["VIEW","Camera angle"]],994)
	if scene.is_empty() or OS.has_environment("FE_TEST") or wiper != null and wiper.running(): return
	# A league-coloured wipe covers the cut from live play.
	var wipe = a.paint(-1500,0,2600,1080,func(s):
		Style.slab(s,Rect2(0,0,2300,1080),Style.HOT,Style.WARM,0,1080*Style.SLANT)
		Style.slab(s,Rect2(2120,0,420,1080),Style.blue("0f2f63"),Style.blue("07193a"),0,1080*Style.SLANT)
		Emblem.paint(s,a.brand,Vector2(1300,540),380))
	wipe.position.x = -340
	wipe.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN).tween_property(wipe,"position:x",2000.0,.38)

## Who had the chance and what became of it.
func _scene_card(a,scene):
	var g = a.game
	var i = scene.shooter
	if i<0: return
	var goal = scene.kind=="goal"
	if scene.kind=="save": i = (1-i/11)*11 # The goalkeeper made the headline.
	var own = goal and not g.incidents.is_empty() and g.incidents.back().kind=="own_goal"
	var who = player_name(a,i) if g.lineup.size() else "No. %s"%shirt_number(g,i)
	var words = "OWN GOAL" if own else SCENES[scene.kind]
	a.paint(94,836,900,100,func(s):
		var lean = 100*Style.SLANT
		var wide = maxf(Style.measure(who.to_upper(),46,true),Style.measure(words,28,true))+190
		Style.slab(s,Rect2(0,0,wide,100),Style.blue("0f2f63f2"),Style.blue("07193af6"),0,lean)
		Style.slab(s,Rect2(0,0,20+lean,100),g.kits[i/11].shirt,g.kits[i/11].shirt.darkened(.2),0,lean)
		Style.text(s,words,Rect2(74,10,700,34),28,LIME,true)
		Style.text(s,who.to_upper(),Rect2(74,38,800,56),46,WHITE,true))

# ---- after the match ----

func _return(a,fixture) -> int:
	var next = a.cups_ui.Tour.upcoming(a.career,a.cups_ui.Tour.edition(a.career)[fixture.tour])
	return next.get("week",a.career.week+1)

func result(a):
	var g = a.game
	a.clear("result")
	var title = "FULL TIME"
	# The league is already in the header of its own pages.
	var note = "   •   ".join([competition(a),round_label(a)].filter(func(part): return part!="" and part!=a.brand.get("title","")))
	var fixture = a.cup_fixture
	if fixture.has("open"):
		title = fixture.get("title",title)
		note = fixture.get("note",note)
	elif fixture.get("farewell",false):
		var end = a.career.Farewell.done(a.career)
		title = "THANK YOU"
		note = "%s people   •   %s for %s"%[a.club_ui.thousands(end.crowd),a.career.Story.money(end.raised),a.career.Farewell.CAUSES[end.cause][0].to_lower()] if not end.is_empty() else "Farewell match"
	elif fixture.get("trial",false): title = "TRIAL REVIEW"
	elif fixture.get("academy",false):
		if fixture.cup: title = "TIE WON" if a.Academy.record(a.career).history[0].get("win",false) else "KNOCKED OUT"
	elif fixture.has("young") and not fixture.has("winner"): note = "%s   •   %s"%[fixture.key,fixture.stage]
	elif fixture.has("tour") and not fixture.has("winner"):
		var sum = [g.home+fixture.carry[0],g.away+fixture.carry[1]]
		if fixture.leg==1: note = "First leg   •   The return is in round %d"%_return(a,fixture)
		else:
			var rows = a.cups_ui.Tour.table(a.cups_ui.Tour.edition(a.career)[fixture.tour])
			var me = a.cups_ui.Tour.own(a.career)
			if a.cups_ui.Tour.edition(a.career)[fixture.tour].groups.is_empty(): note = "%s   •   %s in the table"%[note,a.home.ordinal(rows.find_custom(func(r): return r.club==me)+1).to_lower()]
	elif not fixture.is_empty() and not fixture.get("youth",false):
		title = "TIE WON" if a.cup_fixture.winner==a.home_name else "KNOCKED OUT"
		note = a.cup_fixture.winner+(" win %d–%d on penalties"%[a.shootout.scores.max(),a.shootout.scores.min()] if a.shootout else " win after extra time" if g.extra_period else " go through")
		if fixture.get("leg",0)==2 and not a.shootout: note = "%s   •   %d–%d on aggregate"%[note,maxi(g.home+fixture.carry[0],g.away+fixture.carry[1]),mini(g.home+fixture.carry[0],g.away+fixture.carry[1])]
		if fixture.get("final",false): title = "WINNERS" if a.cup_fixture.winner==a.home_name else "RUNNERS-UP"
	a.home.base(a)
	a.home.heading(a,"","")
	a.paint(94,120,1732,72,func(s):
		Style.tick(s,0,6,60,LIME,13)
		var used = Style.text(s,title,Rect2(46,0,900,72),76,WHITE,true)
		Style.text(s,note,Rect2(80+used,12,1600-used,56),30,SOFT))
	# Scoreboard with the goals underneath.
	a.paint(94,214,1732,300,func(s):
		var area = Rect2(0,0,1732,300)
		Art.plate(s,Art.STADIUM,Art.cover(Art.STADIUM,area,Vector2(.5,.62)),area,40)
		Style.slab(s,area,Style.blue("05163696"),Style.blue("051636e6"),40)
		Style.frame(s,area,Color(Style.LINE,.34),1.5,40)
		for side in 2:
			emblem(a,s,side,Rect2(470 if side==0 else 1110,26,152,164))
			Style.text(s,[a.home_name,a.rival][side].to_upper(),Rect2(34 if side==0 else 1290,64,410,70),52,WHITE,true,Style.RIGHT if side==0 else Style.LEFT)
			var rows = scorers(a,side)
			for i in mini(3,rows.size()):
				var line = "%s   %s"%rows[i] if i<2 or rows.size()<4 else "and %d more"%(rows.size()-2)
				Style.text(s,line,Rect2(34 if side==0 else 1290,140+i*36,410,34),26,SOFT,false,Style.RIGHT if side==0 else Style.LEFT)
		Style.text(s,"%d – %d"%[g.home,g.away],Rect2(640,20,452,170),150,LIME,true,Style.CENTRE)
		if a.shootout: Style.text(s,"PENALTIES  %d – %d"%a.shootout.scores,Rect2(640,186,452,44),36,WHITE,true,Style.CENTRE)
		elif g.extra_period: Style.text(s,"AFTER EXTRA TIME",Rect2(640,186,452,44),30,WHITE,true,Style.CENTRE)
		if g.home+g.away>0: Style.icon(s,"ball",Vector2(866,254),34,Color(SOFT,.8)))
	a.panel(94,532,1040,394,"")
	a.paint(94,532,1040,394,func(s):
		for half in 2: stat_rows(s,g,Rect2(34+half*502,16,470,370),53,half*7,7)
		s.draw_rect(Rect2(519,30,2,334),Color(Style.LINE,.25)))
	# Player card: your own rating in Player Career, otherwise the player of the match.
	for i in 22:
		g.performance(i)
	var top = g.best()
	var star = g.STAR if g.mode=="player" else top
	var line = g.stats[star]
	var kit = g.kits[star/11]
	var tone = Style.vivid(kit.shirt)
	# The season in every competition, with the match that has just been played.
	var season: String = "SEASON   "+a.career.Tally.short(a.career) if g.mode=="player" and a.career.mode=="player" and star==g.STAR and not a.drill and not a.cup_fixture.has("open") else ""
	var card = a.paint(1152,532,674,394,func(s):
		Style.panel(s,Rect2(0,0,674,394))
		Style.fade(s,Rect2(2,2,670,274),Color(tone,.08),Color(tone,.52))
		if g.lineup.size()==22: a.Face.paint(s,Rect2(394,2,274,274),a.faces,g.lineup[star],kit)
		Style.chip(s,Rect2(26,24,260,38),"YOUR MATCH" if star!=top else "PLAYER OF THE MATCH",LIME if star!=top else Style.GOLD,NAVY,25,true)
		if star!=top: Style.text(s,"Player of the match:  "+surname(player_name(a,top)),Rect2(28,252,380,28),22,SOFT)
		Style.text(s,"%.1f"%line.rating,Rect2(26,72,220,110),118,Style.score(line.rating),true)
		Style.text(s,"MATCH RATING",Rect2(30,176,240,30),23,SOFT)
		if g.mode=="player" and a.growth>=.05:
			Style.text(s,"+%.1f"%a.growth,Rect2(236,84,170,64),58,LIME,true)
			Style.text(s,"OVERALL %.1f"%a.career.skill,Rect2(238,146,190,30),24,WHITE)
		if season!="": Style.text(s,season,Rect2(238,169,200,24),23,Style.GOLD,true)
		if g.get_meta("lift",0)>0 and star==g.STAR and g.mode=="player": Style.text(s,"+%d TODAY FROM FORM"%g.get_meta("lift"),Rect2(28,252,380,28) if star==top else Rect2(154,188,250,26),22 if star==top else 19,LIME)
		Style.text(s,player_name(a,star).to_upper(),Rect2(28,210,370,52),42,WHITE,true)
		var facts = [["Saves",line.saves],["Conceded",line.conceded],["Claims",line.claims+line.punches],["Passes","%d/%d"%[line.completed,line.passes]],["Down low",line.smothers],["Km","%.1f"%(line.distance/1000.0)]] if star%11==0 else _line(g,star,line)
		for i in facts.size():
			Style.text(s,facts[i][1],Rect2(16+i*108,292,102,50),40,WHITE,true,Style.CENTRE)
			Style.text(s,facts[i][0],Rect2(16+i*108,342,102,30),21,SOFT,false,Style.CENTRE))
	a.follow_faces(card)
	var go = a.button("To the interview" if not a.talk.is_empty() else "Continue",944,a.depart,94,440,72)
	go.strong = true
	a.button("My rating" if g.mode=="player" else "Match report",944,a.show_stats,552,440,72).mark = "chart"
	_outcomes(a)
	a.home.footer(a,"",false,[["A","Select"]],1022)

## Six figures that say something about this position.
func _line(g,i,row) -> Array:
	var stops = ["Stops",row.tackles+row.interceptions+row.blocks]
	var passes = ["Passes","%d/%d"%[row.completed,row.passes]]
	var rows = [["Goals",row.goals],["Assists",row.assists],["Chances",row.chances],passes]
	match g.Marks.place(g.slot_for(i)):
		"ST": return [rows[0],rows[1],["Shots",row.shots],["On target",row.on_target],passes,["Dribbles",row.dribbles]]
		"LW","RW": return rows+[["Crosses",row.crosses_ok],["Dribbles",row.dribbles]]
		"AM": return rows+[["Forward",row.progress],["In the box",row.box]]
		"CM": return rows+[["Forward",row.progress],stops]
		"DM","CB": return rows+[["Long",row.longs_ok],stops]
		"LB","RB": return rows+[["Crosses",row.crosses_ok],stops]
	return rows+[stops,["Km","%.1f"%(row.distance/1000.0)]]

## What the match did for the player's standing, along the bottom of the page.
func _outcomes(a):
	var row = a.game.stats[a.game.STAR]
	var facts = []
	var reward = ""
	if a.cup_fixture.has("open"):
		if a.cup_fixture.has("tally"): a.cup_fixture.tally.call(a)
		return
	if a.cup_fixture.has("free"):
		var said = a.career.squad()[9].trial_report
		facts = [["Rating x 10",roundi(said.rating*10),68],["Goals, assists",said.involved,1]]
		reward = "CONTRACT OFFER" if said.passed else "NO OFFER"
	elif a.cup_fixture.get("farewell",false):
		facts = [["Saves",row.saves,0],["Conceded",row.conceded,0]] if a.game.STAR==0 else [["Goals",row.goals,0],["Assists",row.assists,0]]
		reward = "ONE LAST TIME"
	elif a.cup_fixture.get("trial",false):
		var report = a.Academy.record(a.career).trials[a.career.season]
		var signed = a.Academy.stood_out(a.career)
		facts = [["Passes",report.passes,5],["Stops",report.stops,2],["Goals, assists",report.goals+report.assists,1]]
		if report.has("saves"): facts = [["Saves",report.saves,2],["Nothing conceded",int(report.clean),1]]
		reward = "CONTRACT OFFER" if signed else "+%d TRUST"%report.trust+("   +3 MERIT" if report.passed else "")
	elif a.cup_fixture.get("academy",false):
		var line = a.Academy.record(a.career).history[0]
		var file = a.Academy.record(a.career)
		facts = [["Matches",a.Academy.apps(file),6],["Merit",file.merit,12],["Trust",a.career.trust,45]]
		reward = "OFFER READY" if a.Academy.ready(a.career) else "%+d TRUST   FORM %.1f"%[line.get("trust",0),a.career.form]
	elif a.cup_fixture.has("young"):
		var p = a.career.squad()[9]
		if a.cup_fixture.get("senior",false):
			var mark = a.Nations.record_of(p.nation)
			facts = [["Caps",p.get("caps",0),0],["Goals",p.get("international_goals",0),mark[1] if mark.size() else 0]]
		elif a.cup_fixture.has("country"):
			var caps = p.get("youth_caps",{}).get(a.cup_fixture.age,[0,0,0])
			facts = [["U%d caps"%a.cup_fixture.age,caps[0],0],["U%d goals"%a.cup_fixture.age,caps[1],0]]
		else:
			var lines = a.Youth.edition(a.career)[a.cup_fixture.young].lines if a.Youth.edition(a.career).has(a.cup_fixture.young) else []
			facts = [["Matches",lines.filter(func(l): return l.appeared).size(),0],["Goals",lines.reduce(func(sum,l): return sum+l.goals,0),0]]
		reward = a.cup_fixture.key.to_upper()
	elif row.has("challenge") and row.challenge.has("bonus"):
		facts = a.ChallengeUI.facts(row)
		reward = "+%d TRUST"%row.challenge.bonus if row.challenge.bonus else "NO BONUS"
	if facts.is_empty(): return
	a.paint(1010,944,816,72,func(s):
		Style.panel(s,Rect2(0,0,816,72),"","",LIME,18)
		var wide = Style.measure(reward,34,true)+44
		Style.slab(s,Rect2(816-wide-14,10,wide,52),Style.HOT,Style.WARM,0,52*Style.SLANT)
		Style.text(s,reward,Rect2(816-wide-14,10,wide,52),34,NAVY,true,Style.CENTRE)
		var cell = (790.0-wide)/facts.size()
		for i in facts.size():
			var fact = facts[i]
			var done = fact[1]>=fact[2]
			var x = 22+i*cell
			Style.text(s,fact[0],Rect2(x,8,cell-88,34),23,SOFT)
			Style.text(s,"%d / %d"%[fact[1],fact[2]] if fact[2]>0 else str(fact[1]),Rect2(x+cell-96,8,76,34),28,LIME if done else WHITE,true,Style.RIGHT)
			Style.meter(s,Rect2(x,48,cell-20,9),float(fact[1])/maxf(1,fact[2]),LIME if done else Style.GOLD))


extends RefCounted
## Off the pitch: the feed, the player's standing, sponsors and the money.

const Style = preload("res://ui/style.gd")
const Life = preload("res://career/life.gd")
const Feed = preload("res://career/feed.gd")
const TABS = ["Feed","Standing","Sponsors","Money"]
const WHITE = Style.WHITE
const SOFT = Style.SOFT
const GOLD = Style.GOLD
const PAGE = 5
const INK = {"fans":"people","mates":"shirt","press":"talk"}
static var LIME: Color:
	get: return Style.LIME

func open(a, tab := "Feed", page := 0) -> void:
	var c = a.career
	if not Life.active(c):
		a.hub()
		return
	var life: Dictionary = Life.of(c)
	a.clear("life")
	a.home.base(a,true)
	var strip = a.home.nav(a,TABS.map(func(t): return [t.to_upper(),250,open.bind(a,t)]),tab.to_upper())
	a.home.footer(a,"",false,a.home.SUBTABS,1022)
	a.first = strip[TABS.find(tab)]
	match tab:
		"Feed": _feed(a,c,life,page)
		"Standing": _standing(a,c,life)
		"Sponsors": _sponsors(a,c,life)
		"Money": _money(a,c,life)
	a.button("Career hub",930,a.hub,94,330,72)
	a.first.grab_focus()

## The player on the left, with the number of followers.
func _figure(a, c, life: Dictionary) -> void:
	var p: Dictionary = c.squad()[9]
	a.stand(a.club_kit(),94,214,430,698,.11,p)
	a.paint(94,214,430,698,func(s):
		Style.fade(s,Rect2(2,500,426,196),Style.blue("04102a00"),Style.blue("04102af0"),true)
		Style.text(s,Life.short(life.followers),Rect2(26,20,380,76),76,LIME,true)
		Style.text(s,"FOLLOWERS",Rect2(29,92,300,30),23,SOFT)
		if Life.captain(c):
			Style.slab(s,Rect2(26,548,150,38),GOLD,null,0,38*Style.SLANT)
			Style.text(s,"CAPTAIN",Rect2(26,548,150,38),25,Style.NAVY,true,Style.CENTRE)
		Style.text(s,p.name.to_upper(),Rect2(26,592,380,50),42,WHITE,true)
		Style.text(s,Life.NATURE[Life.nature(life)][0],Rect2(28,642,380,34),26,SOFT))

# ---- the feed ----

func _feed(a, c, life: Dictionary, page: int) -> void:
	_figure(a,c,life)
	life.fresh = 0
	var posts: Array = life.posts
	a.panel(542,214,820,698,"Feed","Season %d–%02d"%[2025+c.season,(2026+c.season)%100])
	var shown := posts.slice(page*PAGE,(page+1)*PAGE)
	if shown.is_empty(): a.home.type(a,"Nobody has written anything yet. That changes with your next match.",570,540,28,764,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)
	var id: int = c.kit_id(c.club_id)
	var kit: Dictionary = a.club_kit()
	var card = a.paint(542,274,820,560,func(s):
		for n in shown.size():
			var post: Dictionary = shown[n]
			var y := 2+n*112
			var mine: bool = post.by=="you"
			Style.slab(s,Rect2(16,y,788,104),Color(LIME,.22) if mine else Color("ffffff12"),Color(LIME,.05) if mine else Color("ffffff06"),16)
			var spot := Vector2(66,y+52)
			match post.by:
				"you": a.Face.paint(s,Rect2(spot-Vector2(42,46),Vector2(84,84)),a.faces,c.squad()[9],kit)
				"club": a.home.paint_crest(s,id,Rect2(spot-Vector2(32,35),Vector2(64,69)))
				_:
					var hue: Color = {"press":GOLD,"brand":Color("8fb4ff"),"rival":Style.CORAL}.get(post.by,Style.vivid(kit.shirt) if post.mark=="own" else Color("7f9ac8"))
					s.draw_circle(spot,34,hue.darkened(.1),true,-1,true)
					Style.text(s,post.name.trim_prefix("@").left(1).to_upper(),Rect2(spot-Vector2(34,36),Vector2(68,70)),40,Style.NAVY if hue.get_luminance()>.45 else WHITE,true,Style.CENTRE)
			Style.text(s,post.name,Rect2(120,y+8,400,28),23,GOLD if post.by=="press" else LIME if post.by in ["you","club"] else SOFT)
			Style.text(s,"R%02d"%post.week,Rect2(520,y+8,120,28),20,Style.MUTE,false,Style.RIGHT)
			Style.icon(s,"heart",Vector2(676,y+22),21,Style.CORAL)
			Style.text(s,Life.short(post.likes),Rect2(694,y+8,98,28),21,SOFT)
			Style.prose(s,post.text,Rect2(120,y+36,668,64),26 if post.text.length()<62 else 23,WHITE,2))
	a.follow_faces(card)
	if page>0: a.button("Newer",846,open.bind(a,"Feed",page-1),560,240,54)
	if posts.size()>(page+1)*PAGE: a.button("Older",846,open.bind(a,"Feed",page+1),1104,240,54)
	# What to post yourself.
	a.panel(1380,214,446,698,"Your post","Once a round")
	if Feed.posted(c):
		a.paint(1380,274,446,600,func(s):
			Style.icon(s,"talk",Vector2(223,200),120,Color(LIME,.8))
			Style.prose(s,"Posted. People are reading it now.",Rect2(50,310,346,120),29,WHITE,3))
		return
	var drafts := Feed.drafts(c)
	for i in drafts.size():
		var d: Dictionary = drafts[i]
		var look: Array = {"calm":["heart","Thankful"],"bold":["star","Confident"],"sharp":["talk","Straight"],"tease":["whistle","Tease them"]}[d.tone]
		var high := 148 if drafts.size()==4 else 190
		var b = a.button(d.text,280+i*(high+8),func():
			Feed.post(c,i)
			open(a,"Feed"),1396,414,high)
		b.accessibility_name = "%s: %s"%[look[1],d.text]
		b.content = func(s,ink,active):
			Style.icon(s,look[0],Vector2(40,34),34,ink if active else LIME)
			Style.text(s,look[1].to_upper(),Rect2(70,16,300,34),25,ink if active else LIME,true)
			Style.prose(s,d.text,Rect2(24,58,372,high-64),27 if d.text.length()<48 else 24,ink,3)
		if i==0 and page==0: a.first = b

# ---- standing ----

func _standing(a, c, life: Dictionary) -> void:
	_figure(a,c,life)
	for n in 3:
		var who: String = ["fans","mates","press"][n]
		var value: float = life[who]
		var y := 214+n*160
		a.paint(542,y,760,150,func(s):
			Style.panel(s,Rect2(0,0,760,150))
			Style.icon(s,INK[who],Vector2(66,75),68,LIME)
			Style.text(s,Life.WHO[who].to_upper(),Rect2(128,12,300,30),24,SOFT)
			Style.text(s,Life.label(who,value),Rect2(126,36,420,56),44,WHITE,true)
			Style.text(s,roundi(value),Rect2(600,16,130,80),68,Style.grade(48+value*.42),true,Style.RIGHT)
			Style.meter(s,Rect2(128,100,602,13),value/100.0,Style.grade(48+value*.42))
			Style.text(s,_effect(c,who,value),Rect2(128,116,602,30),21,SOFT))
	var kind: String = Life.nature(life)
	a.paint(542,694,760,218,func(s):
		Style.panel(s,Rect2(0,0,760,218),"Personality","%d answers"%(life.calm+life.bold+life.sharp))
		Style.text(s,Life.NATURE[kind][0].to_upper(),Rect2(28,58,700,52),42,GOLD if kind!="" else SOFT,true)
		Style.prose(s,Life.NATURE[kind][1],Rect2(29,108,700,56),24,WHITE,2)
		var sum: float = maxf(1,life.calm+life.bold+life.sharp)
		var x := 28.0
		for i in 3:
			var part: float = life[Life.TONES[i]]/sum*700
			if part<1: continue
			s.draw_rect(Rect2(x,170,part-3,12),[Color("67c4ff"),GOLD,Style.CORAL][i])
			x += part
		x = 28
		for i in 3: x += Style.text(s,"%s %d"%[["Calm","Confident","Straight"][i],life[Life.TONES[i]]],Rect2(x,184,220,28),20,[Color("67c4ff"),GOLD,Style.CORAL][i])+30)
	a.panel(1320,214,506,470,"What moved it")
	a.paint(1320,274,506,404,func(s):
		if life.log.is_empty(): Style.prose(s,"Matches, interviews and posts will show up here.",Rect2(28,20,450,100),26,SOFT,3)
		for n in mini(6,life.log.size()):
			var row: Dictionary = life.log[n]
			var y := n*66
			if n%2==0: s.draw_rect(Rect2(14,y,478,62),Color("ffffff0c"))
			Style.text(s,row.why,Rect2(24,y+4,458,28),22,WHITE)
			var x := 24.0
			for who in ["fans","mates","press","trust"]:
				var by: float = row.by.get(who,0.0)
				if absf(by)<.25: continue
				x += Style.text(s,"%s %s"%[{"fans":"Supporters","mates":"Team","press":"Media","trust":"Manager"}[who],"▲" if by>0 else "▼"],Rect2(x,y+32,200,26),20,Color("5ce08a") if by>0 else Style.CORAL)+16)
	var led: bool = Life.captain(c)
	a.paint(1320,694,506,218,func(s):
		Style.panel(s,Rect2(0,0,506,218),"Captain")
		if led: Style.prose(s,"You lead %s out. Keep the trust of the manager and the team."%c.club,Rect2(28,62,450,120),27,WHITE,3)
		else:
			var apps: int = c.legacy.get("lifetime",{}).get(c.squad()[9].id,{}).get("apps",0)
			for i in 3:
				var need: Array = [["Manager's trust",c.trust,80],["Team mates",roundi(life.mates),68],["League matches",apps,20]][i]
				var ok: bool = need[1]>=need[2]
				Style.check(s,Vector2(46,82+i*46),ok,14)
				Style.text(s,need[0],Rect2(80,62+i*46,250,40),26,WHITE if ok else SOFT)
				Style.text(s,"%d / %d"%[need[1],need[2]],Rect2(330,62+i*46,148,40),30,LIME if ok else WHITE,true,Style.RIGHT))

func _effect(c, who: String, value: float) -> String:
	match who:
		"fans": return "A banner with your name hangs at home." if value>=75 else "Contract offers are %+d%% because of the media and them."%roundi((Life.market(c)-1)*100) if absf(Life.market(c)-1)>=.01 else "From 75 a banner with your name hangs at home."
		"mates": return "They look for you more often on the pitch." if value>=58 else "They look for you less often on the pitch." if value<42 else "They pass to you when you are free."
	return "Big brands and reporters follow every step." if value>=65 else "More attention brings better sponsors."

# ---- sponsors ----

func _sponsors(a, c, life: Dictionary) -> void:
	a.panel(94,214,1040,698,"Your partners","%d of %d"%[life.deals.size(),Life.MOST])
	if life.deals.is_empty():
		a.paint(94,274,1040,600,func(s):
			Style.icon(s,"star",Vector2(520,190),130,Color(GOLD,.5))
			Style.text(s,"NO PARTNERS YET",Rect2(40,290,960,60),50,WHITE,true,Style.CENTRE)
			Style.prose(s,"Brands watch who gets talked about. Boots come first, from 3,000 followers.",Rect2(170,356,700,90),28,SOFT,2))
	for n in life.deals.size():
		var d: Dictionary = life.deals[n]
		a.paint(112,280+n*208,1004,196,func(s):
			Style.slab(s,Rect2(0,0,1004,196),Color("ffffff14"),Color("ffffff07"),24)
			Style.text(s,d.brand.to_upper(),Rect2(306,16,440,50),42,WHITE,true)
			Style.text(s,"%s   •   %d round%s left"%[d.kind,d.left,"" if d.left==1 else "s"],Rect2(308,64,440,32),25,SOFT)
			Style.text(s,"%d of %d goals and assists"%[mini(d.done,d.goal),d.goal],Rect2(308,104,440,32),25,LIME if d.get("hit",false) else WHITE)
			Style.meter(s,Rect2(308,144,420,14),float(d.done)/d.goal,LIME)
			Style.text(s,"£"+Life._money(d.pay),Rect2(740,18,236,56),46,GOLD,true,Style.RIGHT)
			Style.text(s,"a round",Rect2(740,70,236,28),22,SOFT,false,Style.RIGHT)
			Style.text(s,("Bonus paid: £" if d.get("hit",false) else "Bonus: £")+Life._money(d.bonus),Rect2(720,130,256,32),24,LIME if d.get("hit",false) else SOFT,false,Style.RIGHT))
		_mark(a,d.brand,138,304+n*208)
	a.panel(1152,214,674,698,"Offers","They wait a few rounds")
	if life.offers.is_empty():
		var next := Life.DEALS.filter(func(row): return row["from"]>life.followers)
		a.home.type(a,"No offers at the moment."+(" %s brands ask from %s followers."%[next[0].kind,Life.short(next[0]["from"])] if next.size() else ""),1180,500,27,618,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)
	for n in life.offers.size():
		var o: Dictionary = life.offers[n]
		var y: int = 280+n*208
		a.paint(1168,y,642,196,func(s):
			Style.slab(s,Rect2(0,0,642,196),Color("ffffff14"),Color("ffffff07"),24)
			Style.icon(s,o.icon,Vector2(52,50),52,GOLD)
			Style.text(s,o.brand.to_upper(),Rect2(94,12,330,46),36,WHITE,true)
			Style.text(s,"%s   •   %d rounds"%[o.kind,o.rounds],Rect2(96,56,330,30),23,SOFT)
			Style.text(s,"£"+Life._money(o.pay),Rect2(420,14,200,46),38,GOLD,true,Style.RIGHT)
			Style.text(s,"a round",Rect2(420,58,200,28),21,SOFT,false,Style.RIGHT)
			Style.text(s,"£%s more for %d goals and assists"%[Life._money(o.bonus),o.goal],Rect2(28,92,590,30),23,WHITE))
		var yes = a.button("Sign",y+130,func():
			Life.sign_deal(c,n)
			open(a,"Sponsors"),1188,300,54)
		yes.strong = true
		yes.disabled = life.deals.size()>=Life.MOST
		a.button("No, thank you",y+130,func():
			Life.decline(c,n)
			open(a,"Sponsors"),1500,290,54)
		if n==0 and not yes.disabled: a.first = yes

## The logo of a brand, as it is printed on shirts.
func _mark(a, name: String, x: float, y: float) -> void:
	a.paint(x,y,250,148,func(s): Style.rounded(s,Rect2(0,0,250,148),Style.blue("050b1c"),12,Color("ffffff30"),2))
	var Kits = a.Kits
	a.launch.app = a
	var maker: int = Kits.makers().find_custom(func(m): return m.id==name.to_lower())
	if maker>=0:
		a.launch._logo(maker,x+80,y+10,90,90,true)
		a.paint(x,y+98,250,40,func(s): Style.text(s,name.to_upper(),Rect2(0,0,250,40),30,WHITE,true,Style.CENTRE))
		return
	for i in 200:
		if Kits.brand(i).name==name:
			a.launch._logo(i,x+20,y+20,210,108)
			return

# ---- money ----

func _money(a, c, life: Dictionary) -> void:
	a.paint(94,214,1732,96,func(s):
		Style.panel(s,Rect2(0,0,1732,96))
		Style.icon(s,"chart",Vector2(56,48),52,GOLD)
		Style.text(s,"£"+Life._money(c.earnings),Rect2(100,10,560,76),62,GOLD,true)
		var pay: int = life.deals.reduce(func(sum,d): return sum+d.pay,0)
		Style.text(s,"Wage  £%s a week"%Life._money(c.wage),Rect2(900,14,400,34),26,WHITE)
		Style.text(s,"Partners  £%s a round"%Life._money(pay),Rect2(900,48,400,34),26,WHITE)
		Style.text(s,"What you buy stays with you and has an effect.",Rect2(1290,30,414,36),24,SOFT,false,Style.RIGHT))
	for i in Life.SHOP.size():
		var item: Dictionary = Life.SHOP[i]
		var owned: bool = life.owned.has(item.id)
		var rich: bool = c.earnings>=item.price
		var b = a.button(item.name,322+(i/3)*198,func():
			if Life.buy(c,item.id): open(a,"Money"),94+(i%3)*582,568,188)
		b.accessibility_name = "%s, %s. %s"%[item.name,"yours" if owned else "£"+Life._money(item.price),item.does]
		b.disabled = not owned and not rich
		b.chosen = owned
		b.content = func(s,ink,active):
			var quiet: Color = ink if active else SOFT
			Style.icon(s,item.icon,Vector2(68,72),76,ink if active else LIME if owned or rich else Style.MUTE)
			Style.text(s,item.name.to_upper(),Rect2(130,16,416,44),32,ink if active or owned or rich else Style.MUTE,true)
			Style.prose(s,item.does,Rect2(131,60,410,66),24,quiet,2)
			if owned:
				Style.check(s,Vector2(147,152),true,13)
				Style.text(s,"Yours since %d–%02d"%[2025+life.owned[item.id],(2026+life.owned[item.id])%100],Rect2(172,134,370,36),25,ink if active else LIME)
			else: Style.text(s,"£"+Life._money(item.price),Rect2(131,132,410,40),32,ink if active else GOLD if rich else Style.MUTE,true)
		if a.first.disabled if a.first is Button else false: a.first = b

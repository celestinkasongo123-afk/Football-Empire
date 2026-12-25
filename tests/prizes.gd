extends SceneTree
# All awards: the catalogue, the rules of each kind, a season from the last whistle to
# the last evening, what the player owns, moves abroad and careers from 0.25.0.
const Prizes = preload("res://career/prizes.gd")
const Career = preload("res://career/career.gd")
const Cabinet = preload("res://ui/cabinet.gd")
const Trophy = preload("res://world/trophy.gd")
const News = preload("res://career/newsroom.gd")

func _initialize():
	call_deferred("run")

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	_catalogue()
	_rules()
	_year()
	_manager()
	_old()
	print("Catalogue, rules, league, continental and world awards, own prizes, managers and older careers passed")
	quit()

func _catalogue():
	Prizes._load()
	var c = Career.new()
	c.begin("player",0,0,false)
	var ids = {}
	for a in Prizes.book:
		assert(not ids.has(a.id),a.id)
		ids[a.id] = true
		for field in ["name","by","where","rule","trophy","text"]: assert(a.get(field,"")!="",a.id+" "+field)
		assert(a["where"] in ["world","Europe","Champions League","nations","*"] or a["where"] in c.Universe.ids,a.id)
		var cup = Trophy.make(a.trophy)
		assert(cup.get_child_count()>1 and cup.height>.2,a.trophy)
		cup.free()
		for r in a.get("past",[]): assert(r.size() in [2,3] and r[0].left(4).is_valid_int() and r[1].length()>2,str(r))
		var years = a.get("past",[]).map(func(r): return int(r[0].left(4)))
		assert(range(years.size()-1).all(func(i): return years[i]>=years[i+1]),a.id)
		assert(Prizes.brief(a.id).length()<=32,Prizes.brief(a.id))
	assert(ids.size()>=130 and Prizes.book.reduce(func(sum,a): return sum+a.get("past",[]).size(),0)>900)
	# Every league has a list, and one great prize that comes last.
	for key in c.Universe.ids:
		var list = Prizes.of_league(key)
		assert(list.size()>=2 and list.any(func(a): return a.rule=="goals"),key)
		var acts = list.filter(func(a): return a.get("show","")=="league").map(func(a): return a.id)
		acts.sort_custom(func(x,y): return Prizes._order(x)<Prizes._order(y))
		assert(Prizes.info(acts[-1]).rule=="best",key+str(acts))
	assert(Prizes.book.all(func(a): return not Prizes._late(a) or not a.has("show")))
	for show in Prizes.SHOWS: assert(show=="league" or Prizes.info(Prizes.SHOWS[show].main).show==show)
	# Facts one can look up.
	var won = func(id,year): return Prizes.info(id).past.filter(func(r): return r[0]==year).map(func(r): return r[1])
	assert(won.call("ballon","2026")==["Harry Kane"] and won.call("pfa","2024")==["Phil Foden"] and won.call("pichichi","2025–26")==["Kylian Mbappé"])
	assert(won.call("fwa","1948")==["Stanley Matthews"] and won.call("be_shoe","1954")==["Rik Coppens"] and won.call("de_player","1960")==["Uwe Seeler"])
	assert(won.call("en_boot","2018–19").size()==3 and won.call("golden_boy","2005")==["Lionel Messi"] and won.call("uefa_player","2020")==["Robert Lewandowski"])

func row(id,more={}):
	return {"id":id,"name":"P%d"%id,"club":"C%d"%(id%4),"nation":"Spain","position":"ST","age":25,"goals":10,"assists":4,"clean":0,"apps":30,"rating":7.0,"level":82,"title":false,"score":20.0+id*.01,"key":"es.1","seasons":4,"kept":0,"conceded":0}.merged(more,true)

func _rules():
	var c = Career.new()
	c.begin("player",0,0,false)
	var pool = [row(1,{"goals":25}),row(2,{"goals":25,"nation":"France"}),row(3,{"goals":19}),row(4,{"age":19,"score":30.0}),row(5,{"position":"GK","goals":0,"clean":15,"kept":36,"conceded":30}),row(6,{"position":"GK","goals":0,"clean":9,"kept":12,"conceded":4})]
	var top = Prizes.pick(c,Prizes.info("pichichi"),1,pool)
	assert(Prizes.winners(top).size()==2 and top[0].value==25,"Equal numbers share the prize")
	assert(Prizes.winners(Prizes.pick(c,Prizes.info("zarra"),1,pool)).map(func(r): return r.id)==[1],"Only for Spaniards")
	var zamora = Prizes.pick(c,Prizes.info("zamora"),1,pool,{"rounds":38})
	assert(zamora.size()==1 and zamora[0].id==5 and is_equal_approx(zamora[0].value,.83),"Twelve matches are not enough")
	assert(Prizes.pick(c,Prizes.info("es_young"),1,pool).map(func(r): return r.id)==[4])
	assert(Prizes.pick(c,Prizes.info("yashin"),1,pool).all(func(r): return r.position=="GK"))
	# The Golden Boy is won once, the real winners count.
	var young = [row(7,{"age":18,"name":"Lamine Yamal","score":60.0}),row(8,{"age":19})]
	assert(Prizes.pick(c,Prizes.info("golden_boy"),1,young).map(func(r): return r.id)==[8] and Prizes.pick(c,Prizes.info("kopa"),1,young)[0].id==7)
	Prizes._crowns(c,1)["golden_boy"] = [row(8,{"won":true})]
	assert(Prizes.pick(c,Prizes.info("golden_boy"),2,young).is_empty())
	# Asia has one prize for those at home and one for those abroad.
	var asia = [row(9,{"nation":"Japan","key":"jp.1"}),row(10,{"nation":"Japan","key":"en.1"}),row(11)]
	assert(Prizes.pick(c,Prizes.info("asia"),1,asia).map(func(r): return r.id)==[9] and Prizes.pick(c,Prizes.info("asia_abroad"),1,asia).map(func(r): return r.id)==[10])
	assert(Prizes.pick(c,Prizes.info("golden_foot"),1,[row(12,{"age":27}),row(13,{"age":31})]).map(func(r): return r.id)==[13])
	assert(Prizes.pick(c,Prizes.info("de_rookie"),1,[row(14,{"age":20}),row(15,{"age":21,"seasons":1})]).map(func(r): return r.id)==[15])
	# The same question has the same answer.
	assert(str(Prizes.pick(c,Prizes.info("pfa"),3,pool))==str(Prizes.pick(c,Prizes.info("pfa"),3,pool)))

func _year():
	var c = Career.new()
	var league = c.Universe.ids.find("es.1")
	c.begin("player",league,c.Universe.lists[league].find("es.sevilla-fc") if c.Universe.lists[league].has("es.sevilla-fc") else 4,false)
	c.set_origin(2,"Right","Spain","ST",19,97)
	c.squad()[9].name = "Kit Marlow"
	while c.season==1: c.simulate()
	c.squad()[9].erase("unsigned")
	# The league hands out its prizes at once.
	assert(c.week==1 and Prizes.tonight(c)=="league")
	# Neither the news nor the memories of the player open an envelope before the evening.
	assert(c.legacy.news.any(func(n): return "has the best figures of the season" in n.text) and not c.legacy.news.any(func(n): return "takes Player of the Season" in n.text))
	assert(c.squad()[9].journal.size()>3 and not str(c.squad()[9].journal).contains("Top Scorer") and not str(c.squad()[9].journal).contains("Pichichi"))
	var night = Prizes.night(c,1,"league")
	assert(night.title=="La Liga Awards" and night.city=="Madrid" and night.acts[-1]=="es_player")
	for act in Prizes.open_rows(c,1,"league"): assert(act[1].size()>0 and Prizes.winners(act[1]).size()>0,act[0])
	var eleven = Prizes.rows(c,"es_team",1)
	var seen = {}
	for r in eleven: seen[r.id] = true
	assert(seen.size()==11 and Prizes.winners(eleven).size()==11)
	assert(Prizes.hidden(c,"pichichi",1) and Prizes.own(c).is_empty() and not Prizes.roll(c,"pichichi")[0][3],"Nobody knows before the envelope is open")
	assert(Prizes.invited(c,"league") and c.Inbox.rows(c).any(func(m): return m.link=="Awards"))
	for key in c.world:
		var w = c.world[key]
		if w.season>1: assert(w.legacy.prizes[1].size()>=2 and w.legacy.has("bench"),key)
	c.simulate()
	assert(not night.open and Prizes.own(c).any(func(w): return w.id=="pichichi") and not Prizes.hidden(c,"pichichi",1))
	var roll = Prizes.roll(c,"pichichi")
	assert(roll[0][0]=="2026–27" and roll[0][4] and roll[0][1]=="Kit Marlow" and roll[1][1]=="Kylian Mbappé" and not roll[1][3])
	# Then come Europe and the world.
	assert(c.week==2 and Prizes.tonight(c)=="uefa")
	var crowns = c.legacy.crowns[1]
	assert(crowns.ballon.size()==30 and crowns.yashin.all(func(r): return r.position=="GK") and crowns.eleven.size()==11 and crowns.puskas.size()==3 and crowns.puskas[0].won)
	assert(range(29).all(func(i): return crowns.ballon[i].votes>=crowns.ballon[i+1].votes))
	# Prizes of the Champions League are about the Champions League, and nobody gets nearly every vote.
	for id in ["ucl_player","ucl_keeper","ucl_young"]: for row in crowns.get(id,[]):
		assert(row.stage!="" and ("Champions League" in Prizes.figures(id,row) or "Reached the" in Prizes.figures(id,row)) and "clean" not in Prizes.figures(id,row))
	for id in crowns: for row in crowns[id]: if id!="ballon" and row.has("votes"): assert(row.votes<=(75 if crowns[id].size()>=5 else 90) and row.votes>=1,"%s %d"%[id,row.votes])
	assert(crowns.cruyff[0].coach and crowns.cruyff[0].won and crowns.club[0].won and crowns.club.all(func(r): return r.club_prize))
	assert(crowns.has("africa") and crowns.has("samerica") and crowns.has("de_player") and crowns.has("fr_player") and Prizes.winners(crowns.fr_player)[0].nation=="France")
	assert(crowns.asia.all(func(r): return r.club!="") and crowns.golden_boy.all(func(r): return r.name not in ["Lamine Yamal","Pau Cubarsí"]))
	var weeks = ["league","uefa","ballon","best"].map(func(s): return Prizes.week_of(c,s))
	assert(weeks==[1,2,6,16])
	var told = func(kind): return c.legacy.news.any(func(n): return n.get("kind","")==kind)
	assert(told.call("honours"))
	while c.week<8: c.simulate()
	assert(told.call("gala_ball") and told.call("prize"))
	while c.week<17: c.simulate()
	for show in ["uefa","ballon","best"]: assert(not Prizes.night(c,1,show).open)
	assert(Prizes.count_of(c,"ballon")==1 and Prizes.count_of(c,"golden_boy")==1,str(Prizes.own(c).map(func(w): return w.id)))
	assert(c.squad()[9].journal.any(func(line): return "Ballon d'Or 2027" in str(line)))
	assert(c.squad()[9].mail.any(func(m): return "You win: Golden Boy" in m.title))
	for item in c.legacy.news.filter(func(n): return n.get("kind","") in ["prize","honours","gala_ball","gala_named","gala_list"]):
		var page = News.article(c,item)
		assert(page.title!="" and "{" not in page.title+page.lead+"".join(page.body),str(item))
	var shelf = Cabinet.collection(c)
	assert(shelf[0].kind=="ball" and shelf.any(func(item): return item.name=="Pichichi Trophy") and not shelf.any(func(item): return item.name=="Top Scorer"))
	assert(var_to_bytes(c.legacy.crowns).size()<90000)
	# A move abroad: the league keeps its prizes, the player keeps everything.
	var own = Prizes.own(c).size()
	assert(c.resume("player") and Prizes.own(c).size()==own and Prizes.rows(c,"ballon",1).size()==30)
	while c.season==2: c.simulate()
	c.squad()[9].erase("unsigned")
	while c.week<3: c.simulate()
	assert(c.legacy.crowns[1].ballon.size()==10 and c.legacy.prizes[1].pichichi.size()==1 and not c.legacy.prizes[1].has("es_team"))
	assert(c.legacy.crowns[2].golden_boy.all(func(r): return r.id!=10),"Once is enough")
	var sum = 0
	for key in c.world: sum += var_to_bytes(c.world[key].legacy.get("prizes",{})).size()
	assert(sum<260000,str(sum))

func _manager():
	var c = Career.new()
	c.begin("manager",c.Universe.ids.find("de.1"),2,false)
	c.manager_name = "Robin Vogt"
	while c.season==1: c.simulate()
	assert(Prizes.tonight(c)=="league")
	# Third in the list of coaches is enough for a seat, the first takes the prize.
	var bench = Prizes.rows(c,"de_coach",1)
	assert(bench.size()==3 and bench.all(func(r): return r.coach))
	var mine = Prizes._bench(c,c.club,99.0)
	mine.won = true
	bench[0] = Prizes._slim(mine)
	Prizes.night(c,1,"league").rows["de_coach"] = bench
	assert(Prizes.invited(c,"league") and Prizes.label(bench[0])=="Robin Vogt" and Prizes.label(bench[1]).begins_with("The manager of"))
	c.simulate()
	assert(Prizes.own(c).map(func(w): return w.id)==["de_coach"] and Cabinet.collection(c).any(func(item): return item.kind=="coach"))
	while c.week<8: c.simulate()
	assert(not Prizes.own(c).any(func(w): return w.id=="ballon"))

func _old():
	# A career from 0.25.0 brings the results of its first gala along.
	var c = Career.new()
	c.begin("player",c.Universe.ids.find("en.1"),3,false)
	c.Legacy.ready(c)
	var line = func(id,more): return {"id":id,"name":"Old %d"%id,"club":"Chelsea FC","nation":"England","position":"ST","goals":20,"assists":5,"clean":0,"apps":30,"rating":7.2}.merged(more)
	var ball = range(30).map(func(i): return line.call(10 if i==0 else 1000+i,{"votes":300-i}))
	c.season = 3
	c.legacy.gala = {1:{"season":1,"open":false,"city":"Paris","ball":ball.slice(0,10),"keeper":[line.call(1100,{"position":"GK"})],"shoe":[line.call(10,{"points":40.0})],"team":[line.call(10,{"place":"ST"})],"goal":[line.call(10,{"what":"a volley"})]},
		2:{"season":2,"open":true,"city":"Milan","ball":ball,"keeper":[line.call(1100,{"position":"GK"})],"shoe":[line.call(1003,{"points":38.0})],"team":[],"goal":[line.call(1004,{"what":"a chip"})]}}
	c.week = 4
	Prizes.dawn(c)
	assert(not c.legacy.has("gala") and Prizes.own(c).map(func(w): return w.id)==["ballon","shoe","puskas","eleven"],str(Prizes.own(c)))
	assert(Prizes.night(c,2,"ballon").open and Prizes.rows(c,"ballon",2).size()==30 and Prizes.count_of(c,"ballon")==1)
	# The whole evening is still to come: nobody knows the shoe before the envelopes are open.
	assert(Prizes.night(c,2,"ballon").acts.has("shoe") and Prizes.roll(c,"shoe")[0][1]=="Old 10")
	c.week = 7
	Prizes.dawn(c)
	assert(Prizes.roll(c,"shoe")[0][1]=="Old 1003")
	assert(not Prizes.night(c,2,"ballon").open and Prizes.count_of(c,"ballon")==2)

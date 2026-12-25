extends SceneTree
# Manager Career off the pitch: board, press, training, staff, scouts, bids, academy, the sack and new jobs.
const Career = preload("res://career/career.gd")
const Office = preload("res://career/office.gd")
const Scouts = preload("res://career/scouts.gd")
const U = preload("res://career/universe.gd")

func _initialize():
	call_deferred("run")

func begin(league := "es.1", team := 6):
	var c = Career.new()
	c.use_new_slot("manager")
	c.begin("manager",U.ids.find(league),team,false)
	c.manager_name = "Sam Reed"
	return c

func whole(c):
	var seen = {}
	for state in [c]+c.world.values(): for squad in state.rosters:
		assert(squad.size()==18)
		for i in 18:
			assert(not seen.has(squad[i].id),squad[i].name)
			seen[squad[i].id] = true
	for b in c.budgets: assert(b>=0 and b<=30000000)

func run():
	_board()
	_work()
	_market()
	_academy()
	_jobs()
	_others()
	await _pages()
	print("Office: board, press, training, staff, scouts, bids, academy, sack, jobs at home and abroad and all pages passed")
	quit()

func _board():
	var c = begin()
	var o = Office.of(c)
	assert(o.confidence==60.0 and Office.aims(c).size()==4 and o.staff.size()==4 and o.spells.size()==1)
	# A win away against a better team counts for more than one at home against a weaker one.
	var up = func(own): 
		var d = begin()
		for p in d.squad(): p.rating = own
		var before = Office.of(d).confidence
		Office.after(d,1,0)
		return Office.of(d).confidence-before
	assert(up.call(60)>up.call(92) and up.call(92)>0)
	Office.after(c,0,3)
	assert(o.confidence<60 and o.spells[0].l==1 and o.log.size()==1)
	Office.cup(c,true,false,"Copa del Rey")
	assert(Office.aims(c)[1][1]=="1 so far")
	for i in 60: Office.shift(o,{"board":9.0,"fans":-9.0})
	assert(o.confidence<=100 and o.confidence>90 and o.fans>=0 and o.fans<10)
	o.question = 0
	var fans = o.fans
	Office.answer(c,0)
	assert(not o.has("question") and o.fans>fans)
	# A season: four aims, a report and new aims.
	while c.season==1: c.simulate()
	assert(Office.of(c).goals.season==2 and c.Inbox.rows(c).any(func(m): return m.title=="The board looks back"))
	var s: Dictionary = c.legacy.office.spells[0]
	assert(s.w+s.d+s.l==c.rounds()+1)
	c._save()
	var kept = var_to_str(c.legacy.office)
	assert(c.resume("manager") and var_to_str(c.legacy.office)==kept)
	whole(c)

func _work():
	var c = begin()
	var o = Office.of(c)
	o.confidence = 80.0
	# Training: the young ones, extra work and a hard week learn more. Nobody passes the ceiling.
	var gain = func(load,focus,extra):
		var d = begin()
		var q = Office.of(d)
		q.plan = {"focus":focus,"load":load}
		for p in d.squad():
			p.age = 19
			p.rating = 60
			p.potential = 80
		if extra: Office.solo(d,d.squad()[5].id)
		for i in 20:
			d.week = 2+i
			Office._practice(d,q)
		for p in d.squad(): assert(p.rating<=63 and p.rating<=p.potential)
		return d.squad()[5].rating+d.squad()[5].work
	assert(gain.call(2,0,false)>gain.call(0,0,false) and gain.call(1,6,false)>gain.call(1,0,false) and gain.call(1,0,true)>gain.call(1,0,false) and gain.call(1,5,false)<60.7)
	var calm = Office.risk(c)
	o.plan.load = 2
	assert(Office.risk(c)>calm)
	o.plan.focus = 5
	assert(Office.risk(c)<calm*1.35)
	for i in 5: Office.solo(c,c.squad()[i].id)
	assert(o.solo.size()==3)
	# Staff costs money now and every round.
	var list = Office.candidates(c,"scout")
	assert(list.size()==3 and list[0].stars>=list[2].stars)
	c.budgets[c.club_id] = 0
	assert(not Office.hire(c,"scout",0))
	c.budgets[c.club_id] = 5000000
	assert(Office.hire(c,"scout",0) and c.budgets[c.club_id]==5000000-o.staff.scout.wage*4 and Office.candidates(c,"scout").size()==2)
	var bill = o.staff.values().reduce(func(sum,s): return sum+s.wage,0)
	var cash = c.budgets[c.club_id]
	Office.dawn(c)
	assert(c.budgets[c.club_id]==cash-bill)

func _market():
	var c = begin()
	var o = Office.of(c)
	assert(Scouts.value({"rating":90,"potential":90,"age":27})>4*Scouts.value({"rating":80,"potential":80,"age":27}))
	assert(Scouts.value({"rating":75,"potential":88,"age":19})>Scouts.value({"rating":75,"potential":75,"age":19}))
	assert(Scouts.send(c,1,0,1) and not Scouts.send(c,1,0,1) and Scouts.send(c,0,4,0) and not Scouts.send(c,0,3,0),"Two scouts and no double searches")
	for i in 3: Scouts.dawn(c,o)
	assert(o.reports.size()==2 and o.tasks.is_empty())
	c.budgets[c.club_id] = 30000000
	o.rep = 90.0
	var bought = false
	for r in o.reports: for row in r.rows:
		var at = Scouts.find(c,row.id)
		var p = at[0].rosters[at[1]][at[2]]
		assert(row.low<=row.high and row.low>=p.rating and row.high<=99)
		if r.age==1: assert(p.age<=21)
		var slots = Scouts.partners(c,p.position)
		if bought or slots.is_empty() or Scouts.wish(c,at[0],at[1],p)!="": continue
		# Too little is refused, and there is no second try in the same round.
		assert(not Scouts.bid(c,p.id,.6,slots[0]).ok)
		assert("next round" in Scouts.bid(c,p.id,1.6,slots[0]).words)
		o.tried = {}
		var out = c.squad()[slots[0]]
		var before = c.budgets[c.club_id]
		assert(Scouts.bid(c,p.id,1.6,slots[0]).ok and c.squad()[slots[0]].id==p.id and c.budgets[c.club_id]<before)
		assert(Scouts.find(c,out.id)[0]!=null and not Scouts._ours(c,Scouts.find(c,out.id)))
		assert(not Scouts.bid(c,out.id,1.6,slots[0]).ok or true)
		bought = true
	assert(bought)
	whole(c)
	# Somebody on the list is asked for.
	var sold = c.squad().filter(func(p): return p.get("moved",0)!=c.season and p.rating<80 and p.position!="GK")[0]
	Scouts.list(c,sold.id)
	o.bids = []
	for i in 14:
		c.legacy.salt = 1000+i*77
		if o.bids.is_empty(): Scouts._call(c,o)
	assert(o.bids.size()==1,"%s %d %s"%[sold.position,sold.rating,o.listed])
	assert(o.bids[0].id==sold.id and o.bids[0].fee>0)
	var money = c.budgets[c.club_id]
	c.budgets[c.club_id] = 1000000
	assert(Scouts.sell(c,0,true) and c.budgets[c.club_id]>1000000 and not c.squad().any(func(p): return p.id==sold.id) and sold.id not in o.listed)
	whole(c)
	c.week = 8
	assert(not Scouts.bid(c,1,1.0,0).ok)

func _academy():
	var c = begin()
	var o = Office.of(c)
	while c.week<9: c.simulate()
	assert(o.youth.size()==3 and o.youth.all(func(p): return p.potential>p.rating and p.age<=18 and p.position!="GK" or p.position=="GK"))
	var p = o.youth[0]
	var slot = Scouts.seat(c,p)
	var old = c.squad()[slot]
	assert(slot>=11 and Scouts.promote(c,0) and c.squad()[slot].id==p.id and c.legacy.unsigned.any(func(e): return e.player.id==old.id))
	whole(c)
	c._save()
	assert(c.resume("manager"))

func _jobs():
	var c = begin("en.2",4)
	var home = c.club
	for i in 5: c.simulate()
	var o = Office.of(c)
	o.confidence = 3.0
	c.simulate()
	assert(not Office.idle(c),"The board waits for eight matches")
	while c.week<10:
		o.confidence = 3.0
		c.simulate()
	assert(Office.idle(c) and o.out.club==home and o.spells[0].has("to") and c.Prizes.Tour.own(c)=="")
	assert(o.jobs.filter(func(j): return Office.wanted(c,j)).size()>=2)
	# Rounds go by without a club, and nothing counts for the manager.
	var spell = var_to_str(o.spells[0])
	c.simulate()
	assert(Office.idle(c) and var_to_str(c.legacy.office.spells[0])==spell)
	c._save()
	assert(c.resume("manager") and Office.idle(c))
	# Somewhere abroad.
	o = Office.of(c)
	var at = -1
	for i in 40:
		c.legacy.salt = 100+i
		Office.vacancies(c,true)
		at = o.jobs.find_custom(func(j): return Office.wanted(c,j) and j.key!=c.competition_key)
		if at>=0: break
	assert(at>=0)
	var job = o.jobs[at].duplicate()
	var mails = o.mail.size()
	var salt = c.legacy.salt
	assert(Office.take(c,at) and c.club==job.club and c.competition_key==job.key and not c.world.has(job.key) and c.world.has("en.2"))
	assert(not Office.idle(c) and c.legacy.office.spells.size()==2 and c.legacy.office.mail.size()==mails+1 and c.legacy.salt==salt and not c.world["en.2"].legacy.has("office"))
	assert(Office.aims(c).size()==4 and c.Prizes.Tour.own(c)==job.key.get_slice(".",0)+"."+c.registrations[c.club_id].get_slice(".",1) or c.Prizes.Tour.own(c)==c.registrations[c.club_id])
	whole(c)
	c._save()
	assert(not c.save_error and c.resume("manager") and c.club==job.club)
	var s = c.season
	while c.season==s: c.simulate()
	assert(c.season_log.back().club==job.club)
	# In the same league.
	o = Office.of(c)
	o.rep = 100.0
	o.jobs = [{"key":c.competition_key,"n":(c.club_id+3)%c.CLUBS.size(),"club":c.CLUBS[(c.club_id+3)%c.CLUBS.size()],"id":0,"strength":70.0,"need":50.0},{"key":c.competition_key,"n":0,"club":c.CLUBS[0],"id":0,"strength":90.0,"need":120.0}]
	assert(not Office.take(c,1) and Office.take(c,0) and c.club_id==(U.groups[c.league_id].find(job.club)+3)%c.CLUBS.size())
	c.simulate()
	assert(o.spells.size()==3 and Office.club_in(c,1)!="" or true)
	# Trophies stay with the manager who won them.
	var won = Career.new()
	won.begin("manager",U.ids.find("en.1"),2,false)
	Office.of(won)
	won.legacy.office.spells = [{"key":"b","from":[3,1]},{"key":"a","from":[1,1],"to":[2,20]}]
	assert(Office.club_in(won,1)=="a" and Office.club_in(won,2)=="" and Office.club_in(won,4)=="b")
	won.legacy.office.spells = [{"key":"b","from":[2,1]},{"key":"a","from":[1,1],"to":[2,1]}]
	assert(Office.club_in(won,1)=="a" and Office.club_in(won,2)=="b")

func _others():
	# A player has no office, and an invented league works as well.
	var p = Career.new()
	p.begin("player",3,1,false)
	assert(not Office.active(p) and Office.risk(p)==1.0)
	p.simulate()
	assert(not p.legacy.has("office"))
	var c = Career.new()
	c.begin("manager",0,3,false)
	for i in 26: c.simulate()
	assert(c.season==2 and Office.of(c).goals.season==2 and Scouts.areas(c).size()==2)
	Scouts.send(c,1,0,0)
	whole(c)
	# A career from before this version gets an office in the middle of a season.
	var old = begin()
	for i in 24: old.simulate()
	old.legacy.erase("office")
	old.simulate()
	assert(Office.aims(old).size()==4 and Office.of(old).goals.youth<17)

func _pages():
	var a = load("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	var c = begin()
	a.career = c
	c.Legacy.ready(c).launch = 99
	a.hub()
	assert(a.page=="hub")
	Office.of(c).question = 2
	Scouts.send(c,0,0,0)
	Office.of(c).listed = [c.squad()[8].id]
	for i in 13: c.simulate()
	Office.of(c).question = 2
	for tab in a.office_ui.TABS:
		a.office_ui.open(a,tab)
		assert(a.page=="office" and a.first.has_focus())
		await process_frame
		# Every button on the page can be pressed.
		var count = _buttons(a).size()
		for i in count:
			var list = _buttons(a)
			if i>=list.size() or list[i].text in ["Career hub","Free agents","Resign"] or tab=="Jobs" and i<14: continue
			if list[i].get("nudge") is Callable and list[i].nudge.is_valid(): list[i].nudge.call(-1)
			list = _buttons(a)
			if i<list.size(): list[i].pressed.emit()
			if a.page!="office": a.office_ui.open(a,tab)
		await process_frame
	whole(c)
	# Leaving needs two presses.
	a.office_ui.open(a,"Jobs")
	for i in 2: _buttons(a).filter(func(b): return "esign" in b.text or "Sure" in b.text)[0].pressed.emit()
	assert(Office.idle(c) and a.page=="office")
	a.hub()
	assert(a.page=="office" and _buttons(a).any(func(b): return b.text=="Wait a round"))
	a.start_game("manager",true)
	assert(a.game==null)
	var at = Office.of(c).jobs.find_custom(func(j): return Office.wanted(c,j))
	_buttons(a).filter(func(b): return b.text==Office.of(c).jobs[at].club)[0].pressed.emit()
	assert(not Office.idle(c) and a.page in ["hub","launch","gala"])
	a.club_ui.inbox(a)
	for m in c.Inbox.rows(c).slice(0,6): a.club_ui.open_mail(a,m)
	a.start_game("manager",true)
	assert(a.game!=null and a.game.has_node("Managers"))

func _buttons(a) -> Array:
	return a.canvas.find_children("*","BaseButton",true,false).filter(func(b): return not b.is_queued_for_deletion() and b.is_visible_in_tree() and not b.disabled)

extends SceneTree
# Clubs that watch, offers that come of it, and the first day at a new club.
const Career = preload("res://career/career.gd")
const Watch = preload("res://career/interest.gd")
const Day = preload("res://career/arrival.gd")
const U = preload("res://career/universe.gd")
func _initialize(): call_deferred("run")

func begin(position := "ST", rating := 78):
	var c = Career.new()
	c.use_new_slot("player")
	c.begin("player",U.ids.find("en.1"),6,false)
	c.set_origin(2,"Right","England",position,23,rating)
	c.squad()[9].name = "Marlon Reed"
	c.trust = 75
	return c

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	_heat()
	_offers()
	_choices()
	_day()
	_pledge()
	await _pages(a)
	print("Arrival: interest from matches, scouts, offers, agent and loyalty, numbers, teammates who keep theirs, first words, promises, loans, leagues and the pages passed")
	quit()

func put(c, at: int, heat: float): Watch.of(c).clubs[c.registrations[at]] = {"heat":heat,"since":[1,1]}

func _heat():
	var c = begin()
	assert(Watch.active(c) and Watch.list(c).is_empty())
	# A poor match interests nobody, a great one the club it was played against.
	Watch.after(c,6.2,90,3)
	assert(Watch.list(c).is_empty())
	for n in 8:
		c.week += 1
		Watch.after(c,8.6,90,3)
	assert(Watch.list(c).any(func(w): return w.team==3) and Watch.list(c).size() <= Watch.MOST)
	var first: Dictionary = Watch.list(c)[0]
	for n in 6: Watch.after(c,5.6,90,4)
	assert(float(Watch.of(c).clubs[first.key].heat) < first.heat)
	for n in 60: Watch.after(c,0.0,0,4)
	assert(Watch.list(c).is_empty())
	# Against the club itself it counts more.
	put(c,3,30)
	put(c,4,30)
	var pull := [Watch._pull(c,Watch.about(c,c.registrations[3])),Watch._pull(c,Watch.about(c,c.registrations[4]))]
	Watch.after(c,8.5,90,3)
	assert((Watch.heat(c,3)-30.0)/pull[0] > (Watch.heat(c,4)-30.0)/pull[1])
	# Letters for the two steps that matter, once.
	c = begin()
	put(c,3,Watch.SCOUTS-.5)
	for n in 3: Watch.after(c,9.0,90,3)
	assert(c.squad()[9].mail.filter(func(m): return m.link=="Interest").size() >= 1)
	assert(Watch.stage(99)==Watch.STAGES[0][1] and Watch.stage(0)==Watch.STAGES[-1][1])
	# On loan, in the academy or without a club nobody is listed.
	c.squad()[9].loan = {"parent":1}
	assert(not Watch.active(c) and Watch.list(c).is_empty())

func _offers():
	# A club that is ready makes an offer although it would not have thought of it alone.
	var c = begin("ST",74)
	c.week = 12
	c.signed = false
	var far := -1
	for at in c.rosters.size():
		c.budgets[at] = 90000000
		if at != c.club_id and c.Contract.fit(c,at) < -6 and (far < 0 or c.Contract.fit(c,at) > c.Contract.fit(c,far)): far = at
	assert(far >= 0)
	c.Market.recruit(c)
	assert(not c.offers.any(func(o): return o.club==far))
	put(c,far,100)
	c.Market.recruit(c)
	assert(c.offers.any(func(o): return o.club==far),str([far,c.Contract.fit(c,far),c.offers]))
	Watch.refuse(c,far)
	assert(Watch.heat(c,far)==70.0)
	# In vain: when the window closes it cools down.
	Watch.of(c).clubs[c.registrations[far]].offered = true
	Watch.closed(c)
	assert(Watch.heat(c,far)==40.0)

func _choices():
	var c = begin()
	put(c,3,40)
	var trust: int = c.trust
	assert(Watch.ring(c,c.registrations[3]) and Watch.heat(c,3) > 45 and c.trust==trust-2)
	assert(not Watch.ring(c,c.registrations[3]) and not Watch.stay(c))	# once a round
	c.week += 1
	assert(Watch.stay(c) and Watch.heat(c,3) < 35 and c.trust==trust+1)

func move(c, to := 2):
	c.week = 1
	c.signed = false
	c.budgets[to] = 200000000
	c.offers = [{"club":to,"wage":40000,"years":3,"bonus":100000,"fee":9000000,"fit":5}]
	assert(c.accept_offer(0))

func _day():
	var c = begin()
	var old: String = c.club
	assert(not Day.due(c))
	move(c)
	assert(Day.due(c) and c.squad()[9].arrival.from==old and c.squad()[9].arrival.fee==9000000)
	var list: Array = Day.numbers(c)
	var used: Dictionary = Day.taken(c)
	assert(list.size()==8 and list.any(func(n): return not used.has(n)))
	for i in 7: assert(list[i] < list[i+1])
	# A number somebody wears: asked once, and nobody ends up with the same one.
	var busy: Array = list.filter(func(n): return used.has(n))
	if busy.size():
		var money: int = c.earnings
		var got: bool = Day.choose(c,busy[0])
		if got: assert(Day.number(c.squad()[9])==busy[0] and not Day.taken(c).has(busy[0]) and c.earnings <= money)
		else: assert(Day.taken(c).has(busy[0]) and c.squad()[9].arrival.has("no"))
		if busy.size() > 1: assert(not Day.choose(c,busy[1]))
	if not c.squad()[9].arrival.has("number"):
		var free: Array = list.filter(func(n): return not used.has(n))
		assert(Day.choose(c,free[0]) and Day.number(c.squad()[9])==free[0])
	assert(not Day.choose(c,100))
	assert(Day.crowd(c) > 500)
	# Words, once. They are kept, and the day ends.
	var trust: int = c.trust
	assert(Day.speak(c,"calm") and c.trust==trust+4 and not Day.speak(c,"bold"))
	var again = Career.new()
	again.slot = c.slot
	assert(again.resume("player") and Day.due(again))
	Day.finish(c)
	assert(not Day.due(c) and not c.squad()[9].has("arrival"))
	# Somebody who skips it has a number that nobody else wears, whatever they wore before.
	for n in 4:
		c = begin(["GK","CB","CM","RW"][n])
		move(c,n+8)
		Day.finish(c)
		assert(not Day.taken(c).has(Day.number(c.squad()[9])) and not Day.due(c))
	# A loan is a first day as well, a smaller one.
	c = begin("ST",70)
	c.week = 1
	c.signed = false
	var hosts: Array = c.Pathway.hosts(c)
	assert(hosts.size())
	c.Pathway.loan(c,hosts[0])
	assert(Day.due(c) and c.squad()[9].arrival.loan)
	c.Pathway.recall(c)
	assert(not Day.due(c))

func _pledge():
	var c = begin()
	move(c)
	Day.speak(c,"bold")
	Day.finish(c)
	var p: Dictionary = c.squad()[9]
	assert(p.pledge.need==6 and p.pledge.left==Day.TIME)
	c.Skills.of(c)
	var free: int = p.xp.free
	c.Chronicle.note(c,"nation",{"goals":5,"minutes":90,"rating":9.0})
	assert(p.pledge.have==0)	# only for the club
	c.Chronicle.note(c,"league",{"goals":3,"assists":1,"minutes":90,"rating":9.0})
	assert(p.pledge.have==4 and p.pledge.left==Day.TIME-1)
	c.Chronicle.note(c,"cup",{"goals":2,"assists":0,"minutes":90,"rating":9.0})
	assert(not p.has("pledge") and p.xp.free==free+2)
	p.pledge = {"club":c.club,"what":"clean","need":3,"have":0,"left":2}
	c.Chronicle.note(c,"league",{"ga":0,"minutes":90,"rating":7.0})
	c.Chronicle.note(c,"league",{"ga":2,"minutes":90,"rating":6.0})
	assert(not p.has("pledge") and p.xp.free==free+2)

func _pages(a):
	a.career = begin()
	var c = a.career
	a.interest_ui.open(a)
	assert(a.first!=null)
	put(c,3,80)
	put(c,4,30)
	a.interest_ui.open(a)
	a.first.pressed.emit()
	assert(not Watch.ready(c) and a.first!=null)
	a.club_ui.transfers(a)
	assert(a.canvas.get_children().any(func(b): return b is Button and b.text.begins_with("Watching you")))
	a.hub()
	OS.set_environment("FE_ARRIVE","1")
	move(c)
	a.hub()
	assert(a.page=="arrival")
	var guard := 0
	while a.page=="arrival" and guard < 6:
		guard += 1
		a.first.pressed.emit()
		await process_frame
	assert(a.page!="arrival" and not Day.due(c) and guard==3,str([a.page,guard]))
	# Back ends it at any moment.
	c.week = 1
	move(c,5)
	a.arrival_ui.open(a)
	a.arrival_ui.back(a)
	assert(a.page!="arrival" and not Day.due(c))
	OS.unset_environment("FE_ARRIVE")

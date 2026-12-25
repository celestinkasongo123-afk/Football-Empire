extends SceneTree
# How a contract ends: club decision, talks, pre-contract, life without a club,
# trial matches, signing here and abroad, and saves in every state.
const DT := 1.0/60

func _initialize():
	call_deferred("run")

func skip(c,season,week):
	var guard := 0
	while (c.season<season or c.season==season and c.week<week) and guard<200:
		c.simulate()
		guard += 1

func press(a,start) -> bool:
	for item in a.canvas.get_children():
		if item is Button and item.text.begins_with(start) and not item.disabled:
			item.pressed.emit()
			return true
	return false

func intact(c):
	assert(not c.save_error and c.squad()[9].id==10 and c.years in [1,2,3])
	var state = [c.club_id,c.years,c.week,c.season,c.offers.size(),c.Contract.unattached(c)]
	assert(c.resume("player"))
	assert(state==[c.club_id,c.years,c.week,c.season,c.offers.size(),c.Contract.unattached(c)])

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	var c = a.career
	var Contract = c.Contract
	c.begin("player")
	var pro = c.squad()[9]
	assert(c.years==2 and Contract.can_talk(c) and not Contract.final_year(c))
	# The last year starts with a message. The club decides after half the season.
	skip(c,2,1)
	assert(c.years==1 and Contract.final_year(c))
	assert(c.Inbox.rows(c).any(func(m): return m.title=="Last year of your contract"))
	skip(c,2,Contract.half(c))
	var t = Contract.talks(c)
	assert(t.status=="Open" and t.offer.wage>=1000 and Contract.lengths(c).size()>0)
	intact(c)
	# Another club can sign him for next season.
	skip(c,2,Contract.half(c)+1)
	assert(Contract.suitors(c).size()>0)
	a.club_ui.transfers(a)
	if c.offers.size(): assert(press(a,"Next season"))
	assert(a.first.accessibility_name.begins_with("Offer for next season"))
	a.first.pressed.emit()
	assert(a.page=="offer")
	assert(press(a,"3 seasons"))
	var goal = Contract.suitors(c)[0].club
	var old = c.club_id
	var trust = c.trust
	assert(press(a,"Sign for next season"))
	assert(Contract.agreed(c).club==goal and Contract.agreed(c).years==3 and c.trust==trust-6 and c.club_id==old)
	assert(not Contract.can_talk(c) and Contract.suitors(c).is_empty() and c.offers.is_empty())
	intact(c)
	skip(c,3,1)
	assert(c.club_id==goal and c.years==3 and not Contract.unattached(c) and Contract.agreed(c).is_empty() and c.signed)
	assert(c.rosters.all(func(team): return team.size()==18))
	intact(c)

	# Talks: length changes the wage, signing costs the club its bonus.
	c.begin("player")
	a.contract_ui.talks(a)
	assert(a.page=="offer" and a.first!=null)
	var offer = Contract.talks(c).offer
	var budget = c.budgets[0]
	assert(press(a,"Sign contract"))
	assert(c.years==3 and c.wage==offer.wage and c.budgets[0]==budget-offer.bonus and c.signed and a.page=="club")
	assert(not Contract.can_talk(c) and not c.renew())
	# A club that is far better does not keep a passenger.
	c.begin("player")
	c.trust = 40
	c.skill = 50
	c.squad()[9].potential = 60
	assert(Contract.begin(c).status=="Refused" and not c.renew() and Contract.lengths(c).is_empty())
	a.contract_ui.talks(a)
	assert(a.page=="offer")
	c.week += Contract.PLEAS
	c.trust = 80
	assert(Contract.begin(c).status=="Open")

	# Nobody signs: out of contract, with the last offer open for three rounds.
	c.begin("player")
	skip(c,3,1)
	pro = c.squad()[9]
	assert(Contract.unattached(c) and c.years==1 and not c.signed)
	intact(c)
	pro = c.squad()[9]
	var left = c.club_id
	assert(c.match_plan().minutes==0 and c.match_plan().status=="Free agent")
	c.legacy.summer_seen = 99	# the summer has its own suite
	c.legacy.gala_seen = "%d league"%c.season	# and so have the award nights
	a.hub()
	assert(a.page=="offer" and pro.unsigned.seen)
	a.hub("Squad")
	assert(a.page=="hub" and a.club_kit().get("badge_id",-1)==-1)
	a.start_game("player")
	assert(a.page=="hub" and a.game==null)
	for tab in 5: a.club_ui.pathway(a,tab)
	a.club_ui.transfers(a)
	a.tactics()
	a.hub("League")
	assert(Contract.lengths(c).size()>=1 and Contract.talks(c).until==4)
	var earned = c.earnings
	var apps = c.legacy.lifetime[10].apps
	c.simulate()
	assert(c.earnings==earned and c.legacy.lifetime[10].apps==apps and c.squad()[9].unsigned.rounds==1)
	assert(not c.Pathway.hosts(c).size())
	# Outside the windows clubs still call.
	skip(c,3,6)
	assert(Contract.talks(c).status=="Withdrawn" and not Contract.can_talk(c)==false or Contract.lengths(c).is_empty())
	assert(not c.offers.is_empty() and c.offers.all(func(o): return o.fee==0 and o.club!=left))
	intact(c)
	# A trial match: the pro and the hopefuls against the first team.
	c.fitness = 90
	var hosts = Contract.trials(c)
	assert(hosts.size()>0)
	a.contract_ui.trials(a)
	assert(a.page=="club" and a.first!=null)
	a.first.pressed.emit()
	assert(a.page=="preview" and a.game.lineup.size()==22 and a.game.lineup[9].id==10 and a.rival==c.CLUBS[hosts[0]])
	assert(a.game.minute==60)
	a.hud()
	a.game.stats[9].goals = 1
	a.result(1,0,1,0)
	assert(a.page=="result" and c.squad()[9].trial_report.passed and c.offers[0].club==hosts[0])
	assert(Contract.trials(c).is_empty())
	a.leave()
	assert(a.page=="hub")
	# Signing for a club ends it, and the old club keeps the exchanged player.
	budget = c.budgets[hosts[0]]
	assert(c.accept_offer(0))
	assert(c.club_id==hosts[0] and not Contract.unattached(c) and c.match_plan().status!="Free agent" and c.budgets[c.club_id]<=budget)
	assert(c.rosters[left].size()==18 and c.rosters[left][9].id!=10)
	intact(c)
	a.hub()
	assert(a.page=="hub" and a.club_kit().has("badge_id") or c.kit_id(c.club_id)<36)

	# Abroad: no fee and no window.
	c.begin("player")
	c.squad()[9].potential = 95
	c.skill = 88.0
	skip(c,3,6)
	assert(Contract.unattached(c))
	var moved := false
	for key in c.world.keys():
		for n in c.world[key].rosters.size():
			var check = c.Universe.assessment(c,key,n)
			if check.has("deal"):
				assert(check.deal.fee==0)
				assert(c.Universe.move(c,key,n))
				moved = true
				break
		if moved: break
	assert(moved and not Contract.unattached(c) and c.years==3)
	intact(c)

	# Even a poor player finds something in the end, and scholars simply stay.
	c.begin("player")
	c.skill = 45.0
	c.squad()[9].potential = 50
	c.trust = 20
	skip(c,3,1)
	for i in 6:
		if c.offers.size(): break
		c.simulate()
	assert(Contract.unattached(c) and c.offers.size()>0)
	c.begin("player")
	c.set_origin(0,"Right","England","ST")
	c.years = 1
	skip(c,2,1)
	assert(not Contract.unattached(c) and c.years==1)
	# Managers never see any of it.
	c.begin("manager")
	skip(c,2,2)
	assert(not Contract.unattached(c) and not Contract.can_talk(c))
	print("Contract talks, pre-contracts, free agency, trials and moves abroad passed")
	quit()

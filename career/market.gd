extends RefCounted

# Midseason and summer registration windows. Transfer values in pounds.
static func initial_budgets(c) -> Array:
	var cash := []
	for i in c.rosters.size():
		cash.append(300000 * maxi(10, roundi(c._strength(i)) - 45))
	return cash

static func prize_money(c, rows: Array) -> void:
	for i in rows.size():
		var team: int = c.CLUBS.find(rows[i].name)
		c.budgets[team] = mini(30000000, c.budgets[team] + 150000 * (rows.size() - i) + 750000)

static func open(c) -> bool:
	return c.week <= 3 or c.week in [12,13,14]

static func windows(c) -> void:
	if c.Contract.unattached(c):
		# Players without a club can sign at any time.
		c.signed = false
		if c.week in [1,12]: _ai_exchanges(c)
		c.Contract.scout(c)
		return
	if not open(c):
		c.offers = []
		c.Interest.closed(c)
	elif c.week == 12 or c.week == 1:
		c.signed = c.mode=="player" and (c.squad()[9].has("loan") or c.week==1 and c.squad()[9].get("joined",0)==c.season)
		if c.week == 12 or c.season > 1:
			_ai_exchanges(c)
		recruit(c)
		c.Interest.opened(c)

static func salary(c, team: int) -> int:
	var ability := pow(maxf(1, c.skill - 45), 2)
	var reputation := clampf((c._strength(team) - 40) / 30.0, 0.6, 1.5)
	return 50 * roundi(ability * reputation * (0.21 + c.form * 0.015) * c.Life.market(c) * (1.04 if c.Story.close(c,"agent") else 1.0))

static func recruit(c) -> void:
	c.offers = []
	if c.mode != "player" or c.signed or not open(c) or not c.Contract.agreed(c).is_empty():
		return
	var youth = c.squad()[9].age<18 and c.squad()[9].get("stage",1)==0
	var record = c.squad()[9].get("academy",{})
	var tracked = youth and (c.week==12 or c.season>1)
	var reports = record.get("merit",0)+4*record.get("completed",0)
	if youth and (not tracked or reports<18): return
	var candidates := []
	for team in c.rosters.size():
		if team == c.club_id:
			continue
		var incumbent: Dictionary = c.Keeper.incumbent(c,c.rosters[team])
		var prospect: Dictionary = c.squad()[9]
		var outlook: float = c.skill + (prospect.potential - c.skill) * 0.3 + (c.form - 6.5) * 2
		var fit: float = outlook - incumbent.rating + 0.5 * (incumbent.age - prospect.age)
		# Some clubs look for the other job that somebody can do.
		var seen: String = prospect.position
		if c.Roles.active(c):
			for role in c.Roles.list(prospect).slice(1):
				var owner: Dictionary = c.rosters[team][{"RB":1,"LB":2,"CB":4,"DM":5,"RW":6,"CM":7,"ST":8,"AM":9,"LW":10}[role]]
				var there: float = outlook-(prospect.rating-c.Roles.rating(prospect,role))-owner.rating+.5*(owner.age-prospect.age)
				if there > fit+1.5:
					fit = there
					seen = role
		if tracked:
			fit+=minf(14,reports*.28)
		if prospect.get("listed",false): fit+=8
		# A club notices when somebody has dreamed of it since childhood.
		if c.Story.dream(c)==c.registrations[team]: fit+=5
		# Clubs that have watched for a while know what they want.
		var heat: float = c.Interest.heat(c,team)
		fit += heat*.06
		if fit < -8 and heat < c.Interest.READY:
			continue
		var wage := salary(c, team)
		var fee: int = wage * (30 + maxi(0, 32 - prospect.age) * 10) * c.years
		if fee + wage * 4 > c.budgets[team]:
			continue
		candidates.append({"club":team, "wage":wage, "years":3 if prospect.age < 28 else 2,
			"bonus":wage * 4, "fee":fee,
			"fit":fit,"academy":tracked})
		if seen != prospect.position: candidates[-1].role = seen
	# Of the clubs that want somebody, those that have watched the longest and the bigger ones come first.
	var rank := func(o): return o.fit+c.Interest.heat(c,o.club)*.10+clampf(c._strength(o.club)-c._strength(c.club_id),-8,8)*(.9 if c.Interest.heat(c,o.club) >= c.Interest.SCOUTS else 0.0)
	candidates.sort_custom(func(a,b): return rank.call(a) > rank.call(b))
	c.offers = candidates.slice(0, 1 if tracked and reports<28 else 2)
	c.Interest.offered(c,c.offers)
	if tracked and not c.offers.is_empty() and not c.legacy.is_empty():
		c.Legacy._story(c,"%s are tracking %s after %d academy appearances."%[c.CLUBS[c.offers[0].club],c.squad()[9].name,record.apps])

static func accept(c, index: int,years=0,incentive=false) -> bool:
	var free: bool = c.Contract.unattached(c)
	if c.mode != "player" or c.signed or not (open(c) or free) or index < 0 or index >= c.offers.size():
		return false
	var offer=c.offers[index]
	if years==0: years=offer.years
	if years not in [1,2,3] or (incentive and offer.get("academy",false)): return false
	var deal=c.Terms.quote(offer,years,incentive)
	if c.budgets[deal.club] < deal.fee + deal.bonus + deal.reward:
		return false
	c.Terms.release(c)
	c.budgets[deal.club] -= deal.bonus + deal.reward
	_swap(c, c.club_id, deal.club, 9, deal.fee)
	if deal.get("academy",false):
		var r = c.rosters[deal.club][9].academy
		r.erase("session")
		r.moved = c.week
	var before: String = c.club if not free else ""
	c.club_id = deal.club
	c.Saga.signed(c,before,int(deal.get("fee",0)))
	c.Terms.install(c,deal)
	c.Inbox.install(c,deal)
	c.squad()[9].erase("coach_review")
	c.squad()[9].erase("listed")
	c.squad()[9].erase("wish")
	if offer.has("role") and c.Roles.active(c):
		# They bought a right winger, so that is where it starts.
		c.squad()[9].wish = offer.role
		c.Pathway.milestone(c,"Signed as "+c.Roles.a_word(offer.role))
	c.wage = deal.wage
	c.years = deal.years
	c.earnings += deal.bonus
	c.trust = 50
	c.signed = true
	c.offers = []
	if free:
		c.Pathway.milestone(c,"Signed as a free agent")
		c.Legacy.ready(c)
		c.Legacy._story(c,"%s find %s without a club and sign the %s on a free."%[c.club,c.squad()[9].name,c.squad()[9].position])
	c.Contract.settled(c)
	c.Arrival.begin(c,before,int(deal.get("fee",0)))
	return true

static func _swap(c, a: int, b: int, slot: int, fee: int) -> void:
	c.budgets[a] += fee
	c.budgets[b] -= fee
	var moving: Dictionary = c.rosters[a][slot]
	var pro: bool = c.mode=="player" and slot==9 and moving.id==10
	if pro: c.Keeper.arrive(moving,c.rosters[b])
	var returning: Dictionary = c.rosters[b][slot]
	moving.erase("cover_slot")
	returning.erase("cover_slot")
	c.rosters[b][slot] = moving
	c.rosters[a][slot] = returning
	if pro: c.Keeper.depart(moving,c.rosters[a])
	c.transfers.append("S%d W%02d   %s → %s   /   %s → %s" % [
		c.season,c.week,moving.name,c.CLUBS[b],returning.name,c.CLUBS[a]])
	c.deals.append({"season":c.season, "week":c.week, "from":a, "to":b,
		"incoming":moving.id, "outgoing":returning.id, "fee":fee})

# A stronger club seeks a young successor, the other gets an immediate upgrade.
static func _ai_exchanges(c) -> void:
	var involved := [c.club_id]
	if c.mode=="player" and c.squad()[9].has("loan"): involved.append(c.squad()[9].loan.parent)
	for iteration in 3:
		var best := 0
		var deal := []
		for a in c.rosters.size():
			if a in involved:
				continue
			for b in c.rosters.size():
				if a == b or b in involved:
					continue
				for slot in 11:
					var veteran: Dictionary = c.rosters[a][slot]
					var youth: Dictionary = c.rosters[b][slot]
					if veteran.age < 28 or youth.age > 23 or veteran.rating <= youth.rating:
						continue
					var upside: int = youth.potential - veteran.rating
					if upside <= 0:
						continue
					var score: int = mini(upside, veteran.rating - youth.rating) * 4 + veteran.age - youth.age
					var fee: int = 50000 * (veteran.rating - youth.rating)
					if score > best and c.budgets[b] >= fee:
						best = score
						deal = [a,b,slot,fee]
		if deal.is_empty():
			break
		_swap(c, deal[0], deal[1], deal[2], deal[3])
		involved.append_array(deal.slice(0,2))

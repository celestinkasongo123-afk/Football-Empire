extends RefCounted
## Everything around the football of a player career: how supporters, team mates
## and the media see the player, what kind of person speaks in the interviews,
## sponsors, and what the money is spent on. Kept in `life` on the player.
##
## The three relations go from 0 to 100 and pull on the career:
##   fans   louder stands and a banner at home, better contracts
##   mates  more passes and answers when you call, the captain's armband
##   press  more interviews and followers, better sponsors

const Sponsors := preload("res://game/kits.gd")
const WHO := {"fans":"Supporters","mates":"Team mates","press":"Media"}
const TIERS := {"fans":["Unwanted","Doubted","Respected","Favourite","Adored"],"mates":["On your own","Distant","One of the group","Well liked","A leader"],
	"press":["Unnoticed","Known locally","Covered","In demand","Front page"]}
const TONES := ["calm","bold","sharp"]
const NATURE := {"":["Still finding your voice","Answer five interviews to show who you are."],
	"calm":["The professional","The manager forgives more: trust never falls by more than 2 after a match."],
	"bold":["The showman","Sponsors pay 15% more and supporters warm to you faster."],
	"sharp":["The straight talker","The media listen, and bad matches hurt your form less."]}
const REST := {"fans":50.0,"mates":52.0,"press":42.0}

# Things to buy: price, icon and what it does.
const SHOP := [
	{"id":"chef","name":"Own chef","price":45000,"icon":"heart","does":"Two more points of fitness every round"},
	{"id":"coach","name":"Personal coach","price":90000,"icon":"cone","does":"8% more growth from every match"},
	{"id":"analyst","name":"Video analyst","price":140000,"icon":"chart","does":"One more point of trust after a rating of 7.5 or better"},
	{"id":"recovery","name":"Recovery room","price":220000,"icon":"clock","does":"A quarter fewer injuries"},
	{"id":"car","name":"Sports car","price":180000,"icon":"speed","does":"Everybody talks about it: media +8, supporters −2"},
	{"id":"flat","name":"City flat","price":320000,"icon":"globe","does":"Close to the ground: team mates come round, +6 and slower to forget you"},
	{"id":"house","name":"House by the water","price":1400000,"icon":"star","does":"Peace and quiet: form recovers twice as fast after a bad match"},
	{"id":"pitch","name":"A pitch for your home town","price":260000,"icon":"ball","does":"Children play on it: supporters +10, media +4"},
	{"id":"school","name":"Your own football school","price":2600000,"icon":"people","does":"Supporters +12, and it pays a little back every round"}]

# Sponsors by kind: followers needed, share of the weekly wage, icon and trades.
const DEALS := [
	{"kind":"Boots","from":3000,"share":.40,"icon":"speed","trades":[]},
	{"kind":"Drinks","from":25000,"share":.25,"icon":"heart","trades":["Sports drinks","Coffee","Juice","Water"]},
	{"kind":"Games","from":120000,"share":.30,"icon":"target","trades":["Games","Streaming"]},
	{"kind":"Fashion","from":450000,"share":.40,"icon":"shirt","trades":["Clothing","Fashion","Sportswear"]},
	{"kind":"Cars","from":1800000,"share":.55,"icon":"speed","trades":["Cars"]},
	{"kind":"Watches","from":7000000,"share":.80,"icon":"clock","trades":["Watches"]}]
const MOST := 3	# deals at the same time

static func active(c) -> bool: return c.mode == "player" and not c.background

static func of(c) -> Dictionary:
	var p: Dictionary = c.squad()[9]
	if not p.get("life") is Dictionary or not p.life.has_all(["fans","mates","press","calm","bold","sharp","posts","used","log","deals","offers","owned","asked","followers"]):
		var known: int = c.Pathway.reputation(c)
		p.life = {"fans":50.0+known*.15,"mates":50.0,"press":30.0+known*.4,"calm":0,"bold":0,"sharp":0,"posts":[],"used":[],"log":[],
			"deals":[],"offers":[],"owned":{},"asked":[],"followers":0}
		p.life.followers = _crowd(c,p.life)
	return p.life

static func tier(who: String, value: float) -> int: return clampi(int(value/20.0),0,4)

static func label(who: String, value: float) -> String: return TIERS[who][tier(who,value)]

static func nature(life: Dictionary) -> String:
	var sum: int = life.calm+life.bold+life.sharp
	if sum < 5: return ""
	var best := "calm"
	for tone in TONES: if life[tone] > life[best]: best = tone
	return best

static func has(c, id: String) -> bool:
	return active(c) and of(c).owned.has(id)

## Moves a relation and remembers why, for the page that shows it.
static func shift(c, changes: Dictionary, why := "") -> Dictionary:
	var life := of(c)
	var done := {}
	for who in WHO:
		var by: float = changes.get(who,0.0)
		if by == 0: continue
		if who == "fans" and by > 0 and nature(life) == "bold": by *= 1.2
		if who == "press" and by > 0 and nature(life) == "sharp": by *= 1.3
		# Every step towards an end of the scale is harder than the one before.
		by *= clampf(1.45-life[who]/72.0 if by > 0 else .25+life[who]/66.0,.12,1.3)
		var before: float = life[who]
		life[who] = clampf(before+by,0,100)
		done[who] = life[who]-before
	if changes.has("trust"):
		var old: int = c.trust
		c.trust = clampi(c.trust+int(changes.trust),0,100)
		done.trust = c.trust-old
	if why != "" and not done.is_empty():
		life.log.push_front({"season":c.season,"week":mini(c.week,c.rounds()),"why":why,"by":done})
		if life.log.size() > 12: life.log.pop_back()
	return done

# ---- after a match ----

## What a match did. facts: goals, assists, rating, minutes, gf, ga, and flags like
## derby, final, title, red, missed, best, out, opponent, name of the competition.
static func after(c, facts: Dictionary) -> void:
	# Nobody writes about an academy player when the first team is on the pitch.
	if not active(c) or c.Contract.unattached(c) or preload("res://career/academy.gd").active(c): return
	var life := of(c)
	var gap: int = signi(facts.gf-facts.ga)
	var there: bool = facts.minutes > 0
	var by := {"fans":.5*gap,"mates":.25*gap,"press":0.0}
	if there:
		var heat: float = 1.6 if facts.get("derby",false) else 1.3 if facts.get("cup",false) else 1.0
		var play: float = facts.rating-6.6
		by.fans += (minf(3,facts.goals)*1.3+facts.assists*.7+play*.9)*heat
		by.mates += facts.assists*.9+clampf(play,-1.5,1.5)*.5
		if facts.get("keeper",false):
			var kept: float = float(facts.clean)*1.5+minf(3,facts.pen_saves)*1.8+minf(7,facts.saves)*.2
			by.fans += kept*heat
			by.mates += float(facts.clean)*.8+facts.pen_saves*.8
			by.press += kept*.45
		by.press += minf(3,facts.goals)*.7+maxf(0,play)*.5+(.9 if facts.get("best",false) else 0.0)
		if facts.get("red",false):
			by.fans -= 2.5
			by.mates -= 2.5
			by.press += 1.5
		if facts.get("missed",false): by.fans -= 1.5
	if facts.get("won_cup",false):
		by.fans += 6
		by.mates += 4
		by.press += 5
	var words: String = "%d–%d against %s"%[facts.gf,facts.ga,facts.opponent]
	shift(c,by,words if absf(by.fans)+absf(by.mates)+absf(by.press) >= 2.0 else "")
	# Slowly everything returns to where it came from. A flat near the others helps.
	for who in REST: life[who] = lerpf(life[who],REST[who],.015 if not (who == "mates" and life.owned.has("flat")) else .006)
	var goal := _crowd(c,life)
	life.followers = roundi(lerpf(life.followers,goal,.12))+((facts.goals+int(facts.get("clean",false))+facts.get("pen_saves",0))*maxi(40,int(life.followers*.008)) if there else 0)
	_work(c,life,facts if there else {})
	if there and facts.rating >= 7.5 and life.owned.has("analyst"): c.trust = mini(100,c.trust+1)
	if life.owned.has("school"): c.earnings += 9000
	_armband(c,life)
	if there:
		facts.dry = int(life.get("dry",0))	# matches without a goal before this one
		life.dry = 0 if facts.goals > 0 else facts.dry+1
		facts.back = int(life.get("away",0))	# rounds missed before this one
		life.away = 0
	else: life.away = int(life.get("away",0))+1
	# A cup match that is simulated in the same round must not hide the one just played.
	facts.round = str([c.season,c.week])
	var old: Dictionary = life.get("last",{})
	if facts.get("played",false) or not old.get("played",false) or old.get("round","") != facts.round: life.last = facts
	Feed.after(c,life,facts)
	c.Saga.after(c,facts)

## How many people follow the player, from ability, honours and what the media say.
static func _crowd(c, life: Dictionary) -> int:
	var known: float = c.Pathway.reputation(c)
	var fame: float = known*.62+maxf(0,c.skill-58)*1.05+life.fans*.10+life.press*.16+(4.0 if life.owned.has("car") else 0.0)
	return roundi(4000.0*pow(maxf(6,fame)/12.0,4.5))

# ---- the captain ----

static func captain(c) -> bool:
	return active(c) and not c.Contract.unattached(c) and c.squad()[9].get("captain",-1) == c.kit_id(c.club_id)

static func _armband(c, life: Dictionary) -> void:
	var p: Dictionary = c.squad()[9]
	var id: int = c.kit_id(c.club_id)
	var row: Dictionary = c.legacy.get("lifetime",{}).get(p.id,{})
	if p.get("captain",-1) == id:
		if c.trust < 45 or life.mates < 40:
			p.erase("captain")
			c.Inbox.send(c,"armband","The armband goes to somebody else","The dressing room needs a calmer voice at the moment. Win them back and we will talk again.","Life")
			c.Legacy._story(c,"%s is no longer captain of %s."%[p.name,c.club])
	elif c.trust >= 80 and life.mates >= 68 and row.get("apps",0) >= 20 and p.age >= 19 and not p.has("loan"):
		p.captain = id
		c.Inbox.send(c,"captain","You are the new captain","The others listen to you, and so do I. From the next match the armband is yours.","Life")
		c.Legacy._story(c,"%s is the new captain of %s."%[p.name,c.club])
		c.Pathway.milestone(c,"Captain of %s"%c.club)

# ---- sponsors ----

static func brand(row: Dictionary) -> String: return row.brand

static func _work(c, life: Dictionary, facts: Dictionary) -> void:
	for deal in life.deals.duplicate():
		c.earnings += deal.pay
		deal.paid += deal.pay
		deal.left -= 1
		if not facts.is_empty(): deal.done += int(facts.clean) if facts.get("keeper",false) else facts.goals+facts.assists
		if deal.done >= deal.goal and not deal.get("hit",false):
			deal.hit = true
			c.earnings += deal.bonus
			deal.paid += deal.bonus
			c.Inbox.send(c,"bonus "+deal.brand,deal.brand+" pay the bonus","%d %s, as agreed. £%s is on your account."%[deal.goal,"clean sheets" if c.Keeper.mine(c) else "goals and assists",_money(deal.bonus)],"Life")
		if deal.left <= 0:
			life.deals.erase(deal)
			if not deal.get("hit",false): c.Inbox.send(c,"end "+deal.brand,"The deal with %s has ended"%deal.brand,"They paid £%s in all, but they had hoped for more %s."%[_money(deal.paid),"clean sheets" if c.Keeper.mine(c) else "goals"],"Life")
	life.offers = life.offers.filter(func(o): return (c.season-1)*60+c.week < o.until)
	if c.week%3 == 0 and life.offers.size() < 3: _knock(c,life)

## A brand that would like to work with the player.
static func _knock(c, life: Dictionary) -> void:
	var open := []
	for row in DEALS:
		if life.followers < row["from"]: continue
		if life.deals.any(func(d): return d.kind == row.kind) or life.offers.any(func(o): return o.kind == row.kind): continue
		open.append(row)
	if open.is_empty(): return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([c.season,c.week,c.club,"sponsor"])
	var row: Dictionary = open.back() if rng.randf() < .6 else open[rng.randi()%open.size()]
	var name := ""
	if row.trades.is_empty(): name = str(Sponsors.makers()[rng.randi()%6].id).capitalize()
	else:
		var list := []
		var i := 0
		while true:
			var b: Dictionary = Sponsors.brand(i)
			if i > 0 and b.id == Sponsors.brand(0).id: break
			if b.trade in row.trades: list.append(b.name)
			i += 1
		name = list[rng.randi()%list.size()]
	var rounds: int = 12 if rng.randf() < .5 else 20
	var factor: float = (.75+life.press/160.0)*(1.15 if nature(life) == "bold" else 1.0)
	var pay: int = 50*roundi(maxf(400,c.wage*row.share*factor)/50.0)
	var forward: bool = c.squad()[9].position in ["ST","LW","RW","AM"]
	var goal: int = maxi(2,roundi(rounds*(.55 if forward else .28)*rng.randf_range(.7,1.1)))
	life.offers.append({"kind":row.kind,"brand":name,"pay":pay,"rounds":rounds,"goal":goal,"bonus":pay*(5 if rounds > 15 else 4),"icon":row.icon,"until":(c.season-1)*60+c.week+6})
	# The first of its kind is news. Later ones wait on the page of the sponsors.
	if life.get("met",[]).has(row.kind): return
	life.get_or_add("met",[]).append(row.kind)
	c.Inbox.send(c,"sponsor "+name,name+" want to work with you","%s, £%s a round for %d rounds."%[row.kind,_money(pay),rounds],"Life")

static func sign_deal(c, index: int) -> bool:
	var life := of(c)
	if index not in range(life.offers.size()) or life.deals.size() >= MOST: return false
	var o: Dictionary = life.offers.pop_at(index)
	life.deals.append({"kind":o.kind,"brand":o.brand,"pay":o.pay,"left":o.rounds,"rounds":o.rounds,"goal":o.goal,"bonus":o.bonus,"done":0,"paid":0,"icon":o.icon})
	shift(c,{"press":1.5},"Deal with "+o.brand)
	Feed.add(c,life,"brand",o.brand,"Welcome to the team, %s. More soon."%c.squad()[9].name,.9,"",{"k":"brand","b":o.brand})
	c._save()
	return true

static func decline(c, index: int) -> void:
	var life := of(c)
	if index in range(life.offers.size()): life.offers.remove_at(index)
	c._save()

# ---- money ----

static func buy(c, id: String) -> bool:
	var life := of(c)
	var at := SHOP.find_custom(func(row): return row.id == id)
	if at < 0 or life.owned.has(id) or c.earnings < SHOP[at].price: return false
	c.earnings -= SHOP[at].price
	life.owned[id] = c.season
	var name: String = SHOP[at].name
	match id:
		"car": shift(c,{"press":8,"fans":-2},"The new car")
		"flat": shift(c,{"mates":6},"The flat in the city")
		"pitch":
			shift(c,{"fans":10,"press":4},"A pitch for your home town")
			c.Legacy._story(c,"%s pays for a new football pitch back home."%c.squad()[9].name)
		"school":
			shift(c,{"fans":12,"press":4},"Your football school")
			c.Legacy._story(c,"%s opens a football school for two hundred children."%c.squad()[9].name)
	Feed.bought(c,life,id)
	c._save()
	return true

static func _money(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = ","+s.right(3)+out
		s = s.left(-3)
	return s+out

static func short(n: int) -> String:
	if n >= 10000000: return "%dM"%(n/1000000)
	if n >= 1000000: return "%.1fM"%(n/1000000.0)
	if n >= 10000: return "%dK"%(n/1000)
	return _money(n)

# ---- effects elsewhere ----

## -1 to 1: how much team mates look for the player on the pitch.
static func bond(c) -> float:
	return clampf((of(c).mates-50.0)/45.0,-1,1) if active(c) else 0.0

## Wages follow popularity a little.
static func market(c) -> float:
	if not active(c): return 1.0
	var life := of(c)
	return 1.0+(life.fans-50.0)*.0018+(life.press-42.0)*.0018

const Feed := preload("res://career/feed.gd")

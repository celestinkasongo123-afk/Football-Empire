extends RefCounted
## The feed: what supporters, reporters and clubs write about the career. All of
## it is made from things that happened. Supporters and media are invented, real
## people are written about but never quoted.

const MEDIA := ["Matchday Daily","The Far Post","Touchline Radio","Ninety Minutes","Second Ball","The Terrace View"]
const FIRST := ["north","south","terrace","upper","row","old","little","mighty","sunday","away","corner","ultra","loyal","lucky","rainy","proud","block","half"]
const LAST := ["stand","dave","mia","end","seat","queen","boots","scarf","fan","sam","nora","pie","ticket","ravi","lena","goalpost","whistle","ola","tom","ines"]
const KEEP := 48
# What goes with a post: "match" is a photograph of the player from this match,
# "score", "star", "table", "stat" and "next" are graphics, the rest are scenes.
const Climate := preload("res://career/climate.gd")
const PICS := {
	"fan.snow":["","fans_seat"],"fan.rain":["wet","","wet"],"fan.fog":[""],"fan.wind":[""],"fan.heat":[""],"fan.cold":["fans_scarves",""],
	"fan.goal":["match","","fans_seat self selfie","match"],"fan.goal.lost":["match",""],"fan.brace":["match","fans_joy"],"fan.hattrick":["match"],"fan.assist":["match",""],"fan.clean":["match","","fans_seat self selfie"],"fan.saves":["match","match",""],"fan.penalty":["match","fans_joy"],"fan.leaky":["","* half low"],"rival.beaten":[""],"press.clean":["match","stat"],"press.hands":["match","stat"],"press.penalty":["match"],"fan.great":["match","fans_seat self selfie"],"fan.bad":["","* half low"],
	"fan.win":["fans_seat self selfie","fans_joy","fans_back","fans_seat","fans_sing"],"fan.draw":["","fans_worry","fans_seat"],"fan.loss":["fans_sad","","wet","fans_worry"],"fan.rout":["fans_joy","fans_flags","fans_seat self selfie"],"fan.crushed":["fans_sad","wet"],
	"fan.derby.win":["fans_smoke","fans_flags"],"fan.derby.loss":["fans_sad","fans_worry"],"fan.cup":["fans_scarves","fans_back"],"fan.cup.out":["fans_sad"],"fan.trophy":["night half hoist","fans_smoke"],
	"fan.missed":["","spot"],"fan.red":["","* half argue"],"fan.sub":["","tunnel half stare"],"fan.adored":["fans_flags","fans_seat self selfie"],"fan.unwanted":[""],"fan.absent":["","medical half hip"],
	"rival.lost":["","fans_worry"],"rival.won":[""],
	"press.goal":["match","stat"],"press.hattrick":["match"],"press.quiet":["* half stare","* half low"],"press.none":["ground"],"press.form":["stat"],"press.dry":["* half relief"],"press.table":["table"],"press.rumour":["train full dribble","* half stare"],
	"press.trophy":["night half hug"],"press.captain":["tunnel half mean captain"],"press.score":["score2"],"press.europe":["fans_flags"],
	"fan.nat.goal":["match","fans_flags","match"],"fan.nat.win":["fans_joy","fans_flags","fans_scarves","fans_smoke"],"fan.nat.loss":["fans_sad","","fans_worry"],"fan.nat.draw":["","fans_worry"],"fan.nat.on":["fans_joy","fans_flags","fans_smoke"],"fan.nat.out":["fans_sad","wet"],"fan.nat.title":["fans_smoke","fans_flags","fans_joy"],"fan.nat.debut":["match","fans_flags"],
	"press.nat":["score"],"press.nat.goal":["match","score"],"press.nat.debut":["match"],"press.nat.title":["night half hoist"],"press.nat.record":["match"],
	"club.win":["score"],"club.loss":["score"],"club.draw":["score"],"club.star":["star"],"club.wall":["star"],"club.trophy":["night half hoist"],"club.derby":["score"],"club.next":["next"],"club.train":["train full run+","train full dribble"],"club.shirt":["dressing"]
}

const POSTS := {
	# the weather
	"fan.snow":["Orange ball. ORANGE BALL. Best day of the season.","I can't feel my feet and I regret nothing.","Built a snowman in row twelve. It defends better than we did last year.","Shovelled the drive, then watched others play on worse.","{s} in the snow. This is why we have grandchildren to tell."],
	"fan.rain":["My programme is soup now. {s}.","Soaked to the bone. Would do it again on Saturday.","Row A is not a seat, it's a swimming lesson.","The ball stopped in a puddle and so did my heart."],
	"fan.fog":["I'm told it finished {s}. I'll have to believe it.","Paid for ninety minutes, saw about forty.","Somebody scored at the far end. Or it was a bird."],
	"fan.wind":["The goal kicks came back. I swear they came back.","Lost a hat, gained a scarf. {s}.","Every corner was a lottery ticket today."],
	"fan.heat":["Too hot to sing. Sang anyway.","Two drinks breaks and I needed three.","Respect to everybody who ran in that heat. I only sat."],
	"fan.cold":["Tea in both hands, no hands to clap.","Minus something. Four layers. Still here.","My scarf froze. {s}."],
	# supporters of the own club
	"fan.goal":["{p} again. I'm running out of ways to say it.","Tell me who else in this league scores that. I'll wait. {p}!","My dad just hugged a stranger. Thank you {p}.","{p} makes it look so easy it's almost rude.","Put {p} on the wall next to the legends. Too early? Don't care.","I had {p} to score. I always have {p} to score.","That finish from {p}. I've watched it nine times.","Whatever we pay {p}, it isn't enough."],
	"fan.clean":["Nothing. Got. Past. {p}.","Clean sheet for {p}. I'm framing the zero.","{p} has bought the goal and nobody else gets a key.","Another day, another zero. Thank you {p}.","My heart rate has halved since {p} is in goal."],
	"fan.saves":["{v} saves. {v}! {p} has more arms than the rest of us.","How did {p} get to that one? Somebody explain it to me slowly.","Without {p} that's a very long evening.","{p} and ten others today. Mostly {p}.","I shouted goal three times. {p} disagreed three times."],
	"fan.penalty":["{p} SAVES THE PENALTY. I'm on the table. The table is broken.","Penalty for {o}. {p} said no.","I couldn't watch. My sister told me. {p}!!!"],
	"fan.leaky":["{u} goals in one match. Nobody wants to be {p} tonight.","Was it {p}, was it the defence? Yes.","I love {p}, but the third one goes through my head again and again."],
	"fan.goal.lost":["{p} scores and we still lose. Story of my life.","At least {p} turned up.","One player ran for ten others today, and it was {p}.","Take {p} out of this team and we'd be playing for throw-ins."],
	"fan.brace":["TWO from {p}. I need to lie down.","{p} with the brace. My phone hasn't stopped.","Two goals and it could have been four. {p} is on another level.","I'm naming the dog {p}. It's decided."],
	"fan.hattrick":["HAT-TRICK {S}. Nobody talk to me until Tuesday.","{g} goals. {g}. In one match. {p} isn't real.","I was there when {p} scored {g}. I'll be telling my grandchildren.","The keeper is going to see {p} in his sleep."],
	"fan.assist":["Goals get the headlines. Look at the pass from {p} first.","{p} sees things the rest of us only see in the replay.","That ball from {p} deserves its own post.","Everybody claps the scorer. I'm clapping {p}."],
	"fan.great":["{r} for {p} today and I'd have given more.","{p} ran the whole match. Best player on the pitch by a mile.","If {p} plays like that every week we'll win something.","Quietly brilliant from {p}. My favourite kind."],
	"fan.bad":["Was {p} playing today? Genuine question.","Not {p}'s day. Happens to the best. Happens to me every Monday.","{p} looks tired. Give the legs a rest.","I love {p}, but that was hard to watch.","Bench for {p} next week? Asking for a friend. The friend is me."],
	"fan.win":["{s}! What a day to support {c}.","Three points, a pie and no rain. Perfect.","We won. The rest of the week can do what it likes.","{s} against {o}. I'll take that every single time.","I lost my voice and I'd do it again. {s}!"],
	"fan.draw":["A draw. My face right now: also a draw.","{s}. Could have won it, could have lost it, could have stayed at home.","One point is one point. I'm telling myself that.","Fair result, but I don't want fair. I want three points."],
	"fan.loss":["{s}. I'm turning my phone off.","We were second best everywhere today. {o} deserved it.","Losing to {o} ruins my weekend and the one after.","See you next week. Of course I will. I always do.","Same mistakes, different shirt. {s}."],
	"fan.rout":["{s}!!! Is this allowed?","Somebody check on the {o} fans. Actually, don't.","{s}. I've printed the table and framed it."],
	"fan.crushed":["{s}. I have no words. Well, I have some, but my mother reads this.","That was a disgrace. Sorry, but it was.","I left early and it still wasn't early enough. {s}."],
	"fan.derby.win":["{D} IS OURS. Good evening to everybody except them.","{D} won. Work on Monday is going to be wonderful.","I'd have given up my holiday for that win. {d}!"],
	"fan.derby.loss":["Lost {d}. I'm moving house.","{D} hurts more than anything. Ask me again in a month.","My neighbour supports them. My neighbour is singing. Pray for me."],
	"fan.cup":["We're still in the {t}. Dare to dream.","{t} night, {s}, legs like jelly. I love this club.","Next round of the {t}! Where are we going? Don't care, I'm going."],
	"fan.cup.out":["Out of the {t}. I'd already looked at hotels.","The {t} breaks my heart every single year."],
	"fan.trophy":["WE'VE WON THE {T}. I'm crying on a bus.","{t} WINNERS. Say it slowly. {c}. {t}. Winners.","I waited my whole life for this. {c}, I love you."],
	"fan.missed":["Everybody misses one, {p}. Head up.","Why does {p} take those? I'm calm. I'm perfectly calm."],
	"fan.red":["{p}. What was that? We needed you.","Red card for {p} and the match was gone. Learn from it."],
	"fan.sub":["Why was {p} on the bench? Explain it to me like I'm five.","{p} comes on and everything changes. Funny, that."],
	"fan.adored":["They've made a banner for {p}. I've seen grown men salute it.","Bought the shirt. Number {n}. Obviously.","If {p} ever leaves I'm leaving too.","Name a road after {p}. A long one."],
	"fan.unwanted":["I've tried to like {p}. I really have.","Every club has one player who divides the stand. Ours is {p}.","{p} needs a good month, and needs it soon."],
	"fan.absent":["We miss {p}. That's it, that's the post.","Get well soon {p}. The attack looks lost without you."],
	# other clubs' supporters
	"rival.lost":["{p} wouldn't get into our team. I'm lying. {p} would.","Fair play, {p} was too good for us today.","Whoever was marking {p}: we need to talk."],
	"rival.won":["{p}? Who's {p}? {s}.","All that talk about {p} and we had a quiet afternoon."],
	"rival.beaten":["{u} past {p} today. We could have had more.","{p}? Bend down, pick it up, repeat. {s}."],
	# media
	"press.clean":["{P} keeps {o} out. {c} finish {s}. Our rating: {r}.","A clean sheet for {P}. That makes {Z} this season.","{c} {s} {o}, and nothing behind {P}. Full report tonight."],
	"press.hands":["{v} saves by {P} as {c} finish {s} against {o}.","{c} {s} {o}. {P} had plenty to do: {v} saves, a rating of {r}.","The numbers on {P} this season: {Z} clean sheets, {V} saves."],
	"press.penalty":["{P} saves a penalty against {o}. {s} at the end.","From eleven metres there is no way past {P}. {c} finish {s}."],
	"press.goal":["{P} scores as {c} finish {s} against {o}. Our rating: {r}.","{c} {s} {o}: {p} decides it. Full report tonight.","The numbers on {p} this season: {G} goals, {A} assists.","{p} keeps {c} moving. {s} against {o}."],
	"press.hattrick":["{g} goals for {P} against {o}. A performance people will remember.","Hat-trick hero: {P} takes {o} apart."],
	"press.quiet":["{s} between {c} and {o}. A rating of {r} for {P} on a difficult day.","{o} find the answer to {P}. {s}.","Questions for {c} after {s} against {o}."],
	"press.none":["{c} finish {s} against {o} without {P}."],
	"press.form":["{P} has scored in {k} matches in a row. The record books are being dusted off.","Is anybody in better shape than {P}? {k} matches in a row with a goal."],
	"press.dry":["{k} matches without a goal for {P}. Patience, say the coaches.","What is missing from {P}'s game? Our analysis, tonight."],
	"press.table":["{x} lead the way after {w} rounds. {c} are {n}.","The table after {w} rounds: {x} on top, {c} {n}."],
	"press.rumour":["Clubs are asking about {P}. {c} are not answering the phone.","The window is open, and {P} is on more than one list."],
	# the national team, {c} is the country here
	"fan.nat.goal":["{p} scores for {c} and my whole street heard me.","A whole country has one favourite player tonight. {p}!","{p} in the shirt of {c}. Goosebumps, every time.","For ninety minutes nobody cares which club {p} plays for."],
	"fan.nat.win":["{c}! {s}! I'm hoarse and I'm happy.","{s} against {o}. The flag stays on the balcony.","Everybody at work will be tired and smiling tomorrow. {c}!","My grandmother knows the offside rule now. That's what {c} does to people."],
	"fan.nat.loss":["{s}. The whole country went quiet.","I'm not angry with {c}. I'm just going to sit here for a while.","{o} were better. There, I said it."],
	"fan.nat.draw":["{s} against {o}. My nerves aren't made for this.","A draw. We take it, we move on. {c}!"],
	"fan.nat.on":["WE'RE STILL IN THE {T}! I love everybody!","{c} are through. Cancel all my appointments.","Next round! I'm painting the car."],
	"fan.nat.out":["Out of the {t}. I had believed this time. I always believe.","Heads up, {c}. You made us dream for a while.","Taking the flag down. Slowly."],
	"fan.nat.title":["CHAMPIONS! {c}! I'm hugging a policeman!","I can tell my children where I was when {c} won the {t}.","{t} WINNERS. Us. Really us."],
	"fan.nat.debut":["First cap for {p}. Remember this day.","{p} sang the anthem louder than anybody. I like that."],
	"press.nat":["{t}: {c} {s} {o}.","{c} finish {s} against {o} in the {t}."],
	"press.nat.goal":["{P} scores for {c}. {s} against {o} in the {t}.","{c} can rely on {P}: {s} against {o}. That makes {G} international goals."],
	"press.nat.debut":["{P} makes a debut for {c} in the {t}. {s} against {o}."],
	"press.nat.title":["{c} are champions. {P} lifts the trophy of the {t}."],
	"press.nat.record":["History: {P} is the record scorer of {c} with {G} goals."],
	"press.trophy":["{c} win the {t}. {P} has another medal for the drawer.","The {t} goes to {c}. A deserved one."],
	"press.captain":["{P} leads {c} out as captain these days, and it shows."],
	"press.score":["Result of the round: {x} {s2} {y}.","Nobody saw that coming: {x} {s2} {y}.","{x} {s2} {y}. We had to read it twice."],
	"press.europe":["{t}: {x} are through.","{x} win the {t}. {y} were beaten in the final."],
	# the club
	"club.win":["Full time: {c} {s} {o}. Thank you for the noise.","That's the points. {s}.","Another win on the board. {s} against {o}."],
	"club.loss":["Full time: {s}. We go again.","Not our day. {s} against {o}. Thank you for travelling."],
	"club.draw":["Full time: {s} against {o}."],
	"club.star":["Player of the match, chosen by you: {P}.","{g} for {P} today. The match ball is on its way."],
	"club.wall":["Player of the match, chosen by you: {P}.","{v} saves by {P} today. Sleep well, all of you."],
	"club.trophy":["CHAMPIONS OF THE {T}. This one is for you.","It's coming home with us. {t} winners."],
	"club.derby":["{D}: {s}. Sleep well, everybody.","The city has spoken. {s}."],
	"club.next":["Next up: {h} against {v}. See you there.","Save the date: {h} v {v}, round {w}.","The next one is {h} v {v}. Bring your voice."],
	"club.train":["Back on the training pitch. Eyes on the next one.","Sun, cones and a lot of running. Just another day at the office.","Working on the small things. They decide the big ones."],
	"club.shirt":["The dressing room is ready. Are you?","Everything is in its place. A few hours to go."],
	# reactions to own posts
	"back.calm":["This is why we love {p}. Always about the team.","Class. Pure class."],
	"back.bold":["The confidence! Never change, {p}.","{p} said it so the rest of us don't have to."],
	"back.sharp":["Finally somebody says it.","Honest as ever. Respect, {p}."],
	"back.tease":["{o} fans in the replies are not taking this well.","Screenshot taken. For ever.","{p} woke up and chose trouble."]
}

const OWN := {
	"calm":["Thank you for the support today. You make the difference.","So proud of this group. We keep going.","Every one of us ran for the other. That's all I ever wanted.","Grateful. Rest now, work tomorrow."],
	"bold":["Told you.","Different day, same story.","Doing what I do.","They'll have to get used to it."],
	"sharp":["Good. Not perfect. We go again.","Better than last week. Still not where we have to be.","Results matter. The rest is noise.","I read everything. Keep it coming."],
	"sorry":["Not good enough today. I know it, you know it.","That one is on me. I'll put it right.","No excuses. Work tomorrow.","You paid to see more than that. Sorry."],
	"tease":["Quiet over there tonight?","Lovely place to visit. We'll come again.","Somebody check on our neighbours.","That one was for you. You know who you are."]
}

static func _fill(text: String, words: Dictionary) -> String:
	for key in words: text = text.replace("{%s}"%key,str(words[key]))
	return text

static func _dice(c, extra) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([c.season,c.week,c.club,c.squad()[9].name,extra])
	return rng

static func handle(rng: RandomNumberGenerator) -> String:
	return FIRST[rng.randi()%FIRST.size()]+"_"+LAST[rng.randi()%LAST.size()]+("" if rng.randf() < .35 else str(rng.randi_range(2,99)))

## One post at the top. heat 0 to 1 decides how many people like it.
static func add(c, life: Dictionary, by: String, name: String, text: String, heat := .4, mark := "", pic := {}, kind := "") -> void:
	var rng := _dice(c,[text,life.posts.size()])
	var reach: float = maxf(900,life.followers)*{"you":.11,"club":.05,"brand":.04,"press":.03,"fan":.008,"rival":.005}[by]
	life.posts.push_front({"by":by,"name":name,"text":text,"likes":maxi(3,int(reach*(.35+heat)*rng.randf_range(.5,1.5))),"season":c.season,"week":mini(c.week,c.rounds()),"mark":mark})
	if not pic.is_empty(): life.posts[0].pic = pic
	if kind != "": life.posts[0].kind = kind
	while life.posts.size() > KEEP: life.posts.pop_back()
	life.fresh = int(life.get("fresh",0))+int(by != "you")

## A line of a kind that has not been used for a while.
static func _say(c, life: Dictionary, kind: String, words: Dictionary, rng: RandomNumberGenerator, heat := .4) -> void:
	var rows: Array = POSTS[kind]
	var pick := -1
	var oldest := INF
	var start := rng.randi()%rows.size()
	for k in rows.size():
		var i := (start+k)%rows.size()
		var at: int = life.used.find(kind+str(i))	# the newest use is at the back
		if at < 0:
			pick = i
			break
		if at < oldest:
			oldest = at
			pick = i
	life.used.erase(kind+str(pick))
	life.used.append(kind+str(pick))
	if life.used.size() > 90: life.used.pop_front()
	var by := kind.get_slice(".",0)
	var name: String = {"press":MEDIA[rng.randi()%MEDIA.size()],"club":c.club}.get(by,"")
	if by in ["fan","rival","back"]: name = "@"+handle(rng)
	add(c,life,"fan" if by == "back" else by,name,_fill(rows[pick],words),heat,"own" if by in ["fan","club","back"] else "",_pic(c,kind,words,rng),kind)

static func after(c, life: Dictionary, facts: Dictionary) -> void:
	var p: Dictionary = c.squad()[9]
	var rng := _dice(c,["after",facts.opponent,facts.get("cup",false)])
	var gap: int = facts.gf-facts.ga
	var row: Dictionary = c.legacy.get("current",{}).get(p.id,{})
	var score := "%d–%d"%[facts.gf,facts.ga]
	var words := {"p":surname(p.name),"P":p.name,"S":surname(p.name).to_upper(),"c":c.club,"o":facts.opponent,"s":score,"g":facts.goals,"a":facts.assists,"r":"%.1f"%facts.rating,
		"d":facts.get("derby_name","the derby"),"D":str(facts.get("derby_name","The derby")).left(1).to_upper()+str(facts.get("derby_name","The derby")).substr(1),"t":facts.get("cup_name",""),"T":str(facts.get("cup_name","")).to_upper(),"n":p.get("shirt",p.get("number",10)),
		"G":c.season_goals,"A":c.season_assists,"k":0}
	var hands: bool = facts.get("keeper",false)
	if hands: words.merge({"v":facts.saves,"u":facts.conceded,"z":facts.clean,"Z":c.Keeper.book(c).year.clean,"V":c.Keeper.book(c).year.saves})
	var there: bool = facts.minutes > 0
	var kinds := []	# [kind, heat], the least important first so that the best ends on top
	# The rest of the league.
	if not facts.get("cup",false):
		var best := []
		for i in range(c.archive.size()-1,-1,-1):
			var g: Array = c.archive[i]
			if g[0] != c.season or g[1] != c.week: break
			if c.club_id in [g[2],g[3]]: continue
			if best.is_empty() or absi(g[4]-g[5]) > absi(best[4]-best[5]): best = g
		if not best.is_empty() and absi(best[4]-best[5]) >= 4:
			var flip: bool = best[5] > best[4]
			_say(c,life,"press.score",words.merged({"x":c.CLUBS[best[3 if flip else 2]],"y":c.CLUBS[best[2 if flip else 3]],"s2":"%d–%d"%([best[5],best[4]] if flip else [best[4],best[5]])}),rng,.3)
		if c.week%5 == 0:
			var table: Array = c.standings()
			var spot: int = table.find_custom(func(r): return r.name == c.club)+1
			_say(c,life,"press.table",words.merged({"x":table[0].name,"w":c.week,"n":"on top as well" if spot == 1 else preload("res://career/tournaments.gd")._nth(spot)}) if spot > 1 else words.merged({"x":c.club,"w":c.week,"n":"the team to beat"}),rng,.3)
	if there and c.offers.size() > 0 and rng.randf() < .4: kinds.append(["press.rumour",.6])
	if gap < 0 and there and facts.goals == 0 and rng.randf() < .35: kinds.append(["rival.beaten" if hands else "rival.won",.3])
	elif gap > 0 and facts.goals > 0 and rng.randf() < .45: kinds.append(["rival.lost",.4])
	if facts.get("derby",false) and gap != 0: kinds.append(["fan.derby.win" if gap > 0 else "fan.derby.loss",.8])
	elif facts.get("won_cup",false): kinds.append(["fan.trophy",1.0])
	elif facts.get("cup",false) and facts.get("over",false): kinds.append(["fan.cup" if facts.get("won",false) else "fan.cup.out",.5])
	elif absi(gap) >= 4: kinds.append(["fan.rout" if gap > 0 else "fan.crushed",.7])
	elif rng.randf() < .7: kinds.append(["fan.win" if gap > 0 else "fan.draw" if gap == 0 else "fan.loss",.4])
	if there:
		if row.get("streak",0) >= 4 and facts.goals > 0:
			words.k = row.streak
			kinds.append(["press.form",.7])
		elif hands: kinds.append(["press.penalty" if facts.pen_saves > 0 else "press.clean" if facts.clean else "press.hands" if facts.saves >= 2 else "press.quiet",.5])
		elif facts.goals > 0: kinds.append(["press.hattrick" if facts.goals >= 3 else "press.goal",.6])
		else: kinds.append(["press.quiet",.3])
		if life.fans >= 80 and rng.randf() < .35: kinds.append(["fan.adored",.8])
		elif life.fans < 22 and rng.randf() < .35: kinds.append(["fan.unwanted",.5])
		if captain_line(c) and rng.randf() < .12: kinds.append(["press.captain",.5])
		if facts.get("red",false): kinds.append(["fan.red",.7])
		elif facts.get("missed",false): kinds.append(["fan.missed",.6])
		elif hands:
			if facts.pen_saves > 0: kinds.append(["fan.penalty",1.0])
			elif facts.clean: kinds.append(["fan.clean",.7])
			elif facts.saves >= 5 and facts.rating >= 6.4: kinds.append(["fan.saves",.7])
			elif facts.conceded >= 3: kinds.append(["fan.leaky",.5])
			elif facts.rating < 5.9: kinds.append(["fan.bad",.4])
		elif facts.goals >= 3: kinds.append(["fan.hattrick",1.0])
		elif facts.goals == 2: kinds.append(["fan.brace",.8])
		elif facts.goals == 1: kinds.append(["fan.goal" if gap >= 0 else "fan.goal.lost",.6])
		elif facts.assists > 0: kinds.append(["fan.assist",.5])
		elif facts.rating >= 7.4: kinds.append(["fan.great",.5])
		elif facts.rating < 5.9: kinds.append(["fan.bad",.4])
		elif facts.minutes < 45 and rng.randf() < .5: kinds.append(["fan.sub",.3])
	else: kinds.append(["fan.absent" if c.Medical.out(p) else "press.none",.3])
	if facts.get("won_cup",false): kinds.append(["press.trophy",.9])
	kinds.append(["club.trophy" if facts.get("won_cup",false) else "club.derby" if facts.get("derby",false) and gap > 0 else "club.wall" if there and hands and facts.get("best",false) and gap >= 0 else "club.star" if there and (facts.goals >= 2 or facts.get("best",false)) and gap >= 0 else "club.win" if gap > 0 else "club.draw" if gap == 0 else "club.loss",.6])
	if not facts.get("cup",false) and Climate.real:
		var sky := Climate.talk(Climate.of_match(c,{}))
		if sky != "" and rng.randf() < (.9 if sky == "snow" else .55): kinds.insert(0,["fan."+sky,.35])
	for item in kinds: _say(c,life,item[0],words,rng,item[1])
	if c.week < c.rounds() and not facts.get("cup",false):
		# The club looks ahead.
		var pair: Array = []
		for g in c.fixtures(c.week+1): if c.club_id in g: pair = g
		if pair.size() and rng.randf() < .55: _say(c,life,"club.next",words.merged({"h":c.CLUBS[pair[0]],"v":c.CLUBS[pair[1]],"w":c.week+1},true),rng,.35)
		elif rng.randf() < .5: _say(c,life,["club.train","club.shirt"][rng.randi()%2],words,rng,.3)

## After a match for the country. `line` is the one that is kept in the record.
static func nation(c, life: Dictionary, line: Dictionary, name: String, record: bool) -> void:
	var p: Dictionary = c.squad()[9]
	var rng := _dice(c,["nation",line.opponent,line.week])
	var words := {"p":surname(p.name),"P":p.name,"S":surname(p.name).to_upper(),"c":p.nation,"nation":p.nation,"o":line.opponent,"s":"%d–%d"%[line.gf,line.ga],"g":line.goals,"a":line.assists,"r":"%.1f"%line.rating,"t":name,"T":name.to_upper(),"G":p.get("international_goals",0),"A":p.get("international_assists",0),"k":0}
	var gap: int = line.gf-line.ga
	var over: bool = line.get("over",false)
	_say(c,life,"fan.nat.title" if line.get("title",false) else ("fan.nat.on" if line.won else "fan.nat.out") if over else "fan.nat.win" if gap > 0 else "fan.nat.draw" if gap == 0 else "fan.nat.loss",words,rng,.9 if over else .5)
	if line.goals > 0: _say(c,life,"fan.nat.goal",words,rng,.7)
	_say(c,life,"press.nat.title" if line.get("title",false) else "press.nat.debut" if p.caps == 1 else "press.nat.goal" if line.goals > 0 else "press.nat",words,rng,.5)
	if p.caps == 1: _say(c,life,"fan.nat.debut",words,rng,.6)
	if record: _say(c,life,"press.nat.record",words,rng,1.0)

## The picture of a post as a small dictionary, or {}.
static func _pic(c, kind: String, words: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var rows: Array = PICS.get(kind,[""])
	var what: String = rows[rng.randi()%rows.size()]
	match what:
		"": return {}
		"score": return {"k":"score","c":words.get("nation",c.club),"o":words.o,"s":words.s,"t":words.t}
		"score2": return {"k":"score","c":words.x,"o":words.y,"s":words.s2,"t":""}
		"star": return {"k":"star","r":words.r,"g":words.g,"a":words.a}.merged({"v":words.v,"z":words.z,"n":words.u} if words.has("v") else {})
		"stat": return {"k":"stat","g":words.G,"a":words.A,"r":words.r,"n":words.k}.merged({"v":words.V,"z":words.Z} if words.has("v") else {})
		"next": return {"k":"next","c":words.h,"o":words.v,"w":words.w}
		"table":
			var top: Array = c.standings()
			var me: int = top.find_custom(func(r): return r.name == c.club)
			var list := []
			for i in top.size(): if i < 4 or i == me and me >= 4 or i == 4 and me < 4: list.append([i+1,top[i].name,top[i].pts])
			return {"k":"table","rows":list.slice(0,5)}
		"match": return {"k":"match","s":"* half fists" if words.g > 0 else "* full run"}.merged({"c":words.nation} if words.has("nation") else {})
	return {"k":"scene","s":what,"c":words.nation} if words.has("nation") else {"k":"scene","s":what}

## Photographs of the match that was just played go to the posts that wait for one.
static func illustrate(c, rows: Array, season: int, week: int) -> void:
	if not c.squad()[9].get("life") is Dictionary: return
	var name: String = c.squad()[9].name
	var mine := rows.filter(func(r): return r.get("name","") == name)
	mine.sort_custom(func(a,b): return a.weight > b.weight)
	var n := 0
	for post in c.squad()[9].life.posts:
		if post.season != season or post.week != week or post.get("pic",{}).get("k","") != "match" or post.pic.has("f"): continue
		if n >= mine.size(): break
		post.pic.f = mine[n].file
		n += 1

## The person behind a name in the feed. Always the same one.
static func person(name: String) -> Dictionary:
	var id := absi(hash(name))
	return {"id":100000+id%800000,"spectator":true,"number":5,"age":19+id%38,"face":[0,4,3,0,5,2,6,0][id%8],"weight_kg":64+id%34,"height_cm":166+id%24}

const REACT := {
	"good":["Read it twice. Still smiling.","This is why I get up on Sundays.","Framing this one.","I was there. I will always have been there.","More of this, please. Every week.","Told everybody at work about it."],
	"bad":["I'll skip the pictures, thanks.","Hurts to read. Hurt more to watch.","Next week. It's always next week.","Reading this with one eye closed."],
	"calm":["Good read.","Interesting. Let's see.","Didn't have that on my list.","Now it gets exciting.","Can't wait."],
	"player":["{p} deserves every word.","Give {p} the pen, the ball and the keys to the city.","{p}! That's it, that's the comment.","My kid wants the {p} haircut now."],
	"club":["{c} are fun to watch right now.","Nobody talks about {c} enough.","Respect, {c}."]
}

## What a supporter writes under a story.
static func reaction(c, facts: Dictionary, rng: RandomNumberGenerator) -> String:
	var ours: bool = facts.get("c","") == c.club
	var kind: String = facts.kind
	var group := "calm"
	if kind in ["report_loss","cuplost","cupout","derby_loss","crisis","injured","banned","decaptain"]: group = "bad"
	elif not ours: group = "club" if rng.randf() < .5 else "calm"
	elif facts.get("p","") != "" and rng.randf() < .45: group = "player"
	elif kind in ["report_win","hattrick","cupwin","champion","cupnext","derby_win","derby_goal","streak","milestone","opener","run","captain","giving"]: group = "good"
	var rows: Array = REACT[group]
	return rows[rng.randi()%rows.size()].replace("{p}",surname(facts.get("p",""))).replace("{c}",facts.get("c",c.club))

const REPLY := {
	"up":["YES!","Look at that picture.","Goosebumps.","Best club in the world, don't @ me.","My wallpaper from today on.","Love this.","That smile says everything.","I've been smiling since the whistle.","Somebody print this in A1.","What a time to support this club."],
	"down":["Not today.","I can't look.","We'll be back.","Heads up. All of you.","Chin up, we've seen worse. I was there in the rain.","Pain."],
	"selfie":["Great seat!","Which block are you in?","That scarf is older than me.","You were on TV!","See you at the next one."],
	"rival":["Enjoy it while it lasts.","We'll see you in the return match.","Lucky. Again."],
	"fact":["The numbers don't lie.","Mad season.","Source: my own eyes.","I need this on a shirt.","Now do the one from last year."],
	"star":["What a player.","How is {p} this calm?","One of our own, no matter where from.","Captain of my heart.","Never leave, please."],
	"own.calm":["Class act.","Thank YOU.","This is what the shirt is about."],"own.bold":["Haha, love it.","Talk is cheap. Oh wait, you scored.","The confidence!"],"own.sharp":["Respect for saying it.","Honest. I like that.","Now show it on the pitch."],"own.tease":["OH NO YOU DIDN'T.","The neighbours are typing...","Screenshot saved."]
}

## Comments under a post, always the same for the same post.
static func replies(c, post: Dictionary, count := 5) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([post.text,post.season,post.week,"replies"])
	var kind: String = post.get("kind","")
	var pools: Array = ["up","fact"]
	if post.by == "you": pools = ["own."+post.get("tone","calm"),"star","star"]
	elif kind.contains("loss") or kind.contains("out") or kind in ["fan.crushed","fan.bad","fan.red","fan.missed","fan.goal.lost","press.quiet","press.dry","fan.absent"]: pools = ["down","down","rival"]
	elif post.get("pic",{}).get("s","").contains("selfie"): pools = ["selfie","selfie","up"]
	elif post.by == "press": pools = ["fact","star","up"]
	elif kind in ["club.star","fan.adored","fan.great","fan.goal","fan.brace","fan.hattrick"]: pools = ["star","up","up"]
	var out := []
	var used := []
	var guard := 0
	while out.size() < count and guard < 40:
		guard += 1
		var rows: Array = REPLY[pools[rng.randi()%pools.size()]]
		var line: String = rows[rng.randi()%rows.size()].replace("{p}",surname(c.squad()[9].name))
		if line in used: continue
		used.append(line)
		out.append({"name":"@"+handle(rng),"text":line,"likes":maxi(1,int(post.likes*rng.randf_range(.001,.03)))})
	return out

## Words everybody uses this week.
static func trends(c) -> Array:
	var life: Dictionary = c.squad()[9].life
	var last: Dictionary = life.get("last",{})
	var tight := func(words: String) -> String: return "#"+"".join(Array(words.replace(".","").replace("&","and").split(" ",false)).map(func(w): return w.left(1).to_upper()+w.substr(1)))
	var out := [[tight.call(c.club),life.followers*.031]]
	if last.get("derby",false): out.push_front([tight.call(last.derby_name.trim_prefix("the ")),life.followers*.06])
	if last.get("goals",0) >= 3: out.push_front(["#Hattrick",life.followers*.052])
	if last.get("best",false): out.append(["#PlayerOfTheMatch",life.followers*.022])
	if last.get("cup",false): out.append([tight.call(last.get("cup_name","Cup")),life.followers*.027])
	out.append([tight.call(surname(c.squad()[9].name)),life.followers*.019])
	if c.week <= c.rounds(): out.append(["#Round%d"%c.week,life.followers*.012+4000])
	out.append(["#Matchday",life.followers*.008+3000])
	return out.slice(0,5)

static func surname(name: String) -> String:
	var words := name.split(" ",false)
	return name if words.size() < 2 else " ".join(words.slice(1))

static func captain_line(c) -> bool: return c.squad()[9].get("captain",-1) == c.kit_id(c.club_id)

static func bought(c, life: Dictionary, id: String) -> void:
	var p: Dictionary = c.squad()[9]
	var line: String = {"car":"Seen at the training ground this morning: {P} and a very loud car.","flat":"{P} is said to have moved to the city centre.","house":"{P} has bought a house by the water, neighbours say.",
		"pitch":"Children in the home town of {P} have a new pitch. No press was invited. We heard anyway.","school":"{P} opens a football school. Two hundred places, no fees."}.get(id,"")
	if line != "": add(c,life,"press",MEDIA[_dice(c,id).randi()%MEDIA.size()],_fill(line,{"P":p.name}),.9 if id in ["pitch","school"] else .5,"",{"k":"scene","s":"train half thumb" if id in ["pitch","school"] else "train half smile"})

## What the player may post this round, one of three or four.
static func drafts(c) -> Array:
	var life: Dictionary = c.squad()[9].life
	var rng := _dice(c,"draft")
	var out := []
	var last: Dictionary = life.get("last",{})
	for tone in ["calm","bold","sharp"]+(["tease"] if last.get("derby",false) and last.get("gf",0) > last.get("ga",0) else []):
		var kind: String = "sorry" if tone == "sharp" and last.get("minutes",0) > 0 and (last.gf < last.ga or last.rating < 6.0) else tone
		if tone == "bold" and last.get("gf",0) < last.get("ga",0): out.append({"tone":tone,"text":["Write us off. Please. It helps.","They'll hear from us again.","One bad night. Ask me in May."][rng.randi()%3]})
		else: out.append({"tone":tone,"text":OWN[kind][rng.randi()%OWN[kind].size()]})
	return out

static func posted(c) -> bool: return c.squad()[9].life.get("spoke","") == str([c.season,c.week])

static func post(c, index: int, pic := {}) -> Dictionary:
	var life: Dictionary = c.squad()[9].life
	var list := drafts(c)
	if posted(c) or index not in range(list.size()): return {}
	life.spoke = str([c.season,c.week])
	var item: Dictionary = list[index]
	var by: Dictionary = {"calm":{"fans":1.0,"mates":1.0},"bold":{"fans":1.5,"press":1.5,"mates":-.5},"sharp":{"press":2.0,"fans":.5,"mates":-.5},"tease":{"fans":3.0,"press":2.0,"trust":-1}}[item.tone]
	var done: Dictionary = preload("res://career/life.gd").shift(c,by,"Your post")
	var last: Dictionary = life.get("last",{})
	add(c,life,"you",c.squad()[9].name,item.text,.7 if pic.is_empty() else .95,"",pic,"")
	life.posts[0].tone = item.tone
	_say(c,life,"back."+item.tone,{"p":surname(c.squad()[9].name),"P":c.squad()[9].name,"o":last.get("opponent","their")},_dice(c,"reply"),.4)
	c._save()
	return done

extends RefCounted
## Colours for each league and tournament. ui/style.gd turns the panel colour into
## the hue of the page and the highlight into its accent. SHOWS below says how a match looks
## on screen. The last number of a palette is not used any more.

# Original broadcast palettes. Base, panel, highlight, secondary and layout.
const PALETTES = {
	"en.1":"260937 4c136d 42ffbc ff428b 0",
	"en.2":"091d4c 193c78 ffffff e93254 2",
	"de.1":"201621 8e102b fff4ed ee1743 1",
	"es.1":"23152b 53263d ff927c fc473c 2",
	"fr.1":"081c40 143072 eaff35 286aff 3",
	"it.1":"021b46 063993 72efff 1475ff 0",
	"nl.1":"180f42 332080 ffb460 ff6519 3",
	"pt.1":"06282b 0f4a47 fffa66 19bf88 1",
	"br.1":"073438 086755 ffe45b 11b875 2",
	"be.1":"201c2b 433445 ffc350 ce3352 1",
	"sco.1":"091b38 153961 90deff f7a433 0",
	"at.1":"32121a 721c31 ffdadb f43649 3",
	"gr.1":"0d1e43 194982 a1f0ff 3995f3 2",
	"tr.1":"301125 721533 ffdf87 ef2646 0",
	"at.2":"321b22 673c45 f7daac cb5c4d 1",
	"en.4":"0e2044 163b66 81ffbc 15ba9e 3",
	"ar.1":"0d203a 14476b a6eaff f5bb43 1",
	"jp.1":"101c29 293644 ffefdb f93652 3",
	"co.1":"132044 263580 ffea43 ff643b 2",
	"cn.1":"3b1520 782434 ffdb76 f96535 1",
	"mx.1":"102335 114539 9ef37c e93750 0",
	"ma.1":"192824 145239 f9df8d d53143 2",
	"dz.1":"052e2e 036348 e3ffcd ee4446 3",
	"eg.1":"291421 5f2230 ffc66e d52a38 1"
}

## How each competition presents a match: the build of the scoreboard and which of two
## versions (ui/scorebug.gd), the shape of all plates (Style.form), how a goal is shown there,
## and what it tells between the attacks. No two leagues share build and version.
const SHOWS = {
	"en.1":"ribbon 0 0 0 shots,wide,xg,goal","en.2":"tower 1 2 1 possession,fouls,goal","en.4":"line 0 0 2 shots,headers,sky",
	"de.1":"tower 0 2 3 xg,tackles,goal","es.1":"split 0 1 0 possession,wide,passes,goal","fr.1":"pill 0 3 1 target,interceptions,sky",
	"it.1":"ticket 0 4 2 tackles,accuracy,goal","nl.1":"stack 0 5 3 passes,possession,target","pt.1":"pennant 0 4 1 shots,wide,possession,sky",
	"br.1":"block 0 3 3 shots,target,sky","be.1":"stair 0 0 0 xg,passes,goal","sco.1":"stack 1 4 2 headers,shots,sky",
	"at.1":"ticket 1 1 0 tackles,shots,sky","at.2":"gem 1 2 1 fouls,shots,goal","gr.1":"line 1 2 0 possession,saves,goal",
	"tr.1":"pennant 1 0 3 shots,fouls,goal","ar.1":"gem 0 1 2 fouls,possession,goal","jp.1":"pill 1 3 0 accuracy,passes,target",
	"co.1":"stair 1 5 1 target,tackles,sky","cn.1":"split 1 4 2 possession,shots,goal","mx.1":"block 1 0 0 shots,saves,goal",
	"ma.1":"ribbon 1 1 3 interceptions,shots,sky","dz.1":"wide 1 2 1 possession,tackles,goal","eg.1":"island 1 5 2 shots,accuracy,goal",
	"Champions League":"island 0 0 1 xg,possession,wide,goal","Europa League":"split 0 0 3 shots,interceptions,goal","Copa Libertadores":"block 0 4 2 fouls,shots,goal",
	"CAF Champions League":"stack 0 2 1 shots,tackles,sky","AFC Champions League":"pill 0 3 2 passes,target,goal",
	"World Cup":"wide 0 2 2 possession,xg,wide,goal","European Championship":"wide 1 3 1 passes,shots,goal","Copa América":"split 1 1 0 fouls,target,goal",
	"Africa Cup of Nations":"block 1 5 1 shots,headers,sky","Asian Cup":"gem 0 3 3 accuracy,shots,goal","Gold Cup":"ticket 1 4 1 shots,possession,sky",
	"Olympic Football Tournament":"ticket 0 2 0 possession,target,sky","UEFA Youth League":"island 1 0 0 shots,passes,goal"
}
const BUILDS = ["ribbon","tower","split","pill","ticket","stack","pennant","block","line","stair","gem","island","wide"]

## Everything else gets a combination of its own from its name.
static func show(key: String) -> Dictionary:
	var row: String = SHOWS.get(key,"")
	if row == "":
		var n := absi(key.hash())
		row = "%s %d %d %d %s"%[BUILDS[n%BUILDS.size()],n/13%2,n/29%6,n/181%4,["shots,possession,goal","target,passes,sky","xg,fouls,goal","possession,tackles,goal"][n/733%4]]
	if key in ["","classics","contest"]: row = "ribbon 0 0 0 shots,possession,goal"
	var part := row.split(" ")
	return {"build":part[0],"version":int(part[1]),"form":int(part[2]),"cheer":int(part[3]),"facts":Array(part[4].split(","))}

const CUPS = {
	"U18 friendly":"0b213e 164968 5cffe0 507dff 3",
	"Africa Cup of Nations":"06251f 075844 ffce51 e94030 0",
	"Champions League":"080d3d 162b95 8cfaff 6752ff 2",
	"Europa League":"1c1208 5a2a08 ffb35c ff5a1f 1",
	"Copa Libertadores":"0c2416 14503a ffdf7a e0483a 3",
	"CAF Champions League":"12241c 1e4a30 ffd45c 2fb56a 0",
	"AFC Champions League":"0a1f3a 123f6e 9af0e6 f0b33c 1",
	"World Cup":"26152a 52233b ffdb89 c69245 2",
	"European Championship":"0d205b 0a43a3 acffda fc4643 1",
	"Copa América":"131d45 253c84 a2eaff d33249 3",
	"Asian Cup":"281837 5c2860 ffcbda e75c43 1",
	"Gold Cup":"17182c 3c3449 ffde76 d79427 3",
	"UEFA Youth League":"061b33 0a3f63 7dffd8 2f8fff 2","U20 Copa Libertadores":"0a2a1c 126345 c8ff7a ff6a3a 3","CAF Youth Champions League":"16281a 28603a ffe066 3fd07a 0","AFC Youth Champions League":"0b2340 1a4d7f 8ff3ff ff9f4a 1",
	"Youth Intercontinental Cup":"14142e 35356b ffe28a 7a8bff 2","Youth Cup":"2a1020 6b1f45 ffb3d1 ff4f7a 0","Riviera Youth Cup":"06283a 0b5f7d fff08a ff7f5a 1","Under-21 League":"1a1d2b 3a4160 9dff8a 5a8dff 3",
	"U18 World Cup":"2a1236 5b2470 ffd96b ff5fa2 2","U21 World Cup":"0f1d44 1f3f8a ffd96b 3fc9ff 2","U18 European Championship":"0a1f4f 123f9a b6ff8a ff5a5a 1","U21 European Championship":"08243f 0c5688 9ff3ff ffb03a 1",
	"U18 Copa América":"10264a 1f4a86 ffef8a 38c8ff 3","U21 Copa América":"132045 27408f a8f0ff ff4a5f 3","U18 Africa Cup of Nations":"0a2a18 0f6338 ffd94a ff5a3a 0","U21 Africa Cup of Nations":"2a1a08 6e4410 ffe27a 2fc46a 0",
	"U18 Gold Cup":"1c1a2e 453e63 ffe58a ff9a3a 3","U21 Gold Cup":"221a10 5c4520 ffe58a 58b6ff 3","U18 Asian Cup":"2b1530 653072 ffd2f0 5ad0ff 1","U21 Asian Cup":"10243c 1f5478 bff5ff ff7a5a 1",
	"UEFA Nations League":"10163a 28408c 9fe3ff ff4f8b 2","African Nations League":"12301a 1f6a37 ffd447 ff6b3a 0","AFC Nations League":"2a1230 6a2a62 ffd0ea 57d2ff 1","CONCACAF Nations League":"101f33 23507a ffcf5a 4fd6a0 3",
	"World Cup qualifying, Europe":"1c1030 432a6b ffdb89 6fb4ff 1","World Cup qualifying, South America":"1c1a12 4c3f1e ffdb89 4fc3ff 3","World Cup qualifying, Africa":"1a1a0e 47401a ffdb89 47c46b 0","World Cup qualifying, Asia":"260f1c 5d2743 ffdb89 ff7a6a 1","World Cup qualifying, North America":"12182c 2f3a63 ffdb89 ff8f4a 3",
	"European Championship qualifying":"0a1a48 103a86 acffda ff7a78 1","Africa Cup of Nations qualifying":"082016 0a4a37 ffce51 f0683a 0","International friendlies":"14202e 2c4560 d7f0ff 8bd17c 0",
	"Olympic Football Tournament":"0b1f3f 154a8f ffffff ffc23a 2","Toulon Tournament":"0d1c45 1d3f96 ff8a8a ffffff 1","U21 Finalissima":"1a0f2c 47246e ffe9a8 b48aff 2"
}

static func tournament(key):
	return palette(key,key.to_upper(),CUPS[key])

static func resolve(a):
	if is_instance_valid(a.game) and a.cup_fixture.has("open"): return a.cup_fixture.brand
	if is_instance_valid(a.game) and a.cup_fixture.get("young","") in CUPS:
		var look = tournament(a.cup_fixture.young)
		look.title = a.cup_fixture.key.to_upper()
		return look
	if is_instance_valid(a.game) and a.cup_fixture.get("key","") in CUPS:
		return tournament(a.cup_fixture.key)
	if is_instance_valid(a.game) and not a.cup_fixture.is_empty() and a.cup_fixture.get("key","")==a.career.competition_key:
		# The cup of a country: colours of its league, a cup as its sign and a board of its own.
		var own = palette(a.career.competition_key,"NATIONAL CUP",PALETTES[a.career.competition_key]) if PALETTES.has(a.career.competition_key) else {}
		if not own.is_empty(): return own.merged(show("cup of "+own.key).merged({"mark":["shield","cup"]}),true)
	var u = a.career.Universe
	var id = a.career.league_id
	if is_instance_valid(a.game) and a.game.mode=="quick":
		id = u.locate(a.match_ids[0])
	if id<3 or id>=u.ids.size(): return {}
	var key = u.ids[id]
	return palette(key,u.titles[id].to_upper(),PALETTES[key])

static func palette(key,title,values):
	var t = values.split(" ")
	return {"key":key,"title":title,"base":Color(t[0]),"panel":Color(t[1]),
		"accent":Color(t[2]),"stripe":Color(t[3])}.merged(show(key))

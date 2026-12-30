extends RefCounted
## Colours for each league and tournament. ui/style.gd turns the panel colour into
## the hue of the page and the highlight into its accent. The last number picks
## the layout of the score display in ui/matchday.gd.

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
		"accent":Color(t[2]),"stripe":Color(t[3]),"layout":int(t[4])}

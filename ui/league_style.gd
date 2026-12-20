extends RefCounted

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
	"World Cup":"26152a 52233b ffdb89 c69245 2",
	"European Championship":"0d205b 0a43a3 acffda fc4643 1",
	"Copa América":"131d45 253c84 a2eaff d33249 3",
	"Asian Cup":"281837 5c2860 ffcbda e75c43 1",
	"Gold Cup":"17182c 3c3449 ffde76 d79427 3"
}

static func tournament(key):
	return palette(key,key.to_upper(),CUPS[key])

static func resolve(a):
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

static func broadcast(a):
	var t = a.brand
	var mode = t.get("layout",0)
	var base = t.get("base",a.INK)
	var light = t.get("accent",a.LIME)
	var stripe = t.get("stripe",a.BLUE)
	var panel = t.get("panel",a.PANEL)
	var banner = t.get("title","EXHIBITION")
	if not a.cup_fixture.is_empty():
		banner = "NATIONAL CUP" if a.cup_fixture.key==a.career.competition_key else a.cup_fixture.key.to_upper()
	var codes = a.score_codes(a.home_name,a.rival)
	var national = a.cup_fixture.has("country")
	if national: codes = [a.Kits.NATIONAL[a.home_name].left(3),a.Kits.NATIONAL[a.rival].left(3)]
	var center = 960 if mode==2 else 298 if mode==0 else 370
	var y = 89 if mode in [1,3] else 54
	var width = 152
	var wing = 162
	var left = center-width/2-wing
	var right = center+width/2
	var total = wing*2+width
	a.rect(left,y,total,62,base)
	a.rect(center-width/2,y,width,62,light if mode!=1 else stripe)
	a.score = a.home.type(a,"",center-width/2,y+2,38,width,a.PAPER if mode==1 else base,true,HORIZONTAL_ALIGNMENT_CENTER)
	for i in 2:
		var x = left if i==0 else right
		var shift = 24 if i==0 else -24
		a.rect(x,y+57,wing,5,a.game.kits[i].shirt)
		a.home.type(a,codes[i],x+shift,y+4,33,wing,a.PAPER,true,HORIZONTAL_ALIGNMENT_CENTER)
		a.team_mark(i,x+(10 if i==0 else 106),7+y,44)
	var tx = center-66
	var ty = y+62
	var by = y-36
	var bx = left
	var bw = total
	match mode:
		0:
			tx = left
			bx+=132
			bw-=132
			by = ty
		1:
			tx = left-72
			ty = y-36
			bx = tx+132
			bw = total-60
		2:
			bx = left
			bw = total
			by = y+62
			ty = by+37
		3:
			tx = left+total
			ty = y+12
	a.rect(bx,by,bw,37,panel)
	a.rect(bx,by,7,37,stripe)
	a.home.type(a,banner,bx+9,by+2,21,bw-14,a.PAPER,true,HORIZONTAL_ALIGNMENT_CENTER)
	a.rect(tx,ty,132,37,light if mode in [1,3] else base)
	a.clock_label = a.home.type(a,"",tx,ty,25,132,base if mode in [1,3] else light,true,HORIZONTAL_ALIGNMENT_CENTER)

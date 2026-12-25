extends RefCounted
## The trophy cabinet: every trophy and personal prize of a career on glass
## shelves, turning in the light, with the story of each one beside it.

const Style = preload("res://ui/style.gd")
const Trophy = preload("res://world/trophy.gd")
const Tour = preload("res://career/tournaments.gd")
const WHITE = Style.WHITE
const SOFT = Style.SOFT
const GOLD = Style.GOLD
const PAGE = 8
const PRIZE_KIND = ["award","award","boot","award","glove"]
static var LIME: Color:
	get: return Style.LIME

## Trophies of one name stand together: {name, kind, rows}.
static func collection(c) -> Array:
	var out := []
	var rows: Array = Tour.honours(c)
	if c.mode=="player":
		for year in c.legacy.get("honours",[]):
			# Seasons since 0.26.0 have the real awards of the league instead.
			if c.legacy.get("nights",{}).get(year.season,{}).has("league"): continue
			for i in year.awards.size():
				if not year.awards[i].is_empty() and year.awards[i][0].id==c.squad()[9].id:
					rows.append({"name":c.Legacy.PRIZES[i],"kind":PRIZE_KIND[i],"season":year.season,"club":year.awards[i][0].club,"note":"%s"%["%.1f points"%year.awards[i][0].value if i<2 else "%d %s"%[year.awards[i][0].value,["goals","assists","clean sheets"][i-2]]],"personal":true})
	rows.append_array(preload("res://career/awards.gd").honours(c))
	for row in rows:
		var at := out.find_custom(func(item): return item.name==row.name)
		if at<0: out.append({"name":row.name,"short":row.get("short",row.name),"kind":row.kind,"rows":[row]})
		else: out[at].rows.append(row)
	const RANK := ["ball","orb","figure","amphora","crown","boy","World Cup","Champions League","league","nations","Copa Libertadores","Europa League","CAF Champions League","AFC Champions League","cup","youth","statue","star","young","boot","cannon","loving","silver_ball","striker","glove","maker","africa","tower","foot","goal","plate","shirt","coach","shield","award"]
	out.sort_custom(func(a,b): return RANK.find(a.kind)<RANK.find(b.kind) if a.kind!=b.kind else a.rows.size()>b.rows.size())
	return out

func show(a, page := 0) -> void:
	var c = a.career
	var items := collection(c)
	if items.is_empty():
		a.panel(94,272,1732,676)
		a.paint(94,272,1732,676,func(s):
			for i in 3: Style.slab(s,Rect2(266+i*400,360,400,6),Color(Style.LINE,.35))
			Style.icon(s,"trophy",Vector2(866,220),190,Color(GOLD,.55))
			Style.text(s,"THE SHELVES ARE READY",Rect2(60,410,1612,70),58,WHITE,true,Style.CENTRE)
			Style.text(s,"League titles, cups and personal prizes will stand here.",Rect2(60,482,1612,44),30,SOFT,false,Style.CENTRE))
		return
	var shown := items.slice(page*PAGE,(page+1)*PAGE)
	a.panel(94,272,1172,676,"Trophies","%d in the cabinet"%items.reduce(func(sum,item): return sum+item.rows.size(),0))
	var room := SubViewportContainer.new()
	room.stretch = true
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.put(room,100,328,1160,612)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	room.add_child(view)
	var stage := Shelf.new()
	stage.items = shown
	stage.kits = a.club_kit()
	stage.digits = str(c.squad()[9].get("shirt",c.squad()[9].get("number",10)))
	view.add_child(stage)
	# The story of the trophy somebody points at.
	var detail = a.paint(1284,272,542,676,func(s):
		var item: Dictionary = shown[stage.chosen]
		Style.panel(s,Rect2(0,0,542,676),item.name,"Won once" if item.rows.size()==1 else "Won %d times"%item.rows.size())
		for i in mini(5,item.rows.size()):
			var row: Dictionary = item.rows[i]
			var y := 64+i*106
			Style.slab(s,Rect2(20,y,502,96),Color("c8922a40") if i==0 else Color("ffffff12"),Color("c8922a10") if i==0 else Color("ffffff06"),18)
			Style.text(s,"%d–%02d"%[2025+row.season,(2026+row.season)%100],Rect2(40,y+8,170,44),38,GOLD,true)
			Style.text(s,row.club,Rect2(200,y+12,304,38),27,WHITE,false,Style.RIGHT)
			var goals := int(row.get("goals",0))
			Style.text(s,row.note,Rect2(41,y+54,330 if goals else 460,34),23,SOFT)
			if goals: Style.text(s,"%d goal%s"%[goals,"" if goals==1 else "s"],Rect2(360,y+54,144,34),23,LIME,false,Style.RIGHT)
		if item.rows.size()>5: Style.text(s,"and %d more"%(item.rows.size()-5),Rect2(40,598,460,32),24,SOFT))
	var tiles := []
	var turn := func(i: int):
		stage.chosen = i
		detail.queue_redraw()
		for b in tiles: b.queue_redraw()
	for i in shown.size():
		var item: Dictionary = shown[i]
		var many: int = item.rows.size()
		var b = a.button(item.name,336+(i/4)*300,func(): turn.call(i),114+(i%4)*284,278,288)
		b.accessibility_name = "%s, won %d times"%[item.name,many]
		b.focus_entered.connect(func(): turn.call(i))
		b.bare = true
		tiles.append(b)
		b.content = func(s,_ink,active):
			var w := 278.0
			if active: Style.frame(s,Rect2(3,3,w-6,282),LIME,3,18)
			elif i==stage.chosen: Style.frame(s,Rect2(3,3,w-6,282),Color(GOLD,.7),2,18)
			Style.slab(s,Rect2(14,238,w-28,42),Style.blue("0f2f63f2"),Style.blue("07193af2"),0,42*Style.SLANT)
			Style.text(s,item.short.to_upper(),Rect2(30,238,w-60,42),25,LIME if active else WHITE,true,Style.CENTRE)
			if many>1:
				Style.slab(s,Rect2(w-78,14,62,42),GOLD,null,0,42*Style.SLANT)
				Style.text(s,"×%d"%many,Rect2(w-78,14,62,42),30,Style.NAVY,true,Style.CENTRE)
	if page>0: a.button("Previous",880,func(): a.legacy_ui.show_panel(a,"Trophies",page-1),1304,240,54)
	if items.size()>(page+1)*PAGE: a.button("Next",880,func(): a.legacy_ui.show_panel(a,"Trophies",page+1),1566,240,54)

## Two glass shelves with a lamp over every place.
class Shelf extends Node3D:
	var items := []
	var chosen := 0
	var kits: Dictionary = {}
	var digits := ""
	var cups: Array[Node3D] = []
	var clock := 0.0

	func _ready() -> void:
		var world := WorldEnvironment.new()
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0,0,0,0)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color("8fa9d8")
		env.ambient_light_energy = .5
		world.environment = env
		add_child(world)
		var lamp := DirectionalLight3D.new()
		lamp.rotation_degrees = Vector3(-48,-28,0)
		lamp.light_energy = 1.1
		add_child(lamp)
		for row in 2:
			var glass := MeshInstance3D.new()
			var slab := BoxMesh.new()
			slab.size = Vector3(4.7,.022,.62)
			glass.mesh = slab
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(.66,.84,1.0,.42)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = .06
			m.metallic_specular = .9
			m.emission_enabled = true
			m.emission = Color(.22,.36,.62)
			m.emission_energy_multiplier = .35
			glass.material_override = m
			glass.position = Vector3(0,_floor(row)-.012,0)
			add_child(glass)
		for i in items.size():
			var cup: Node3D = Trophy.make(items[i].kind,[] if items[i].rows[0].get("personal",false) else [kits.get("shirt",Color.WHITE),kits.get("trim",Color.WHITE)],digits)
			# Everything has about the same height on the shelf, small prizes a little less.
			cup.scale = Vector3.ONE*lerpf(1.0,.72/cup.height,.72)
			cup.position = Vector3((i%4-1.5)*1.13,_floor(i/4),0)
			cup.rotation.y = .3+(i%3-1)*.4
			add_child(cup)
			cups.append(cup)
		var lens := Camera3D.new()
		lens.fov = 21
		lens.position = Vector3(0,.30,6.62)
		add_child(lens)
		lens.look_at(Vector3(0,.02,0))

	func _floor(row: int) -> float: return .30 if row == 0 else -.89

	func _process(dt: float) -> void:
		clock += dt
		for i in cups.size():
			cups[i].rotation.y += dt*(1.0 if i == chosen else .16)

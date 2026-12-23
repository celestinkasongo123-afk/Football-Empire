extends RefCounted
## New season kits: three shirts on players of the club, where their colours come
## from, and the shirt sponsor. Managers choose a sponsor when a deal runs out.

const Style = preload("res://ui/style.gd")
const Kits = preload("res://game/kits.gd")
const WHITE = Style.WHITE
const SOFT = Style.SOFT
static var LIME: Color:
	get: return Style.LIME
const SLOTS = ["HOME","AWAY","THIRD"]
const STORY = {"home":"Club colours","now":"The real 2026-27 colour","past":"Worn by the club before","new":"A fresh colour for the club","club":"Club colours"}

var app
var team := 0	# club index in the career's league
var models := []

static func years(season: int) -> String:
	return "%d-%02d"%[2025+season,(2026+season)%100]

## Whether the open career still has to see this season's kits.
static func due(c) -> bool:
	return c.mode!="" and not c.Contract.unattached(c) and c.season>1 and c.week==1 and not c.legacy.is_empty() and int(c.legacy.get("launch",1))<c.season

func open(a, club := -1, focus := 0):
	app = a
	var c = a.career
	team = c.club_id if club<0 else club
	var own: bool = team==c.club_id
	a.clear("launch")
	var id: int = c.kit_id(team)
	var set: Array = Kits.season_set(id)
	var terms: Dictionary = Kits.deal(id)
	a.header("%s kits    /    %s"%[years(c.season),c.CLUBS[team]],"Continue")
	models.clear()
	# The home kit goes on the created player or the best starter.
	var squad: Array = c.rosters[team].slice(1,11)
	squad.sort_custom(func(x,y): return x.rating>y.rating)
	if own and c.mode=="player":
		squad.erase(c.squad()[9])
		squad.push_front(c.squad()[9])
	for i in 3:
		_shirt(i,set[i],squad[[1,0,2][i]] if not (own and c.mode=="player") else squad[i])
	var offers: Array = Kits.proposals(id,c.season,c._strength(team)) if own and c.mode=="manager" else []
	var buttons := []
	if offers.is_empty(): _sponsor(id,terms,own)
	else: buttons = _offers(offers)
	if buttons.is_empty():
		var go = a.button("Continue" if due(c) else "Career hub",930,done,1442,384,72)
		go.strong = true
		buttons.append(go)
	a.button("Previous club",930,browse.bind(-1),94,300,72)
	a.button("Next club",930,browse.bind(1),406,300,72)
	a.button("Rotate",930,func(): for model in models: model.turn(),718,250,72)
	a.button("Celebrate",930,func(): for model in models: model.celebrate(),980,300,72).mark = "star"
	a.tabs.append([browse.bind(-1),false])
	a.tabs.append([open.bind(a,team),true])
	a.tabs.append([browse.bind(1),false])
	a.first = buttons[mini(focus,buttons.size()-1)]
	a.first.grab_focus()

func _shirt(i: int, kit: Dictionary, player: Dictionary):
	var a = app
	var x := 94+i*442
	var plate = preload("res://ui/portrait_backdrop.gd").new()
	plate.tone = kit.shirt if kit.shirt.get_luminance()>.06 else kit.trim
	plate.caption = .21
	a.put(plate,x,214,430,698)
	var model = a.put(preload("res://ui/player_preview.gd").new(),x,214,430,698)
	model.caption = .21
	model.studio(player,kit,[.26,.0,-.26][i])
	models.append(model)
	a.paint(x,214,430,698,func(s):
		Style.fade(s,Rect2(2,528,426,168),Style.blue("04102a00"),Style.blue("04102af2"),true)
		Style.text(s,SLOTS[i],Rect2(24,16,240,50),46,WHITE,true)
		if kit.origin=="new": Style.chip(s,Rect2(248,22,160,36),"NEW COLOUR",Style.GOLD,Style.NAVY,23,true)
		Style.text(s,Kits.shade(kit.shirt).to_upper(),Rect2(24,562,382,48),44,LIME,true)
		Style.text(s,Kits.DESIGNS.get(kit.pattern,kit.pattern.capitalize()),Rect2(25,608,240,32),26,WHITE)
		Style.text(s,STORY[kit.origin],Rect2(25,640,300,32),23,SOFT)
		for j in 4:
			var tone: Color = [kit.shirt,kit.trim,kit.shorts,kit.socks][j]
			Style.rounded(s,Rect2(276+j*34,612,28,28),tone,6,Color("ffffff80"),1.5))

## White print on a dark card.
func _logo(index: int, x: float, y: float, w: float, h: float, mark := false):
	var art = TextureRect.new()
	art.texture = Kits.maker_logo(index) if mark else Kits.logo(index)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glow = CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	art.material = glow
	app.put(art,x,y,w,h)

func _sponsor(id: int, terms: Dictionary, own: bool):
	var a = app
	var c = a.career
	var fresh: bool = terms.since==c.season
	var brand: Dictionary = Kits.brand(terms.brand)
	var left: int = terms.until-c.season
	a.panel(1420,214,406,452,"New sponsor" if fresh else "Shirt sponsor","",Style.GOLD if fresh else LIME)
	a.paint(1440,276,366,170,func(s): Style.rounded(s,Rect2(0,0,366,170),Style.blue("050b1c"),12,Color("ffffff30"),2))
	_logo(terms.brand,1464,292,318,138)
	a.paint(1440,456,366,200,func(s):
		Style.text(s,brand.name,Rect2(4,0,358,40),34,WHITE,true)
		Style.text(s,brand.trade,Rect2(5,38,358,30),25,SOFT)
		var before: String = "Replaces %s"%Kits.brand(terms.before).name if fresh and terms.before>=0 else "On the shirt since %s"%years(terms.since) if terms.since>1 else "On the shirt from the start"
		Style.prose(s,before,Rect2(4,80,358,64),26,Style.GOLD if fresh else WHITE,2)
		Style.text(s,"Contract ends this season" if left==0 else "%d more season%s"%[left,"" if left==1 else "s"],Rect2(4,146,358,32),25,SOFT))
	var maker: int = Kits.maker_of(id,c.season)
	var changed: bool = c.season>1 and Kits.maker_of(id,c.season-1)!=maker
	a.panel(1420,682,406,230,"New kit maker" if changed else "Kit maker")
	a.paint(1440,744,150,150,func(s): Style.rounded(s,Rect2(0,0,150,150),Style.blue("050b1c"),12,Color("ffffff30"),2))
	_logo(maker,1466,770,98,98,true)
	var arm: int = Kits.season_set(id)[0].arm_sponsor
	a.paint(1606,744,206,150,func(s):
		Style.text(s,"On the sleeve",Rect2(4,4,200,28),23,SOFT)
		Style.prose(s,Kits.brand(arm).name if arm>=0 else "No sleeve sponsor",Rect2(4,34,200,100),28,WHITE,3))

func _offers(offers: Array) -> Array:
	var a = app
	a.panel(1420,214,406,698,"Choose a sponsor","",Style.GOLD)
	var out := []
	for i in offers.size():
		var offer: Dictionary = offers[i]
		var brand: Dictionary = Kits.brand(offer.brand)
		var b = a.home.tile(a,1434,276+i*208,378,198,sign.bind(offer))
		b.accessibility_name = "%s, %d seasons, %s"%[brand.name,offer.seasons,a.club_ui.millions(offer.payment)]
		b.content = func(s,ink,active):
			Style.rounded(s,Rect2(14,14,350,92),Style.blue("050b1c"),10)
			Style.text(s,a.club_ui.millions(offer.payment),Rect2(18,112,170,48),42,ink if active else LIME,true)
			Style.text(s,"%d season%s"%[offer.seasons,"" if offer.seasons==1 else "s"],Rect2(190,118,170,40),28,ink,false,Style.RIGHT)
			Style.text(s,"Present sponsor" if i==0 else "New sponsor   •   "+brand.trade,Rect2(18,158,344,30),23,ink if active else SOFT)
		_logo(offer.brand,1458,296+i*208,330,78)
		out.append(b)
	return out

func sign(offer: Dictionary):
	var c = app.career
	var key: String = Kits.key_of(c.kit_id(c.club_id))
	c.Legacy.ready(c)
	if not c.legacy.has("sponsors"): c.legacy.sponsors = {}
	if not c.legacy.sponsors.has(key): c.legacy.sponsors[key] = []
	var last: int = Kits.deal(c.kit_id(c.club_id),c.season-1).brand
	c.legacy.sponsors[key].append([c.season,offer.brand,offer.seasons])
	c.budgets[c.club_id] = mini(30000000,c.budgets[c.club_id]+offer.payment)
	c.Legacy._story(c,"%s %s %s for %d season%s."%[c.club,"extend with" if last==offer.brand else "sign",Kits.brand(offer.brand).name,offer.seasons,"" if offer.seasons==1 else "s"])
	c._save()
	open(app)

func browse(by: int):
	open(app,posmod(team+by,app.career.CLUBS.size()),0)

func done():
	var c = app.career
	if due(c):
		c.legacy.launch = c.season
		c._save()
	app.hub()

extends RefCounted
## A pop-up with every choice of one setting as tiles, beside a large figure that
## tries each one on. Screens describe it with a dictionary:
##   title, note      what is being chosen
##   words            the name of every choice
##   at               the current choice
##   tile             size of a tile
##   paint            draws a tile: (canvas, index, area, ink, active)
##   try_on           called with the index that has the focus
##   done             called with the chosen index, or -1 when nothing changes
##   figure           optional, called with the picker to add the large figure
##   card             optional, draws the caption below the figure: (canvas, index)

const Style = preload("res://ui/style.gd")
const Action = preload("res://ui/action.gd")
const WINDOW := Rect2(56,34,1808,962)
# The large figure stands here.
const FIGURE := Rect2(1312,58,530,914)
# More choices than this get a search field.
const MANY := 40
const MOST := 320

var app
var spec := {}
var focused := 0
var tiles := {}
var box: ScrollContainer
var sheet: Control
var field: LineEdit
var card: Control

func open(a, what: Dictionary) -> void:
	app = a
	spec = what
	focused = spec.at
	var figure: bool = spec.has("figure")
	var side := 1236.0 if figure else 1720.0
	a.clear("picker")
	a.home.base(a,true)
	a.paint(0,0,1920,1080,func(s):
		s.draw_rect(Rect2(0,0,1920,1080),Style.blue("020817c0"))
		for i in 4: Style.frame(s,WINDOW.grow(3.0+i*4),Color(Style.LIME,.16-.035*i),5,34)
		Style.slab(s,WINDOW,Style.blue("12305f"),Style.blue("081a3a"),34)
		Style.frame(s,WINDOW,Color(Style.LINE,.6),2,34)
		Style.tick(s,WINDOW.position.x+40,WINDOW.position.y+34,58,Style.LIME,12)
		Style.text(s,str(spec.title).to_upper(),Rect2(WINDOW.position.x+72,WINDOW.position.y+20,side-120,84),70,Style.WHITE,true)
		Style.text(s,spec.get("note",""),Rect2(WINDOW.position.x+76,WINDOW.position.y+100,side-120,40),27,Style.SOFT))
	field = null
	if spec.words.size() > MANY and not spec.get("plain",false):
		field = a.text_input("",WINDOW.position.x+side-476,WINDOW.position.y+44,440)
		field.placeholder_text = "Type to search"
		field.text_changed.connect(func(_text): fill())
		field.text_submitted.connect(func(_text): _first().grab_focus())
	box = ScrollContainer.new()
	box.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.follow_focus = true
	var bar := box.get_v_scroll_bar()
	bar.custom_minimum_size.x = 12
	for part in [["scroll",Color("ffffff18")],["grabber",Color(Style.LIME,.75)],["grabber_highlight",Style.LIME],["grabber_pressed",Style.LIME]]:
		var look := StyleBoxFlat.new()
		look.bg_color = part[1]
		look.set_corner_radius_all(6)
		look.content_margin_left = 6
		look.content_margin_right = 6
		bar.add_theme_stylebox_override(part[0],look)
	a.put(box,WINDOW.position.x+28,WINDOW.position.y+152,side-28,WINDOW.size.y-256)
	if figure:
		spec.figure.call(self)
		card = a.paint(FIGURE.position.x,FIGURE.end.y-190,FIGURE.size.x,190,func(s):
			Style.fade(s,Rect2(2,0,s.size.x-4,s.size.y-2),Style.blue("04102a00"),Style.blue("04102af0"),true)
			if spec.has("card"): spec.card.call(s,focused)
			else: Style.text(s,str(spec.words[focused]).to_upper(),Rect2(0,96,s.size.x,80),54,Style.LIME,true,Style.CENTRE))
	else: card = null
	fill()
	var back = a.button("Cancel",WINDOW.end.y-88,cancel,WINDOW.position.x+36,240,64)
	back.focus_neighbor_top = NodePath()
	a.home.type(a,"Point at a choice to try it on. Click to keep it.",WINDOW.position.x+306,WINDOW.end.y-74,26,side-330,Style.SOFT)
	a.home.footer(a,"",false,[["A","Choose"],["B","Cancel"]],1022)
	var start: Control = tiles.get(focused,_first())
	a.first = start
	start.grab_focus()
	if not OS.has_environment("FE_TEST"):
		# The window pops up from slightly smaller.
		a.canvas.pivot_offset = Vector2(960,540)
		a.canvas.scale = Vector2.ONE*.965
		a.canvas.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(a.canvas,"scale",Vector2.ONE,.16)

## Lays out the tiles that match the search.
func fill() -> void:
	for child in box.get_children():
		if child is Control and child == sheet:
			box.remove_child(child)
			child.queue_free()
	tiles.clear()
	var wanted := "" if field == null else plain(field.text)
	var all := range(spec.words.size()).filter(func(i): return wanted == "" or wanted in plain(str(spec.words[i])))
	# Very long lists show their beginning until the search narrows them down.
	var hits := all.slice(0,MOST)
	if all.size() > MOST and wanted == "" and spec.at >= MOST: hits.push_front(spec.at)
	var size: Vector2 = spec.tile
	var room := box.size.x-34
	var columns := maxi(1,int((room+12)/(size.x+12)))
	var gap := 12.0
	var left := 8.0
	sheet = Control.new()
	sheet.custom_minimum_size = Vector2(room,ceili(hits.size()/float(columns))*(size.y+gap)+16)
	box.add_child(sheet)
	for n in hits.size():
		var i: int = hits[n]
		var b := Action.new()
		b.text = str(spec.words[i])
		b.chosen = i == spec.at
		b.position = Vector2(left+n%columns*(size.x+gap),8+n/columns*(size.y+gap))
		b.size = size
		b.content = func(s,ink,active): spec.paint.call(s,i,Rect2(Vector2.ZERO,size),ink,active)
		b.pressed.connect(preload("res://game/audio.gd").menu.bind(app))
		b.pressed.connect(choose.bind(i))
		b.gui_input.connect(app.pad.hover.bind(b))
		b.focus_entered.connect(_try.bind(i))
		sheet.add_child(b)
		app.follow_faces(b)
		tiles[i] = b
	if hits.is_empty(): app.home.type(sheet,"Nothing found",20,20,32,600,Style.SOFT)

func _first() -> Control:
	return tiles.values()[0] if tiles.size() else field

func _try(i: int) -> void:
	focused = i
	if spec.has("try_on"): spec.try_on.call(i)
	if is_instance_valid(card): card.queue_redraw()

func choose(i: int) -> void:
	_leave()
	spec.done.call(i)

func cancel() -> void:
	_leave()
	spec.done.call(-1)

func _leave() -> void:
	app.canvas.scale = Vector2.ONE

static func plain(text: String) -> String:
	var out := text.to_lower()
	for pair in [["áàâãäå","a"],["éèêë","e"],["íìîï","i"],["óòôõöø","o"],["úùûü","u"],["ç","c"],["ñ","n"]]:
		for letter in pair[0]: out = out.replace(letter,pair[1])
	return out.strip_edges()

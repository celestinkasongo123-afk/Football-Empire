extends Control
## Who comes off and who comes on, while the board is up. See game/changes.gd.

const Style = preload("res://ui/style.gd")
var app
var shown := 0.0
var held := {}	# what is on it, also while it fades

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta):
	var on := false
	if is_instance_valid(app.game) and "changes" in app.game:
		var scene: Dictionary = app.game.changes.scene
		on = scene.get("cut",false) and not scene.has("wiped")
		if on and held.get("scene") != scene:
			var rows := []
			for c in scene.list: rows.append([app.game.lineup[c.slot],c.row.p])
			held = {"scene":scene,"rows":rows,"side":scene.side,"minute":clampi(ceili(app.game.minute),1,120)}
	shown = move_toward(shown,1.0 if on else 0.0,delta*(4.5 if on else 7.0))
	visible = shown > 0
	if visible: queue_redraw()
	else: held = {}

func _draw():
	if held.is_empty(): return
	var g = app.game
	var kit: Color = g.kits[held.side].shirt
	var high: float = 62+held.rows.size()*92
	var ease := 1.0-pow(1.0-shown,3)
	var at := Vector2(94-140*(1-ease),940-high)
	modulate.a = ease
	Style.slab(self,Rect2(at,Vector2(720,high)),Style.blue("0f2f63f2"),Style.blue("07193af6"),18)
	draw_rect(Rect2(at,Vector2(10,high)),kit)
	Style.text(self,"SUBSTITUTION",Rect2(at+Vector2(34,10),Vector2(360,44)),32,Style.LIME,true)
	Style.text(self,"%s   %d′"%[[app.home_name,app.rival][held.side],held.minute],Rect2(at+Vector2(330,10),Vector2(364,44)),24,Color("c6d5ef"),false,Style.RIGHT)
	for n in held.rows.size():
		for part in 2:
			var p: Dictionary = held.rows[n][part]
			var y: float = at.y+60+n*92+part*43
			var tone: Color = Color("ff5a4a") if part == 0 else Color("3bf07a")
			var mid := Vector2(at.x+50,y+20)
			var tip := 11.0 if part == 0 else -11.0
			draw_colored_polygon(PackedVector2Array([mid+Vector2(-12,-tip*.7),mid+Vector2(12,-tip*.7),mid+Vector2(0,tip)]),tone)
			Style.text(self,int(p.get("shirt",p.get("number",0))),Rect2(at.x+76,y,60,40),30,tone,true,Style.CENTRE)
			Style.person(self,p.name,Rect2(at.x+148,y,440,40),30,Color.WHITE if part == 1 else Color("b9c8e4"),part == 1)
			Style.text(self,p.position,Rect2(at.x+600,y,90,40),24,Color("9fb3d6"),false,Style.RIGHT)

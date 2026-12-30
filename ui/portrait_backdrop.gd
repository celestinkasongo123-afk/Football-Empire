extends Control
## Studio backdrop in club colours behind a full figure.

const Style = preload("res://ui/style.gd")
const Art = preload("res://ui/art.gd")
var show_plinth := true:
	set(value):
		show_plinth = value
		queue_redraw()
var compact := false
var plinth_x := 0.5
var tone := Color("2a63ff")
var ghost := ""
## Share of the height kept clear at the bottom for a caption.
var caption := 0.0

func _ready():
	clip_contents = true

func _draw():
	var area = Rect2(Vector2.ZERO,size)
	var cut = 0.0 if compact else 40.0
	var deep = tone.darkened(.72).lerp(Style.blue("081c42"),.45)
	var glow = tone.darkened(.18).lerp(Style.blue("1d4fc4"),.18)
	Style.slab(self,area,deep,glow,cut)
	# Floodlight beams fall from the top corners.
	var top = Vector2(size.x*plinth_x,0)
	for side in [-1,1]:
		for i in 3:
			var x = top.x+side*size.x*(.30+.13*i)
			draw_polygon([Vector2(x,0),Vector2(x+side*size.x*.05,0),Vector2(top.x+side*size.x*(.02+.10*i),size.y),Vector2(top.x-side*size.x*(.16-.09*i),size.y)],
				[Color("ffffff26"),Color("ffffff26"),Color("ffffff00"),Color("ffffff00")])
	if ghost!="":
		var px = roundi(size.y*.86)
		Style.text(self,ghost,Rect2(size.x*plinth_x-size.x*.5,size.y*.02,size.x,size.y*.80),px,Color("ffffff12"),true,Style.CENTRE)
	if compact:
		return
	if show_plinth:
		draw_set_transform(Vector2(size.x*plinth_x,size.y*(.925-caption)),0,Vector2(1,.17)*size.y/790.0*(1.0-caption*.8))
		draw_circle(Vector2.ZERO,236,Color("00000050"),true,-1,true)
		draw_circle(Vector2.ZERO,214,Color(deep.lightened(.1),.95),true,-1,true)
		draw_circle(Vector2.ZERO,214,Color("ffffff90"),false,4,true)
		draw_circle(Vector2.ZERO,170,Color("ffffff28"),false,3,true)
		draw_set_transform(Vector2.ZERO)
	Style.frame(self,area,Color("ffffff30"),1.5,cut)

extends Control
## A whole table in one node: headings, striped rows and typed cells.
## Columns are dictionaries: title, w, align, kind, tone, px, display.
## Kinds: text, crest, flag, face, rating, score, result, form, meter.

const Style = preload("res://ui/style.gd")
const Crest = preload("res://ui/crest.gd")
const Face = preload("res://ui/face.gd")
const Flag = preload("res://ui/flag.gd")
var app
var columns := []
var rows := []
## Row index to accent colour, for the user's own club or player.
var marks := {}
var row_h := 52.0
var head_h := 38.0
var px := 26
var kit: Dictionary = {}

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if app and columns.any(func(c): return c.get("kind","")=="face"):
		app.follow_faces(self)

func _draw():
	var x = 0.0
	if head_h>0:
		for column in columns:
			var inset = 8 if column.get("align",0)!=Style.CENTRE else 0
			Style.text(self,column.get("title",""),Rect2(x+inset,0,column.w-inset*2,head_h-6),21,Style.MUTE,false,column.get("align",0))
			x += column.w
		draw_rect(Rect2(0,head_h-3,size.x,2),Color(Style.LINE,.35))
	for n in rows.size():
		var y = head_h+n*row_h
		var strip = Rect2(0,y,size.x,row_h-3)
		var tone = Style.WHITE
		if marks.has(n):
			Style.fade(self,strip,Color(marks[n],.34),Color(marks[n],.07))
			draw_rect(Rect2(0,y,6,row_h-3),marks[n])
			tone = Style.LIME
		elif n%2==0:
			draw_rect(strip,Color("ffffff0c"))
		x = 0.0
		for i in columns.size():
			if i<rows[n].size():
				_cell(columns[i],rows[n][i],Rect2(x,y,columns[i].w,row_h-3),tone)
			x += columns[i].w

func _cell(column, value, area, tone):
	if value==null: return
	match column.get("kind","text"):
		"crest":
			var edge = minf(area.size.x,area.size.y)-6
			app.home.paint_crest(self,int(value),Rect2(area.position+(area.size-Vector2(edge,edge))*.5,Vector2(edge,edge)))
		"flag":
			var high = minf(30,area.size.y-14)
			Flag.paint(self,Rect2(area.position.x+(area.size.x-high*1.5)*.5,area.get_center().y-high*.5,high*1.5,high),str(value))
		"face":
			var edge = area.size.y
			Face.paint(self,Rect2(area.position.x+(area.size.x-edge)*.5,area.position.y,edge,edge),app.faces,value,value.get("kit",kit))
		"rating":
			Style.rating(self,Rect2(area.position.x+(area.size.x-58)*.5,area.position.y+(area.size.y-34)*.5,58,34),value,Color.TRANSPARENT,26)
		"score":
			Style.rating(self,Rect2(area.position.x+(area.size.x-62)*.5,area.position.y+(area.size.y-34)*.5,62,34),"%.1f"%value,Style.score(value),26)
		"result":
			Style.outcome(self,Rect2(area.get_center()-Vector2(15,15),Vector2(30,30)),value)
		"form":
			var edge = 24.0
			var at = area.position.x+(area.size.x-5*(edge+4)+4)*.5
			for k in 5:
				Style.outcome(self,Rect2(at+k*(edge+4),area.position.y+(area.size.y-edge)*.5,edge,edge),value[k] if k<value.length() else "")
		"meter":
			Style.meter(self,Rect2(area.position.x+8,area.get_center().y-5,area.size.x-24,10),value,column.get("tone",Style.LIME))
		_:
			var shade = column.get("tone",tone) if tone==Style.WHITE or column.get("fixed",false) else tone
			if value is Array:
				shade = value[1]
				value = value[0]
			var inset = 8 if column.get("align",0)!=Style.CENTRE else 0
			Style.text(self,value,area.grow_individual(-inset,0,-inset,0),column.get("px",px),shade,column.get("display",false),column.get("align",0))

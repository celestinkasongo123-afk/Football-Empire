extends RefCounted

const PATH = "user://options.cfg"
var quality = 1
var zoom = 1.0
var limit = 60
var volume = 80
var fullscreen = false
var warning = ""

func restore(a):
	var config = ConfigFile.new()
	if config.load(PATH)==OK:
		for key in ["quality","zoom","limit","volume","fullscreen"]:
			var value = config.get_value("game",key,get(key))
			if typeof(value)==typeof(get(key)):
				set(key,value)
		quality = clampi(quality,0,2)
		zoom = clampf(zoom,0.75,1.30)
		volume = clampi(volume,0,100)
		if limit not in [30,60,120,0]:
			limit = 60
	apply(a)

func apply(a):
	Engine.max_fps = limit
	a.get_viewport().msaa_3d = [Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][quality]
	if DisplayServer.get_name()!="headless":
		a.get_window().mode = Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED
	AudioServer.set_bus_mute(0,volume==0)
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(volume/100.0,0.001)))
	if a.game:
		a.game.rig.zoom = zoom
		for part in a.game.get_children():
			if part.has_method("apply_quality"):
				part.apply_quality(quality)

func change(a,key,show=true):
	match key:
		"quality": quality = (quality+1)%3
		"zoom": zoom = 0.75 if zoom>=1.299 else snappedf(zoom+0.05,0.05)
		"volume": volume = (volume+20)%120
		"limit": limit = {60:120,120:0,0:30,30:60}[limit]
		"fullscreen": fullscreen = not fullscreen
	apply(a)
	var config = ConfigFile.new()
	for k in ["quality","zoom","limit","volume","fullscreen"]:
		config.set_value("game",k,get(k))
	warning = "Settings could not be saved." if config.save(PATH)!=OK else ""
	if show:
		panel(a,key)

func panel(a,selected="quality"):
	a.clear("settings")
	a.header("Settings")
	var rows = {
		"quality":["Graphics",["Low","Medium","High"][quality],"Crowd detail, shadows and anti-aliasing"],
		"zoom":["Camera zoom","%d%%"%roundi(zoom*100),"Adjust live match cameras"],
		"limit":["Frame limit",str(limit) if limit else "Uncapped","Display refresh may limit frame rate"],
		"volume":["Master volume","%d%%"%volume,"All match and menu sounds"],
		"fullscreen":["Fullscreen","On" if fullscreen else "Off","Press F11 to switch at any time"]
	}
	var y = 265
	for k in rows:
		var row = rows[k]
		var choice = a.button(row[0]+"     /     "+row[1]+"   ›",y,change.bind(a,k),110,725,86)
		if selected==k: choice.grab_focus()
		a.label(row[2],903,y+19,29,a.DIM,900)
		y += 112
	a.label(warning,110,842,26,Color.ORANGE_RED)
	a.button("Back",928,a.pause if a.game else a.title)

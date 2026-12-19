extends RefCounted

const PATH = "user://options.cfg"
const SIZES = [Vector2i.ZERO,Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(2560,1440)]
const SCALES = [100,85,75,67,50]
const LEVELS = ["Low","Medium","High"]
const Stadium = preload("res://world/stadium.gd")
static var CYCLES = {
	"length":4,"quality":3,"resolution":SIZES.size(),"render_scale":SCALES.size(),
	"aa":4,"shadows":4,"crowd":4,"grass":4,"detail":4,
	"venue":Stadium.VENUES.size(),"weather":Stadium.WEATHER.size()
}
const LENGTHS = [3,6,9,12]
var length = 0
const KEYS = ["length","quality","zoom","limit","volume","fullscreen","borderless","vsync",
	"resolution","render_scale","aa","shadows","crowd","grass","detail","venue","weather"]
var quality = 1
var zoom = 1.0
var limit = 60
var volume = 80
var fullscreen = false
var borderless = false
var vsync = true
var resolution = 0
var render_scale = 0
var aa = 0
var shadows = 0
var crowd = 0
var grass = 0
var detail = 0
var venue = 0
var weather = 0
var warning = ""
var initial_size = Vector2i.ZERO
var last_size = -1

func restore(a):
	var config = ConfigFile.new()
	if config.load(PATH)==OK:
		for key in KEYS:
			var value = config.get_value("game",key,get(key))
			if typeof(value)==typeof(get(key)):
				set(key,value)
		for key in CYCLES:
			if get(key)<0 or get(key)>=CYCLES[key]:
				set(key,0)
		zoom = clampf(zoom,0.75,1.30) if is_finite(zoom) else 1.0
		volume = clampi(volume,0,100)
		if limit not in [30,60,120,0]:
			limit = 60
	apply(a)

func level(setting):
	return setting-1 if setting else quality

func display(window: Window):
	if initial_size == Vector2i.ZERO:
		initial_size = window.size
	if fullscreen:
		window.mode = Window.MODE_FULLSCREEN
		last_size = -1
	else:
		if window.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]:
			window.mode = Window.MODE_WINDOWED
		window.borderless = borderless
		if resolution != last_size and (last_size >= 0 or resolution != 0):
			window.mode = Window.MODE_WINDOWED
			var usable := DisplayServer.screen_get_usable_rect(window.current_screen)
			var requested: Vector2i = SIZES[resolution] if resolution else initial_size
			window.size = requested.min(usable.size)
			window.position = usable.position + (usable.size-window.size)/2
		last_size = resolution
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)

func apply(a):
	Engine.max_fps = limit
	a.get_viewport().msaa_3d = [Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][level(aa)]
	a.get_viewport().scaling_3d_scale = SCALES[render_scale]/100.0
	if DisplayServer.get_name()!="headless":
		display(a.get_window())
	AudioServer.set_bus_mute(0,volume==0)
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(volume/100.0,0.001)))
	if a.game:
		a.game.rig.zoom = zoom
		for part in a.game.get_children():
			if part.has_method("apply_visuals"):
				part.apply_visuals(quality,level(shadows),level(crowd),level(grass),level(detail),weather)
			elif part.has_method("apply_quality"):
				part.apply_quality(quality)

func change(a,key,show=true):
	if CYCLES.has(key):
		set(key,(get(key)+1)%CYCLES[key])
	match key:
		"zoom": zoom = 0.75 if zoom>=1.299 else snappedf(zoom+0.05,0.05)
		"volume": volume = (volume+20)%120
		"limit": limit = {60:120,120:0,0:30,30:60}[limit]
		"fullscreen": fullscreen = not fullscreen
		"borderless": borderless = not borderless
		"vsync": vsync = not vsync
	apply(a)
	var config = ConfigFile.new()
	for k in KEYS:
		config.set_value("game",k,get(k))
	warning = "Settings could not be saved." if config.save(PATH)!=OK else ""
	if show:
		panel(a,key)

func panel(a,selected="quality"):
	a.clear("settings")
	a.header("Settings")
	var size: Vector2i = SIZES[resolution]
	var levels = ["Preset"] + LEVELS
	var rows = {
		"fullscreen":["Fullscreen (F11)","On" if fullscreen else "Off"],
		"resolution":["Window size","Default" if !resolution else "%d × %d"%[size.x,size.y]],
		"borderless":["Borderless window","On" if borderless else "Off"],
		"render_scale":["3D resolution","%d%%"%SCALES[render_scale]],
		"limit":["Frame limit","%d fps"%limit if limit else "Uncapped"],
		"vsync":["VSync","On" if vsync else "Off"],
		"zoom":["Camera zoom","%d%%"%roundi(zoom*100)],
		"volume":["Master volume","%d%%"%volume],
		"quality":["Graphics preset",LEVELS[quality]],
		"aa":["Anti-aliasing",["Preset","Off","2× MSAA","4× MSAA"][aa]],
		"shadows":["Shadows",levels[shadows]],
		"crowd":["Crowd",levels[crowd]],
		"grass":["Grass",levels[grass]],
		"detail":["Stadium detail",levels[detail]],
		"weather":["Conditions",Stadium.WEATHER[weather]],
		"venue":["Next venue",Stadium.VENUES[venue]]
	}
	for i in rows.size():
		var k = rows.keys()[i]
		var row = rows[k]
		var choice = a.button(row[0]+"     /     "+row[1]+"   ›",240+i%8*79,change.bind(a,k),108+i/8*870,830,69)
		if selected==k: choice.grab_focus()
	a.label("DISPLAY & SOUND",108,193,24,a.DIM,830,true)
	a.label("GRAPHICS & MATCHDAY",978,193,24,a.DIM,830,true)
	a.label(warning,110,868,26,Color.ORANGE_RED)
	a.button("Back",928,a.pause if a.game else a.title)
	var length_button = a.button("Next match    /    %d minutes   ›"%LENGTHS[length],928,change.bind(a,"length"),978,830)
	if selected=="length": length_button.grab_focus()

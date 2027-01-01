extends RefCounted

const PATH = "user://options.cfg"
const SIZES = [Vector2i.ZERO,Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(2560,1440)]
const SCALES = [100,85,75,67,50]
const LEVELS = ["Low","Medium","High"]
const Stadium = preload("res://world/stadium.gd")
static var CYCLES = {
	"length":4,"quality":3,"resolution":SIZES.size(),"render_scale":SCALES.size(),
	"aa":4,"shadows":4,"shade":2,"colours":2,"crowd":4,"grass":4,"detail":4,"player_detail":4,
	"venue":Stadium.VENUES.size(),"weather":Stadium.WEATHER.size(),"climate":2,"replays":3,"injuries":3,"growth":3,"scoring":3,"difficulty":5,"deadzone":4,"walkout":2,"ends":2,"hands":3,"interviews":3,"scenes":3,"matchscenes":4,"captions":2,"banter":3,"grade":2
}
const LENGTHS = [3,6,9,12]
const Controls = preload("res://game/controls.gd")
const Climate = preload("res://career/climate.gd")
const DEAD = [.1,.2,.3,.4]
const DIFFICULTY = ["Beginner","Amateur","Professional","World class","Legend"]
var marks = {}	# best results on the training ground without a career
var length = 0
const KEYS = ["length","quality","zoom","limit","volume","fullscreen","borderless","vsync",
	"resolution","render_scale","aa","shadows","shade","colours","crowd","grass","detail","player_detail","venue","climate","weather","replays","injuries","growth","scoring","difficulty","deadzone","walkout","ends","hands","interviews","scenes","matchscenes","captions","grade","stands","voice","banter","rumble"]
var replays = 0
var growth = 0
var scoring = 0
var deadzone = 1
var difficulty = 2	# 2 is what the abilities say
var injuries = 0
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
var shade = 0	# shadows of the stands on the pitch, 0 shows them
var colours = 0	# 0 natural, 1 stronger
var crowd = 0
var grass = 0
var detail = 0
var player_detail = 0
var venue = 0
var climate = 0	# 0: careers have the real weather of the place and the month, 1: always what is chosen
var weather = 4 # Night: the floodlit bowl is the game at its best.
var walkout = 0
var interviews = 0
var scenes = 0	# storylines
var matchscenes = 0	# short films around a match
var ends = 0
var hands = 0	# help for goalkeepers
var captions = 1	# 0 shows them
var banter = 0
var grade = 0	# the rating of the player during a match, 0 shows it
var rumble = true	# controllers shake with tackles and shots
var stands = 80	# volume of the crowd and of the commentary
var voice = 100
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
		# Earlier releases used stadium detail for both the venue and hair.
		if not config.has_section_key("game","player_detail"): player_detail = detail
		Controls.restore(config.get_value("controls","keys",{}),config.get_value("controls","buttons",{}))
		var kept = config.get_value("training","marks",{})
		if kept is Dictionary: marks = kept
		zoom = clampf(zoom,0.75,1.30) if is_finite(zoom) else 1.0
		for key in VOLUMES: set(key,clampi(get(key),0,100))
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
	preload("res://career/development.gd").pace = [1.3,2.1,.75][growth]
	preload("res://game/commentary.gd").chattiness = [1.0,.4,0.0][banter]
	preload("res://game/match.gd").strictness = [0.0,-.55,.55][scoring]
	preload("res://game/match.gd").hardness = difficulty
	if Controls.dead!=DEAD[deadzone]:
		Controls.dead = DEAD[deadzone]
		Controls.install()
	preload("res://game/match.gd").changes_ends = ends == 0
	preload("res://career/saga.gd").level = scenes
	preload("res://career/scenes.gd").often = matchscenes
	preload("res://career/medical.gd").level = [1.0,.4,0.0][injuries]
	preload("res://world/groom.gd").quality = level(player_detail)
	preload("res://game/footwork.gd").shake = rumble
	preload("res://game/gloves.gd").help = [1,2,0][hands]
	Engine.max_fps = limit
	a.get_viewport().msaa_3d = [Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][level(aa)]
	a.get_viewport().scaling_3d_scale = SCALES[render_scale]/100.0
	if DisplayServer.get_name()!="headless":
		display(a.get_window())
	Climate.real = climate == 0
	AudioServer.set_bus_mute(0,volume==0)
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(volume/100.0,0.001)))
	const Sound = preload("res://game/audio.gd")
	Sound.level("Crowd",stands/80.0)
	Sound.level("Pitch",1.0)
	Sound.level("Voice",voice/100.0)
	if a.game:
		a.game.rig.zoom = zoom
		for part in a.game.get_children():
			if part.has_method("apply_visuals"):
				part.stand_shade = shade == 0
				part.vivid = colours == 1
				part.apply_visuals(quality,level(shadows),level(crowd),level(grass),level(detail),_sky(a))
			elif part.has_method("apply_quality"):
				part.apply_quality(quality)

## The weather of the match that is on. A choice in the settings changes it at once.
func _sky(a) -> Dictionary:
	if a.drill: return a.drills_ui.sky(a)
	var now: Dictionary = a.game.get_meta("weather",{})
	# In a career the real weather stays, whatever is chosen for other matches.
	if now.is_empty() or now.get("chosen",weather) != weather or climate == 1 and not now.has("chosen"):
		now = Climate.choice(weather).merged({"chosen":weather})
		a.game.set_meta("weather",now)
	return now

func keep():
	var config = ConfigFile.new()
	for k in KEYS:
		config.set_value("game",k,get(k))
	config.set_value("training","marks",marks)
	config.set_value("controls","keys",Controls.keys)
	config.set_value("controls","buttons",Controls.buttons)
	warning = "Settings could not be saved." if config.save(PATH)!=OK else ""

const VOLUMES = ["volume","stands","voice"]
const LIMITS = [30,60,120,0]
func change(a,key,show=true,by=1):
	if key=="buttons":
		a.buttons_ui.open(a,0)
		return
	if CYCLES.has(key):
		set(key,posmod(get(key)+by,CYCLES[key]))
	match key:
		"zoom": zoom = snappedf(0.75+0.05*posmod(roundi((zoom-0.75)/0.05)+by,12),0.05)
		"volume","stands","voice": set(key,posmod(get(key)/20+by,6)*20)
		"limit": limit = LIMITS[posmod(LIMITS.find(limit)+by,4)]
		"fullscreen": fullscreen = not fullscreen
		"borderless": borderless = not borderless
		"vsync": vsync = not vsync
		"rumble": rumble = not rumble
	apply(a)
	keep()
	if show:
		panel(a,key)

## Current value of every setting as text.
func values() -> Dictionary:
	var size: Vector2i = SIZES[resolution]
	var levels = ["Preset"] + LEVELS
	return {"fullscreen":"On" if fullscreen else "Off","resolution":"Default" if !resolution else "%d × %d"%[size.x,size.y],
		"borderless":"On" if borderless else "Off","render_scale":"%d%%"%SCALES[render_scale],
		"limit":"%d fps"%limit if limit else "Uncapped","vsync":"On" if vsync else "Off","rumble":"On" if rumble else "Off",
		"zoom":"%d%%"%roundi(zoom*100),"volume":"%d%%"%volume,"stands":"%d%%"%stands if stands else "Off","voice":"%d%%"%voice if voice else "Off",
		"walkout":["On","Off"][walkout],"ends":["On","Off"][ends],"hands":["Normal","Full","Off"][hands],"interviews":["Normal","Big moments","Off"][interviews],"scenes":["All","Great moments","Off"][scenes],"matchscenes":["Now and then","Every match","Big matches","Off"][matchscenes],"captions":["On","Off"][captions],"banter":["Normal","Less","Off"][banter],"grade":["On","Off"][grade],"quality":LEVELS[quality],
		"aa":["Preset","Off","2× MSAA","4× MSAA"][aa],"shadows":levels[shadows],"shade":["On","Off"][shade],"colours":["Natural","Vivid"][colours],"crowd":levels[crowd],
		"grass":levels[grass],"detail":levels[detail],"player_detail":levels[player_detail],"weather":Stadium.WEATHER[weather],"climate":["Real","As chosen"][climate],
		"venue":Stadium.VENUES[venue],"length":"%d minutes"%LENGTHS[length],
		"replays":["All chances","Goals only","Off"][replays],"injuries":["Normal","Rare","Off"][injuries],
		"growth":["Normal","Fast","Slow"][growth],"scoring":["Normal","More","Fewer"][scoring],"difficulty":DIFFICULTY[difficulty],"deadzone":"%d%%"%roundi(DEAD[deadzone]*100),
		"buttons":"Standard" if Controls.keys.is_empty() and Controls.buttons.is_empty() else "Your own"}

## Number of steps shown as pips, and the current one.
func count(key) -> int:
	if key=="buttons": return 0
	return CYCLES[key] if CYCLES.has(key) else {"limit":4,"volume":6,"stands":6,"voice":6,"zoom":12}.get(key,2)

func index(key) -> int:
	match key:
		"limit": return LIMITS.find(limit)
		"volume","stands","voice": return get(key)/20
		"zoom": return roundi((zoom-0.75)/0.05)
	return int(get(key))

## Rough share of the heaviest settings, for the bar on the settings page.
func load() -> float:
	var share = 0.0
	for part in [[aa,.18],[shadows,.24],[crowd,.22],[grass,.20],[detail,.09],[player_detail,.07]]: share += level(part[0])*.5*part[1]
	return clampf((.12+.88*share)*pow(SCALES[render_scale]/100.0,1.4),.04,1)

func panel(a,selected="quality"):
	preload("res://ui/settings_view.gd").panel(self,a,selected)

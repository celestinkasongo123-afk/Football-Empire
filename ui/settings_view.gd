extends RefCounted
## Layout of the settings page. Values and saving live in ui/settings.gd.

const Style = preload("res://ui/style.gd")
const TABS = [["DISPLAY",["fullscreen","resolution","borderless","render_scale","limit","vsync","colours"]],
	["GRAPHICS",["quality","aa","shadows","shade","crowd","grass","detail","player_detail"]],
	["MATCHDAY",["difficulty","length","scoring","replays","walkout","ends","hands","venue","climate","weather"]],
	["CONTROLS",["buttons","deadzone","rumble","zoom"]],
	["CAREER",["grade","growth","injuries","scenes","matchscenes","interviews"]],
	["SOUND",["volume","stands","voice","banter","captions"]]]
const HELP = {
	"fullscreen":["Fullscreen","Fills the screen. F11 switches at any time."],
	"resolution":["Window size","Size of the window when fullscreen is off."],
	"borderless":["Borderless","Hides the window border."],
	"render_scale":["3D resolution","Lower values draw the match with fewer pixels. Menus stay sharp. Try 85% first if the match stutters."],
	"colours":["Colours","Natural looks like television. Vivid has stronger colours and more contrast."],
	"limit":["Frame limit","Caps the frame rate to keep the PC cooler and quieter."],
	"vsync":["VSync","Removes tearing. Turn it off for the lowest input delay."],
	"quality":["Graphics preset","Sets every option on this page still marked Preset."],
	"aa":["Anti-aliasing","Smooths the edges of players, lines and stands."],
	"shadows":["Shadows","Sharpness and reach of shadows on the pitch."],
	"shade":["Stadium shadows","On clear days the stands and the roof throw their shadow on the pitch. It is longer in winter and in the evening. Switch it off if the ball is hard to follow in the shade."],
	"crowd":["Crowd","How full the stands look and how much supporters move."],
	"grass":["Grass","Blades near the camera and detail in the turf."],
	"detail":["Stadium detail","Roof lights, flags, the skyline and stand details."],
	"player_detail":["Player detail","Medium and High use detailed faces for close shots. Low keeps the lighter match model. Hair density updates next match."],
	"length":["Match length","Real minutes for a full 90-minute match."],
	"replays":["Replays","Shows goals, big saves and near misses again. Press Pass to skip one."],
	"difficulty":["Difficulty","How good the other team is in the matches you play. Professional takes the abilities of its players as they are. Career results you do not play yourself stay the same."],
	"scoring":["Goals","How easily goals are scored in the matches you play, by both teams."],
	"grade":["Live rating","Your match rating stands next to your name, with a short note about what raised or lowered it. Chances, crosses, long passes and tackles count, not only goals."],
	"growth":["Player growth","How fast your player improves through matches and training in Player Career."],
	"injuries":["Injuries","How often players get hurt in career matches. Bookings and bans always count."],
	"venue":["Next venue","Ground used for the next match. Club default follows the home side."],
	"climate":["Career weather","Real: every match has the weather that fits its town, the month and the kick-off time, with rain, wind, fog and snow that change the ball and the grass. As chosen: careers use the conditions below as well."],
	"weather":["Conditions","Time of day and weather for Kick Off, tournaments and great matches. Rain, snow and wind change how the ball rolls and flies and how well everybody can turn."],
	"buttons":["Buttons","Give every action the key and the controller button you like. The hints on the pitch follow."],
	"deadzone":["Stick dead zone","How far the left stick moves before your player runs. Raise it if they move by themselves."],
	"zoom":["Camera zoom","Higher values bring the match camera closer."],
	"rumble":["Vibration","A controller shakes with tackles, fouls and shots."],
	"interviews":["Interviews","A reporter waits after some of your matches in Player Career. Big moments leaves only debuts, hat-tricks, derbies, finals and the like. Off also keeps the newspapers of the next morning away."],
	"matchscenes":["Match day scenes","Short films on the way to a match, before kick-off, at half-time and after the whistle. What you say in them reaches your team mates' legs, a little. Finals and derbies always have some, unless this is off."],
	"scenes":["Story scenes","What happens to you is told in short films: storylines, scenes of ordinary weeks, and great moments such as a Ballon d'Or as a teenager. Off keeps everything in your book, where you can watch it at any time."],
	"ends":["Change ends","After half-time the teams attack the other goal, as in real matches. The camera stays on its side. Off keeps your team attacking to the right."],
	"hands":["Goalkeeper help","Normal keeps your goalkeeper on the right line, slows time for a shot and shows where it goes. Full also comes out and dives when you do not. Off leaves everything to you."],
	"walkout":["Walk-out","Both teams come out of the tunnel before the match. Press Pass to skip it."],
	"volume":["Master volume","Everything you hear."],
	"stands":["Crowd","Songs, cheers and groans from the stands."],
	"voice":["Commentary","Two commentators who follow the match. Off switches them off completely."],
	"banter":["Banter","How often Rupert and Cormac chat with each other when the game is quiet."],
	"captions":["Captions","Shows what the commentators say at the bottom of the screen."]}

static func tab_for(key: String) -> int:
	for i in TABS.size():
		if key in TABS[i][1]: return i
	return 0

static func panel(o,a,selected):
	a.clear("settings")
	a.home.base(a,true)
	var open = tab_for(selected)
	var items = []
	for i in TABS.size(): items.append([TABS[i][0],260,o.panel.bind(a,TABS[i][1][0])])
	a.home.nav(a,items,TABS[open][0])
	a.home.type(a,"SETTINGS",1400,38,54,426,Style.WHITE,true,Style.RIGHT)
	var values = o.values()
	var shown = [selected]
	var help = a.panel(1130,214,696,698)
	var detail = a.paint(1130,214,696,698,func(s):
		var row = HELP[shown[0]]
		Style.tick(s,30,34,40,Style.LIME,9)
		Style.text(s,row[0].to_upper(),Rect2(64,24,600,60),48,Style.WHITE,true)
		Style.prose(s,row[1],Rect2(32,96,632,140),29,Style.SOFT,4)
		Style.text(s,values[shown[0]],Rect2(32,260,632,150),120,Style.LIME,true,Style.CENTRE)
		var count = o.count(shown[0])
		if count:
			var at = o.index(shown[0])
			var gap = minf(60,600.0/count)
			for k in count:
				Style.slab(s,Rect2(348-count*gap*.5+k*gap,440,gap-8,12),Style.LIME if k==at else Color("ffffff2a"),null,0,12*Style.SLANT)
		if shown[0] in ["quality","aa","shadows","crowd","grass","detail","player_detail","render_scale"]:
			Style.text(s,"ESTIMATED LOAD",Rect2(32,540,300,34),23,Style.MUTE)
			var load = o.load()
			Style.meter(s,Rect2(32,582,632,18),load,Color("49c96d") if load<.45 else Style.GOLD if load<.75 else Style.CORAL)
			Style.text(s,"Start with Medium on a GTX 1650 at 1080p",Rect2(32,612,632,34),25,Style.SOFT))
	var rows = TABS[open][1]
	for i in rows.size():
		var key = rows[i]
		var step = minf(92,704.0/rows.size())
		var b = a.button(HELP[key][0]+"    /    "+values[key],214+i*step,o.change.bind(a,key),94,1016,step-10)
		b.nudge = func(by): o.change(a,key,true,by)
		b.sideways = true
		b.px = 32
		b.content = func(s,ink,active):
			var h = step-10
			Style.text(s,HELP[key][0],Rect2(34,0,440,h),32,ink)
			s.stepper(560,980,h*.5,ink if active else Style.LIME,10)
			Style.text(s,values[key],Rect2(584,0,370,h),36,ink,true,Style.CENTRE)
		b.focus_entered.connect(func():
			shown[0] = key
			detail.queue_redraw())
		if key==selected:
			a.first = b
			b.grab_focus()
	a.button("Back",930,a.pause if a.game else a.title,94,330,72)
	if o.warning!="": a.home.type(a,o.warning,1130,945,28,696,Style.CORAL,false,Style.RIGHT)
	a.home.footer(a,"",false,[["DPAD","Change"],["LB+RB","Switch tab"],["B","Back"]],1022)

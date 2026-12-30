extends RefCounted
## Player creator. Every option is described once in OPTIONS and drawn, stepped,
## randomised and saved from that description.

const Style = preload("res://ui/style.gd")
const Preview = preload("res://ui/player_preview.gd")
const RunningForm = preload("res://world/running_form.gd")
const Tailoring = preload("res://world/tailoring.gd")
const BIOGRAPHY := 6
const Look = preload("res://world/athlete_look.gd")
const Flag = preload("res://ui/flag.gd")
const Development = preload("res://career/development.gd")
const Commentary = preload("res://game/commentary.gd")
static var LIME: Color:
	get: return Style.LIME
const WHITE = Style.WHITE
const SOFT = Style.SOFT

const SLIDERS = ["Face width","Face fullness","Forehead","Brow height","Brow angle","Eye size","Eye spacing","Eye slant","Eye opening",
	"Nose width","Nose length","Nose bridge","Nose depth","Nose tip","Cheekbones","Cheeks","Mouth width","Upper lip","Lower lip","Mouth height",
	"Jaw width","Chin length","Chin forward","Ear size","Ear angle"]
const AREAS = [["Head",[0,1,2,14,15]],["Eyes",[5,6,7,8,3,4]],["Nose",[9,10,11,12,13]],["Mouth",[16,17,18,19]],["Jaw",[20,21,22]],["Ears",[23,24]]]
const SAMPLES := [
	["At rest","",Vector4.ZERO],
	["Goal","celebrate",Vector4(.35,0,0,0)],
	["Missed chance","disappointed",Vector4(.23,0,0,0)],
	["Call for a pass","call",Vector4(.32,0,0,0)],
	["Protest","argue",Vector4(.58,0,0,0)],
	["Relief","relief",Vector4(.43,0,0,0)],
	["After a sprint","sprint",Vector4(.95,0,0,0)],
	["Rain","strike",Vector4(.22,1,0,0)],
	["Wet tackle","slide",Vector4(.65,.78,.9,.19)]]
const TABS = [["FACE",["shade","look","eyes","brows","lines","freckles","neck_ink","sample"]],["SHAPE",["area"]],
	["HAIR",["cut","hair_colour","tips","recede","beard","beard_colour"]],["BODY",["height_cm","weight_kg","physique","arm_ink","foot","style","run_style","celebration"]],
	["KIT",["shirt","print_name","shirt_fit","tuck","sleeves","wrist","headband","sock_height","movement"]],
	["BOOTS",["boot_style","boot_tone","boot_accent","ankle_tape","movement"]],["BIOGRAPHY",["position","age","roll","nation","called"]]]

const SHOTS = {"run_style":"body","movement":"body","height_cm":"body","weight_kg":"body","physique":"body","foot":"body","style":"body","celebration":"body","shirt":"back","print_name":"back",
	"arm_ink":"arms","shirt_fit":"torso","tuck":"torso","sock_height":"shins","sleeves":"arms","wrist":"arms","ankle_tape":"boots","boot_style":"boots","boot_tone":"boots","boot_accent":"boots","position":"body","age":"body","roll":"body","nation":"body","called":"head"}
const BODY_ONLY = ["position","age","roll","nation","foot"]
# Pictures on the tiles of the chooser. Rows without one show words or numbers.
const PICTURES = {"shade":"head","look":"face","eyes":"eyes","brows":"eyes","lines":"face","neck_ink":"neck","arm_ink":"arms","cut":"head","hair_colour":"head","tips":"head",
	"recede":"face","beard":"face","beard_colour":"face","headband":"head","ankle_tape":"boots","boot_style":"boots","boot_tone":"boots","boot_accent":"boots","celebration":"cheer"}
const ABILITIES = ["Sharper passing","Stronger shooting","Higher sprint speed"]
const HANDS = ["Longer and more exact kicks","Sharper reflexes on the line","Faster off the line"]
const HEADBANDS = ["None","White","Black","Club colour","Red"]
const WRISTS = ["None","White tape","Black tape"]
# What builds before 0.7.0 show for each newer choice.
const OLD_HAIR = Look.LEGACY_HAIR
const OLD_FACE = [0,1,2,3,0,2,3,3,3,3,3,3,2,2,0,2,3,3,2]

var app
var fresh := false
var overall := 0	# rolled for the chosen age
var value := {}
var pulls := []
var rows := {}
var tab := 0
var name_field: LineEdit
var place_field: LineEdit
var number_field: LineEdit
var preview
var card: Control
var hint: Label
var squad_look := {}
var name_draft := ""
var place_draft := ""

func _in_goal() -> bool: return value.has("position") and Development.POSITIONS[value.position]=="GK"

## A new goalkeeper is tall and wears the one, unless somebody has chosen something else.
func _moved(id: String):
	if id!="position" or not fresh: return
	if _in_goal():
		if value.shirt==9: value.shirt = 0
		if value.height_cm==18: value.merge({"height_cm":28,"weight_kg":27},true)
	else:
		if value.shirt==0: value.shirt = 9
		if value.height_cm==28 and value.weight_kg==27: value.merge({"height_cm":18,"weight_kg":18},true)

## Everything that can be chosen: a list of words, or a range of numbers.
func options(id: String) -> Array:
	match id:
		"run_style": return RunningForm.NAMES
		"movement": return Preview.MOVES
		"sample": return SAMPLES.map(func(row): return row[0])
		"shade": return Look.SHADE_NAMES
		"look": return range(1,Look.FACES+1)
		"eyes": return Look.EYE_NAMES
		"brows": return ["Very thin","Thin","Natural","Thick","Very thick"]
		"lines": return ["None","Light","Some","Deep"]
		"freckles": return ["No","Yes"]
		"neck_ink": return Look.NECK_NAMES
		"arm_ink": return Look.ARM_NAMES
		"area": return AREAS.map(func(area): return area[0])
		"cut": return Look.STYLES.map(func(cut): return cut.name)
		"hair_colour": return Look.HAIR_NAMES
		"tips": return ["Same colour"]+Look.HAIR_NAMES
		"recede": return ["Full","Slightly back","Back","Receding"]
		"beard": return Look.WHISKERS.map(func(kind): return kind.name)
		"beard_colour": return ["Like the hair"]+Look.HAIR_NAMES
		"height_cm": return range(160,207)
		"weight_kg": return range(55,106)
		"physique": return Look.BUILD_NAMES
		"foot": return ["Right","Left"]
		"style": return ["Distributor","Shot stopper","Sweeper"] if _in_goal() else ["Playmaker","Finisher","Sprinter"]
		"celebration": return ["Salute","Wings","Fist pump","Knee slide","Dance","Hip hop"]
		"shirt": return range(1,100)
		"print_name": return ["Surname","First name","No name"]
		"sleeves": return Tailoring.SLEEVES
		"shirt_fit": return Tailoring.FITS
		"sock_height": return Tailoring.HEIGHTS
		"tuck": return ["Untucked","Tucked in"]
		"wrist": return WRISTS
		"headband": return HEADBANDS
		"ankle_tape": return Look.ANKLE_TAPE
		"boot_style": return Look.BOOT_STYLES
		"boot_tone","boot_accent": return Look.BOOT_NAMES
		"position": return Development.POSITIONS
		"age": return range(Development.YOUNGEST,Development.YOUNGEST+Development.AGES.size())
		"roll": return ["Roll again"]
		"nation": return nations()
		"called": return called()
	return []

const LABELS = {"run_style":"Running style","movement":"Movement preview","sample":"Match preview","shade":"Skin tone","look":"Face","eyes":"Eyes","brows":"Eyebrows","lines":"Lines","freckles":"Freckles","neck_ink":"Neck tattoo","arm_ink":"Arm tattoos","area":"Part of the face",
	"cut":"Hair","hair_colour":"Hair colour","tips":"Tips","recede":"Hairline","beard":"Facial hair","beard_colour":"Beard colour",
	"height_cm":"Height","weight_kg":"Weight","physique":"Build","foot":"Foot","style":"Play style","celebration":"Celebration","shirt":"Shirt number",
	"print_name":"Name on shirt","shirt_fit":"Shirt fit","tuck":"Shirt hem","sock_height":"Sock height","sleeves":"Sleeves","wrist":"Wrist","headband":"Headband","ankle_tape":"Ankle tape","boot_style":"Boot design","boot_tone":"Boot colour","boot_accent":"Boot details",
	"position":"Position","age":"Age","roll":"Overall","nation":"Nation","called":"Commentators say"}

static var countries := []
static func nations() -> Array:
	if countries.is_empty():
		countries = Flag.FLAGS.keys().filter(func(country): return country not in Flag.ALIAS)
		countries.sort()
	return countries

## Names the commentators can say. The first entry follows the name above.
static var recorded := []
static func called() -> Array:
	if recorded.is_empty(): recorded = ["Your surname"]+Commentary.names().map(func(word): return word.capitalize() if not "'" in word else word.left(1).to_upper()+word.substr(1))
	return recorded

## What they will say for the name as it stands, or nothing if it is not recorded.
func _heard() -> String:
	if value.called>0: return Commentary.names()[value.called-1]
	var word = Commentary.key(name_field.text if is_instance_valid(name_field) and app.page=="profile" else name_draft)
	return word if Commentary.knows(word) else ""

# ---- opening and saving ----

func open(a,new_player=false):
	app = a
	fresh = new_player
	var p = a.career.squad()[9]
	name_draft = p.name
	place_draft = p.birthplace
	squad_look = {}
	if not fresh and p.has("uid"):
		var original = Look.likeness({"uid":p.uid})
		if original.has("look"): squad_look = original
	var tape = int(p.get("accessory",0))
	var kit_cut := Tailoring.settings(p,p.get("position","") == "GK")
	value = {
		"height_cm":int(p.height_cm)-160,"weight_kg":int(p.weight_kg)-55,"foot":int(p.foot=="Left"),"style":int(p.style),
		"run_style":RunningForm.resolve(p,70),"celebration":int(p.get("celebration",0)),"shirt":int(p.get("shirt",10))-1,"print_name":int(p.get("print_name",0)),
		"shirt_fit":kit_cut.x,"sock_height":kit_cut.y,"tuck":kit_cut.z,"sleeves":kit_cut.w,"wrist":int(p.get("wrist",tape if tape < 3 else 0)),"headband":int(p.get("headband",0)),
		"ankle_tape":Look.ankle_tape(p,0),"boot_style":Look.boot_style(p,0),"boot_tone":int(p.get("boot_tone",Look.BOOT_TONES[int(p.get("boot",p.boots))][0])),"boot_accent":int(p.get("boot_accent",Look.BOOT_TONES[int(p.get("boot",p.boots))][1])),
		"position":maxi(0,Development.POSITIONS.find(p.position)),"age":(18 if new_player else int(p.age))-Development.YOUNGEST,"roll":0,"nation":maxi(0,nations().find(p.nation)),"called":Commentary.names().find(p.get("called",""))+1}
	value.sample = 0
	value.movement = 0
	_appearance(p,new_player)
	for id in value: value[id] = clampi(value[id],0,options(id).size()-1)
	overall = Development.roll(age()) if new_player else roundi(a.career.skill)
	draw(0)

# A previous career may have saved the generated face before a description
# existed. Let the user try the current one without changing their save.
func _appearance(p: Dictionary,new_player: bool):
	var seen = Look.resolve(Look.identity(p,70),int(p.skin),int(p.get("cut",p.get("hair",-1))),p)
	value.merge({"shade":seen.shade,"look":seen.face,"eyes":seen.eyes,"brows":clampi(roundi(p.get("brows",0.0)*2)+2,0,4),
		"lines":clampi(roundi(maxf(0,p.get("lines",0.0))*3),0,3),"freckles":int(p.get("freckles",p.get("beard",p.get("face",0))==1)),"area":0,
		"cut":seen.hair,"hair_colour":2 if new_player and not p.has("hair_colour") else seen.colour_id,"tips":int(p.get("tips",-1))+1,
		"recede":clampi(roundi(p.get("recede",0.0)*3),0,3),"beard":int(p.get("beard",p.get("face",0))),"beard_colour":int(p.get("beard_colour",-1))+1,
		"physique":Look.physique(p),"neck_ink":int(p.get("neck_ink",0)),"arm_ink":int(p.get("arm_ink",0))},true)
	if value.beard==1: value.beard = 0
	pulls = p.get("pulls",[]).duplicate() if new_player else Look.proportions(p)
	pulls.resize(SLIDERS.size())
	for i in pulls.size():
		if pulls[i]==null: pulls[i] = 0.0

func restore_squad_look():
	if squad_look.is_empty(): return
	_appearance(squad_look,false)
	if tab==1: draw(tab)
	else: refresh()
	preview.shot = "head"
	hint.text = "Squad face, hair and build applied. Save changes to keep them."

func age() -> int:
	return Development.YOUNGEST+value.age if fresh else int(app.career.squad()[9].age)

## The choices in the form a roster entry stores them.
func details() -> Dictionary:
	var v = value
	var out = {"height_cm":160+v.height_cm,"weight_kg":55+v.weight_kg,"physique":v.physique,"shirt":v.shirt+1,"foot":["Right","Left"][v.foot],
		"face":OLD_FACE[v.beard] if not v.freckles or v.beard else 1,"beard":v.beard,"accessory":3 if v.sleeves else v.wrist,"celebration":v.celebration,"run_style":v.run_style,
		"cut":v.cut,"boot":clampi(v.boot_tone,0,5),"look":v.look,"hair_colour":v.hair_colour,"shade":v.shade,"eyes":v.eyes,
		"brows":(v.brows-2)*.5,"lines":v.lines/3.0,"freckles":bool(v.freckles),"recede":v.recede/3.0,"sleeves":v.sleeves,"wrist":v.wrist,"shirt_fit":v.shirt_fit,"sock_height":v.sock_height,"tuck":v.tuck,
		"headband":v.headband,"neck_ink":v.neck_ink,"arm_ink":v.arm_ink,"ankle_tape":v.ankle_tape,"boot_style":v.boot_style,"boot_tone":v.boot_tone,"boot_accent":v.boot_accent,"print_name":v.print_name,"pulls":pulls.duplicate()}
	for id in ["tips","beard_colour"]: out[id] = v[id]-1
	return out

func save():
	_keep_text()
	if name_draft.strip_edges().is_empty():
		hint.text = "Enter a name to continue."
		name_field.grab_focus()
		return
	var career = app.career
	if fresh:
		career.set_origin(0 if age()<18 else 1 if age()<23 else 2,options("foot")[value.foot],options("nation")[value.nation],options("position")[value.position],age(),overall)
	var p = career.squad()[9]
	p.merge(details(),true)
	for id in ["tips","beard_colour"]:
		if p[id]<0: p.erase(id)
	p.birthplace = place_draft.strip_edges()
	if value.called>0: p.called = Commentary.names()[value.called-1]
	else: p.erase("called")
	career.customize(name_draft,Look.SHADE_TONES[value.shade],OLD_HAIR[value.cut],mini(value.boot_tone,3),value.style)
	app.hub()

func leave():
	if fresh: app.title()
	else: app.hub()

# ---- choosing from a pop-up ----

## A click on a row with many choices shows all of them.
func press(id: String):
	if options(id).size()>3 and id not in ["area","roll"] and not id.begins_with("pull"): choose(id)
	else: step(id)

func choose(id: String):
	_keep_text()
	var list = options(id)
	var before = value[id]
	var unit = " cm" if id=="height_cm" else " kg" if id=="weight_kg" else ""
	var words = list.map(func(v): return str(v)+unit)
	var numbers = list[0] is int and id!="look"
	if id=="look": words = list.map(func(v): return "Face %d"%v)
	var allowed = range(list.size())
	if id=="beard":
		# The second entry only exists for old saves.
		allowed.erase(1)
		words = allowed.map(func(i): return words[i])
	var pictured = PICTURES.has(id)
	var size = Vector2(212,236) if pictured else Vector2(142,86) if numbers else Vector2(280,92)
	var note = {"run_style":"Rotate to compare the arm swing and lean. Pace stays the same.","movement":"Preview only. Pick Stand to return to the resting pose.","sample":"Preview only. Zoom out to check the kit.","nation":"%d countries. You can play for the one you pick."%list.size(),"age":"Older players start with a higher overall.","shirt":"Numbers 1 to 99.","called":"Type a few letters. You hear each one you point at."}.get(id,"%d choices"%allowed.size())
	app.picker.open(app,{"title":LABELS[id],"note":note,"words":words,"at":maxi(0,allowed.find(before)),"tile":size,"plain":numbers,
		"figure":func(window):
			var at = window.FIGURE
			preview = app.stand(app.club_kit(),at.position.x,at.position.y,at.size.x,at.size.y,.17)
			preview.interactive = true
			preview.mouse_filter = Control.MOUSE_FILTER_PASS
			_look_at(id)
			_dress(),
		"card":func(s,i):
			if id=="nation": Flag.paint(s,Rect2(s.size.x*.5-54,28,108,72),list[i])
			else: Style.text(s,name_draft.to_upper() if name_draft!="" else "YOUR PLAYER",Rect2(0,48,s.size.x,56),40,WHITE,true,Style.CENTRE)
			Style.text(s,words[i],Rect2(0,108,s.size.x,62),50,LIME,true,Style.CENTRE),
		"paint":func(s,i,area,ink,active): _tile(s,id,allowed[i],words[i],area,ink,active,pictured,numbers),
		"try_on":func(i):
			value[id] = allowed[i]
			_moved(id)
			if id=="age": overall = Development.roll(age())
			_dress()
			if id=="celebration": preview.celebrate()
			if id=="called" and _heard()!="": Commentary.sample(app,_heard()),
		"done":func(i):
			value[id] = before if i<0 else allowed[i]
			_moved(id)
			if id=="age" and i>=0: _roll()
			draw(tab,id)})

func _tile(s,id,at,words,area,ink,active,pictured,numbers):
	if pictured:
		var who = _looks()
		who[id] = at if id not in ["tips","beard_colour"] else at-1
		if id in ["tips","beard_colour"] and at==0: who.erase(id)
		if id=="shade": who.skin = Look.SHADE_TONES[at]
		elif id=="cut": who.hair = at
		elif id=="brows": who.brows = (at-2)*.5
		elif id in ["recede","lines"]: who[id] = at/3.0
		if PICTURES[id]!="": who.shot = PICTURES[id]
		var room = Rect2(6,6,area.size.x-12,area.size.y-52)
		s.draw_rect(room,Style.blue("0a1f45") if not active else Color(Style.NAVY,.55))
		var edge = minf(room.size.x,room.size.y)
		app.Face.paint(s,Rect2(room.get_center().x-edge*.5,room.end.y-edge,edge,edge),app.faces,who,app.club_kit())
		var swatch = {"hair_colour":Look.HAIR_COLOURS,"boot_tone":Look.BOOT_COLOURS,"boot_accent":Look.BOOT_COLOURS}.get(id)
		if swatch: Style.rounded(s,Rect2(room.end.x-40,room.position.y+10,30,30),Color(swatch[at]).lightened(.08),6,Color("ffffff90"),2)
		Style.text(s,words,Rect2(6,area.size.y-46,area.size.x-12,44),25,ink,false,Style.CENTRE)
	elif id=="nation":
		Flag.paint(s,Rect2(16,22,72,48),options(id)[at])
		Style.text(s,words,Rect2(102,0,area.size.x-112,area.size.y),28,ink)
	else:
		Style.text(s,words,area,38 if numbers else 32,ink,true,Style.CENTRE)

## The draft as a roster entry that the portrait renderer understands.
func _looks() -> Dictionary:
	var who = details()
	who.merge({"id":10,"number":value.shirt+1,"skin":Look.SHADE_TONES[value.shade],"hair":value.cut,"boots":value.boot_tone%6,
		"position":options("position")[value.position],"age":age(),"nation":options("nation")[value.nation]},true)
	for id in ["tips","beard_colour"]:
		if who[id]<0: who.erase(id)
	return who

## Puts the current choices on the large figure.
func _dress():
	var info = details()
	info.kit = app.club_kit()
	info.name = name_field.text if is_instance_valid(name_field) and app.page=="profile" else name_draft
	info.position = options("position")[value.position]
	if tab in [4,5]: preview.movement = value.movement
	preview.show_kit(Look.SHADE_TONES[value.shade],value.cut,value.boot_tone%6,info)
	if tab == 0 and value.sample > 0:
		var sample = SAMPLES[value.sample]
		var m = preview.model
		m.response.sample = sample[1]
		m.response.wear = sample[2]
		m.response.exertion = sample[2].x
		m.response.apply(m.face.material_override,m.limb_surface.material_override,m.outfit.material_override)

# ---- changing values ----

func step(id: String, by := 1):
	if id.begins_with("pull"):
		var n = int(id.trim_prefix("pull"))
		pulls[n] = clampf(snappedf(pulls[n]+by*.1,.1),-1,1)
	else:
		value[id] = posmod(value[id]+by,options(id).size())
		_moved(id)
		if id=="beard" and value.beard==1: value.beard = posmod(1+signi(by),options(id).size())
		if id=="area":
			draw(tab,"area")
			return
		if id in ["age","roll"]: _roll()
		if id=="shirt" and is_instance_valid(number_field): number_field.text = str(value.shirt+1)
		if id=="called" and _heard()!="": Commentary.sample(app,_heard())
	refresh()

## A new overall for the chosen age, different from the last one if possible.
func _roll():
	var last = overall
	for attempt in 8:
		overall = Development.roll(age())
		if overall!=last: break

func randomise():
	var ids = ["shade","look","eyes","brows","cut","hair_colour","beard","recede"] if tab in [0,1,2] else TABS[tab][1]
	for id in ids:
		if _locked(id) or id == "movement": continue
		value[id] = randi()%options(id).size()
	if tab in [0,1,2]:
		if value.beard==1 or randf()<.4: value.beard = 0
		if randf()<.7: value.recede = 0
		# Natural colours, and eyes that go with the skin.
		value.hair_colour = Look.pick(Look.HAIR_POOL[Look.SHADE_TONES[value.shade]],randi())
		value.eyes = Look.pick(Look.EYES[Look.SHADE_TONES[value.shade]],randi())
		value.tips = 0
		value.neck_ink = 0 if randf()<.8 else randi()%5
		value.beard_colour = 0
		for i in pulls.size(): pulls[i] = snappedf(clampf(randfn(0,.34),-.8,.8),.1)
	if tab == BIOGRAPHY and fresh: _roll()
	if tab==4 and is_instance_valid(number_field): number_field.text = str(value.shirt+1)
	refresh()

func _locked(id: String) -> bool:
	return not fresh and id in BODY_ONLY

func _keep_text():
	if is_instance_valid(name_field) and app.page=="profile":
		name_draft = name_field.text
		place_draft = place_field.text

# ---- drawing ----

func draw(open_tab: int, focus_id := ""):
	_keep_text()
	var a = app
	a.clear("profile")
	tab = open_tab
	a.home.base(a,true)
	a.home.heading(a,"Create your player" if fresh else "Edit your player")
	rows.clear()
	preview = a.stand(a.club_kit(),980,40,846,872,.10)
	preview.interactive = true
	preview.mouse_filter = Control.MOUSE_FILTER_PASS
	card = a.paint(980,40,846,872,_card)
	for item in [["FULL NAME",96,380],["BIRTHPLACE",484,280],["NUMBER",782,170]]: a.label(item[0],item[1],204,20,SOFT,item[2])
	name_field = a.text_input(name_draft,94,236,376)
	name_field.max_length = 24
	place_field = a.text_input(place_draft,482,236,286)
	number_field = a.text_input(str(value.shirt+1),780,236,180)
	number_field.max_length = 2
	number_field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	number_field.text_changed.connect(_typed_number)
	name_field.text_changed.connect(func(_text):
		card.queue_redraw()
		if rows.has("called"): rows.called.queue_redraw())
	name_field.text_submitted.connect(func(_text): place_field.grab_focus())
	place_field.text_submitted.connect(func(_text): number_field.grab_focus())
	number_field.text_submitted.connect(func(_text): _first().grab_focus())
	number_field.focus_exited.connect(func(): number_field.text = str(value.shirt+1))
	number_field.focus_entered.connect(func(): preview.shot = "back")
	var x = 94
	for i in TABS.size():
		var wide = [108,113,102,108,87,119,205][i]
		var b = a.home.tile(a,x,316,wide+15,54,draw.bind(i))
		b.caption = TABS[i][0]
		b.tab = true
		b.current = i==tab
		b.accessibility_name = TABS[i][0].capitalize()
		a.tabs.append([draw.bind(i),i==tab])
		x += wide+1
	var ids = TABS[tab][1].duplicate()
	if tab==1:
		for n in AREAS[value.area][1]: ids.append("pull%d"%n)
	var spacing = 56 if tab in [3,4] else (64 if tab == 0 else 73)
	var row_height = 53 if tab in [3,4] else (60 if tab == 0 else 65)
	for i in ids.size():
		var id = ids[i]
		var b = a.button("",386+i*spacing,press.bind(id),94,866,row_height)
		b.nudge = func(by): step(id,by)
		b.sideways = true
		b.disabled = _locked(id)
		b.content = _row.bind(id)
		b.focus_entered.connect(_look_at.bind(id))
		rows[id] = b
	if tab==3:
		a.button("Play celebration",386+ids.size()*spacing,func(): preview.celebrate(),94,866,row_height).mark = "forward"
	hint = a.label("",96,898,20,LIME,866)
	a.button("Start career" if fresh else "Save changes",930,save,94,340,72).strong = true
	a.button("Cancel",930,leave,446,220,72)
	a.button("Randomise",930,randomise,678,282,72).mark = "swap"
	var can_reset = not squad_look.is_empty()
	if can_reset: a.button("Squad look",930,restore_squad_look,980,300,72)
	a.button("Rotate",930,func(): preview.turn(),1292 if can_reset else 980,260 if can_reset else 414,72)
	a.button("Zoom",930,func(): preview.zoom(),1564 if can_reset else 1412,262 if can_reset else 414,72)
	a.home.footer(a,"",false,[["DPAD","Change"],["A","See all"],["LB+RB","Switch tab"],["B","Cancel"]],1022)
	refresh()
	a.first = rows.get(focus_id,_first())
	a.first.grab_focus()
	if focus_id=="": _look_at(ids[0])

func _typed_number(text: String):
	var digits = ""
	for c in text:
		if c.is_valid_int(): digits += c
	if digits!=text:
		number_field.text = digits
		number_field.caret_column = digits.length()
	if digits!="" and int(digits) in range(1,100):
		value.shirt = int(digits)-1
		refresh()

func _first():
	for id in rows:
		if not rows[id].disabled: return rows[id]
	return rows.values()[0]

func _look_at(id: String):
	if tab == 3:
		preview.movement = Preview.SPRINT if id == "run_style" else 0
		if id == "run_style" and is_zero_approx(preview.yaw): preview.yaw = -.73
		if is_instance_valid(hint): _body_hint()
	preview.shot = SHOTS.get(id,"head")
func _body_hint():
	hint.text = "Rotate to compare the arm swing and lean. Pace stays the same." if preview.movement else (HANDS if _in_goal() else ABILITIES)[value.style]

func shown(id: String) -> String:
	if id.begins_with("pull"): return "%+d"%roundi(pulls[int(id.trim_prefix("pull"))]*10)
	if id=="age": return str(age())
	if id=="roll": return "%d   •   roll again"%overall if fresh else str(overall)
	if id=="called" and value.called==0: return "Your surname" if _heard()!="" else "No name   •   pick one"
	return str(options(id)[value[id]])

func refresh():
	for id in rows:
		# Kept as text for screen readers; the row draws itself.
		rows[id].text = _label(id)+"   /   "+shown(id)
		rows[id].queue_redraw()
	hint.text = ["Click a row to see every choice. The arrows go one step back or forward.","Pick a part, then shape it from −10 to +10.","","","Rotate to see the fit, or zoom out to view the full kit.","Choose the boots, colours and ankle tape for your player.","Footballers aged %d are usually rated %d to %d. Under 18 you start in the academy."%([age()]+Development.AGES[clampi(age()-Development.YOUNGEST,0,Development.AGES.size()-1)]) if fresh else ""][tab]
	if tab == 3: _body_hint()
	if tab in [4,5] and value.movement > 0:
		hint.text = "Movement preview is on. Choose Stand to return to the resting pose."
	if tab == 0 and value.sample > 0:
		hint.text = "Preview only. Zoom out for the kit or choose At rest to reset."
	_dress()
	card.queue_redraw()

func _label(id: String) -> String:
	return SLIDERS[int(id.trim_prefix("pull"))] if id.begins_with("pull") else LABELS[id]

func _row(s,ink,active,id):
	var wide = s.size.x
	var row = s.size.y
	var compact = row <= 60
	Style.text(s,_label(id),Rect2(28,0,300,row),27 if compact else 29,ink)
	var dark = active and not s.disabled
	if not s.disabled:
		s.stepper(382,wide-30,row*.5,ink if active else LIME)
	if id.begins_with("pull"):
		var v = pulls[int(id.trim_prefix("pull"))]
		var bar = Rect2(420,28,300,12)
		s.draw_rect(bar,Color(ink,.20))
		var mid = bar.get_center().x
		s.draw_rect(Rect2(minf(mid,mid+v*150),28,absf(v)*150,12),Style.NAVY if dark else LIME)
		s.draw_rect(Rect2(mid-1.5,22,3,24),Color(ink,.8))
		s.draw_circle(Vector2(mid+v*150,34),11,Style.NAVY if dark else WHITE,true,-1,true)
		Style.text(s,shown(id),Rect2(730,0,88,67),32,ink,true,Style.CENTRE)
		return
	var list = options(id)
	var at = value[id]
	var few = list.size()<=18
	var words = shown(id)+(" cm" if id=="height_cm" else " kg" if id=="weight_kg" else "")
	Style.text(s,words,Rect2(410,-5,wide-470,row),30 if compact else 32,ink if active or s.disabled else WHITE,true,Style.CENTRE)
	var swatch = null
	match id:
		"shade": swatch = SHADE_SWATCHES[at]
		"hair_colour": swatch = Color(Look.HAIR_COLOURS[at]).lightened(.10)
		"tips","beard_colour": swatch = Color(Look.HAIR_COLOURS[at-1]).lightened(.10) if at else null
		"eyes": swatch = [Color("6b4527"),Color("8aa5b8"),Color("8f9b74"),Color("8c6334")][at]
		"boot_tone","boot_accent": swatch = Color(Look.BOOT_COLOURS[at])
		"nation": Flag.paint(s,Rect2(wide-116,17,52,34),list[at])
	if swatch: Style.rounded(s,Rect2(wide-98,(row-34)*.5,34,34),swatch,6,Color("ffffff80"),2)
	if s.disabled: return
	var on = Style.NAVY if dark else LIME
	if few:
		var gap = minf(18,270.0/list.size())
		var x = 410+(wide-470-list.size()*gap)*.5
		for k in list.size(): s.draw_rect(Rect2(x+k*gap,44 if compact else 54,gap-4,4),on if k == at else Color(ink,.25))
	else:
		var bar = Rect2(530,44 if compact else 54,wide-710,4)
		s.draw_rect(bar,Color(ink,.25))
		s.draw_rect(Rect2(bar.position.x+(bar.size.x-22)*at/(list.size()-1.0),bar.position.y-3,22,10),on)

const SHADE_SWATCHES = [Color("f6d3bf"),Color("eebf9f"),Color("dfae8a"),Color("c68e63"),Color("ad764d"),Color("9b6641"),Color("8a5735"),Color("6b4229"),Color("523322"),Color("3b251a")]

func _card(s):
	Style.text(s,value.shirt+1,Rect2(30,14,220,120),124,Color("ffffffd0"),true)
	Style.text(s,overall,Rect2(620,18,196,92),88,LIME,true,Style.RIGHT)
	Style.text(s,"OVERALL",Rect2(620,102,196,30),23,SOFT,false,Style.RIGHT)
	Style.fade(s,Rect2(2,732,842,138),Style.blue("04102a00"),Style.blue("04102ae0"),true)
	var p = app.career.squad()[9]
	Flag.paint(s,Rect2(30,780,72,48),options("nation")[value.nation] if fresh else p.nation)
	Style.text(s,name_field.text.to_upper() if name_field.text!="" else "YOUR NAME",Rect2(122,762,690,52),48,WHITE,true)
	Style.text(s,"%s   •   Age %d   •   %d cm   •   %s"%[options("position")[value.position] if fresh else p.position,age(),160+value.height_cm,app.career.club],Rect2(124,812,690,34),25,SOFT)

extends RefCounted
## Who plays in the scenes: invented people who accompany a career. Real players only
## appear as silent team mates. A team mate who speaks has a face that belongs to nobody.

const Look = preload("res://world/athlete_look.gd")
const WOMAN := [-.35,-.1,-.2,.6,.25,.9,.05,.35,.5,-.6,-.5,-.6,-.4,-.3,.3,-.4,-.1,.45,.45,.2,-1.0,-.7,-.6,-.5,-.3]
# label over the subtitle, voice, and how they look. cut and colour are those of world/athlete_look.gd.
const PEOPLE := {
	"agent":{"label":"AGENT","voice":"agent","age":44,"tall":183,"skin":0,"look":1,"cut":20,"hair":1,"beard":4,"wear":["jacket","2a2d36","1c1e25","f2f3f5",2]},
	"coach":{"label":"ASSISTANT COACH","voice":"coach","age":54,"tall":181,"skin":0,"look":6,"cut":18,"hair":7,"beard":4,"lines":.8,"wear":["club"]},
	"trainer":{"label":"FITNESS COACH","voice":"trainer","woman":true,"age":36,"tall":172,"skin":2,"look":9,"cut":8,"hair":0,"wear":["club"]},
	"kit":{"label":"KIT MAN","voice":"kit","age":62,"tall":174,"kilo":86,"skin":0,"look":8,"cut":18,"hair":10,"beard":2,"lines":1.0,"wear":["tee","5a6472","2c3038"]},
	"physio":{"label":"PHYSIO","voice":"physio","woman":true,"age":41,"tall":168,"skin":0,"look":4,"cut":17,"hair":9,"wear":["tee","f2f4f6","2a4a7a"]},
	"press":{"label":"IMOGEN HALE","voice":"I","woman":true,"age":34,"tall":170,"skin":0,"look":4,"cut":6,"hair":3,"wear":["jacket","7a2f3a","22242c","f4f1ea",2]},
	"host":{"label":"BIG DEL","voice":"host","age":47,"tall":186,"kilo":98,"skin":2,"look":5,"cut":19,"hair":0,"beard":8,"wear":["tee","c9803a","2a2c34"]},
	"media":{"label":"PRESS OFFICER","voice":"media","woman":true,"age":29,"tall":166,"skin":1,"look":10,"cut":28,"hair":1,"wear":["jacket","2f4a6a","22242c","f4f4f6",2]},
	"boss":{"label":"SPORTING DIRECTOR","voice":"boss","woman":true,"age":51,"tall":171,"skin":0,"look":8,"cut":29,"hair":4,"lines":.4,"wear":["jacket","1f2430","1f2430","f4f4f6",2]},
	"owner":{"label":"CHAIRMAN","voice":"owner","age":66,"tall":178,"kilo":88,"skin":0,"look":0,"cut":20,"hair":10,"lines":1.0,"wear":["suit",12]},
	"milo":{"label":"MILO","voice":"milo","age":21,"tall":179,"skin":1,"look":11,"cut":26,"hair":2,"wear":["jacket","4a6a4a","2b3346","e8e2d2",3]},
	"scout":{"label":"THE MAN AT THE FENCE","voice":"scout","age":64,"tall":176,"skin":0,"look":6,"cut":18,"hair":10,"beard":3,"greybeard":true,"lines":1.0,"wear":["jacket","5a4a38","33302c","d9d2c4",2]},
	"barber":{"label":"DEZ","voice":"barber","age":38,"tall":180,"skin":3,"look":3,"cut":15,"hair":0,"beard":7,"wear":["tee","1c1d22","2a2c34"]},
	"mate":{"label":"TEAM MATE","voice":"mate","age":25,"tall":184,"skin":2,"look":7,"cut":10,"hair":0,"beard":4,"wear":["same"]},
	"mate2":{"label":"TEAM MATE","voice":"mate2","age":29,"tall":187,"skin":0,"look":0,"cut":21,"hair":4,"beard":3,"wear":["same"]},
	"skip":{"label":"THE OLD CAPTAIN","voice":"skip","age":35,"tall":186,"skin":0,"look":1,"cut":9,"hair":1,"beard":8,"lines":.3,"wear":["same"]},
	"rookie":{"label":"THE NEW BOY","voice":"rookie","age":17,"tall":176,"skin":1,"look":5,"cut":29,"hair":2,"wear":["same"]},
	"ida":{"label":"IDA","voice":"kid","woman":true,"child":.68,"age":10,"tall":176,"skin":0,"look":4,"cut":6,"hair":8,"wear":["tee","f2c0cc","6a7a9a"]},
	"voss":{"label":"STERLING VOSS","voice":"voss","age":49,"tall":187,"skin":0,"look":10,"cut":20,"hair":7,"wear":["suit",7]},
	"noor":{"label":"NOOR","voice":"noor","woman":true,"age":33,"tall":169,"skin":1,"look":5,"cut":28,"hair":0,"wear":["jacket","3a3a42","2b3346","d9b45a",3]},
	"doctor":{"label":"DOCTOR","voice":"doctor","woman":true,"age":46,"tall":173,"skin":2,"look":9,"cut":24,"hair":0,"wear":["jacket","f4f6f8","3a4a5e","9ac0d6",2]},
	"teacher":{"label":"MATHS TEACHER","voice":"teacher","age":58,"tall":175,"skin":0,"look":8,"cut":18,"hair":7,"beard":4,"lines":.7,"wear":["jacket","6a5a3a","3a3a40","e8e2d2",2]},
	"fan":{"label":"SUPPORTER","voice":"fan","age":45,"tall":177,"kilo":90,"skin":0,"look":0,"cut":0,"hair":2,"beard":4,"wear":["fan"]},
	"fan2":{"label":"SUPPORTER","voice":"fan2","woman":true,"age":39,"tall":167,"skin":3,"look":3,"cut":24,"hair":0,"wear":["fan"]},
	"anchor":{"label":"NEWS","voice":"R","age":41,"tall":178,"skin":0,"look":1,"cut":21,"hair":1,"wear":["suit",3]},
	"pundit":{"label":"THE EXPERT","voice":"C","age":57,"tall":184,"kilo":88,"skin":0,"look":6,"cut":20,"hair":7,"beard":0,"lines":.8,"wear":["suit",8]},
	"gran":{"label":"GRANDMOTHER","voice":"gran","woman":true,"age":72,"tall":163,"skin":0,"look":8,"cut":17,"hair":7,"lines":1.0,"wear":["tee","7a86a8","3b3a40"]}}
# A preset voice of ZONOS3-Mini for every key and how high it is played. See tools/voice/story.py.
const VOICES := {
	"agent":["Lorenzo_it_M_1",1.0],"coach":["Wolfgang_de_M_1",.98],"trainer":["Leonor_pt_F_1",1.0],"kit":["Cillian_en-Irish_M_1",.92],"physio":["Savannah_en-American_F_1",1.0],"I":["Imogen_en-British_F_1",1.0],"host":["Thaddeus_en-announcervoice_M_1",1.0],
	"media":["Ananya_hi_F_1",.98],"boss":["Liesel_de_F_1",.97],"doctor":["Seoyeon_ko_F_1",.98],"owner":["Rupert_en-British_M_1",.91],"teacher":["Rupert_en-British_M_1",.97],"milo":["Jett_en-energetic_M_1",.95],"scout":["Wyatt_en-American_M_1",1.0],"barber":["Arjun_hi_M_1",.97],
	"mate":["Rodrigo_es_M_1",1.0],"mate2":["Chaitanya_te_M_1",1.0],"skip":["Thiago_pt_M_1",1.0],"rookie":["Haoran_zh-energetic_M_1",1.0],"voss":["Gaspard_fr_M_1",1.03],"kid":["Sakura_en-anime_F_1",1.04],"noor":["Sravya_te_F_1",1.0],"fan":["Cillian_en-Irish_M_1",1.0],"fan2":["Ximena_es_F_1",1.0],
	"gran":["Morgana_en-witch_F_1",.97],"family_m":["Ginevra_it_F_1",.98],"family_f":["Ginevra_it_F_1",1.06],"family_d":["Minjun_ko_M_1",.92],"family_b":["Minjun_ko_M_1",1.03],"R":["Rupert_en-British_M_1",1.0],"C":["Cillian_en-Irish_M_1",1.0]}
const FAMILY := {"partner":["family_f",true,41,28,"5a4a7a"],"husband":["family_b",false,43,20,"4a5a6a"],"sister":["family_f",true,23,6,"8a4a6a"],"brother":["family_b",false,27,4,"3a5a7a"],"mother":["family_m",true,49,28,"5a7a6a"],"father":["family_d",false,52,18,"4a5a72"],"grandmother":["gran",true,72,17,"7a86a8"],"uncle":["family_d",false,50,0,"6a5a4a"]}
# What the player wears where. Everywhere else it is the training gear of the club.
const DRESS := {"dressing":"kit","tunnel":"kit","arena":"kit","pitch":"own","kitchen":"own","living":"own","flat":"own","barber":"own","podcast":"own","hotel":"club","board":"smart","hospital":"own","restaurant":"smart","shoot":"kit","classroom":"club","airport":"own","street":"own","square":"own","roof":"own","quay":"own","beach":"beach","garden":"own","plaza":"smart","coast":"club","museum":"own","studio":"smart","press":"club"}

static func name_of(c, id: String) -> String:
	match id:
		"you": return preload("res://career/feed.gd").surname(c.squad()[9].name if c.mode == "player" else str(c.manager_name)).to_upper()
		"agent": return "%s, AGENT"%str(c.Story.of(c).agent).to_upper()
		"family": return "AT HOME" if c.mode != "player" else "%s, %s"%[str(c.Story.of(c).family).to_upper(),c.Story.of(c).relative.to_upper()]
	return PEOPLE.get(id,{"label":id.to_upper()}).label

static func voice_of(c, id: String) -> String:
	if id == "you": return ""
	if id == "family": return FAMILY[kin(c)][0]
	return PEOPLE.get(id,{}).get("voice","")

## The recording of a line, see tools/voice/story.py. How high it is played is the second part of VOICES.
static func clip_of(c, id: String, text: String) -> String: return (str(VOICES.get(voice_of(c,id),["",1.0])[0])+"|"+text).md5_text().left(12)
static func height_of(c, id: String) -> float: return VOICES.get(voice_of(c,id),["",1.0])[1]

## Who is at home. A manager lives with somebody.
static func kin(c) -> String: return ["partner","husband"][absi(hash(c.manager_name))%2] if c.mode != "player" else c.Story.of(c).relative.get_slice(" ",1).to_lower()

## Everything world/actor.gd needs: profile, how wide the shoulders are and how tall a child is.
static func dress(c, id: String, place: String, kit: Dictionary, wear := "") -> Dictionary:
	var out := {"frame":1.0,"size":1.0}
	var who := {}
	if id == "you":
		who = c.squad()[9].duplicate() if c.mode == "player" else {"id":77,"name":c.manager_name,"number":0,"age":46,"height_cm":182,"weight_kg":80,"skin":0,"cut":21,"look":1,"beard":4}
		out.profile = _wear(who,[wear if wear != "" else DRESS.get(place,"club") if c.mode == "player" else "smart"],kit,true)
		return out
	var row: Dictionary = PEOPLE.get(id,{})
	if id == "family":
		var f: Array = FAMILY[kin(c)]
		var me: Dictionary = c.squad()[9]
		row = {"woman":f[1],"age":f[2],"tall":166 if f[1] else 180,"skin":me.get("skin",0),"shade":me.get("shade",-1),"look":me.get("look",4),"cut":f[3],"hair":7 if f[2] > 65 else me.get("hair_colour",2),"beard":0 if f[1] or f[2] < 30 else 4,"lines":clampf((f[2]-40)/30.0,-1,1),"wear":["jacket" if f[2] in [23,27,50] else "tee",f[4],"2b3346","ece6da",3]}
	who = {"id":hash(["cast",id])%90000+7000,"name":"","number":0,"age":row.get("age",30),"height_cm":row.get("tall",180),"weight_kg":row.get("kilo",58 if row.get("woman",false) else 77),"skin":int(row.get("skin",0)),"cut":int(row.get("cut",0)),"hair_colour":int(row.get("hair",1)),"look":int(row.get("look",0)),"beard":int(row.get("beard",0)),"lines":row.get("lines",-.4)}
	if int(row.get("shade",-1)) >= 0: who.shade = int(row.shade)
	if row.get("greybeard",false): who.beard_colour = 10
	if row.get("woman",false):
		who.merge({"pulls":WOMAN.duplicate(),"brows":-.9,"physique":1,"beard":0},true)
		out.frame = .88
	else: who.pulls = Look.proportions({"id":who.id})
	if row.has("child"):
		out.size = row.child
		out.frame = .84
	# Staff of a club look a little different at every club.
	if id in ["coach","physio","trainer","boss","media","owner"] and c.club_id > 0:
		var dice := RandomNumberGenerator.new()
		dice.seed = hash([id,c.club])
		who.hair_colour = [1,2,3,7,8][dice.randi()%5] if not row.get("lines",0.0) > .5 else [7,10,11][dice.randi()%2]
		who.look = (int(who.look)+dice.randi()%4)%12
	out.profile = _wear(who,row.wear if wear == "" else [wear],kit,false,place)
	return out

## Silent team mates, reporters, guests and supporters.
static func extra(c, index: int, place: String, kit: Dictionary) -> Dictionary:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([place,index,c.club])
	if place in ["dressing","tunnel","bus","gym","lounge","video","arena"]:
		var mates: Array = c.squad().filter(func(q): return q.id != c.squad()[9].id or c.mode != "player")
		var mate: Dictionary = mates[(index*7+3)%mates.size()].duplicate()
		return {"frame":1.0,"size":1.0,"profile":_wear(mate,[DRESS.get(place,"club")],kit,true)}
	var woman := dice.randf() < .45
	var skin: int = [0,0,1,2,3][dice.randi()%5]
	var who := {"id":dice.randi()%90000+100000,"name":"","number":0,"age":dice.randi_range(24,58),"height_cm":dice.randi_range(162,172) if woman else dice.randi_range(174,188),"weight_kg":60 if woman else 80,"skin":skin,"cut":[6,8,17,28,29,30][dice.randi()%6] if woman else [0,1,4,9,18,21,24,27][dice.randi()%8],"hair_colour":[0,1,2,3,4,7,8,9][dice.randi()%8],"beard":0 if woman else [0,0,4,3,7][dice.randi()%5]}
	if woman: who.merge({"pulls":WOMAN.duplicate(),"brows":-.9,"physique":1},true)
	var small := place == "classroom" and index > 0
	return {"frame":.84 if small else .88 if woman else 1.0,"size":dice.randf_range(.62,.72) if small else 1.0,"profile":_wear(who,["fan"] if place in ["street","square","airport"] else ["mix"],kit,false)}

static func _wear(who: Dictionary, wear: Array, kit: Dictionary, own: bool, place := "") -> Dictionary:
	var one: Color = kit.shirt
	var two: Color = kit.trim
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(["wear",who.get("id",0)])
	var pick := func(list: Array): return list[dice.randi()%list.size()]
	var kind: String = wear[0]
	if kind == "same": kind = DRESS.get(place,"club")
	if kind == "own":
		var tone: Array = pick.call([["jacket","23262e","2b3346","e8e8ea",3],["jacket","5a6a4a","22242c","ece6da",3],["jacket","8a3a30","22242c","ece6da",3],["tee","e8e6e0","2b3346"],["tee","2a3a5a","1c1e25"],["jacket","3a4a6a","1c1e25","f4f4f6",2]])
		wear = tone
		kind = tone[0]
	if kind == "mix":
		wear = [pick.call(["jacket","jacket","tee"]),pick.call(["2a2d36","4a5a72","6a4a3a","7a7f8a","3a5a4a","8a4a4a","c9b48a"]),pick.call(["1c1e25","2b3346","3a3a40"]),pick.call(["f2f3f5","d9e2ee","ece6da"]),pick.call([2,3])]
		kind = wear[0]
	match kind:
		"kit": return who.merged({"kit":kit},true)
		"rival":	# somebody who plays for others now
			var other: Color = Color("f1f3f6") if one.get_luminance() < .55 else Color("1f3f8a")
			return who.merged({"kit":{"shirt":other,"trim":Color("20242e"),"shorts":other.darkened(.25),"socks":other,"pattern":"plain","names":false,"neck":1}},true)
		"club":
			# Training gear: a shirt in the darker colour of the club and long trousers.
			var dark: Color = one if one.get_luminance() < .55 else two if two.get_luminance() < .55 else Color("26304a")
			return who.merged({"civil":{"legs":Color("1d2028")},"kit":{"shirt":dark,"trim":two if two != dark else Color.WHITE,"shorts":Color("1d2028"),"socks":Color("1d2028"),"pattern":"plain","names":false,"plain":true,"neck":0}},true)
		"fan": return who.merged({"civil":{"legs":Color(pick.call(["2b3346","1c1e25","3a3a40"]))},"kit":{"shirt":one,"trim":two,"shorts":one,"socks":one,"pattern":kit.get("pattern","plain"),"names":false}},true)
		"beach": return who.merged({"kit":{"shirt":Color("f4f4f0"),"trim":Color("f4f4f0"),"shorts":Color("2f6f8a"),"socks":Color("f4f4f0"),"pattern":"plain","names":false,"plain":true}},true)
		"smart": return who.merged({"kit":_cloth({"suit":preload("res://world/suit.gd").whole(who.get("suit",{"cut":0,"neck":2,"cloth":2,"lapel":0}))})},true)
		"suit": return who.merged({"kit":_cloth({"suit":preload("res://world/suit.gd").taste(int(wear[1]) if wear.size() > 1 else 3,false)})},true)
		"jacket": return who.merged({"kit":_cloth({"suit":{"cut":0 if int(wear[4]) == 2 else 4,"neck":int(wear[4]),"cloth":0,"lapel":0,"shoes":dice.randi()%3,"tones":{"jacket":Color(wear[1]),"lapel":Color(wear[1]),"trousers":Color(wear[2]),"linen":Color(wear[3])}}})},true)
		_:
			var shirt := Color(wear[1])
			return who.merged({"civil":{"legs":Color(wear[2]),"shoes":dice.randi()%3},"kit":{"shirt":shirt,"trim":shirt,"shorts":shirt,"socks":shirt,"pattern":"plain","names":false,"plain":true,"neck":0}},true)

static func _cloth(more: Dictionary) -> Dictionary: return {"plain":true,"names":false,"shirt":Color("20242e"),"trim":Color("20242e"),"shorts":Color("20242e"),"socks":Color("20242e")}.merged(more,true)

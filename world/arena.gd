extends RefCounted

# Straight seating blocks connect to eight radial slices per corner.
# Radius grows with row depth, keeping the same aisle lines through all decks.
const WHITE = Color("e7eef6")
const DARK = Color("091323")
const METAL = Color("677587")
const GLASS = Color("26445c")
const GOLD = Color("ffda00")
const BLUE = Color("274a9a")
const GLYPHS = {
	"B":[30,17,17,30,17,17,30],"V":[17,17,17,17,17,10,4],
	"L":[16,16,16,16,16,16,31],"F":[31,16,16,30,16,16,16],
	"C":[15,16,16,16,16,16,15]
}
var arena
var design
var ink
var trim
var rows
var radius
var skin
var fans: Array[Transform3D] = []
var shirts: Array[Color] = []
var visitors: Array[Transform3D] = []
var away: Array[Color] = []

static func layout(s):
	match s.venue_name:
		"Signal Iduna Park": return "Wall"
		"Anfield": return "Kop"
		"Santiago Bernabéu": return "Gallery"
		"Maracanã","Mineirão","Estádio Olímpico","Stadio Olimpico": return "Halo"
		"San Siro": return "Towers"
		"Lotto Park": return "Pavilion"
	if s.venue==4: return "Grand"
	if s.venue==5: return "Halo"
	if s.venue==2: return "Pavilion"
	return "Compact"

func build(s):
	arena=s
	design=layout(s)
	ink=s.colours[0]
	trim=DARK if ink.get_luminance()>.54 else WHITE
	skin=BLUE if design=="Gallery" else ink
	rows={"Wall":36,"Kop":32,"Gallery":42,"Halo":29,"Towers":38,"Grand":34,"Pavilion":21,"Compact":17}[design]+s.profile.rows
	radius={"Wall":5,"Kop":4,"Gallery":14,"Halo":16,"Towers":7,"Grand":17,"Pavilion":8,"Compact":6}[design]
	for side in 4:
		var yaw = side*PI*.5
		var out = Vector3(sin(yaw),0,cos(yaw))
		var tangent = Vector3(out.z,0,-out.x)
		var span = (61 if side%2==0 else 41)-radius
		var base = out*((41 if side%2==0 else 61)-radius)
		var count = 9 if side%2==0 else 5
		var length = 2.0*span/count
		for i in count:
			var anchor = base+tangent*((i+.5)*length-span)
			section(anchor,yaw,length,side,i-count/2,false)
		for i in 8:
			section(base+tangent*span,yaw+(i+.5)*PI/16,2*tan(PI/32),side,i,true)
		s._flush("Decks")
	s.attendance = fans.size()+visitors.size()
	s._fill_stand(fans,shirts,false)
	s._fill_stand(visitors,away,true)
	if design=="Wall":
		for x in [-1,1]:
			for z in [-1,1]:
				for axis in [Vector3(x,0,0),Vector3(0,0,z)]:
					var foot = Vector3(69*x,0,49*z)+axis*21
					var top = foot+Vector3.UP*42-axis*9
					s._beam(foot,top,1.4,GOLD)
					s._beam(top,top-Vector3.UP*16-axis*12,.34,DARK)
					s._beam(top,top-Vector3.UP*12+axis*8,.34,DARK)
		s._flush("Pylons")

func section(anchor,yaw,w,side,index,curve):
	var s = arena
	var out = Vector3(sin(yaw),0,cos(yaw))
	var right = Vector3(out.z,0,-out.x)
	var end = not curve and side==1 and design in ["Wall","Kop"]
	var away_block = not curve and side==3 and index in [-1,0]
	var tunnel = not curve and side==2 and index==0
	var levels = [13,26] if design in ["Gallery","Grand","Towers"] else [rows/2]
	if end or design=="Compact": levels=[]
	var count = rows
	if end: count+=6
	if design=="Kop" and side==2 and not curve:
		count+=9
		levels=[14,27]
	var depth = 0.
	var h = .8
	var width = w
	var seat_colour = skin.darkened(.32)
	for row in count:
		if row in levels:
			var box = anchor+out*(radius+depth-.4)+Vector3.UP*(h+1.14)
			var ribbon = ink if design!="Gallery" else BLUE
			s._box(box,Vector3(width+.2,3.45,1.3),DARK,yaw)
			s._box(box-out*.69+Vector3.UP*.73,Vector3(width+.2,1.04,.12),GLASS,yaw)
			for n in 5:
				s._box(box-out*.78+right*width*(n*.2-.4)+Vector3.UP*.73,Vector3(.09,1.18,.1),METAL,yaw)
			s._box(box-out*.86,Vector3(width+.25,.15,.25),WHITE,yaw)
			s._box(box-out*.85-Vector3.UP*.71,Vector3(width+.25,1.18,.3),ribbon,yaw)
			if not curve:
				var text = s.club if index%2==0 else s.venue_name.to_upper()
				s._sign(box-out*1.04-Vector3.UP*.71,yaw,text,minf(.81,width*1.49/text.length()),trim if design!="Gallery" else WHITE)
			depth+=.65
			h+=2.75
		width = w*(radius+depth+.46) if curve else w
		var center = anchor+out*(radius+depth)
		var seats = maxi(2,int(width/.68))
		var tint = seat_colour
		if design=="Halo": tint=[BLUE,Color("43a6bd"),Color("ddb64e")][int(row*3/count)]
		if tunnel and row<6:
			for sign in [-1,1]:
				s._box(center+right*sign*(width+5.5)*.25+Vector3.UP*h*.5,Vector3((width-5.5)*.5,h,.9),tint,yaw)
		else:
			s._box(center+Vector3.UP*h*.5,Vector3(width+.08,h,.9),tint,yaw)
		for i in seats:
			var place = center+right*((i+.5)/seats-.5)*width+Vector3.UP*h
			if tunnel and row<6 and absf(place.x)<3: continue
			if i==0:
				s._box(place,Vector3(.69,.04,.85),METAL,yaw)
				continue
			s.capacity+=1
			if s.rng.randf()>(.995 if end else s.fill): continue
			var color = s.colours[int(away_block)]
			if end:
				var col = floori((place.z+32.3)/3.8)
				var line = floori((count-3-row)/5.)
				var word = "BVB" if design=="Wall" else "LFC"
				if col>=0 and col<17 and col%6<5 and line>=0 and line<7:
					if GLYPHS[word[col/6]][line] & (16>>(col%6)):
						color=trim
						s._box(place+Vector3.UP*.84-out*.32,Vector3(.72,.84,.08),trim,yaw)
			elif s.rng.randf()<.39:
				color = [WHITE,DARK,METAL,GLASS][s.rng.randi()%4]
			var height = s.rng.randf_range(.96,1.29)
			var tr = Transform3D(Basis(Vector3.UP,yaw+PI+s.rng.randf_range(-.25,.25)).scaled_local(Vector3(.55,height,1)),place+Vector3.UP*height*.5)
			(visitors if away_block else fans).append(tr)
			(away if away_block else shirts).append(color.darkened(s.rng.randf_range(.03,.36)))
		depth+=.84
		h+=.57 if row>13 else .49
	var height = h+3.7
	var rear = anchor+out*(radius+depth)
	s._box(rear+Vector3.UP*height*.5,Vector3(width+.5,height,.65),DARK,yaw)
	var reach = depth*(.54 if design=="Halo" else .8)
	var edge = rear+Vector3.UP*height-out*reach
	var lip_width = w*(radius+depth-reach+.32) if curve else w
	var roof = WHITE if design in ["Gallery","Halo","Grand"] else METAL
	var segments = 10 if curve else 1
	for i in segments:
		var d = reach/segments
		var panel = edge+out*d*(i+.5)
		var span = w*(radius+depth-reach+d*(i+1)) if curve else w
		s._box(panel,Vector3(span+.12,.49,d+.14),roof,yaw)
	s._box(edge,Vector3(lip_width+.15,1.13,.5),skin,yaw)
	s._box(edge-Vector3.UP*.64,Vector3(lip_width+.12,.2,.55),WHITE,yaw)
	for n in 3:
		s._box(edge+right*lip_width*(n-1)*.31-Vector3.UP*1.05,Vector3(lip_width*.24,.47,.41),WHITE,yaw)
	var high = edge+Vector3.UP*(3.8 if design=="Towers" else 2.3)+out*reach*.35
	var truss = Color("cf242b") if design=="Towers" else DARK
	s._beam(edge,high,.22,truss)
	s._beam(high,rear+Vector3.UP*height,.23,truss)
	s._beam(high,high+right*lip_width*.5-Vector3.UP*2,.15,truss)
	if design=="Gallery":
		s._box(edge-Vector3.UP*2.6,Vector3(lip_width+.15,2.4,.55),Color("1735a7"),yaw)
		s._box(edge-Vector3.UP*3.84,Vector3(lip_width+.15,.13,.6),WHITE,yaw)
		if not curve: s._sign(edge-Vector3.UP*2.58-out*.35,yaw,"REAL MADRID",1.1,WHITE)
	if not curve and side%2==1 and index==0:
		var screen = edge-out*.65-Vector3.UP*3.75
		s._box(screen,Vector3(12,5.7,.52),DARK,yaw)
		s._sign(screen-out*.33+Vector3.UP*1.47,yaw,"MATCHDAY",.76,WHITE)
		s.screens.append(s._sign(screen-out*.33-Vector3.UP*.6,yaw,"0   –   0",2.7,WHITE))

static func campus(s):
	# The clubhouse sits beyond the practice pitch, with a glazed upper floor.
	var shirt = s.colours[0]
	var text = DARK if shirt.get_luminance()>.5 else WHITE
	s._box(Vector3(0,-.38,0),Vector3(226,.6,190),Color("40693b"))
	for side in [-1,1]:
		for n in range(-12,13):
			var base = Vector3(n*5,0,side*48)
			s._box(base+Vector3.UP*1.75,Vector3(.12,3.5,.12),METAL)
			for j in 3: s._box(base+Vector3.UP*(j+1),Vector3(5,.045,.05),METAL)
		for n in range(-8,9):
			var base = Vector3(68*side,0,n*5)
			s._box(base+Vector3.UP*2,Vector3(.12,4,.12),METAL)
			for j in 3: s._box(base+Vector3.UP*(j+1),Vector3(.05,.045,5),METAL)
		for z in [-1,1]:
			var lamp = Vector3(60*side,0,z*45)
			s._box(lamp+Vector3.UP*7,Vector3(.22,14,.22),METAL)
			s._box(lamp+Vector3.UP*14,Vector3(3,1.4,.48),DARK)
			for i in 4: s._box(lamp+Vector3((i-1.5)*.72,14,-z*.25),Vector3(.61,1.1,.07),WHITE)
	var base = Vector3(0,0,-59)
	s._box(base+Vector3.UP*5.4,Vector3(69,10.8,13),WHITE)
	for floor_no in 2:
		for bay in 23:
			var window = base+Vector3((bay-11)*2.96,3.25+floor_no*5,6.6)
			s._box(window,Vector3(2.77,3.35,.26),GLASS.lightened(s.rng.randf()*.16))
			s._box(window+Vector3.FORWARD*-.15,Vector3(.08,3.35,.09),DARK)
		s._box(base+Vector3(0,5.4+floor_no*5,6.8),Vector3(71,.54,3.6),DARK)
	s._box(base+Vector3(0,11.8,6.9),Vector3(42,2.5,.8),shirt)
	s._sign(base+Vector3(0,11.8,7.35),PI,s.venue_name.to_upper(),1.38,text)
	var canopy = MultiMeshInstance3D.new()
	var batch = MultiMesh.new()
	var crown = SphereMesh.new()
	crown.radial_segments = 7
	crown.rings = 4
	var mat = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	crown.material = mat
	batch.mesh = crown
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.instance_count = 84*5
	var tree = 0
	for side in [-1,1]:
		for n in 42:
			var height = s.rng.randf_range(6,16)
			var root = Vector3(side*s.rng.randf_range(77,89),0,n*3.6-75)
			if n%2==0: root=Vector3(n*4.2-90,0,side*s.rng.randf_range(69,80))
			s._box(root+Vector3.UP*height*.29,Vector3(.56,height*.6,.56),Color("634c39"))
			var green = Color("204323").lightened(s.rng.randf()*.11)
			for j in 5:
				var offset = Vector3(.14*sin(j*1.57),.61,.14*cos(j*1.57)) if j<4 else Vector3.UP*.79
				var scale = Vector3(.39,.54,.42)*height
				batch.set_instance_transform(tree,Transform3D(Basis(Vector3.UP,j*.77).scaled_local(scale),root+offset*height))
				batch.set_instance_color(tree,green.lightened(.04 if j==4 else 0))
				tree+=1
	canopy.multimesh = batch
	s.add_child(canopy)
	s._flush("Campus")

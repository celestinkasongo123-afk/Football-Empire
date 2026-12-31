shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Vertex alpha picks the finish: concrete, steps, seats, lit soffit or lamps.
uniform float glow = 1.;
uniform float lamps = 1.;
uniform float seats_visible = 1.;
uniform float snow = 0.;	// on everything that faces the sky
// What the glass mirrors: the sky by day, next to nothing at night.
uniform vec3 mirror : source_color = vec3(0.);
// Red: cast walls. Green: worn floors. Blue: roof sheets.
uniform sampler2D building : filter_linear_mipmap, repeat_enable;
varying flat float kind;
varying vec3 place;
varying vec3 face;
varying float gap;

void vertex() {
	kind = COLOR.a;
	place = VERTEX;
	face = NORMAL;
	gap = distance(CAMERA_POSITION_WORLD,VERTEX);
}

// Relative brightness of a photographed surface, laid on in metres.
float cast(vec3 n) {
	vec3 side = abs(n);
	if (side.y > .75) return texture(building,place.xz*.21).g*2.;
	vec2 at = vec2(side.x > side.z ? place.z : place.x,place.y);
	return side.y > .2 ? texture(building,vec2(at.x*.34,at.y*.1)).b*2. : dot(texture(building,at*.13).rg,vec2(1.5,.5));
}

void fragment() {
	vec3 tone = COLOR.rgb;
	float edge = min(UV.x,UV2.x-UV.x);
	ROUGHNESS = .95;
	ALBEDO = tone;
	if (kind > .9) {
		ROUGHNESS = .8;
		if (gap < 90.) ALBEDO = tone*mix(cast(face),1.,smoothstep(60.,90.,gap));
		if (snow > 0. && face.y > .55) ALBEDO = mix(ALBEDO,vec3(.72,.77,.84)*(.86+.28*texture(building,place.xz*.07).r),snow*smoothstep(.55,.75,face.y)*smoothstep(1.2,3.,place.y));
	} else if (kind > .7) {
		// Pale stairways between seating blocks.
		float aisle = 1.-smoothstep(.52,.56,edge);
		ALBEDO = mix(tone*.30,tone*.86+vec3(.004),aisle);
		// Stains on the steps can only be seen from nearby.
		if (gap < 34.) ALBEDO *= mix(1.,texture(building,vec2(UV.x,place.y+UV.y)*.31).g*2.,.8*(1.-smoothstep(22.,34.,gap)));
	} else if (kind > .5) {
		if (edge < .56) discard;
		float x = fract((UV.x-.75)/.6);
		float pixel = fwidth(UV.x)/.6;
		float space = smoothstep(.40,.46,abs(x-.5));
		if (space > .5 && pixel < .12) discard;
		// Faded plastic, not paint fresh from the tin.
		float grey = dot(tone,vec3(.3,.6,.1));
		ALBEDO = mix(vec3(grey),tone,.80)*.68*(.62+.38*UV.y)*(1.-.5*space);
	} else if (kind > .3) {
		ALBEDO = tone*.35*(.55+.9*texture(building,vec2(UV.x*.34,UV.y*.6)).b);
		float rib = smoothstep(.0,.05,abs(fract(UV.x/3.)-.5)-.03);
		EMISSION = tone*glow*mix(.12,.95,pow(UV.y,1.6))*mix(.35,1.,rib);
	} else if (kind < .12) {
		// Hospitality glass: dark panes, some rooms lit and occupied.
		float bay = floor(UV.x/2.6);
		float across = fract(UV.x/2.6);
		float lit = step(.38,fract(sin(bay*78.233)*43758.545));
		float warm = fract(sin(bay*12.9898)*24634.63);
		float pixel = fwidth(UV.x)/2.6;
		float frame = smoothstep(.03+pixel,.03,min(across,1.-across));
		frame = max(frame,smoothstep(.03,.0,abs(UV.y-.18)));
		vec3 room = mix(vec3(1.,.66,.34),vec3(.72,.84,1.),step(.78,warm))*(.18+.34*warm);
		// Guests stand behind the glass.
		float head = length(vec2((fract(across*5.+warm*3.)-.5)*.52,(UV.y-.30-.06*fract(sin(floor(across*5.+bay*7.))*917.))*2.9));
		float guest = max(smoothstep(.17,.14,head),step(UV.y,.26)*step(abs(fract(across*5.+warm*3.)-.5),.34))*step(.3,warm);
		vec3 pane = room*lit*mix(.45,1.,UV.y)*(1.-.85*guest*(1.-smoothstep(.02,.08,pixel)));
		ALBEDO = mix(vec3(.018,.026,.042),vec3(.05,.06,.08),frame);
		float slope = .35+.65*pow(clamp(UV.y,0.,1.),1.5);
		vec3 sheen = mirror*slope*(.82+.36*fract(sin(bay*41.7)*917.3))*(1.-.6*frame);
		EMISSION = pane*(1.-frame)*glow*.85+vec3(.004,.007,.013)+sheen;
		ROUGHNESS = .25;
	} else {
		vec2 cell = vec2(fract(UV.x/.9)-.5,(UV.y-.5)*.95/.9);
		float lamp = 1.-smoothstep(.30,.42,length(cell));
		float far = smoothstep(.15,.6,fwidth(UV.x)/.9);
		ALBEDO = vec3(.2);
		EMISSION = vec3(.86,.94,1.)*lamps*mix(lamp*1.3+.12,.62,far);
	}
}

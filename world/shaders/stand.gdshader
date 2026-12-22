shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Vertex alpha picks the finish: concrete, steps, seats, lit soffit or lamps.
uniform float glow = 1.;
uniform float lamps = 1.;
uniform float seats_visible = 1.;
varying flat float kind;

void vertex() { kind = COLOR.a; }

void fragment() {
	vec3 tone = COLOR.rgb;
	float edge = min(UV.x,UV2.x-UV.x);
	ROUGHNESS = .95;
	ALBEDO = tone;
	if (kind > .9) {
		ROUGHNESS = .8;
	} else if (kind > .7) {
		// Pale stairways between seating blocks.
		float aisle = 1.-smoothstep(.52,.56,edge);
		ALBEDO = mix(tone*.30,tone*.86+vec3(.004),aisle);
	} else if (kind > .5) {
		if (edge < .56) discard;
		float x = fract((UV.x-.75)/.6);
		float pixel = fwidth(UV.x)/.6;
		float gap = smoothstep(.40,.46,abs(x-.5));
		if (gap > .5 && pixel < .12) discard;
		ALBEDO = tone*(.62+.38*UV.y)*(1.-.5*gap);
	} else if (kind > .3) {
		ALBEDO = tone*.35;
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
		EMISSION = pane*(1.-frame)*glow*.85+vec3(.004,.007,.013);
		ROUGHNESS = .25;
	} else {
		vec2 cell = vec2(fract(UV.x/.9)-.5,(UV.y-.5)*.95/.9);
		float lamp = 1.-smoothstep(.30,.42,length(cell));
		float far = smoothstep(.15,.6,fwidth(UV.x)/.9);
		ALBEDO = vec3(.2);
		EMISSION = vec3(.86,.94,1.)*lamps*mix(lamp*1.3+.12,.62,far);
	}
}

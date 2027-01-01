// Shared by the pitch surface and the blades standing on it, so mowing
// bands, wear and paint always agree. Coordinates are metres on the XZ plane.
uniform sampler2D turf : filter_linear_mipmap_anisotropic, repeat_enable;
// Photographed lawn and bare earth, both relative to their own mean.
uniform sampler2D lawn : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : filter_linear_mipmap, repeat_enable;
uniform sampler2D earth : filter_linear_mipmap, repeat_enable;
uniform bool detailed = true;
uniform bool rings = false;
// How the ground staff mow: 0 stripes, 1 wide stripes, 2 squares, 3 diagonals.
uniform int cut = 0;
uniform float wetness = 0.;
// The weather on the grass. Red: trodden. Green: where water stands or snow lies deep.
uniform sampler2D field : filter_linear, repeat_disable;
uniform float snow = 0.;
uniform float soaked = 0.;
uniform vec3 hue = vec3(1.);	// against the colour of the light, so that grass stays green in a low sun

vec2 ground_state(vec2 m) { return textureLod(field,(m+vec2(70.,48.))/vec2(140.,96.),0.).rg; }

// How much of the grass is under snow. The lines are swept, boots leave dark prints.
float lying(vec2 m, float d, vec2 state) {
	float c = smoothstep(0.,.34,snow*1.18-(1.-state.g)*.80);
	c *= 1.-.80*state.r;
	return c*mix(.05,1.,smoothstep(.30,.62,d+.10*(state.g-.5)));
}

float standing_water(vec2 state) { return smoothstep(.645,.76,state.g)*soaked; }

float outline(vec2 p, vec2 half_size) {
	vec2 q = abs(p)-half_size;
	return abs(length(max(q,vec2(0.)))+min(max(q.x,q.y),0.));
}

// Distance to the nearest painted centre line.
float markings(vec2 m) {
	vec2 p = abs(m);
	float d = outline(p,vec2(52.5,34.));
	d = min(d,max(p.x,p.y-34.));
	d = min(d,abs(length(m)-9.15));
	d = min(d,outline(p-vec2(44.25,0.),vec2(8.25,20.16)));
	d = min(d,outline(p-vec2(49.75,0.),vec2(2.75,9.16)));
	float spot = length(p-vec2(41.5,0.));
	d = min(d,max(abs(spot-9.15),p.x-36.));
	d = min(d,max(0.,min(spot,length(m))-.06));
	d = min(d,max(abs(length(p-vec2(52.5,34.))-1.),max(p.x-52.5,p.y-34.)));
	return d;
}

// Box-filtered coverage keeps distant lines solid instead of shimmering.
float paint(float d, float pixel) {
	float w = .058;
	float px = max(pixel,.004);
	return clamp((w+.5*px-d)/px,0.,min(1.,2.*w/px));
}

float bands(vec2 m, float soft) {
	float way = rings ? length(m)*.74 : cut == 1 ? m.x*.2991993 : cut == 3 ? (m.x+m.y)*.4230 : m.x*.5983986;
	return smoothstep(-soft,soft,sin(way));
}

// How far the grass is worn away: goalmouths, penalty spots, the centre.
float worn(vec2 m) {
	vec2 p = abs(m);
	float goalmouth = 1.-smoothstep(.4,6.2,length((p-vec2(51.2,0.))*vec2(1.7,.8)));
	float centre = 1.-smoothstep(.2,2.6,min(length(m),length(p-vec2(41.5,0.))));
	return (goalmouth*.72+centre*.34)*smoothstep(.26,.66,textureLod(turf,m*.16,0.).b+goalmouth*.2);
}

// view is the horizontal direction from the camera towards the surface.
vec3 turf_colour(vec2 m, vec2 view, float soft) {
	// Nobody mows with a ruler, and the edge between two bands is a hand wide.
	vec2 loose = m+(vec2(textureLod(turf,m*.11,0.).b,textureLod(turf,m.yx*.11+.5,0.).b)-.5)*.34;
	float along = bands(loose,soft+.05);
	float across = rings || cut == 3 ? .5 : mix(.5,smoothstep(-soft-.05,soft+.05,sin(loose.y*.5550)),cut == 2 ? 1.9 : cut == 1 ? .45 : .8);
	// Blades rolled away from the viewer catch the light, towards it look dark.
	float lean = (along*2.-1.)*(.62+.38*abs(view.y))+(across*2.-1.)*.36*(.35+.65*abs(view.x));
	vec3 tone = mix(vec3(.086,.136,.043),vec3(.142,.204,.064),clamp(.5+.44*lean,0.,1.));
	vec2 p = abs(m);
	float apron = smoothstep(0.,.12,max(p.x-53.4,p.y-34.9));
	tone = mix(tone,vec3(.090,.137,.046),apron);
	// Growth is never even: broad thin areas and smaller lush or dry spots.
	float patches = textureLod(turf,m*.021,0.).b;
	float spots = textureLod(turf,m.yx*.083+.37,0.).b;
	tone *= .80+.26*patches+.16*spots;
	// The passes of the mower within a band. Gone before they could shimmer.
	tone *= 1.+.045*sin((rings ? length(m) : cut == 3 ? (m.x+m.y)*.707 : m.x)*6.98)*(1.-smoothstep(.05,.16,soft));
	tone = mix(tone,tone*vec3(1.22,1.02,.80),smoothstep(.50,.78,spots)*.55);
	// Tired grass is yellow before it is gone.
	tone = mix(tone,vec3(.142,.146,.040),worn(m)*.85);
	// Rain darkens and deepens the colour.
	return tone*hue*mix(vec3(1.),vec3(.70,.84,.62),wetness);
}

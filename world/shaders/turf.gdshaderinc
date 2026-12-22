// Shared by the pitch surface and the blades standing on it, so mowing
// bands, wear and paint always agree. Coordinates are metres on the XZ plane.
uniform sampler2D turf : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool detailed = true;
uniform bool rings = false;
uniform float wetness = 0.;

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
	return smoothstep(-soft,soft,sin((rings ? length(m)*.74 : m.x*.5983986)));
}

// view is the horizontal direction from the camera towards the surface.
vec3 turf_colour(vec2 m, vec2 view, float soft) {
	float along = bands(m,soft);
	float across = rings ? .5 : smoothstep(-soft,soft,sin(m.y*.5550));
	// Blades rolled away from the viewer catch the light, towards it look dark.
	float lean = (along*2.-1.)*(.62+.38*abs(view.y))+(across*2.-1.)*.36*(.35+.65*abs(view.x));
	vec3 tone = mix(vec3(.066,.124,.026),vec3(.112,.190,.040),clamp(.5+.44*lean,0.,1.));
	vec2 p = abs(m);
	float apron = smoothstep(0.,.12,max(p.x-53.4,p.y-34.9));
	tone = mix(tone,vec3(.072,.128,.029),apron);
	float goalmouth = 1.-smoothstep(.4,6.2,length((p-vec2(51.2,0.))*vec2(1.7,.8)));
	float centre = 1.-smoothstep(.2,2.6,min(length(m),length(p-vec2(41.5,0.))));
	float patches = textureLod(turf,m*.021,0.).b;
	float wear = (goalmouth*.72+centre*.34)*smoothstep(.26,.66,textureLod(turf,m*.16,0.).b+goalmouth*.2);
	tone *= .86+.28*patches;
	tone = mix(tone,vec3(.118,.112,.047),wear);
	return tone*mix(1.,.72,wetness);
}

shader_type spatial;
render_mode specular_schlick_ggx;
// Polished metal that carries its own studio: a few soft boxes and a pale floor. It shines the same way at night and in a menu.
uniform vec3 tint : source_color = vec3(.9);
uniform float rough = .18;
uniform float power = 1.;

float box(float v, float from, float to, float soft) {
	return smoothstep(from-soft,from+soft,v)*(1.-smoothstep(to-soft,to+soft,v));
}

vec3 studio(vec3 r, float soft) {
	float a = atan(r.x,r.z);
	vec3 c = mix(vec3(.10,.11,.14),vec3(.38,.43,.54),smoothstep(-.35,.95,r.y));
	// Floor with some warmth from below.
	c = mix(c,vec3(.62,.60,.58),smoothstep(-.10,-.55,r.y)*(.62+.38*cos(a*2.+.6)));
	c += vec3(.34,.35,.38)*box(a,-.36,.90,.30)*box(r.y,-.30,.70,.25);
	c += vec3(1.55,1.52,1.46)*box(a,-1.15,-.42,soft)*box(r.y,.02,.74,soft);
	c += vec3(.80,.90,1.12)*box(a,.95,1.95,soft)*box(r.y,-.12,.55,soft);
	c += vec3(.95,.93,.88)*box(a,-2.95,-2.35,soft)*box(r.y,-.30,.60,soft);
	c += vec3(1.25)*smoothstep(.80-soft,.92+soft,r.y);
	return c;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 r = (INV_VIEW_MATRIX*vec4(reflect(-VIEW,n),0.)).xyz;
	float edge = pow(1.-clamp(dot(n,VIEW),0.,1.),4.);
	vec3 seen = studio(normalize(r),rough*.8+.015);
	ALBEDO = tint*.22;
	METALLIC = .0;
	ROUGHNESS = clamp(rough*1.6,.12,1.);
	SPECULAR = .6;
	EMISSION = seen*mix(tint,vec3(1.),edge*.7)*power*.92;
}

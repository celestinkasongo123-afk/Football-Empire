shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
// A piece of lawn for the studio of the skill moves, fading into the background.
uniform vec3 tone : source_color = vec3(.11,.35,.24);
varying vec3 at;
varying vec2 seen;

float grain(vec2 p) { return fract(sin(dot(floor(p),vec2(12.9898,78.233)))*43758.5453); }

void vertex() {
	at = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	seen = VERTEX.xz;
}

void fragment() {
	float stripe = step(.5,fract(at.z/3.2));
	float blade = mix(grain(at.xz*46.),grain(at.xz*17.),.4);
	ALBEDO = tone*(.80+.26*stripe)*(.86+.28*blade);
	ALPHA = (1.-smoothstep(4.,11.,abs(seen.x)))*(1.-smoothstep(7.,17.,abs(seen.y)));
}

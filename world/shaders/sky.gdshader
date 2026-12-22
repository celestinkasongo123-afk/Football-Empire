shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
uniform vec3 horizon : source_color;
uniform vec3 zenith : source_color;
uniform vec3 cloud_tone : source_color;
uniform float cover = .4;
uniform float stars = 0.;
varying vec3 way;
void vertex() { way = VERTEX; }
void fragment() {
	vec3 d = normalize(way);
	float height = max(0.,d.y);
	vec3 tone = mix(horizon,zenith,pow(height,.46));
	vec2 at = d.xz/(d.y+.22);
	float puff = texture(clouds,at*.052).b*.6+texture(clouds,at*.13+vec2(.3)).b*.28+texture(clouds,at*.31).b*.12;
	float veil = smoothstep(.74-cover*.42,.94-cover*.36,puff)*smoothstep(.02,.22,d.y);
	tone = mix(tone,cloud_tone*(.72+.45*puff),veil*.82);
	if (stars > 0.) {
		vec2 grid = at*62.;
		vec2 cell = floor(grid);
		float pick = fract(sin(dot(cell,vec2(12.98,78.23)))*43758.5);
		float dot_size = length(fract(grid)-.5);
		tone += vec3(.75,.85,1.)*step(.975,pick)*(1.-smoothstep(.02,.16,dot_size))*(1.-veil)*.55*stars*smoothstep(.1,.4,d.y);
	}
	ALBEDO = tone;
}

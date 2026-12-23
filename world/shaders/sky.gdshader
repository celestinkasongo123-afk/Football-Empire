shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
uniform sampler2D photo : source_color, filter_linear, repeat_enable;
uniform float photo_gain = 1.;
uniform float turned = 0.;
uniform vec3 photo_tint : source_color = vec3(1.);
uniform vec3 horizon : source_color;
varying vec3 way;
void vertex() { way = VERTEX; }
void fragment() {
	vec3 d = normalize(way);
	float height = max(0.,d.y);
	ALBEDO = horizon;
	// Nothing below the horizon is ever in view.
	if (d.y > -.02) {
		vec2 at = vec2(atan(d.x,-d.z)/TAU+.5+turned,1.-asin(clamp(d.y,0.,1.))/(PI*.5));
		at.y = min(at.y,.998);
		// Largest size only. The picture is never seen smaller than its pixels.
		vec3 tone = textureLod(photo,at,0.).rgb*photo_gain*photo_tint;
		ALBEDO = mix(tone,horizon,.75*pow(1.-height,14.));
	}
}

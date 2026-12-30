shader_type spatial;
render_mode cull_disabled, depth_draw_never;
#include "reaction.gdshaderinc"
uniform sampler2D roots : filter_nearest, repeat_disable;
uniform vec4 expression; // blink, smile, focus, mouth
uniform vec3 tone : source_color;
uniform float brows;
varying float strength;
varying float shade;

void vertex() {
	int i = int(VERTEX.x + .5);
	float t = VERTEX.y;
	float edge = VERTEX.z * 2. - 1.;
	vec3 p = texelFetch(roots,ivec2(i,0),0).xyz;
	p += expression_shift(p.xy)*smoothstep(.065,.092,-p.z);
	for (int j=0; j<4; j++) {
		p += expression[j] * texelFetch(roots,ivec2(i,j+1),0).xyz;
	}
	vec3 n = texelFetch(roots,ivec2(i,5),0).xyz;
	vec4 hair = texelFetch(roots,ivec2(i,6),0);
	float s = sign(p.x);
	float noise = hair.z - .5;
	float length_ = .004 + .003 * hair.w;
	if (hair.x > .5) {
		// The upper lashes fan towards the temple and curl upward.
		// Roll the whole arc down as the upper lid closes.
		float span = sin(PI * hair.y);
		float spread = .03 + .63 * hair.y + .33 * noise;
		float angle = -.19 + .57 * t + .29 * noise - 1.15 * expression.x;
		vec3 direction = normalize(vec3(s * spread,sin(angle),-cos(angle)));
		p += direction * t * length_ * (.25 + .75 * span);
		p.x += edge * .00026 * (1. - .91 * t);
		p.y += .00031 * noise;
		strength = .62 + .23 * span;
		shade = .30 + .17 * hair.w;
	} else {
		// Comb the inner brow upward, the arch out and the tail down.
		float slope = 1.18 - 1.09 * smoothstep(.011,.030,abs(p.x))
			- .6 * smoothstep(.032,.048,abs(p.x)) + noise * .88;
		vec3 direction = vec3(s,slope-.42*t,0.);
		direction = normalize(direction - n * dot(n,direction));
		float amount = pow(hair.y,exp2(-1.2*brows));
		float visible = smoothstep(hair.w-.19,hair.w+.22,amount);
		p += direction * t * length_ * (.60 + .42 * hair.z);
		p += n * (.00015 + .0011 * sin(2.73*t));
		p += cross(n,direction) * edge * .00028 * (1. - .92 * t) * visible;
		strength = visible * (.34 + brows * .095);
		shade = 1.03 + noise * .45;
	}
	VERTEX = p;
	NORMAL = n;
}

void fragment() {
	ALBEDO = tone * shade;
	ALPHA = strength;
	ROUGHNESS = .79;
	SPECULAR = .06;
}

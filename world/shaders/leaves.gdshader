shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
// Tree crowns: leaf cards shaded as one rounded mass, with a slow sway.
uniform sampler2D leaves : filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 tone;
varying float bark;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	bark = COLOR.a;
	// Shade in the mesh, foliage tint per tree. Bark ignores the tint.
	tone = pow(COLOR.rgb, vec3(2.2)) * 1.25;
	float sway = sin(TIME * .9 + root.x * .31 + root.z * .17 + VERTEX.y * .4);
	VERTEX.xz += vec2(.05, .03) * sway * smoothstep(1.5, 7., VERTEX.y);
}

void fragment() {
	vec4 card = texture(leaves, UV);
	float light = mix(card.r, .5, bark);
	ALBEDO = tone * (.45 + 1.1 * light);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ROUGHNESS = .9;
	SPECULAR = .15;
	ALPHA = mix(card.a, 1., bark);
	ALPHA_SCISSOR_THRESHOLD = .4;
	ALPHA_ANTIALIASING_EDGE = .3;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(leaves, 0));
}

void light() {
	// Leaves let some light through, so shaded sides stay green.
	float nl = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += clamp((nl + .45) / 1.45, 0., 1.) * mix(.55, 1., ATTENUATION) * LIGHT_COLOR / PI;
}

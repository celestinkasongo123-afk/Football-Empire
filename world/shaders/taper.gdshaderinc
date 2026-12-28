// Barbershop edge in head-local metres, shared by the scalp and the strands.
// Fade into the natural hairline behind the temples.
uniform float line_up = 0.;

float taper_edge(vec3 p, float natural) {
	if (line_up == 0.) return natural;
	float temple = smoothstep(.040, .063, abs(p.x));
	float brow = line_up + .002 * temple - .012 * smoothstep(.055, .068, abs(p.x));
	float front = smoothstep(.035, .067, -p.z) * smoothstep(.064, .087, p.y);
	return mix(natural, p.y - brow, front);
}

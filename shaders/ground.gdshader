shader_type spatial;
render_mode cull_back, specular_disabled;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float scroll = 0.0; // wraps every 400 m, so every frequency below is n/400
uniform float road_half = 14.0;
uniform vec3 sand_a : source_color = vec3(0.95, 0.72, 0.5);
uniform vec3 sand_b : source_color = vec3(0.88, 0.58, 0.42);
uniform vec3 road : source_color = vec3(0.45, 0.36, 0.44);
uniform vec3 paint : source_color = vec3(0.96, 0.85, 0.6);
uniform vec3 ink : source_color = vec3(0.07, 0.05, 0.11);

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = vec2(wp.x, wp.z - scroll);
	float aa = clamp(fwidth(p.x) + fwidth(p.y), 0.001, 3.0);
	float detail = clamp(1.0 - (aa - 0.08) * 1.6, 0.0, 1.0);
	float big = texture(noise_tex, p * 0.0125).r;
	float mid = texture(noise_tex, p * 0.05).r;
	float fine = texture(noise_tex, p * 0.2).r;

	// dunes: two flat tones with an inked contour between them
	float dune = big * 0.7 + mid * 0.3;
	vec3 c = mix(sand_a, sand_b, smoothstep(0.5, 0.505 + aa * 0.02, dune));
	c = mix(c, sand_b * 0.8, smoothstep(0.6, 0.605 + aa * 0.02, dune));
	float contour = 1.0 - smoothstep(0.003, 0.006 + aa * 0.012, abs(dune - 0.5));
	c = mix(c, ink, contour * 0.55 * detail);
	float ripple = abs(fract(p.y * 0.25 + mid * 3.0 + p.x * 0.05) - 0.5);
	c = mix(c, c * 0.8, (1.0 - smoothstep(0.02, 0.05 + aa * 0.2, ripple)) * step(0.52, fine) * detail);

	float ax = abs(p.x);
	float edge = road_half + (mid - 0.5) * 3.2 + (fine - 0.5) * 1.2;
	float on_road = 1.0 - smoothstep(edge, edge + aa, ax);
	vec3 r = road * mix(0.9, 1.08, smoothstep(0.48, 0.52, mid));
	// tyre-worn lanes
	r = mix(r, road * 0.8, 0.6 * smoothstep(0.55, 0.6, 1.0 - abs(fract(ax * 0.21 + 0.1) - 0.5) * 2.0) * step(0.42, fine));
	// cracks
	float crack = abs(texture(noise_tex, p * 0.0325).r - 0.5);
	r = mix(r, ink, (1.0 - smoothstep(0.004, 0.009 + aa * 0.01, crack)) * 0.75 * detail * step(0.45, fine));
	// drifted sand
	r = mix(r, sand_a * 0.95, smoothstep(0.63, 0.64, big * 0.6 + fine * 0.4));
	// painted lane dashes and edge stripes, chipped by noise
	float chip = step(0.42, fine);
	float dash = step(fract(p.y / 20.0), 0.45);
	float l1 = 1.0 - smoothstep(0.17, 0.17 + aa, abs(ax - 4.6));
	float l2 = 1.0 - smoothstep(0.2, 0.2 + aa, abs(ax - 12.3));
	r = mix(r, paint, max(l1 * dash, l2) * chip * 0.9);
	c = mix(c, r, on_road);
	float border = 1.0 - smoothstep(0.14, 0.16 + aa, abs(ax - edge));
	c = mix(c, ink, border * 0.9 * clamp(0.5 / aa, 0.0, 1.0));

	ALBEDO = c;
	ROUGHNESS = 1.0;
}

void light() {
	float hatch = abs(fract((wp.x + wp.z - scroll) * 1.25) - 0.5) * 2.0;
	float s = smoothstep(0.42, 0.5, ATTENUATION + (hatch - 0.5) * 0.18);
	DIFFUSE_LIGHT += s * max(dot(NORMAL, LIGHT), 0.0) * 0.9 * LIGHT_COLOR / PI;
}

// Lighting for sprite baking: soft tones that quantise into clean pixel clusters.
shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform bool id_pass = false;
uniform vec3 light_dir = vec3(-0.5, 0.75, 0.55); // view space
varying vec3 lp;

void vertex() {
	lp = VERTEX;
}

void fragment() {
	if (id_pass) {
		ALBEDO = pow(COLOR.rgb, vec3(2.2));
	} else {
		// gritty arcade look: muted paint, deep cool shadows, hard key light, hot rim
		vec3 c = COLOR.rgb;
		c = mix(vec3(dot(c, vec3(0.3, 0.55, 0.15))), c, 0.86);
		float n = texture(noise_tex, lp.xy * 0.9 + lp.zz * 0.7).r;
		float fine = texture(noise_tex, lp.xy * 4.2 + lp.zx * 3.1).r;
		vec3 nn = normalize(NORMAL + (fine - 0.5) * 0.35);
		float d = dot(nn, normalize(light_dir)) * 0.5 + 0.5;
		float tone = smoothstep(0.24, 0.96, d + (n - 0.5) * 0.2);
		vec3 dark = c * vec3(0.2, 0.19, 0.34) + vec3(0.004, 0.004, 0.012);
		vec3 mid = c * vec3(0.8, 0.77, 0.84);
		vec3 hi = c * vec3(1.7, 1.55, 1.35) + 0.04;
		vec3 o = tone < 0.5 ? mix(dark, mid, tone * 2.0) : mix(mid, hi, tone * 2.0 - 1.0);
		float edge = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 2.4);
		o += edge * max(NORMAL.x * 0.9 + 0.1, 0.0) * vec3(0.95, 0.2, 0.07) * 0.75;
		o += edge * max(-NORMAL.x, 0.0) * vec3(0.16, 0.26, 0.42) * 0.35;
		o += pow(max(dot(reflect(-normalize(light_dir), NORMAL), VIEW), 0.0), 22.0) * 0.22;
		ALBEDO = mix(c * 1.25, o, COLOR.a);
	}
}

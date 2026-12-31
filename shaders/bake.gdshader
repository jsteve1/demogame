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
		vec3 c = COLOR.rgb;
		float n = texture(noise_tex, lp.xy * 0.9 + lp.zz * 0.7).r;
		float fine = texture(noise_tex, lp.xy * 4.2 + lp.zx * 3.1).r;
		vec3 nn = normalize(NORMAL + (fine - 0.5) * 0.5);
		float d = dot(nn, normalize(light_dir)) * 0.5 + 0.5;
		float tone = smoothstep(0.16, 0.98, d + (n - 0.5) * 0.24);
		vec3 dark = c * vec3(0.32, 0.27, 0.5);
		vec3 mid = c * vec3(0.95, 0.9, 0.98);
		vec3 hi = c * vec3(1.65, 1.5, 1.3) + 0.03;
		vec3 o = tone < 0.5 ? mix(dark, mid, tone * 2.0) : mix(mid, hi, tone * 2.0 - 1.0);
		float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0) * max(NORMAL.x * 0.8 + 0.2, 0.0);
		o += rim * vec3(0.75, 0.42, 0.2) * 0.7;
		o += pow(max(dot(reflect(-normalize(light_dir), NORMAL), VIEW), 0.0), 18.0) * 0.16;
		ALBEDO = mix(c * 1.25, o, COLOR.a);
	}
}

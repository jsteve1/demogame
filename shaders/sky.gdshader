shader_type sky;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 top : source_color = vec3(0.16, 0.45, 0.55);
uniform vec3 horizon : source_color = vec3(1.0, 0.72, 0.5);
uniform vec3 sun_col : source_color = vec3(1.0, 0.95, 0.7);
uniform float stars = 0.0;
uniform vec3 ink : source_color = vec3(0.07, 0.05, 0.11);

void sky() {
	float h = clamp(EYEDIR.y, 0.0, 1.0);
	float bands = floor(sqrt(h) * 9.0) / 9.0;
	vec3 c = mix(horizon, top, smoothstep(0.1, 0.85, bands));
	vec2 q = EYEDIR.xz / (EYEDIR.y + 0.16);
	float n = texture(noise_tex, q * 0.09 + TIME * 0.002).r * 0.65 + texture(noise_tex, q * 0.3).r * 0.35;
	float cloud = smoothstep(0.545, 0.55, n) * smoothstep(0.02, 0.09, EYEDIR.y);
	c = mix(c, mix(horizon, vec3(1.0), 0.45), cloud * 0.85);
	c = mix(c, ink, (1.0 - smoothstep(0.004, 0.009, abs(n - 0.548))) * smoothstep(0.02, 0.09, EYEDIR.y) * 0.6);
	c += stars * step(0.79, texture(noise_tex, EYEDIR.xz * 5.0 + EYEDIR.y * 3.0).r) * (1.0 - cloud);
	// huge low sun with an ink ring, and a thin ringed moon
	float sd = distance(EYEDIR, normalize(vec3(-0.34, 0.1, -1.0)));
	c = mix(c, sun_col, 1.0 - smoothstep(0.125, 0.128, sd));
	c = mix(c, ink, (1.0 - smoothstep(0.002, 0.004, abs(sd - 0.129))) * 0.8);
	COLOR = c;
}

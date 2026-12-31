// Inked cel shading. Reads data written by MeshKit:
//   COLOR.rgb paint, COLOR.a 1 = lit / 0 = glowing
//   UV / UV2  distance along a face and that face's size, used to ink panel edges
shader_type spatial;
render_mode cull_back, specular_disabled;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 ink : source_color = vec3(0.07, 0.05, 0.11);
uniform float ink_width = 0.03;
uniform float wear = 1.0;
uniform float glow = 1.5;
instance uniform float flash : hint_range(0.0, 1.0) = 0.0;
instance uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 0.0);

varying vec3 lp;

void vertex() {
	lp = VERTEX;
}

void fragment() {
	vec3 c = mix(COLOR.rgb, tint.rgb, tint.a);
	float lit = COLOR.a;
	float n = texture(noise_tex, lp.xy * 0.21 + lp.zz * vec2(0.17, 0.11)).r;
	float n2 = texture(noise_tex, lp.zy * 0.63 + lp.xx * 0.31).r;
	// hand painted blotches plus dark scratches
	c *= mix(1.0, mix(0.84, 1.08, smoothstep(0.46, 0.5, n)), wear);
	c = mix(c, c * 0.55, wear * 0.7 * smoothstep(0.69, 0.71, n2));

	float d = 1000.0;
	if (UV2.x > 0.0) { d = min(d, min(UV.x, UV2.x - UV.x)); }
	if (UV2.y > 0.0) { d = min(d, min(UV.y, UV2.y - UV.y)); }
	float aa = max(fwidth(UV.x), fwidth(UV.y)) + 0.0005;
	float w = ink_width * (0.35 + 1.3 * n2);
	float line = (1.0 - smoothstep(w, w + aa, d)) * clamp(0.09 / aa, 0.0, 1.0);
	c = mix(c, ink, line * 0.85 * lit);

	float rim = step(0.72, 1.0 - max(dot(NORMAL, VIEW), 0.0)) * step(0.1, NORMAL.y);
	ALBEDO = c * lit;
	ROUGHNESS = 1.0;
	EMISSION = c * (1.0 - lit) * glow + c * rim * 0.22 * lit + vec3(1.0, 0.95, 0.85) * flash;
}

void light() {
	float hatch = abs(fract((lp.x * 0.9 + lp.y * 1.4 + lp.z * 0.8) * 2.6) - 0.5) * 2.0;
	float v = dot(NORMAL, LIGHT) + (hatch - 0.5) * 0.24;
	float a = ATTENUATION;
	float low = smoothstep(0.08, 0.12, v * a);
	float high = smoothstep(0.55, 0.59, v * a);
	DIFFUSE_LIGHT += (low * 0.6 + high * 0.4) * LIGHT_COLOR / PI;
}

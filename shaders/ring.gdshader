// Ground telegraphs and shockwaves. INSTANCE_CUSTOM: x progress 0..1, y style (0 shockwave, 1 warning)
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;

varying vec4 data;

void vertex() {
	data = INSTANCE_CUSTOM;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = 0.0;
	if (data.y < 0.5) {
		float inner = data.x * 0.95;
		a = step(inner, r) * step(r, 1.0) * step(data.x, 0.98);
	} else {
		float ang = atan(p.y, p.x) / TAU + TIME * 0.2;
		float rim = step(0.88, r) * step(r, 1.0) * step(0.3, fract(ang * 14.0));
		float fill = step(r, data.x) * 0.45;
		a = max(rim, fill);
	}
	if (a < 0.01) { discard; }
	ALBEDO = COLOR.rgb;
	ALPHA = a * COLOR.a;
}

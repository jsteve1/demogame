// Inverted hull ink outline. CUSTOM0 holds normals smoothed across hard edges.
shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;

uniform vec3 ink : source_color = vec3(0.07, 0.05, 0.11);
uniform float width = 0.028;
uniform float distance_width = 0.0011;

void vertex() {
	float depth = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
	float s = max(length(MODEL_MATRIX[0].xyz), 0.001);
	float w = width + clamp(depth, 0.0, 130.0) * distance_width;
	VERTEX += CUSTOM0.xyz * min(w / s, 0.6);
}

void fragment() {
	ALBEDO = ink;
}

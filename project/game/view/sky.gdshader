// Gradient sky dome with a soft sun glow and drifting cloud bands (1 draw call, follows the camera).
shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, depth_draw_never;

uniform vec3 top : source_color = vec3(0.43, 0.78, 1.0);
uniform vec3 bottom : source_color = vec3(0.87, 0.96, 1.0);
global uniform vec3 g_light_dir;

varying vec3 v_dir;
void vertex() {
	v_dir = normalize(VERTEX);
}
void fragment() {
	float h = clamp(v_dir.y * 1.6 + 0.08, 0.0, 1.0);
	vec3 c = mix(bottom, top, pow(h, 0.8));
	float sun = pow(max(dot(normalize(v_dir), normalize(g_light_dir * vec3(1.0, 0.5, 1.0))), 0.0), 24.0);
	c += vec3(1.0, 0.95, 0.8) * sun * 0.35;
	float band = sin(v_dir.x * 9.0 + TIME * 0.02) * sin(v_dir.z * 7.0 - TIME * 0.015);
	float cloud = smoothstep(0.55, 0.8, band) * smoothstep(0.05, 0.25, v_dir.y) * (1.0 - smoothstep(0.35, 0.6, v_dir.y));
	c = mix(c, vec3(1.0), cloud * 0.5);
	ALBEDO = c;
}

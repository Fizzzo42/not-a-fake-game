// Soft ground ring under the player's squad: faint fill + bright animated rim (readability on busy tracks).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(0.3, 0.65, 1.0);
uniform float alpha = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float rim = smoothstep(0.80, 0.90, r) * (1.0 - smoothstep(0.93, 1.0, r));
	float fill = (1.0 - smoothstep(0.0, 0.9, r)) * 0.18;
	float dash = 0.75 + 0.25 * sin(atan(p.y, p.x) * 18.0 - TIME * 3.0);
	ALBEDO = mix(color, vec3(1.0), rim * 0.45);
	ALPHA = (rim * 0.85 * dash + fill) * alpha;
}

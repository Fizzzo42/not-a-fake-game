// Translucent animated gate panel (stripes + glowing frame). Colour set per gate.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;

uniform vec3 color : source_color = vec3(0.25, 0.6, 1.0);
uniform float alpha = 0.5;
uniform float flash = 0.0;

void fragment() {
	vec2 uv = UV;
	float stripes = smoothstep(0.45, 0.55, fract(uv.x * 2.5 + uv.y * 1.2 - TIME * 0.5));
	float ex = smoothstep(0.43, 0.5, abs(uv.x - 0.5));
	float ey = smoothstep(0.42, 0.5, abs(uv.y - 0.5));
	float edge = max(ex, ey);
	vec3 c = mix(color, vec3(1.0), 0.12 * stripes + 0.55 * edge + flash);
	c += vec3(0.18) * (1.0 - uv.y);
	// travelling glint + soft pulse so gates feel alive
	float g = fract(TIME * 0.45 + color.r * 0.3);
	float glint = smoothstep(0.08, 0.0, abs(uv.x + uv.y * 0.6 - g * 2.2 + 0.3));
	c += vec3(0.55) * glint;
	c *= 1.0 + 0.08 * sin(TIME * 4.0);
	ALBEDO = c;
	ALPHA = clamp(alpha * (0.8 + 0.2 * stripes) + edge * 0.45 + flash + glint * 0.35, 0.0, 1.0);
}

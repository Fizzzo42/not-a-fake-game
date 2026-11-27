// Shared toy/toon shader for every model: palette texture (one per world, global), 2-band light,
// cool shadows, rim + tiny glossy highlight, fake height AO, per-instance tint / bob / flash.
// Unshaded -> no lights to evaluate, very cheap on phones and the web.
shader_type spatial;
render_mode unshaded, cull_back;

global uniform sampler2D g_palette : source_color, filter_nearest;
global uniform vec3 g_light_dir;

uniform vec3 tint : source_color = vec3(1.0);
uniform float use_instance = 0.0;
uniform float bob_amount = 0.0;
uniform float bob_speed = 10.0;
uniform float sway = 0.0;
uniform float ao_height = 0.0;
uniform float flash = 0.0;
uniform float rim_strength = 0.3;
// procedural run cycle for the soldier/commander rig-less meshes (feet, arms, waddle, head bounce)
uniform float run_amount = 0.0;
uniform float run_speed = 15.0;
// idle squash & stretch (enemies, menu squad)
uniform float breathe = 0.0;

varying vec3 v_tint;
varying float v_flash;
varying float v_ao;

void vertex() {
	float phase = INSTANCE_CUSTOM.x * 6.2831;
	float t = TIME * bob_speed + phase;
	float lift = smoothstep(0.0, 0.05, VERTEX.y);
	if (run_amount > 0.0) {
		float rt = TIME * run_speed + phase;
		float sr = sin(rt);
		float side = sign(VERTEX.x);
		float foot = (1.0 - smoothstep(0.075, 0.095, VERTEX.y)) * step(0.012, abs(VERTEX.x)) * step(0.006, VERTEX.y);
		VERTEX.z += -sr * side * 0.06 * foot * run_amount;
		VERTEX.y += max(0.0, sr * side) * 0.04 * foot * run_amount;
		float arm = smoothstep(0.08, 0.095, abs(VERTEX.x)) * (1.0 - smoothstep(0.21, 0.24, VERTEX.y)) * smoothstep(0.1, 0.12, VERTEX.y);
		VERTEX.z += sr * side * 0.035 * arm * run_amount;
		float body = smoothstep(0.06, 0.12, VERTEX.y);
		float hop = abs(cos(rt)) * 0.035 * run_amount;
		float rock = sr * 0.09 * run_amount;
		vec2 xy = VERTEX.xy;
		VERTEX.x = mix(xy.x, xy.x * cos(rock) - (xy.y - 0.05) * sin(rock), body);
		VERTEX.y = mix(xy.y, xy.x * sin(rock) + (xy.y - 0.05) * cos(rock) + 0.05, body) + hop * body;
		float head = smoothstep(0.22, 0.3, xy.y);
		VERTEX.y += (abs(cos(rt - 0.9)) - 0.5) * 0.02 * head * run_amount;
		VERTEX.z += -0.025 * body * run_amount * smoothstep(0.1, 0.45, xy.y);
	}
	if (breathe > 0.0) {
		float bt = TIME * 3.2 + phase;
		VERTEX.y *= 1.0 + sin(bt) * breathe;
		VERTEX.xz *= 1.0 - sin(bt) * breathe * 0.5;
	}
	VERTEX.y += abs(sin(t)) * bob_amount * lift;
	VERTEX.x += sin(t) * sway * VERTEX.y;
	v_tint = mix(tint, COLOR.rgb, use_instance);
	v_flash = flash + INSTANCE_CUSTOM.y;
	v_ao = ao_height > 0.0 ? mix(0.74, 1.0, clamp(VERTEX.y / ao_height, 0.0, 1.0)) : 1.0;
}

void fragment() {
	vec3 base = texture(g_palette, UV).rgb;
	if (UV.x > 0.75) {
		base *= v_tint;
	}
	vec3 L = normalize((VIEW_MATRIX * vec4(g_light_dir, 0.0)).xyz);
	vec3 N = normalize(NORMAL);
	float ndl = dot(N, L);
	float lit = smoothstep(-0.03, 0.16, ndl);
	vec3 shade = mix(vec3(0.68, 0.70, 0.88), vec3(1.0), lit);
	vec3 wn = (INV_VIEW_MATRIX * vec4(N, 0.0)).xyz;
	vec3 col = base * shade * v_ao;
	col += base * 0.08 * clamp(wn.y, 0.0, 1.0);
	float rim = pow(1.0 - clamp(dot(N, VIEW), 0.0, 1.0), 3.0) * rim_strength * (0.35 + 0.65 * lit);
	vec3 H = normalize(L + VIEW);
	float spec = smoothstep(0.94, 0.965, dot(N, H)) * 0.2 * lit;
	col += vec3(rim + spec);
	col = mix(col, vec3(1.0), clamp(v_flash, 0.0, 1.0));
	ALBEDO = col;
}

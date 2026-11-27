// GPU-evaluated particles: every particle is ONE multimesh instance written once at spawn time.
// Motion (velocity, drag, gravity), size, spin, fade and atlas cell are computed here from the
// instance data, so the CPU does no per-frame particle work at all.
// instance transform basis = (size, life, gravity) (size_end, drag, spin) (cell, stretch, -)
// origin = spawn position; INSTANCE_CUSTOM = (velocity.xyz, spawn_time); COLOR = tint.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, skip_vertex_transform, fog_disabled, blend_mix;

uniform sampler2D atlas : source_color, filter_linear, repeat_disable;
global uniform float g_fx_time;

varying vec4 v_col;
varying vec2 v_uv;
varying float v_alpha;

void vertex() {
	mat4 m = MODEL_MATRIX;
	vec3 p0 = m[3].xyz;
	float size = m[0].x; float life = m[0].y; float grav = m[0].z;
	float size_end = m[1].x; float drag = m[1].y; float spin = m[1].z;
	float cell = m[2].x; float stretch = m[2].y;
	vec3 vel = INSTANCE_CUSTOM.xyz;
	float age = g_fx_time - INSTANCE_CUSTOM.w;
	float k = age / max(life, 0.001);
	if (age < 0.0 || k >= 1.0) {
		VERTEX = vec3(0.0);
		v_alpha = 0.0;
		v_uv = vec2(0.0);
		v_col = vec4(0.0);
	} else {
		float f = drag > 0.0 ? (1.0 - exp(-drag * age)) / drag : age;
		vec3 p = p0 + vel * f + vec3(0.0, -0.5 * grav * age * age, 0.0);
		vec3 pv = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
		float sz = size * mix(1.0, size_end, k);
		vec2 c = VERTEX.xy;
		if (stretch > 0.0) {
			vec3 vv = (VIEW_MATRIX * vec4(vel * (drag > 0.0 ? exp(-drag * age) : 1.0) + vec3(0.0, -grav * age, 0.0), 0.0)).xyz;
			vec2 dir = length(vv.xy) > 0.0001 ? normalize(vv.xy) : vec2(1.0, 0.0);
			vec2 nrm = vec2(-dir.y, dir.x);
			c = dir * (c.x * sz * stretch) + nrm * (c.y * sz);
			pv.xy -= dir * sz * stretch * 0.5;
		} else {
			float a = spin * age;
			c = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * c * sz;
		}
		VERTEX = pv + vec3(c, 0.0);
		v_alpha = min(1.0, age * 30.0) * (1.0 - k * k);
		float ci = floor(cell + 0.5);
		v_uv = (vec2(mod(ci, 4.0), floor(ci / 4.0)) + UV) / vec2(4.0, 2.0);
		v_col = COLOR;
	}
}

void fragment() {
	vec4 t = texture(atlas, v_uv);
	ALBEDO = t.rgb * v_col.rgb;
	ALPHA = t.a * v_alpha * v_col.a;
}

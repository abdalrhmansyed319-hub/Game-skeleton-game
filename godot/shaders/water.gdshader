shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;
// One continuous body of water. WaterBody.gd supplies per-vertex flow (COLOR.rg) and distance to
// the bank (COLOR.b); everything else is computed in world space, so no cell boundaries show.

uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D grime_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec3 shallow : source_color = vec3(0.03, 0.42, 0.40);
uniform vec3 deep : source_color = vec3(0.004, 0.055, 0.075);
uniform vec3 sky_tint : source_color = vec3(0.22, 0.36, 0.38);
uniform vec2 flow = vec2(0.03, 0.06);
uniform bool use_vertex_flow = false;
uniform float alpha = 0.8;
uniform float glow = 0.22;
uniform float wave_height = 0.022;
uniform float clarity = 1.0;
uniform bool reflections = true;
/** xy = world xz, z = age in seconds, w = strength */
uniform vec4 ripples[24];

varying vec3 wpos;
varying vec2 vflow;
varying float shore;

float wave(vec2 p, vec2 dir, float len, float speed, out vec2 grad) {
	float k = 6.28318 / len;
	float ph = dot(p, dir) * k - TIME * speed * k;
	grad = dir * k * cos(ph);
	return sin(ph);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vflow = use_vertex_flow ? (COLOR.rg * 2.0 - 1.0) : flow;
	shore = use_vertex_flow ? COLOR.b * 1.2 : 1.2;
	vec2 g;
	float damp = smoothstep(0.0, 0.7, shore);
	float amp = wave_height * damp * (1.0 + length(vflow) * 1.4);
	vec2 along = length(vflow) > 0.1 ? normalize(vflow) : vec2(0.8, 0.6);
	float h = wave(wpos.xz, along, 2.3, 0.55 + length(vflow), g) * 0.55;
	h += wave(wpos.xz, normalize(vec2(-0.6, 0.8)), 1.37, 0.45, g) * 0.3;
	h += wave(wpos.xz, normalize(vec2(0.3, -0.95)), 0.86, 0.38, g) * 0.15;
	VERTEX.y += h * amp;
	wpos.y += h * amp;
}

vec2 nmap(vec2 uv) {
	vec3 n = texture(normal_tex, uv).xyz * 2.0 - 1.0;
	return n.xy;
}

void fragment() {
	// Two half-offset phases of the same advected normals hide the stretch of the flow map.
	float t = TIME * 0.45;
	float p0 = fract(t);
	float p1 = fract(t + 0.5);
	float k = abs(p0 * 2.0 - 1.0);
	vec2 uv = wpos.xz;
	vec2 adv = vflow * 1.6;
	vec2 big = mix(nmap(uv * 0.21 - adv * p0 * 0.21), nmap(uv * 0.21 - adv * p1 * 0.21 + 0.37), k);
	vec2 mid = mix(nmap(uv * 0.57 - adv * p0 * 0.57 + TIME * 0.017), nmap(uv * 0.57 - adv * p1 * 0.57 - TIME * 0.013 + 0.61), k);
	vec2 fine = nmap(uv * 1.6 + vec2(TIME * 0.05, -TIME * 0.04) - vflow * TIME * 0.9);
	float speed = length(vflow);
	vec2 slope = big * 0.34 + mid * (0.3 + speed * 0.3) + fine * (0.14 + speed * 0.12);
	// Gerstner slopes from the vertex waves, evaluated per pixel.
	vec2 g;
	vec2 along = speed > 0.1 ? normalize(vflow) : vec2(0.8, 0.6);
	float damp = smoothstep(0.0, 0.7, shore);
	wave(wpos.xz, along, 2.3, 0.55 + speed, g);
	slope += g * 0.55 * wave_height * damp;
	wave(wpos.xz, normalize(vec2(-0.6, 0.8)), 1.37, 0.45, g);
	slope += g * 0.3 * wave_height * damp;

	float ring_foam = 0.0;
	for (int i = 0; i < 24; i++) {
		vec4 r = ripples[i];
		if (r.w <= 0.0) continue;
		vec2 d = wpos.xz - r.xy;
		float dist = length(d);
		float front = r.z * 1.15 + 0.12;
		float x = dist - front;
		if (abs(x) > 0.45 || dist < 0.001) continue;
		float fade = r.w * max(0.0, 1.0 - r.z / 2.2) * exp(-x * x * 22.0);
		slope += (d / dist) * sin(x * 24.0) * fade * 0.55;
		ring_foam += fade * max(0.0, 1.0 - r.z * 2.5) * 0.7;
	}

	vec3 wn = normalize(vec3(-slope.x, 1.0, -slope.y));
	if (!FRONT_FACING) wn = -wn;
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);

	// Thickness of water between the surface and whatever lies beneath.
	float dz = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, dz, 1.0);
	v.xyz /= v.w;
	float thick0 = max(0.0, VERTEX.z - v.z);
	vec2 ruv = SCREEN_UV + slope * 0.035 * clamp(thick0, 0.0, 1.0);
	float dz2 = texture(depth_tex, ruv).r;
	vec4 v2 = INV_PROJECTION_MATRIX * vec4(ruv * 2.0 - 1.0, dz2, 1.0);
	v2.xyz /= v2.w;
	if (v2.z > VERTEX.z) { ruv = SCREEN_UV; v2 = v; }
	float thick = max(0.0, VERTEX.z - v2.z);
	vec3 behind = texture(screen_tex, ruv).rgb;

	// Beer-Lambert: red dies first, green last.
	vec3 trans = exp(-thick * vec3(2.6, 0.9, 0.85) / clarity * alpha);
	vec3 scatter = mix(shallow, deep, smoothstep(0.15, 1.8, thick));
	vec3 body = behind * trans + scatter * (1.0 - trans.g) * 1.15 + shallow * 0.05;

	// Screen-space reflection: march the mirrored ray through the depth buffer.
	vec3 rn = normalize((VIEW_MATRIX * vec4(normalize(vec3(-slope.x * 0.45, 1.0, -slope.y * 0.45)), 0.0)).xyz);
	vec3 rd = reflect(-VIEW, rn);
	vec3 refl = sky_tint * 0.35;
	if (reflections && FRONT_FACING) {
		vec3 pos = VERTEX + rn * 0.03;
		float step_len = 0.22;
		for (int i = 0; i < 26; i++) {
			pos += rd * step_len;
			step_len *= 1.13;
			vec4 clip = PROJECTION_MATRIX * vec4(pos, 1.0);
			if (clip.w <= 0.0) break;
			vec2 suv = clip.xy / clip.w * 0.5 + 0.5;
			if (suv.x < 0.0 || suv.x > 1.0 || suv.y < 0.0 || suv.y > 1.0) break;
			float sd = texture(depth_tex, suv).r;
			vec4 sv = INV_PROJECTION_MATRIX * vec4(suv * 2.0 - 1.0, sd, 1.0);
			float sz = sv.z / sv.w;
			if (sz > pos.z && sz - pos.z < step_len * 1.6 + 0.25) {
				float edge = smoothstep(0.0, 0.08, suv.x) * smoothstep(0.0, 0.08, 1.0 - suv.x) * smoothstep(0.0, 0.08, 1.0 - suv.y) * smoothstep(0.0, 0.05, suv.y);
				refl = mix(refl, texture(screen_tex, suv).rgb * 1.25, edge);
				break;
			}
		}
	}
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = 0.04 + 0.96 * pow(1.0 - ndv, 3.5);
	vec3 col = mix(body, refl, clamp(fresnel * 1.15, 0.0, 0.92));

	// Foam hugs banks and anything standing in the water, and rides fast currents.
	float n1 = texture(grime_tex, uv * 0.42 - vflow * TIME * 0.5 + slope * 0.05).b;
	float n2 = texture(grime_tex, uv * 0.93 - vflow * TIME * 0.8 - TIME * 0.02).r;
	float bank = 1.0 - smoothstep(0.02, 0.34, shore + (n2 - 0.5) * 0.3);
	float contact = 1.0 - smoothstep(0.0, 0.16, thick + (n1 - 0.5) * 0.12);
	float streak = smoothstep(0.25, 0.8, speed) * smoothstep(0.6, 0.78, texture(grime_tex, vec2(dot(uv, along) * 0.12 - TIME * speed * 0.3, dot(uv, vec2(-along.y, along.x)) * 0.7)).r);
	float foam = clamp(max(bank * 0.6, contact) * smoothstep(0.38, 0.66, n1) + streak * 0.5 * smoothstep(0.4, 0.7, n2) + ring_foam * smoothstep(0.3, 0.6, n1), 0.0, 1.0);

	// Faint recollection light drifting inside the water.
	float c1 = texture(grime_tex, uv * 0.13 + slope * 0.08 + vflow * TIME * 0.05).r;
	float c2 = texture(grime_tex, uv * 0.19 - slope * 0.06 - TIME * 0.011).r;
	float vein = pow(max(0.0, 1.0 - abs(c1 - c2) * 9.0), 5.0);

	ALBEDO = vec3(0.55, 0.62, 0.62) * foam;
	ROUGHNESS = mix(0.04 + speed * 0.06, 0.7, foam);
	METALLIC = 0.0;
	SPECULAR = 0.55;
	EMISSION = col * (1.0 - foam) + shallow * glow * (vein * 0.55) * (0.4 + clamp(thick, 0.0, 1.0));
	ALPHA = 1.0;
}

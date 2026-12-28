shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// World-space triplanar masonry with palette tinting, grime, damp streaks, moss and puddles.

uniform sampler2D data_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grime_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 color_a : source_color = vec3(0.54, 0.35, 0.09);
uniform vec3 color_b : source_color = vec3(0.1, 0.1, 0.1);
uniform vec3 mortar_color : source_color = vec3(0.12, 0.1, 0.08);
uniform float b_ratio = 0.3;
uniform float tex_scale = 0.5;
uniform float rough_mul = 1.0;
uniform float wetness = 0.0;
uniform float grime = 0.6;
uniform float moss = 0.25;
uniform vec3 moss_color : source_color = vec3(0.08, 0.14, 0.06);
uniform float base_height = 0.0;
uniform float normal_depth = 1.0;
uniform float waterline = -100.0; // damp, algae-stained band above standing water

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(wnrm);
	vec3 w = pow(abs(n), vec3(6.0));
	w /= (w.x + w.y + w.z);
	float sx = n.x >= 0.0 ? 1.0 : -1.0;
	float sz = n.z >= 0.0 ? 1.0 : -1.0;
	// Offsets keep derivatives non-zero on axis-aligned faces.
	vec2 uvx = vec2(wpos.z * sx, -wpos.y + wpos.x) * tex_scale;
	vec2 uvy = vec2(wpos.x, wpos.z) * tex_scale;
	vec2 uvz = vec2(-wpos.x * sz, -wpos.y + wpos.z) * tex_scale;
	vec4 d = texture(data_tex, uvx) * w.x + texture(data_tex, uvy) * w.y + texture(data_tex, uvz) * w.z;
	vec4 dm = w.x > 0.5 ? texture(data_tex, uvx) : (w.y > 0.5 ? texture(data_tex, uvy) : texture(data_tex, uvz));
	vec3 base = mix(color_a, color_b, step(1.0 - b_ratio, dm.b));
	base *= d.r * 1.25;
	base = mix(base, mortar_color * (0.5 + d.r), d.g);
	float rough = d.a * rough_mul;

	float big = texture(grime_tex, vec2(wpos.x + wpos.y * 0.31, wpos.z - wpos.y * 0.27) * 0.085).r;
	float fine = texture(grime_tex, (uvx * w.x + uvy * w.y + uvz * w.z) * 0.9).b;
	float vertical = 1.0 - abs(n.y);
	float streak = texture(grime_tex, vec2((wpos.x + wpos.z) * 0.23, wpos.y * 0.045)).g;
	float h = wpos.y - base_height;
	float low = 1.0 - smoothstep(0.0, 1.1, h + (big - 0.5) * 1.6);
	float high = smoothstep(2.4, 4.6, h + (big - 0.5) * 2.0);
	// Grime gathers at the foot and crown of walls and runs down in damp streaks.
	base *= 1.0 - grime * (0.55 * low + 0.45 * high) * vertical;
	float drip = smoothstep(0.55, 0.9, streak * (0.55 + big)) * vertical * grime;
	base = mix(base, base * vec3(0.45, 0.42, 0.36), drip * 0.8);
	rough = mix(rough, 0.12, drip * 0.7);
	// Mineral deposits and moss.
	float salt = smoothstep(0.66, 0.86, fine + big * 0.35) * vertical * grime;
	base = mix(base, vec3(0.42, 0.4, 0.33) * d.r, salt * 0.22);
	float mm = smoothstep(0.62, 0.78, big * 0.7 + fine * 0.5 + d.g * 0.12) * moss * (low * vertical + 0.35 * (1.0 - vertical));
	base = mix(base, moss_color * (0.4 + fine), mm);
	rough = mix(rough, 0.95, mm);
	// Standing water on floors.
	float puddle = 0.0;
	if (wetness > 0.0 && n.y > 0.7) {
		float p = texture(grime_tex, wpos.xz * 0.11).r + d.g * 0.08 - d.r * 0.06;
		puddle = smoothstep(0.56 - wetness * 0.16, 0.6 - wetness * 0.16, p);
		base *= mix(1.0 - 0.25 * wetness, 0.42, puddle);
		rough = mix(rough * (1.0 - 0.45 * wetness), 0.02, puddle);
	}

	float wl = wpos.y - waterline + (fine - 0.5) * 0.22;
	float soaked = (1.0 - smoothstep(0.0, 0.16, wl)) * step(-50.0, waterline);
	float tide = smoothstep(0.1, 0.16, wl) * (1.0 - smoothstep(0.19, 0.3, wl)) * vertical * step(-50.0, waterline);
	base *= 1.0 - 0.55 * soaked;
	base = mix(base, moss_color * 0.7, soaked * 0.4 * smoothstep(0.45, 0.65, big));
	base = mix(base, vec3(0.3, 0.36, 0.3), tide * 0.5);
	rough = mix(rough, 0.08, soaked);

	vec3 tx = texture(normal_tex, uvx).xyz * 2.0 - 1.0;
	vec3 ty = texture(normal_tex, uvy).xyz * 2.0 - 1.0;
	vec3 tz = texture(normal_tex, uvz).xyz * 2.0 - 1.0;
	float depth = normal_depth * (1.0 - puddle * 0.93);
	vec3 wx = vec3(0.0, tx.y, tx.x * sx) * depth;
	vec3 wy = vec3(ty.x, 0.0, -ty.y) * depth;
	vec3 wz = vec3(-tz.x * sz, tz.y, 0.0) * depth;
	vec3 wn = normalize(n + wx * w.x + wy * w.y + wz * w.z);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);

	ALBEDO = base;
	ROUGHNESS = clamp(rough, 0.02, 1.0);
	METALLIC = 0.04;
	SPECULAR = 0.5 + puddle * 0.25;
	AO = 1.0 - 0.6 * d.g;
}

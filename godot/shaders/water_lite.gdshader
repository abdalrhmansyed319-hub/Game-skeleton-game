shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;
// Very Low water: same colours, flow and ripple rings, but no screen or depth sampling, no
// reflection march and no vertex waves. Uniform names match water.gdshader.

uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 shallow : source_color = vec3(0.03, 0.42, 0.40);
uniform vec3 deep : source_color = vec3(0.004, 0.055, 0.075);
uniform vec3 sky_tint : source_color = vec3(0.22, 0.36, 0.38);
uniform vec2 flow = vec2(0.03, 0.06);
uniform bool use_vertex_flow = false;
uniform float alpha = 0.8;
uniform float glow = 0.22;
uniform vec4 ripples[24];

varying vec3 wpos;
varying vec2 vflow;
varying float shore;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vflow = use_vertex_flow ? (COLOR.rg * 2.0 - 1.0) : flow;
	shore = use_vertex_flow ? COLOR.b * 1.2 : 1.2;
}

void fragment() {
	vec2 slope = (texture(normal_tex, wpos.xz * 0.57 - vflow * TIME * 0.4).xy * 2.0 - 1.0) * 0.35;
	float ring = 0.0;
	for (int i = 0; i < 24; i++) {
		vec4 r = ripples[i];
		if (r.w <= 0.0) continue;
		float x = length(wpos.xz - r.xy) - (r.z * 1.15 + 0.12);
		if (abs(x) > 0.25) continue;
		ring += r.w * max(0.0, 1.0 - r.z / 2.2) * (1.0 - abs(x) * 4.0);
	}
	vec3 wn = normalize(vec3(-slope.x, 1.0, -slope.y));
	if (!FRONT_FACING) wn = -wn;
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	vec3 body = mix(shallow, deep, smoothstep(0.0, 0.9, shore));
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = mix(body, sky_tint, fres) + vec3(ring * 0.25);
	EMISSION = body * glow * 0.5;
	ROUGHNESS = 0.12;
	ALPHA = clamp(alpha * mix(0.35, 0.65, smoothstep(0.0, 0.8, shore)) + fres * 0.3, 0.0, 1.0);
}

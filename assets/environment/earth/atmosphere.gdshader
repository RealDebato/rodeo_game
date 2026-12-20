// Thin atmosphere shell around the Earth: additive blue limb glow on the day side.
// Put on a sphere slightly larger than the Earth; sun_direction points towards the sun (world).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;

uniform vec3 glow_color : source_color = vec3(0.3, 0.6, 1.0);
uniform float intensity = 1.6;
uniform float falloff = 3.0;
uniform vec3 sun_direction = vec3(0.6, 0.3, 0.7);

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - facing, falloff);
	// Fade the outermost edge so the halo does not end in a hard line.
	rim *= smoothstep(0.0, 0.12, facing);
	vec3 world_normal = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float day = smoothstep(-0.25, 0.5, dot(world_normal, normalize(sun_direction)));
	ALBEDO = glow_color * rim * day * intensity;
}

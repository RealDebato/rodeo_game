// Earth surface for the menu backdrop: NASA Blue Marble day texture (equirectangular), oceans
// with a sun glint, slowly drifting procedural clouds, and a night side without ambient light.
shader_type spatial;
render_mode ambient_light_disabled;

uniform sampler2D day_texture : source_color, filter_linear_mipmap, repeat_enable;
// Seamless fractal noise; two scrolling samples form the cloud layer.
uniform sampler2D cloud_noise : filter_linear_mipmap, repeat_enable;
uniform float cloud_coverage : hint_range(0.0, 1.0) = 0.5;
uniform float cloud_opacity : hint_range(0.0, 1.0) = 0.8;
uniform float cloud_speed = 0.0015;
uniform vec3 ocean_tint : source_color = vec3(0.04, 0.12, 0.3);

void fragment() {
	vec3 day = texture(day_texture, UV).rgb;
	// Blue Marble oceans are a uniform dark blue: detect them for tint and glossiness.
	float ocean = smoothstep(0.04, 0.12, day.b - max(day.r, day.g)) * (1.0 - smoothstep(0.2, 0.35, day.g));
	vec3 surface = mix(day, mix(day, ocean_tint, 0.45), ocean);

	// Scales stretch the noise east-west (u spans 360°, v 180°) for banded, streaky clouds.
	// A low-frequency sample warps the lookups, turning noise blobs into swirling systems.
	vec2 drift = vec2(TIME * cloud_speed, 0.0);
	vec2 warp = (texture(cloud_noise, UV * vec2(1.5, 1.2) + drift * 0.5).rg - 0.5) * 0.12;
	vec2 cloud_uv = UV + warp;
	float n = texture(cloud_noise, cloud_uv * vec2(3.0, 2.5) + drift).r * 0.6
			+ texture(cloud_noise, cloud_uv * vec2(7.0, 6.0) - drift * 1.7).r * 0.28
			+ texture(cloud_noise, cloud_uv * vec2(16.0, 13.0) + drift * 2.3).r * 0.12;
	float threshold = 1.0 - cloud_coverage;
	float clouds = smoothstep(threshold, threshold + 0.3, n) * cloud_opacity;
	// Thinner clouds towards the poles hide the equirectangular stretching.
	clouds *= 1.0 - smoothstep(0.38, 0.5, abs(UV.y - 0.5));

	ALBEDO = mix(surface, vec3(0.95), clouds);
	ROUGHNESS = mix(mix(0.9, 0.32, ocean), 0.95, clouds);
	SPECULAR = mix(0.25, 0.7, ocean * (1.0 - clouds));
}

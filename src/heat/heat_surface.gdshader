// Debris surface that glows where the laser has heated it.
// Opaque PBR surface (albedo / metallic / roughness). HeatGlow supplies the heat as a 3D texture
// in the debris body frame (R8: 0 = cold, 1 = explosion threshold) and the world -> body
// transform. Heat darkens and roughens the paint (scorch, for contrast on bright surfaces) and
// adds emission dark red -> red -> orange -> yellow-white; above warning_heat the glow pulses.
shader_type spatial;

uniform vec4 albedo : source_color = vec4(0.85, 0.85, 0.85, 1.0);
uniform float metallic : hint_range(0.0, 1.0) = 0.2;
uniform float roughness : hint_range(0.0, 1.0) = 0.5;

uniform bool heat_enabled = false;
uniform sampler3D heat_volume : filter_linear, repeat_disable;
uniform mat4 world_to_body;
uniform vec3 volume_origin = vec3(0.0);
uniform vec3 volume_size = vec3(1.0);
uniform float glow_energy = 9.0;
uniform float scorch_darkening = 0.85;
uniform float warning_heat = 0.7;

varying vec3 body_position;

void vertex() {
	body_position = (world_to_body * (MODEL_MATRIX * vec4(VERTEX, 1.0))).xyz;
}

vec3 heat_color(float h) {
	vec3 c = mix(vec3(0.55, 0.02, 0.0), vec3(1.0, 0.1, 0.0), smoothstep(0.0, 0.3, h));
	c = mix(c, vec3(1.0, 0.45, 0.02), smoothstep(0.3, 0.65, h));
	return mix(c, vec3(1.0, 0.92, 0.5), smoothstep(0.65, 1.0, h));
}

void fragment() {
	float h = 0.0;
	if (heat_enabled) {
		h = texture(heat_volume, (body_position - volume_origin) / volume_size).r;
	}
	float scorch = smoothstep(0.02, 0.35, h) * scorch_darkening;
	ALBEDO = albedo.rgb * (1.0 - scorch);
	METALLIC = metallic * (1.0 - scorch);
	ROUGHNESS = mix(roughness, 0.95, scorch);
	float pulse = 1.0 + 0.7 * smoothstep(warning_heat, 1.0, h) * (0.5 + 0.5 * sin(TIME * 14.0));
	EMISSION = heat_color(h) * pow(h, 0.6) * glow_energy * pulse;
}
